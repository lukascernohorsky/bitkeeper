# SPDX-License-Identifier: Apache-2.0
# Build the upstream native Windows Tcl interpreter from the pinned manifest.
# MSVC/NMAKE are used only for this upstream dependency.
param(
    [Parameter(Mandatory=$true)][string]$Work,
    [switch]$WithTk,
    [ValidateSet('x86_64','i686','aarch64')][string]$Architecture = 'x86_64'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$Work = [IO.Path]::GetFullPath($Work)
if (Test-Path -LiteralPath $Work) { throw "Tcl work directory already exists: $Work" }
$null = New-Item -ItemType Directory -Path $Work
$rows = @(Get-Content -LiteralPath (Join-Path $root 'vendor\sources.lock') | Where-Object { $_ -match '^tcl\|' })
if ($rows.Count -ne 1) { throw 'Expected exactly one Tcl manifest entry' }
$name,$version,$archive,$digest,$url = $rows[0] -split '\|'
if ($version -notmatch '^\d+\.\d+\.\d+$' -or
    $archive -ne "tcl$version-src.tar.gz" -or
    $digest -notmatch '^[0-9a-f]{64}$' -or
    $url -notmatch '^https://') { throw 'Invalid Tcl manifest entry' }
$system = Join-Path $env:SystemRoot 'System32'
$env:PATH = "$system;$env:SystemRoot"
foreach ($var in @('MSYSTEM','MSYS','CYGWIN','SHELL','BASH_ENV','TCL_LIBRARY','TCLLIBPATH','TK_LIBRARY')) {
    Remove-Item "Env:$var" -ErrorAction SilentlyContinue
}
function Expand-VerifiedSource {
    param([string]$Name,[string]$Archive,[string]$Digest,[string]$Url)
    $file = Join-Path $Work $Archive
    & (Join-Path $system 'curl.exe') --fail --location --retry 3 --proto '=https' --proto-redir '=https' --output $file $Url
    if ($LASTEXITCODE -ne 0) { throw "$Name source download failed" }
    if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant() -ne $Digest) {
        throw "$Name archive SHA-256 mismatch"
    }
    & (Join-Path $system 'tar.exe') -xf $file -C $Work
    if ($LASTEXITCODE -ne 0) { throw "$Name archive extraction failed" }
}
Expand-VerifiedSource $name $archive $digest $url
if ($WithTk) {
    $tkRows = @(Get-Content -LiteralPath (Join-Path $root 'vendor\sources.lock') | Where-Object { $_ -match '^tk\|' })
    if ($tkRows.Count -ne 1) { throw 'Expected exactly one Tk manifest entry' }
    $tkName,$tkVersion,$tkArchive,$tkDigest,$tkUrl = $tkRows[0] -split '\|'
    if ($tkVersion -cne $version -or $tkArchive -cne "tk$version-src.tar.gz" -or
        $tkDigest -cnotmatch '^[0-9a-f]{64}$' -or $tkUrl -cnotmatch '^https://') {
        throw 'Invalid or mismatched Tk manifest entry'
    }
    Expand-VerifiedSource $tkName $tkArchive $tkDigest $tkUrl
    $tkSource = Join-Path $Work "tk$version\win"
    if (!(Test-Path -LiteralPath (Join-Path $tkSource 'makefile.vc') -PathType Leaf)) {
        throw 'Missing upstream Tk Windows makefile'
    }
}
$source = Join-Path $Work "tcl$version\win"
if (-not (Test-Path -LiteralPath (Join-Path $source 'makefile.vc') -PathType Leaf)) {
    throw 'Missing upstream Tcl Windows makefile'
}
$os = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
$expectedOS = if ($Architecture -eq 'aarch64') { 'Arm64' } else { 'X64' }
if ($os -cne $expectedOS) { throw "Expected $expectedOS host for Tcl/Tk $Architecture, got $os" }
$component = if ($Architecture -eq 'aarch64') { 'Microsoft.VisualStudio.Component.VC.Tools.ARM64' } else { 'Microsoft.VisualStudio.Component.VC.Tools.x86.x64' }
$vswhere = @([Environment]::GetEnvironmentVariable('ProgramFiles(x86)'),$env:ProgramFiles) | Where-Object { $_ } | ForEach-Object {
    Join-Path $_ 'Microsoft Visual Studio\Installer\vswhere.exe'
} | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (!$vswhere) { throw 'Missing Visual Studio locator' }
$vs = & $vswhere -latest -products '*' -requires $component -property installationPath
if ($LASTEXITCODE -ne 0 -or -not $vs) { throw "MSVC installation missing component $component" }
$vcvars = Join-Path $vs 'VC\Auxiliary\Build\vcvarsall.bat'
if (-not (Test-Path -LiteralPath $vcvars -PathType Leaf)) { throw 'Missing vcvarsall.bat' }
$vcTarget = @{ x86_64 = 'amd64'; i686 = 'x86'; aarch64 = 'arm64' }[$Architecture]
$machine = @{ x86_64 = 'AMD64'; i686 = 'IX86'; aarch64 = 'ARM64' }[$Architecture]
$prefix = Join-Path $Work 'install'
$batch = Join-Path $Work 'build-tcl.cmd'
@"
@echo off
call "$vcvars" $vcTarget
if errorlevel 1 exit /b 1
cd /d "$source"
if errorlevel 1 exit /b 1
nmake /nologo /f makefile.vc "MACHINE=$machine" release "INSTALLDIR=$prefix"
if errorlevel 1 exit /b 1
nmake /nologo /f makefile.vc "MACHINE=$machine" install "INSTALLDIR=$prefix"
if errorlevel 1 exit /b 1
"@ | Set-Content -LiteralPath $batch -Encoding ascii
if ($WithTk) {
    $tclRoot = Split-Path -Parent $source
    @"
cd /d "$tkSource"
if errorlevel 1 exit /b 1
nmake /nologo /f makefile.vc "MACHINE=$machine" release "TCLDIR=$tclRoot" "INSTALLDIR=$prefix"
if errorlevel 1 exit /b 1
nmake /nologo /f makefile.vc "MACHINE=$machine" install "TCLDIR=$tclRoot" "INSTALLDIR=$prefix"
if errorlevel 1 exit /b 1
"@ | Add-Content -LiteralPath $batch -Encoding ascii
}
Push-Location $Work
try {
    & $env:ComSpec /d /c build-tcl.cmd
    if ($LASTEXITCODE -ne 0) { throw 'Upstream native Tcl/Tk build or installation failed' }
} finally { Pop-Location }
$series = ($version -split '\.')[0..1] -join ''
$tcl = Join-Path $prefix "bin\tclsh$series.exe"
if (-not (Test-Path -LiteralPath $tcl -PathType Leaf)) { throw "Missing installed Tcl shell: $tcl" }
$env:PATH = "$(Split-Path -Parent $tcl);$system;$env:SystemRoot"
$out = & $tcl (Join-Path $root 'scripts\check-build-tcl.tcl')
if ($LASTEXITCODE -ne 0 -or ($out -join '') -ne '1') { throw 'Native Tcl initialization failed' }
# Verify the actual installed image, not just the requested compiler.
. (Join-Path $PSScriptRoot 'windows-pe-machine.ps1')
Assert-BkPEMachine -Path $tcl -Architecture $Architecture
Write-Host "Verified native Tcl shell: $tcl arch=$Architecture"
if ($WithTk) {
    $wish = Join-Path $prefix "bin\wish$series.exe"
    if (!(Test-Path -LiteralPath $wish -PathType Leaf)) { throw "Missing installed Tk shell: $wish" }
    Assert-BkPEMachine -Path $wish -Architecture $Architecture
    Write-Host "Built native Tcl/Tk $version with NMAKE arch=$Architecture"
}
