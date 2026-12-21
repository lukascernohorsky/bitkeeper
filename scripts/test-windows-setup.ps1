# SPDX-License-Identifier: Apache-2.0
# Verify the delivered native launcher opens its own Tk and drives the real
# installer backend without a Tcl/Tk installation on PATH.
param(
    [Parameter(Mandatory=$true)][string]$Stage,
    [Parameter(Mandatory=$true)][string]$Tracer,
    [Parameter(Mandatory=$true)][string]$Work,
    [string]$Distribution,
    [ValidateSet('x86_64','i686','aarch64')][string]$Architecture
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'windows-payload.ps1')
$Stage = Get-BkSafeDirectory $Stage
$Work = [IO.Path]::GetFullPath($Work)
$Tracer = [IO.Path]::GetFullPath($Tracer)
if (Test-Path -LiteralPath $Work) { throw 'Setup test workspace already exists' }
$null = New-Item -ItemType Directory -Path $Work
# Deliberately relocate to a directory with spaces and run from elsewhere.
$archive = Join-Path $Work 'extracted GUI archive'
Copy-Item -LiteralPath $Stage -Destination $archive -Recurse -Force
$payload = Assert-BkPayloadLedger -Root $archive
if ($payload.Architecture -cne $Architecture) { throw 'Wrong setup package architecture' }
$setup = Join-Path $archive 'setup.exe'
. (Join-Path $PSScriptRoot 'windows-pe-machine.ps1')
Assert-BkPEMachine -Path $setup -Architecture $Architecture
$poison = Join-Path $Work 'wrong external Tcl'
$null = New-Item -ItemType Directory -Path $poison
foreach ($name in @('wish.exe','tclsh.exe')) {
    Copy-Item -LiteralPath (Join-Path $archive 'bk.exe') -Destination (Join-Path $poison $name)
}
if (Get-ChildItem -LiteralPath $archive -Recurse -Filter '*.ps1') {
    throw 'PowerShell script found in Tcl installation package'
}

