# SPDX-License-Identifier: Apache-2.0
# Classify concrete paths from a fresh process tree. The staged CLI has no DLLs.
param(
    [Parameter(Mandatory=$true)][string]$Report,
    [Parameter(Mandatory=$true)][string]$Executable,
    [string]$StaticReport,
    [string]$GuiStage
)
$ErrorActionPreference = 'Stop'
$executablePath = [IO.Path]::GetFullPath($Executable)
$systemDirs = @('System32','SysWOW64','WinSxS') | ForEach-Object {
    ([IO.Path]::GetFullPath((Join-Path $env:SystemRoot $_))).TrimEnd([char]92) + '\'
}
$forbidden = '^(msys|cygwin|libgcc|libstdc\+\+|libwinpthread|(?:lib)?(?:tomcrypt|tommath|pcre2|lz4|zlib)).*\.(dll|exe)$'
# GUI mode admits only exact staged images, not arbitrary DLLs in a directory.
# The CLI mode (no GuiStage) retains the original no-private-DLL policy.
$privateDlls = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$privateChildren = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$privateCryptoCompression = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
if ($GuiStage) {
    $GuiStage = [IO.Path]::GetFullPath($GuiStage)
    if ($executablePath -ine (Join-Path $GuiStage 'bk.exe') -and
        $executablePath -ine (Join-Path $GuiStage 'setup.exe')) { throw 'GUI stage does not match traced executable' }
    $runtime = Join-Path $GuiStage 'runtime'
    foreach ($name in @('tclsh.exe','wish.exe')) {
        $path = Join-Path $runtime "bin\$name"
        if (!(Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing GUI shell: $path" }
        $null = $privateChildren.Add($path)
    }
    foreach ($dll in Get-ChildItem -LiteralPath $runtime -Recurse -File -Filter '*.dll') {
        $null = $privateDlls.Add($dll.FullName)
    }
    foreach ($name in @('zlib1.dll','libtommath.dll')) {
        $path = Join-Path $runtime "bin\$name"
        if (!$privateDlls.Contains($path)) { throw "Missing expected Tcl runtime library: $path" }
        $null = $privateCryptoCompression.Add($path)
    }
}
$observedPrivate = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$roots = 0
$children = 0
$dlls = 0
$errors = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$loaded = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($line in Get-Content -LiteralPath $Report -Encoding utf8) {
    $parts = $line.Split([char]9)
    if ($parts.Length -ne 3 -or $parts[0] -notmatch '^[1-9][0-9]*$' -or
        $parts[1] -cnotin @('root','child','dll')) {
        throw 'Malformed runtime module trace'
    }
    $kind = $parts[1]
    $path = $parts[2]
    if ($path.StartsWith('\\?\',[StringComparison]::Ordinal)) { $path = $path.Substring(4) }
    if ($path -notmatch '^[a-z]:\\') {
        $null = $errors.Add("unresolved module path: $path")
        continue
    }
    $path = [IO.Path]::GetFullPath($path)
    $name = [IO.Path]::GetFileName($path)
    $system = $false
    foreach ($dir in $systemDirs) {
        if ($path.StartsWith($dir,[StringComparison]::OrdinalIgnoreCase)) { $system = $true; break }
    }
    switch ($kind) {
        root { $roots++ }
        child { $children++ }
        dll { $dlls++; $null = $loaded.Add($name) }
    }
    $privateDll = $kind -eq 'dll' -and $privateDlls.Contains($path)
    $privateChild = $kind -eq 'child' -and $privateChildren.Contains($path)
    if ($privateDll -or $privateChild) { $null = $observedPrivate.Add($path) }
    if (($name -match $forbidden -and !($privateDll -and $privateCryptoCompression.Contains($path))) -or
        $name -in @('bash.exe','sh.exe','wsl.exe','cygpath.exe','uname.exe') -or
        ($kind -eq 'root' -and $path -ine $executablePath) -or
        ($kind -eq 'child' -and -not $system -and $path -ine $executablePath -and !$privateChild) -or
        ($kind -eq 'dll' -and -not $system -and !$privateDll)) {
        $null = $errors.Add("unexpected $kind image: $path")
    }
}
if ($errors.Count) {
    throw ("Runtime module policy rejected: " + (($errors | Sort-Object) -join '; '))
}
if (!$roots -or !$dlls) { throw 'Empty or incomplete runtime module trace' }
if ($StaticReport) {
    $static = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    Import-Csv -LiteralPath $StaticReport -Delimiter ([char]9) | ForEach-Object {
        if ($_.Import) { $null = $static.Add($_.Import) }
    }
    $runtimeOnly = @($loaded | Where-Object { !$static.Contains($_) } | Sort-Object)
    Write-Host "BK_WINDOWS_RUNTIME_OUTSIDE_STATIC_NAMES: $($runtimeOnly -join ', ')"
}
if ($GuiStage) {
    Write-Host "BK_WINDOWS_GUI_PRIVATE_IMAGES: $(($observedPrivate | Sort-Object) -join ', ')"
    $crt = @($loaded | Where-Object { $_ -match '^(vcruntime|msvcp|msvcr|concrt)' } | Sort-Object)
    $shared = @($loaded | Where-Object { $_ -match '^(vcruntime|msvcp|msvcr|concrt|vcomp|vcamp|vccorlib)\d.*\.dll$' })
    if ($shared.Count) { throw "Shared compiler runtime loaded: $shared" }
    Write-Host "BK_WINDOWS_GUI_MSVC_RUNTIME: $($crt -join ', ')"
}
Write-Host "BK_WINDOWS_RUNTIME_MODULES_OK roots=$roots children=$children dllLoads=$dlls uniqueDllNames=$($loaded.Count)"
