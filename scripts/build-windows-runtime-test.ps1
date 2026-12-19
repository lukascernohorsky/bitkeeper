# SPDX-License-Identifier: Apache-2.0
# Build test-only external Tcl/Tk with the normal upstream native toolchain.
# This is intentionally separate from the audited 9.1 distribution build.
param(
    [Parameter(Mandatory)][string]$Work,
    [Parameter(Mandatory)][ValidateSet('8.6.18','9.0.4')][string]$Version,
    [Parameter(Mandatory)][ValidateSet('x86_64','i686','aarch64')][string]$Architecture
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$Work = [IO.Path]::GetFullPath($Work)
if (Test-Path -LiteralPath $Work) { throw 'External Tcl test build workspace already exists' }
$null = New-Item -ItemType Directory -Path $Work
$system = Join-Path $env:SystemRoot 'System32'
$env:PATH = "$system;$env:SystemRoot"
foreach ($name in @('TCL_LIBRARY','TK_LIBRARY','TCLLIBPATH','TCL_PACKAGE_PATH','MSYSTEM','MSYS','CYGWIN','SHELL','BASH_ENV')) {
    Remove-Item "Env:$name" -ErrorAction SilentlyContinue
}
foreach ($name in @('tcl','tk')) {
    $rows = @(Get-Content -LiteralPath (Join-Path $root 'vendor/windows-runtime-tests.lock') |
        Where-Object { $_.StartsWith("$name|$Version|",[StringComparison]::Ordinal) })
    if ($rows.Count -ne 1) { throw "Missing or duplicate test manifest entry: $name $Version" }
    $entry = $rows[0] -split '\|'
    if ($entry.Count -ne 5 -or $entry[2] -cne "$name$Version-src.tar.gz" -or
        $entry[3] -cnotmatch '^[0-9a-f]{64}$' -or
        $entry[4] -cne "https://downloads.sourceforge.net/project/tcl/Tcl/$Version/$($entry[2])") {
        throw 'Invalid external runtime test manifest'
    }
    $archive = Join-Path $Work $entry[2]
    & (Join-Path $system 'curl.exe') --fail --location --retry 3 --proto '=https' --proto-redir '=https' --output $archive $entry[4]
    if ($LASTEXITCODE -ne 0 -or (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant() -cne $entry[3]) {
        throw "Unverified external $name archive"
    }
    & (Join-Path $system 'tar.exe') -xf $archive -C $Work
    if ($LASTEXITCODE -ne 0) { throw "Cannot extract external $name archive" }
}
$expectedOS = if ($Architecture -eq 'aarch64') { 'Arm64' } else { 'X64' }
if ([Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString() -cne $expectedOS) {
    throw "External test build requires $expectedOS Windows"
}
$component = if ($Architecture -eq 'aarch64') { 'Microsoft.VisualStudio.Component.VC.Tools.ARM64' } else { 'Microsoft.VisualStudio.Component.VC.Tools.x86.x64' }
$vswhere = @([Environment]::GetEnvironmentVariable('ProgramFiles(x86)'),$env:ProgramFiles) | Where-Object { $_ } | ForEach-Object {
    Join-Path $_ 'Microsoft Visual Studio/Installer/vswhere.exe'
} | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (!$vswhere) { throw 'Missing Visual Studio locator' }
$vs = & $vswhere -latest -products '*' -requires $component -property installationPath
if ($LASTEXITCODE -ne 0 -or !$vs) { throw "Missing MSVC component $component" }
$vcvars = Join-Path $vs 'VC/Auxiliary/Build/vcvarsall.bat'
$vcTarget = @{ x86_64 = 'amd64'; i686 = 'x86'; aarch64 = 'arm64' }[$Architecture]
$machine = @{ x86_64 = 'AMD64'; i686 = 'IX86'; aarch64 = 'ARM64' }[$Architecture]
# rules-ext.vc in Tcl/Tk 8.6 and 9.0 checks NATIVE_ARCH before
# rules.vc detects it. Supply the verified host architecture explicitly.
$nativeMachine = if ($expectedOS -eq 'Arm64') { 'ARM64' } else { 'AMD64' }
$tclRoot = Join-Path $Work "tcl$Version"
$tkRoot = Join-Path $Work "tk$Version"
$prefix = Join-Path $Work 'install'
# The verified source archives also contain optional extensions (SQLite,
# Thread, TDBC, etc.). The compatibility gate needs the actual Tcl/Tk
# core, not these extensions.
# Use the upstream release prerequisites except pkgs and install only
# binaries and libraries (including registry/DDE). Tcl 9 needs libtclzip.
$tclTargets = if ($Version.StartsWith('9.')) { 'setup libtclzip core dlls shell' } else { 'setup core shell dlls' }
$batch = Join-Path $Work 'build-external.cmd'
@"
@echo off
call "$vcvars" $vcTarget
if errorlevel 1 exit /b 1
cd /d "$tclRoot\win"
if errorlevel 1 exit /b 1
nmake /nologo /f makefile.vc "MACHINE=$machine" "INSTALLDIR=$prefix" $tclTargets
if errorlevel 1 exit /b 1
nmake /nologo /f makefile.vc "MACHINE=$machine" "INSTALLDIR=$prefix" install-binaries install-libraries
if errorlevel 1 exit /b 1
echo BK_WINDOWS_EXTERNAL_TCL_CORE_INSTALLED version=$Version arch=$Architecture
rem Reuse the helper built from the verified Tcl sources if the extension
rem bootstrap needs it before building its own local copy.
if not exist "$tclRoot\win\nmakehlp.exe" exit /b 1
set "PATH=$tclRoot\win;%PATH%"
cd /d "$tkRoot\win"
if errorlevel 1 exit /b 1
where nmakehlp.exe
if errorlevel 1 exit /b 1
nmakehlp.exe -V "$tclRoot\win\rules.vc" RULES_VERSION_MAJOR
if errorlevel 1 exit /b 1
echo BK_WINDOWS_EXTERNAL_NMAKEHLP_OK version=$Version arch=$Architecture
nmake /nologo /f makefile.vc "MACHINE=$machine" "NATIVE_ARCH=$nativeMachine" "TCLDIR=$tclRoot" "INSTALLDIR=$prefix" release
if errorlevel 1 exit /b 1
nmake /nologo /f makefile.vc "MACHINE=$machine" "NATIVE_ARCH=$nativeMachine" "TCLDIR=$tclRoot" "INSTALLDIR=$prefix" install
if errorlevel 1 exit /b 1
"@ | Set-Content -LiteralPath $batch -Encoding ascii
Push-Location $Work
try {
    & $env:ComSpec /d /c build-external.cmd
    if ($LASTEXITCODE -ne 0) { throw 'Native external Tcl/Tk test build failed' }
} finally { Pop-Location }
# Keep genuine upstream filenames; 8.6 threaded builds may use an extra t.
$series = ($Version -split '\.')[0..1] -join ''
$pair = @('','t') | ForEach-Object {
    $tcl = Join-Path $prefix "bin/tclsh${series}${_}.exe"
    $wish = Join-Path $prefix "bin/wish${series}${_}.exe"
    if ((Test-Path -LiteralPath $tcl -PathType Leaf) -and (Test-Path -LiteralPath $wish -PathType Leaf)) {
        [pscustomobject]@{ Tcl = $tcl; Wish = $wish }
    }
} | Select-Object -First 1
if (!$pair) { throw 'External runtime has no installed Tcl/Wish pair' }
. (Join-Path $PSScriptRoot 'windows-pe-machine.ps1')
Assert-BkPEMachine -Path $pair.Tcl -Architecture $Architecture
Assert-BkPEMachine -Path $pair.Wish -Architecture $Architecture
@{ version = $Version; tcl = $pair.Tcl; wish = $pair.Wish } | ConvertTo-Json |
    Set-Content -LiteralPath (Join-Path $Work 'runtime.json') -Encoding utf8
Write-Host "BK_WINDOWS_EXTERNAL_TCL_BUILT arch=$Architecture version=$Version"
