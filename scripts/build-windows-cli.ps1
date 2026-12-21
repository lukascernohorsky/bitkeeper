# SPDX-License-Identifier: Apache-2.0
# Compile the actual BitKeeper CLI using native GNU make and standalone LLVM-MinGW.
param(
    [Parameter(Mandatory=$true)][string]$ToolchainBin,
    [Parameter(Mandatory=$true)][string]$Make,
    [Parameter(Mandatory=$true)][string]$Tcl,
    [Parameter(Mandatory=$true)][string]$Deps,
    [Parameter(Mandatory=$true)][string]$Output,
    [ValidateSet('x86_64','i686','aarch64')][string]$Architecture = 'x86_64',
    [switch]$CrossOnly
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root 'src'
$compiler = Join-Path $ToolchainBin "$Architecture-w64-mingw32-clang.exe"
$hostCompiler = Join-Path $ToolchainBin 'x86_64-w64-mingw32-clang.exe'
if ($Architecture -eq 'aarch64' -and -not $CrossOnly) { throw 'ARM64 requires an ARM64 runtime runner or explicit CrossOnly' }
if ($CrossOnly -and $Architecture -ne 'aarch64') { throw 'Only ARM64 is cross-only on this runner' }
$targetFormat = @{ x86_64 = 'COFF-x86-64'; i686 = 'COFF-i386'; aarch64 = 'COFF-ARM64' }[$Architecture]
$targetMachine = @{ x86_64 = 'AMD64'; i686 = 'I386'; aarch64 = 'ARM64' }[$Architecture]
$targetCode = @{ x86_64 = '0x8664'; i686 = '0x14C'; aarch64 = '0xAA64' }[$Architecture]
$system = Join-Path $env:SystemRoot 'System32'
foreach ($var in @('MSYSTEM','MSYS','CYGWIN','SHELL','MAKESHELL','BASH_ENV','TCL_LIBRARY','TCLLIBPATH','TK_LIBRARY',
    'BK_HOST_OS','BK_CONFIG_FILE','BK_TARGET_OS','BK_TARGET_PLATFORM','MAKEFLAGS','MFLAGS','CC','LD','AR','RANLIB',
    'CFLAGS','CPPFLAGS','LDFLAGS','BUILD_TCLSH','BUILD_CC','TCLSH','BK_BIN','BK_OLDPATH','_BK_VERSION')) {
    Remove-Item "Env:$var" -ErrorAction SilentlyContinue
}
foreach ($file in @($compiler,$hostCompiler,$Make,$Tcl,(Join-Path $Deps 'toolchain.txt'),(Join-Path $Deps 'sources.lock'))) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing build input: $file" }
}
if (Test-Path -LiteralPath $Output) { throw "Output directory already exists: $Output" }
$key = Get-Content -LiteralPath (Join-Path $Deps 'toolchain.txt')
if ($key -cnotcontains "host=$Architecture-w64-mingw32") { throw 'Dependency prefix target differs from selected architecture' }
if (Test-Path -LiteralPath (Join-Path $src 'bk.exe')) { throw 'Use a fresh source checkout for each target architecture' }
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
$hostCompilerPath = $hostCompiler.Replace('\','/')
& $Make -C $src -j2 V=1 GUI_ENABLED=no "BUILD_TCLSH=$tclPath" "TCLSH=$tclPath" "BUILD_CC=$hostCompilerPath" "BK_TARGET_PLATFORM=$Architecture-win32" LDFLAGS=-static bk-cli version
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
if ($reportText -notmatch "(?m)^Format: $targetFormat\s*$" -or
    $reportText -notmatch "(?m)^\s*Machine: IMAGE_FILE_MACHINE_$targetMachine \($targetCode\)\s*$") {
    throw "Expected $Architecture PE executable"
}
$imports = @([regex]::Matches($reportText,'(?im)^\s*Name:\s+([^\s]+\.dll)\s*$') | ForEach-Object { $_.Groups[1].Value })
if ($imports.Count -eq 0 -or -not ($imports -match '^(ucrtbase|api-ms-win-crt-.+)\.dll$')) {
    throw 'Missing UCRT import'
}
if ($imports -match '^(msys|cygwin|libgcc|libstdc\+\+|libwinpthread|(?:lib)?(?:tomcrypt|tommath|pcre2|lz4|zlib)).*\.dll$') {
    throw "Unexpected POSIX/compiler/third-party dynamic dependency: $($imports -join ', ')"
}
Copy-Item -LiteralPath $exe,$version -Destination $Output
# Build the small GUI bootstrap with the target compiler, not MSVC/Tcl.
# Keep it separate in this intermediate artifact until GUI assembly.
$bootstrap = Join-Path $Output 'gui-bootstrap'
$null = New-Item -ItemType Directory -Path $bootstrap
$setup = Join-Path $bootstrap 'setup.exe'
& $compiler -std=c17 -Wall -Wextra -Werror -static -municode -mwindows (Join-Path $PSScriptRoot 'windows-setup.c') -luser32 -lshell32 -lole32 -luuid -lbcrypt -o $setup
if ($LASTEXITCODE -ne 0) { throw 'Native GUI setup bootstrap build failed' }
. (Join-Path $PSScriptRoot 'windows-pe-machine.ps1')
Assert-BkPEMachine -Path $setup -Architecture $Architecture
$stub = Join-Path $bootstrap "sfx.bin"
& $compiler -std=c17 -Wall -Wextra -Werror -static -municode -mwindows (Join-Path $PSScriptRoot "windows-sfx.c") -luser32 -lshell32 -lbcrypt -o $stub
if ($LASTEXITCODE -ne 0) { throw "Windows self-extractor build failed" }
Assert-BkPEMachine -Path $stub -Architecture $Architecture
. (Join-Path $PSScriptRoot 'windows-notices.ps1')
$licenseRoot = Join-Path $Output 'licenses'
foreach ($pair in @(
    @{Source=(Join-Path $root 'LICENSE'); Name='BitKeeper.txt'},
    @{Source=(Join-Path $root 'NOTICE'); Name='BitKeeper-NOTICE.txt'},
    @{Source=(Join-Path $root 'src\gnu\diffutils\COPYING'); Name='GNU-diffutils-COPYING'},
    @{Source=(Join-Path $root 'src\gnu\patch\COPYING'); Name='GNU-patch-COPYING'},
    @{Source=(Join-Path $Deps 'sources.lock'); Name='sources.lock'},
    @{Source=(Join-Path $Deps 'toolchain.txt'); Name='toolchain.txt'}
)) {
    Copy-BkNotice $pair.Source (Join-Path $licenseRoot $pair.Name)
}
foreach ($name in $script:BkStaticNotices.Keys) {
    $from = Join-Path $Deps "licenses\$name"
    foreach ($notice in Get-ChildItem -LiteralPath $from -File) {
        Copy-BkNotice $notice.FullName (Join-Path $licenseRoot "static\$name\$($notice.Name)")
    }
}
Write-BkNoticeLedger -Stage $Output
Assert-BkNoticeLedger -Stage $Output
if ($Architecture -ne 'x86_64') {
    # Use the actual target libc, not just the standalone toolchain probe.
    $probe = Join-Path $Output 'bk-linked-lfs.exe'
    & $compiler -D_FILE_OFFSET_BITS=64 -DBK_LINKED_LFS -iquote (Join-Path $src 'libc') -static (Join-Path $root 'scripts\windows-lfs-probe.c') (Join-Path $root 'scripts\windows-lfs-stdio.c') (Join-Path $src 'libc\libc.a') -lws2_32 -ladvapi32 -luser32 -lshell32 -lole32 -o $probe
    if ($LASTEXITCODE -ne 0) { throw "$Architecture linked LFS probe compilation failed" }
}
# CI tools run on the native runner even when the CLI is i686 under WOW64.
# They are kept apart from the staged runtime and not packaged as BitKeeper.
$traceCompiler = if ($Architecture -eq 'aarch64') { $compiler } else { $hostCompiler }
$traceDir = Join-Path $Output 'runtime-trace-tools'
$null = New-Item -ItemType Directory -Path $traceDir
$traceSource = Join-Path $PSScriptRoot 'windows-runtime-trace.c'
$fixtureSource = Join-Path $PSScriptRoot 'windows-runtime-trace-fixture.c'
& $traceCompiler -std=c17 -Wall -Wextra -Werror -static -municode $traceSource -o (Join-Path $traceDir 'trace.exe')
if ($LASTEXITCODE -ne 0) { throw 'Native module trace build failed' }
& $traceCompiler -std=c17 -Wall -Wextra -Werror -static -municode $fixtureSource -o (Join-Path $traceDir 'trace fixture.exe')
if ($LASTEXITCODE -ne 0) { throw 'Native module trace fixture build failed' }
& $traceCompiler -std=c17 -Wall -Wextra -Werror -static -shared -DBK_TRACE_FIXTURE_DLL $fixtureSource -o (Join-Path $traceDir 'trace fixture.dll')
if ($LASTEXITCODE -ne 0) { throw 'Native module trace fixture DLL build failed' }
& $compiler -std=c17 -Wall -Wextra -Werror -static (Join-Path $PSScriptRoot 'windows-runtime-selection-test.c') -ladvapi32 -o (Join-Path $traceDir 'runtime-selection-test.exe')
if ($LASTEXITCODE -ne 0) { throw 'Target runtime selection test build failed' }
if ($CrossOnly) {
    Write-Host "BK_WINDOWS_CROSS_CLI_OK arch=$Architecture (PE inspected; not executed)"
    exit 0
}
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
    # Verify both names dispatch internally with no shell or Tcl on PATH.
    # A CLI-only build can use an explicitly configured interpreter.
    $probeFile = Join-Path $Output 'tcl dispatch probe.tcl'
    'puts [lindex $argv 0]; exit 7' | Set-Content -LiteralPath $probeFile -Encoding ascii
    $savedTcl = $env:BK_TCLSH
    try {
        $env:BK_TCLSH = [IO.Path]::GetFullPath($Tcl)
        foreach ($command in @('tclsh','_tclsh')) {
            $out = & .\bk.exe $command $probeFile 'native dispatch'
            if ($LASTEXITCODE -ne 7 -or ($out -join '') -cne 'native dispatch') {
                throw "Native bk $command dispatch or exit status failed: $out"
            }
        }
        Write-Host 'BK_WINDOWS_TCL_DISPATCH_OK'
    } finally {
        $env:BK_TCLSH = $savedTcl
        Remove-Item -LiteralPath $probeFile
    }
    if ($Architecture -eq 'i686') {
        & .\bk-linked-lfs.exe
        if ($LASTEXITCODE -ne 0) { throw 'i686 linked LFS runtime failed' }
    }
    Write-Host "BK_NATIVE_CLI_OK version=$expected arch=$Architecture"
} finally { Pop-Location }
# The Tcl probe intentionally exits 7. Do not propagate its verified status
# to the calling CI step after all checks have succeeded.
exit 0
