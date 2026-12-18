# SPDX-License-Identifier: Apache-2.0
# Build the upstream native Windows Tcl interpreter from the pinned manifest.
# MSVC/NMAKE are used only for this upstream dependency.
param(
    [Parameter(Mandatory=$true)][string]$Work,
    [switch]$WithTk,
    [Parameter(Mandatory=$true)][string]$TomMathInput,
    [ValidateSet('x86_64','i686','aarch64')][string]$Architecture = 'x86_64'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$Work = [IO.Path]::GetFullPath($Work)
$TomMathInput = [IO.Path]::GetFullPath($TomMathInput)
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
# The upstream shared Tcl build copies these precompiled DLL/import-library
# pairs from its source archive. Replace the selected pair with actual local
# builds, preserving upstream's external ABI and export definitions.
$archDir = @{ x86_64 = 'win64'; i686 = 'win32'; aarch64 = 'win64-arm' }[$Architecture]
$tclRoot = Split-Path -Parent $source
$zlibSource = Join-Path $tclRoot 'compat\zlib'
$tommathSource = Join-Path $tclRoot 'libtommath'
$zlibDest = Join-Path $zlibSource $archDir
$tommathDest = Join-Path $tommathSource $archDir
foreach ($file in @((Join-Path $zlibSource 'win32\Makefile.msc'),
    (Join-Path $zlibSource 'win32\zlib.def'),
    (Join-Path $tommathSource 'tommath.def'))) {
    if (!(Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing upstream dependency build input: $file" }
}
# zlib's upstream NMAKE recipe requests an obsolete low DLL image base.
# It is rejected by ARM64 LINK and warned about on AMD64. Leave image-base
# selection to the current linker; do not disable relocation or ASLR.
$zlibMakefile = Join-Path $zlibSource 'win32\Makefile.msc'
$makeBytes = [IO.File]::ReadAllBytes($zlibMakefile)
foreach ($byte in $makeBytes) {
    if ($byte -gt 127) { throw 'Unexpected non-ASCII zlib Makefile; review compatibility edit' }
}
$makeText = [Text.Encoding]::ASCII.GetString($makeBytes)
$oldBase = ' -base:0x5A4C0000'
if ([regex]::Matches($makeText,[regex]::Escape($oldBase)).Count -ne 1) {
    throw 'Unexpected zlib Makefile image-base recipe; review upstream'
}
$lineEnd = if ($makeText.Contains([string][char]13 + [char]10)) { [string][char]13 + [char]10 } else { [string][char]10 }
$makeText = '# BitKeeper build compatibility: use linker-selected DLL image base.' + $lineEnd + $makeText.Replace($oldBase,'')
if ($makeText -match '(?i)[-/]base:') { throw 'Unexpected explicit zlib image base remains' }
# Build the DLL with its own CRT. Preserve upstream optimization and ABI flags.
$makeText = $makeText -creplace '(?<!\S)[-/]MD(?=\s|$)', '-MT'
[IO.File]::WriteAllBytes($zlibMakefile,[Text.Encoding]::ASCII.GetBytes($makeText))
Write-Host 'BK_WINDOWS_ZLIB_LINKER_BASE_DEFAULT'
$rebuilt = [ordered]@{
    'zlib1.dll' = (Join-Path $zlibDest 'zlib1.dll')
    'libtommath.dll' = (Join-Path $tommathDest 'libtommath.dll')
}
foreach ($file in @($rebuilt.Values) + @((Join-Path $zlibDest 'zdll.lib'),(Join-Path $tommathDest 'tommath.lib'))) {
    if (!(Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing expected upstream prebuilt input: $file" }
    Remove-Item -LiteralPath $file -Force
    if (Test-Path -LiteralPath $file) { throw "Could not remove upstream prebuilt input: $file" }
}
# Fresh source archive must not offer an already compiled output at either
# build root. NMAKE will produce the new outputs using the selected MSVC.
foreach ($file in @((Join-Path $zlibSource 'zlib1.dll'),(Join-Path $zlibSource 'zdll.lib'),
    (Join-Path $tommathSource 'tommath.lib'))) {
    if (Test-Path -LiteralPath $file) { throw "Unexpected precompiled build-root input: $file" }
}
# The paired artifact was built from the same manifest-verified Tcl source
# using upstream makefile.mingw, not a precompiled DLL from the archive.
$provenance = @(Get-Content -LiteralPath (Join-Path $TomMathInput 'provenance.txt'))
$tommathDll = Join-Path $TomMathInput 'libtommath.dll'
$tommathProbe = Join-Path $TomMathInput 'tommath-abi.exe'
$tommathDef = Join-Path $tommathSource 'tommath.def'
if ($provenance.Count -ne 6 -or $provenance -cnotcontains "arch=$Architecture" -or
    $provenance -cnotcontains "archive_sha256=$digest" -or
    $provenance -cnotcontains "dll_sha256=$((Get-FileHash -LiteralPath $tommathDll -Algorithm SHA256).Hash.ToLowerInvariant())" -or
    $provenance -cnotcontains "def_sha256=$((Get-FileHash -LiteralPath $tommathDef -Algorithm SHA256).Hash.ToLowerInvariant())" -or
    $provenance -cnotcontains "probe_sha256=$((Get-FileHash -LiteralPath $tommathProbe -Algorithm SHA256).Hash.ToLowerInvariant())" -or
    $provenance -cnotcontains "patch_sha256=$((Get-FileHash -LiteralPath (Join-Path $root 'vendor\patches\tcl-libtommath-clang-ieee754.patch') -Algorithm SHA256).Hash.ToLowerInvariant())") {
    throw 'Tcl external LibTomMath provenance mismatch'
}
. (Join-Path $PSScriptRoot 'windows-pe-machine.ps1')
Assert-BkPEMachine -Path $tommathDll -Architecture $Architecture
Assert-BkPEMachine -Path $tommathProbe -Architecture $Architecture
$probeOut = & $tommathProbe
if ($LASTEXITCODE -ne 0 -or ($probeOut -join [char]10) -cne ('BK_WINDOWS_TCL_TOMMATH_DOUBLE_OK' + [char]10 + 'BK_WINDOWS_TCL_TOMMATH_ABI_OK')) {
    throw 'External LibTomMath DLL digit ABI mismatch'
}
Write-Host $probeOut
Copy-Item -LiteralPath $tommathDll -Destination (Join-Path $tommathDest 'libtommath.dll')
# Keep Tcl/Tk as DLLs. rules.vc selects /MT with MSVCRT=0.
# Use the same options for release and install to avoid a default /MD rebuild.
$batch = Join-Path $Work 'build-tcl.cmd'
@"
@echo off
call "$vcvars" $vcTarget
if errorlevel 1 exit /b 1
cd /d "$zlibSource"
if errorlevel 1 exit /b 1
nmake /nologo /f win32/Makefile.msc zlib1.dll zdll.lib
if errorlevel 1 exit /b 1
copy /y zlib1.dll "$zlibDest\zlib1.dll"
if errorlevel 1 exit /b 1
copy /y zdll.lib "$zlibDest\zdll.lib"
if errorlevel 1 exit /b 1
cd /d "$tommathSource"
if errorlevel 1 exit /b 1
lib /nologo "/machine:$machine" /name:libtommath.dll /def:tommath.def "/out:$tommathDest\tommath.lib"
if errorlevel 1 exit /b 1
cd /d "$source"
if errorlevel 1 exit /b 1
nmake /nologo /f makefile.vc OPTS=nomsvcrt MSVCRT=0 "MACHINE=$machine" release "INSTALLDIR=$prefix"
if errorlevel 1 exit /b 1
nmake /nologo /f makefile.vc OPTS=nomsvcrt MSVCRT=0 "MACHINE=$machine" install "INSTALLDIR=$prefix"
if errorlevel 1 exit /b 1
"@ | Set-Content -LiteralPath $batch -Encoding ascii
if ($WithTk) {
    $tclRoot = Split-Path -Parent $source
    @"
cd /d "$tkSource"
if errorlevel 1 exit /b 1
nmake /nologo /f makefile.vc OPTS=nomsvcrt MSVCRT=0 "MACHINE=$machine" release "TCLDIR=$tclRoot" "INSTALLDIR=$prefix"
if errorlevel 1 exit /b 1
nmake /nologo /f makefile.vc OPTS=nomsvcrt MSVCRT=0 "MACHINE=$machine" install "TCLDIR=$tclRoot" "INSTALLDIR=$prefix"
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
# Record the exact rebuilt and installed DLLs and reject any substitution.
. (Join-Path $PSScriptRoot 'windows-pe-machine.ps1')
$ledger = foreach ($dll in $rebuilt.Keys) {
    $from = $rebuilt[$dll]
    $installed = Join-Path $prefix "bin\$dll"
    Assert-BkPEMachine -Path $from -Architecture $Architecture
    Assert-BkPEMachine -Path $installed -Architecture $Architecture
    $hash = (Get-FileHash -LiteralPath $from -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($hash -cne (Get-FileHash -LiteralPath $installed -Algorithm SHA256).Hash.ToLowerInvariant()) {
        throw "Installed Tcl dependency differs from source-built DLL: $dll"
    }
    "$hash  $dll"
}
# Confirm the linker actually emitted a relocatable DLL with an appropriate
# image base. The old hardcoded base is not a valid ARM64 PE32+ base.
Add-Type -AssemblyName System.Reflection.Metadata
$zlibStream = [IO.File]::OpenRead((Join-Path $prefix 'bin\zlib1.dll'))
try {
    $pe = [System.Reflection.PortableExecutable.PEReader]::new($zlibStream)
    try {
        $header = $pe.PEHeaders.PEHeader
        if (!$header -or !([int]$header.DllCharacteristics -band 0x40) -or
            $header.BaseRelocationTableDirectory.Size -le 0) {
            throw 'Source-built zlib DLL is missing ASLR or base relocations'
        }
        if ($Architecture -ne 'i686' -and
            ($header.Magic.ToString() -cne 'PE32Plus' -or $header.ImageBase -lt [uint64]4294967296)) {
            throw 'Source-built 64-bit zlib DLL has an invalid image base'
        }
        Write-Host "BK_WINDOWS_ZLIB_IMAGE_BASE_OK arch=$Architecture base=0x$($header.ImageBase.ToString('X')) aslr=1"
    } finally { $pe.Dispose() }
} finally { $zlibStream.Dispose() }
$ledger | Set-Content -LiteralPath (Join-Path $Work 'tcl-native-deps.sha256') -Encoding ascii
Write-Host "BK_WINDOWS_TCL_SOURCE_DEPS_OK arch=$Architecture archive_sha256=$digest"
$out = & $tcl (Join-Path $root 'scripts\check-build-tcl.tcl')
if ($LASTEXITCODE -ne 0 -or ($out -join '') -ne '1') { throw 'Native Tcl initialization failed' }
# Verify the actual installed image, not just the requested compiler.
. (Join-Path $PSScriptRoot 'windows-pe-machine.ps1')
Assert-BkPEMachine -Path $tcl -Architecture $Architecture
Write-Host "Verified native Tcl shell: $tcl arch=$Architecture"
$out = & $tcl (Join-Path $root 'scripts\check-tcl-native-deps.tcl')
if ($LASTEXITCODE -ne 0 -or ($out -join '') -cne 'BK_TCL_NATIVE_DEPS_OK') {
    throw 'Source-built Tcl dependency regression failed'
}
Write-Host $out
if ($WithTk) {
    $wish = Join-Path $prefix "bin\wish$series.exe"
    if (!(Test-Path -LiteralPath $wish -PathType Leaf)) { throw "Missing installed Tk shell: $wish" }
    Assert-BkPEMachine -Path $wish -Architecture $Architecture
    Write-Host "Built native Tcl/Tk $version with NMAKE arch=$Architecture"
}
