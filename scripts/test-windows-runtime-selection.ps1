# SPDX-License-Identifier: Apache-2.0
# Test registry-based discovery without touching the actual system or user PATH.
param(
    [Parameter(Mandatory)][string]$Stage,
    [Parameter(Mandatory)][string]$Tester,
    [Parameter(Mandatory)][string]$Work,
    [Parameter(Mandatory)][ValidateSet('x86_64','i686','aarch64')][string]$Architecture
)
$ErrorActionPreference = 'Stop'
$Stage = [IO.Path]::GetFullPath($Stage)
$Tester = [IO.Path]::GetFullPath($Tester)
$Work = [IO.Path]::GetFullPath($Work)
$probe = Join-Path $Stage 'installer\runtime-probe.tcl'
$fixture = Join-Path $Work ([guid]::NewGuid().ToString())
$external = Join-Path $fixture 'External Tcl'
$good = Join-Path $external 'bin'
$bad = Join-Path $fixture 'Broken Tcl'
$partial = Join-Path $fixture 'Incomplete Tcl'
$wrongPe = Join-Path $fixture 'Invalid PE'
$wrongArch = Join-Path $fixture 'Wrong architecture'
$key = 'Software\BitKeeperRuntimeTest-' + [guid]::NewGuid().ToString()
$regPath = 'HKCU:\' + $key
$savedRoot = $env:BK_TEST_RUNTIME_ROOT

function Assert-Selection([string]$Case, [string]$Paths, [string]$ExpectedTcl, [string]$ExpectedWish, [string]$Type = 'String') {
    $null = New-ItemProperty -LiteralPath $regPath -Name Path -Value $Paths -PropertyType $Type -Force
    & $Tester $key $probe $ExpectedTcl $ExpectedWish
    if ($LASTEXITCODE -ne 0) { throw "Runtime discovery failed: $Case" }
    Write-Host "BK_WINDOWS_RUNTIME_CASE_OK arch=$Architecture case=$Case"
}

try {
    $null = New-Item -ItemType Directory -Force -Path $fixture,$bad,$partial,$wrongPe,$wrongArch
    Copy-Item -LiteralPath (Join-Path $Stage 'runtime') -Destination $external -Recurse
    Copy-Item -LiteralPath $Tester -Destination (Join-Path $bad 'tclsh.exe')
    Copy-Item -LiteralPath $Tester -Destination (Join-Path $bad 'wish.exe')
    Copy-Item -LiteralPath (Join-Path $good 'tclsh.exe') -Destination $partial
    Set-Content -LiteralPath (Join-Path $wrongPe 'tclsh.exe') -Value 'Not a PE' -Encoding ascii
    Copy-Item -LiteralPath (Join-Path $good 'wish.exe') -Destination $wrongPe
    # Change only the PE machine field in a copy; discovery must
    # reject it before attempting to execute the mismatched image.
    $wrongImage = [IO.File]::ReadAllBytes((Join-Path $good 'tclsh.exe'))
    $machineOffset = [BitConverter]::ToInt32($wrongImage, 0x3c) + 4
    $otherMachine = if ($Architecture -eq 'i686') { [uint16]0x8664 } else { [uint16]0x014c }
    [Array]::Copy([BitConverter]::GetBytes($otherMachine), 0, $wrongImage, $machineOffset, 2)
    [IO.File]::WriteAllBytes((Join-Path $wrongArch 'tclsh.exe'), $wrongImage)
    Copy-Item -LiteralPath (Join-Path $good 'wish.exe') -Destination $wrongArch
    $null = New-Item -Path $regPath
    $env:BK_TEST_RUNTIME_ROOT = $external
    $tcl = Join-Path $good 'tclsh.exe'
    $wish = Join-Path $good 'wish.exe'
    Assert-Selection 'no-compatible-pair' "$bad;$partial;$wrongPe;$wrongArch;relative;C:relative" '-' '-'
    Assert-Selection 'external-pair' "$bad;$good" $tcl $wish
    Assert-Selection 'quoted-registry-entry' (' ; "' + $good + '" ; ') $tcl $wish
    Assert-Selection 'expanded-registry-entry' '%BK_TEST_RUNTIME_ROOT%\bin' $tcl $wish 'ExpandString'
    Assert-Selection 'unresolved-variable' '%BK_TEST_RUNTIME_DOES_NOT_EXIST%\bin' '-' '-' 'ExpandString'
    # Keep the actual runtime version unchanged; verify discovery of
    # conventional versioned/threaded executable names.
    Rename-Item -LiteralPath $tcl -NewName 'tclsh91t.exe'
    Rename-Item -LiteralPath $wish -NewName 'wish91t.exe'
    Assert-Selection 'versioned-pair' $good (Join-Path $good 'tclsh91t.exe') (Join-Path $good 'wish91t.exe')
    Write-Host "BK_WINDOWS_SYSTEM_RUNTIME_SELECTOR_OK arch=$Architecture"
} finally {
    $env:BK_TEST_RUNTIME_ROOT = $savedRoot
    if (Test-Path -LiteralPath $regPath) { Remove-Item -LiteralPath $regPath -Recurse -Force }
    if (Test-Path -LiteralPath $fixture) { Remove-Item -LiteralPath $fixture -Recurse -Force }
}
