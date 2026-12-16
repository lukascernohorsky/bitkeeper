# SPDX-License-Identifier: Apache-2.0
# Compile the actual BitKeeper CLI using native GNU make and standalone LLVM-MinGW.
param(
    [Parameter(Mandatory=$true)][string]$ToolchainBin,
    [Parameter(Mandatory=$true)][string]$Make,
    [Parameter(Mandatory=$true)][string]$Tcl,
    [Parameter(Mandatory=$true)][string]$Deps,
    [Parameter(Mandatory=$true)][string]$Output
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root 'src'
$compiler = Join-Path $ToolchainBin 'x86_64-w64-mingw32-clang.exe'
$system = Join-Path $env:SystemRoot 'System32'
foreach ($var in @('MSYSTEM','MSYS','CYGWIN','SHELL','MAKESHELL','BASH_ENV','TCL_LIBRARY','TCLLIBPATH','TK_LIBRARY',
    'BK_HOST_OS','BK_CONFIG_FILE','BK_TARGET_OS','BK_TARGET_PLATFORM','MAKEFLAGS','MFLAGS','CC','LD','AR','RANLIB',
    'CFLAGS','CPPFLAGS','LDFLAGS','BUILD_TCLSH','BUILD_CC','TCLSH','BK_BIN','BK_OLDPATH','_BK_VERSION')) {
    Remove-Item "Env:$var" -ErrorAction SilentlyContinue
}
foreach ($file in @($compiler,$Make,$Tcl,(Join-Path $Deps 'toolchain.txt'),(Join-Path $Deps 'sources.lock'))) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing build input: $file" }
}
if (Test-Path -LiteralPath $Output) { throw "Output directory already exists: $Output" }
if ((Get-FileHash -LiteralPath (Join-Path $Deps 'sources.lock')).Hash -ne
    (Get-FileHash -LiteralPath (Join-Path $root 'vendor\sources.lock')).Hash) {
    # Git checkout line ending conversion is allowed, but not different manifest entries.
    $actual = (Get-Content -LiteralPath (Join-Path $Deps 'sources.lock')) -join "`n"
    $expected = (Get-Content -LiteralPath (Join-Path $root 'vendor\sources.lock')) -join "`n"
    if ($actual -cne $expected) { throw 'Dependency manifest differs from checkout' }
}
# Windows system directories can expose the optional WSL bash launcher.
# Do not put them on build PATH; GNU make can use native CMD via absolute COMSPEC.
# This does not disable Windows' system DLL loading or modify the runner.
$env:ComSpec = Join-Path $system 'cmd.exe'
if (-not (Test-Path -LiteralPath $env:ComSpec -PathType Leaf)) { throw 'Missing native CMD' }
$env:PATH = "$ToolchainBin;$(Split-Path -Parent $Make);$(Split-Path -Parent $Tcl)"
Write-Host "Restricted build PATH: $env:PATH"
foreach ($tool in @('sh.exe','bash.exe','cygpath.exe','uname.exe','wsl.exe')) {
    $found = @(Get-Command $tool -All -CommandType Application -ErrorAction SilentlyContinue)
    if ($found.Count -ne 0) {
        throw "Unexpected POSIX tool on PATH: $tool ($($found.Source -join ', '))"
    }
}
$out = & $env:ComSpec /d /c 'echo BK_NATIVE_CMD_OK'
if ($LASTEXITCODE -ne 0 -or ($out -join '') -cne 'BK_NATIVE_CMD_OK') {
    throw 'Native CMD unavailable under restricted build PATH'
}
& $Tcl (Join-Path $root 'scripts\test-windows-config.tcl')
if ($LASTEXITCODE -ne 0) { throw 'Native Windows configuration fixtures failed' }
& $Tcl (Join-Path $root 'scripts\test-str-config.tcl') (Join-Path $src 'libc\string\mk_str_cfg.tcl')
if ($LASTEXITCODE -ne 0) { throw 'Native compiler argv fixtures failed' }
# Generate conf.mk before the first make invocation; it is shared by libc.
& $Tcl (Join-Path $root 'scripts\windows-config.tcl') ($compiler.Replace('\','/')) ($Deps.Replace('\','/')) (Join-Path $src 'conf.mk')
if ($LASTEXITCODE -ne 0) { throw 'Native Windows configuration failed' }
$tclPath = $Tcl.Replace('\','/')
$compilerPath = $compiler.Replace('\','/')
& $Make -C $src -j2 V=1 GUI_ENABLED=no "BUILD_TCLSH=$tclPath" "TCLSH=$tclPath" "BUILD_CC=$compilerPath" BK_TARGET_PLATFORM=x86_64-win32 LDFLAGS=-static bk-cli version
if ($LASTEXITCODE -ne 0) { throw 'Native bk-cli compilation or link failed' }
$exe = Join-Path $src 'bk.exe'
$version = Join-Path $src 'version'
foreach ($file in @($exe,$version)) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf) -or (Get-Item -LiteralPath $file).Length -eq 0) {
        throw "Missing or empty native build output: $file"
    }
}
$null = New-Item -ItemType Directory -Path $Output
$report = & (Join-Path $ToolchainBin 'llvm-readobj.exe') --file-headers --coff-imports $exe
if ($LASTEXITCODE -ne 0) { throw 'PE inspection failed' }
$report | Set-Content -LiteralPath (Join-Path $Output 'imports.txt') -Encoding utf8
$reportText = $report -join "`n"
if ($reportText -notmatch '(?m)^Format: COFF-x86-64\s*$' -or
    $reportText -notmatch '(?m)^\s*Machine: IMAGE_FILE_MACHINE_AMD64 \(0x8664\)\s*$') {
    throw 'Expected AMD64 PE executable'
}
$imports = @([regex]::Matches($reportText,'(?im)^\s*Name:\s+([^\s]+\.dll)\s*$') | ForEach-Object { $_.Groups[1].Value })
if ($imports.Count -eq 0 -or -not ($imports -match '^(ucrtbase|api-ms-win-crt-.+)\.dll$')) {
    throw 'Missing UCRT import'
}
if ($imports -match '^(msys|cygwin|libgcc|libstdc\+\+|libwinpthread|(?:lib)?(?:tomcrypt|tommath|pcre2|lz4|zlib)).*\.dll$') {
    throw "Unexpected POSIX/compiler/third-party dynamic dependency: $($imports -join ', ')"
}
Copy-Item -LiteralPath $exe,$version -Destination $Output
# Runtime smoke from a clean directory, with no toolchain or Tcl on PATH.
$env:PATH = "$system;$env:SystemRoot"
$env:BK_NONET = 'YES'
$metadata = Get-Content -LiteralPath (Join-Path $Output 'version')
$index = [Array]::IndexOf($metadata,'@VERS')
if ($index -lt 0 -or ($index + 1) -ge $metadata.Count) { throw 'Invalid generated version metadata' }
$expected = $metadata[$index + 1] -replace '^bk-',''
Push-Location $Output
try {
    $out = & .\bk.exe version -s
    if ($LASTEXITCODE -ne 0 -or ($out -join '') -cne $expected) { throw 'Native bk version smoke failed' }
    $out = & $env:ComSpec /d /c 'bk.exe version -s'
    if ($LASTEXITCODE -ne 0 -or ($out -join '') -cne $expected) { throw 'CMD bk version smoke failed' }
    Write-Host "BK_NATIVE_CLI_OK version=$expected"
} finally { Pop-Location }