function Invoke-SetupProcess {
    param([string]$Executable,[string[]]$Arguments,[int]$ExpectedCode = 0)
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $Executable
    $info.WorkingDirectory = $Work
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    foreach ($arg in $Arguments) { $info.ArgumentList.Add($arg) }
    # Even if the runner has its own Tcl, an external loader or script
    # library must not be used by the bootstrap or by its private Wish.
    $info.Environment['PATH'] = $poison
    foreach ($name in @('TCL_LIBRARY','TK_LIBRARY','TCLLIBPATH','TCL_PACKAGE_PATH','BK_TCLSH','BK_WISH')) {
        # Raw tclsh initializes before the clean-test script can sanitize env.
        # Keep poisoning every actual launcher invocation, not the test driver.
        if ($Arguments -contains '--hosted' -and [IO.Path]::GetFileName($Executable) -ieq 'tclsh.exe') {
            $null = $info.Environment.Remove($name)
        } else {
            $info.Environment[$name] = $poison
        }
    }
    if ($Arguments[0] -eq '--check') {
        # The real portable launcher must ignore another installation's state.
        $info.Environment['BK_DOTBK'] = Join-Path $Work 'must-not-use-dotbk'
        $info.Environment['_BK_UNIQ_DIR'] = Join-Path $Work 'must-not-use-uniqdb'
    }
    if ($Arguments[0] -eq '--check' -or $Arguments -contains '--hosted') { $info.RedirectStandardError = $true }
    $process = [Diagnostics.Process]::Start($info)
    if ($info.RedirectStandardError) { $stderr = $process.StandardError.ReadToEndAsync() }
    try {
        if (!$process.WaitForExit(90000)) { throw "Setup diagnostic timed out: $($Arguments -join ' ')" }
        if ($process.ExitCode -ne $ExpectedCode) {
            $details = @(Get-ChildItem -LiteralPath $Work -Recurse -Filter 'result.txt' -File |
                ForEach-Object { Get-Content -LiteralPath $_.FullName -Raw }) -join [char]10
            if ($info.RedirectStandardError -and $stderr.Wait(2000)) { $details = $stderr.Result }
            throw "$Executable exited $($process.ExitCode), expected $ExpectedCode. $details"
        }
    } finally {
        if (!$process.HasExited) { $process.Kill($true); $null = $process.WaitForExit(5000) }
        $process.Dispose()
    }
}
# Exercise the portable entry point separately from managed installation.
$portableHome = "$archive.data"
$userPath = [Environment]::GetEnvironmentVariable('Path','User')
$integrationKey = 'HKCU:\Software\BitKeeperSetup1'
$ownedBefore = Test-Path -LiteralPath $integrationKey
Invoke-SetupProcess -Executable (Join-Path $archive 'portable.exe') -Arguments @('--check')
if (!(Test-Path -LiteralPath (Join-Path $portableHome '_bk') -PathType Container) -or
    (Test-Path -LiteralPath (Join-Path $Work 'must-not-use-dotbk')) -or
    (Test-Path -LiteralPath (Join-Path $Work 'must-not-use-uniqdb')) -or
    $userPath -cne [Environment]::GetEnvironmentVariable('Path','User') -or
    $ownedBefore -ne (Test-Path -LiteralPath $integrationKey) -or
    (Test-Path -LiteralPath (Join-Path $archive '.bk-installed.json'))) {
    throw 'Portable mode changed managed installation state or failed to create portable home'
}
Write-Host "BK_WINDOWS_PORTABLE_OK arch=$Architecture"
# Native trace of the real setup window, before installer operations.
$runtimeReport = Join-Path $Work 'setup-runtime-modules.tsv'
$smoke = Join-Path $Work 'result.txt'
Invoke-SetupProcess -Executable $Tracer -Arguments @($runtimeReport,$setup,'--smoke',$smoke)
$version = (Get-Content -LiteralPath (Join-Path $archive 'runtime/version.txt') -Raw).Trim()
if ((Get-Content -LiteralPath $smoke -Raw).Trim() -cne "BK_SETUP_PRIVATE_GUI_OK $version") {
    throw 'Setup did not open its isolated private Tcl/Tk window'
}
& (Join-Path $PSScriptRoot 'audit-windows-runtime.ps1') -Report $runtimeReport -Executable $setup -GuiStage $archive
$paths = @(Get-Content -LiteralPath $runtimeReport -Encoding utf8 | ForEach-Object {
    $module = $_.Split([char]9)[2]
    if ($module.StartsWith('\\?\',[StringComparison]::Ordinal)) { $module = $module.Substring(4) }
    $module
})
foreach ($name in @('wish.exe') + @(Get-ChildItem -LiteralPath (Join-Path $archive 'runtime/bin') -File |
    Where-Object { $_.Name -match '^(tcl[0-9]|tk[0-9]|tcl9tk[0-9]).*\.dll$' } |
    ForEach-Object { $_.Name })) {
    $expected = Join-Path $archive "runtime/bin/$name"
    $expected = [IO.Path]::GetFullPath($expected)
    if ($paths -inotcontains $expected) { throw "Setup trace did not observe private image $expected" }
}
# Omitting the private runtime must fail rather than using the fake PATH.
$incomplete = Join-Path $Work 'incomplete archive'
$null = New-Item -ItemType Directory -Path $incomplete
Copy-Item -LiteralPath $setup -Destination $incomplete
$missingReport = Join-Path $Work 'unexpected-smoke.txt'
Invoke-SetupProcess -Executable (Join-Path $incomplete 'setup.exe') -Arguments @('--smoke',$missingReport) -ExpectedCode 3
if (Test-Path -LiteralPath $missingReport) { throw 'Missing private runtime was silently bypassed' }

# Exercise the actual Tk buttons against a fresh installation destination.
# The isolated GUI invokes the transaction in process.
$lifecycle = Join-Path $Work 'GUI lifecycle'
$null = New-Item -ItemType Directory -Path $lifecycle
Invoke-SetupProcess -Executable $setup -Arguments @('--self-test',$lifecycle)
if ((Get-Content -LiteralPath (Join-Path $lifecycle 'result.txt') -Raw).Trim() -cne 'BK_SETUP_GUI_LIFECYCLE_OK') {
    throw 'Setup GUI lifecycle did not complete'
}
if (Test-Path -LiteralPath (Join-Path $lifecycle 'GUI installed BitKeeper')) {
    throw 'Setup GUI left its managed installation behind'
}
$after = Assert-BkPayloadLedger -Root $archive
if ($after.Sha256 -cne $payload.Sha256) { throw 'Setup modified the extracted package' }
Write-Host "BK_WINDOWS_PRIVATE_SETUP_OK arch=$Architecture tcltk=$version"
Write-Host "BK_WINDOWS_SETUP_GUI_LIFECYCLE_OK arch=$Architecture"

if ($Distribution) {
    . (Join-Path $PSScriptRoot 'test-windows-distributions.ps1')
}
