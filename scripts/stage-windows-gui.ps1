# SPDX-License-Identifier: Apache-2.0
# A relocatable native GUI preview, separate from the CLI-only artifact.
param(
    [Parameter(Mandatory=$true)][string]$Cli,
    [Parameter(Mandatory=$true)][string]$TclTkWork,
    [Parameter(Mandatory=$true)][string]$HelpFile,
    [Parameter(Mandatory=$true)][string]$Output,
    [ValidateSet('x86_64','i686','aarch64')][string]$Architecture = 'x86_64'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$Output = [IO.Path]::GetFullPath($Output)
if (Test-Path -LiteralPath $Output) { throw "GUI output already exists: $Output" }
$manifest = Get-Content -LiteralPath (Join-Path $root 'vendor\sources.lock')
$versions = @($manifest | Where-Object { $_ -match '^t(cl|k)\|' } |
    ForEach-Object { ($_ -split '\|')[1] })
if ($versions.Count -ne 2 -or $versions[0] -cne $versions[1] -or
    $versions[0] -cnotmatch '^\d+\.\d+\.\d+$') { throw 'Expected matching Tcl/Tk releases' }
$version = $versions[0]
$dotSeries = ($version -split '\.')[0..1] -join '.'
if ($dotSeries -ne '9.1') { throw 'Windows distributions require bundled Tcl/Tk 9.1.x' }
$series = $dotSeries.Replace('.','')
$tkDll = if ($version.StartsWith('9.')) { "tcl9tk$series.dll" } else { "tk$series.dll" }
$tclDll = if ($version.StartsWith('8.')) { "tcl${series}t.dll" } else { "tcl$series.dll" }
$prefix = Join-Path $TclTkWork 'install'
$bin = Join-Path $Output 'runtime\bin'
$lib = Join-Path $Output 'runtime\lib'
$licenses = Join-Path $Output 'licenses'
$null = New-Item -ItemType Directory -Path $bin,$lib,$licenses
function Copy-RequiredFile {
    param([string]$From,[string]$To)
    if (!(Test-Path -LiteralPath $From -PathType Leaf) -or
        (Get-Item -LiteralPath $From).Length -eq 0) { throw "Missing or empty GUI input: $From" }
    Copy-Item -LiteralPath $From -Destination $To
}
foreach ($name in @('bk.exe','version','imports.txt')) {
    Copy-RequiredFile (Join-Path $Cli $name) (Join-Path $Output $name)
}
Copy-RequiredFile (Join-Path $Cli 'gui-bootstrap/setup.exe') (Join-Path $Output 'setup.exe')
Copy-RequiredFile (Join-Path $Cli 'gui-bootstrap/setup.exe') (Join-Path $Output 'portable.exe')
Copy-RequiredFile $HelpFile (Join-Path $Output 'bkhelp.txt')
Copy-RequiredFile (Join-Path $root 'src\bkmsg.doc') (Join-Path $Output 'bkmsg.txt')
foreach ($name in @('dspec-changes','dspec-changes-3.2','dspec-changes-4.0','dspec-changes-h',
    'dspec-changes-hv','dspec-changes-json','dspec-changes-json-v','dspec-changes-vv','dspec-log','dspec-prs')) {
    Copy-RequiredFile (Join-Path $root "src\$name") (Join-Path $Output $name)
}
Copy-RequiredFile (Join-Path $root 'RELEASE-NOTES.md') (Join-Path $Output 'RELEASE-NOTES.md')
Copy-RequiredFile (Join-Path $root 'doc\windows-native-preview.md') (Join-Path $Output 'WINDOWS.md')
Copy-RequiredFile (Join-Path $root 'src\win32\data\bk.ico') (Join-Path $Output 'bk.ico')
# Carry the notices from the exact CLI artifact rather than re-downloading or
# substituting a summary. Verify the input and each copy before adding Tcl/Tk.
. (Join-Path $PSScriptRoot 'windows-notices.ps1')
Assert-BkNoticeLedger -Stage $Cli
$cliLicenses = Join-Path ([IO.Path]::GetFullPath($Cli)) 'licenses'
foreach ($notice in Get-ChildItem -LiteralPath $cliLicenses -Recurse -File) {
    $relative = [IO.Path]::GetRelativePath($cliLicenses,$notice.FullName)
    Copy-BkNotice $notice.FullName (Join-Path $licenses $relative)
}
foreach ($name in $script:BkGuiNotices.Keys) {
    foreach ($file in $script:BkGuiNotices[$name]) {
        Copy-BkNotice (Join-Path $TclTkWork "$name$version\$file") (Join-Path $licenses "gui\$name\$($file.Replace('/','_'))")
    }
}
Write-BkNoticeLedger -Stage $Output -Gui
Assert-BkNoticeLedger -Stage $Output -Gui
Copy-RequiredFile (Join-Path $prefix "bin\tclsh$series.exe") (Join-Path $bin 'tclsh.exe')
Copy-RequiredFile (Join-Path $prefix "bin\wish$series.exe") (Join-Path $bin 'wish.exe')
foreach ($dll in @($tclDll,$tkDll,'zlib1.dll','libtommath.dll')) {
    Copy-RequiredFile (Join-Path $prefix "bin\$dll") (Join-Path $bin $dll)
}
Copy-RequiredFile (Join-Path $TclTkWork 'tcl-native-deps.sha256') (Join-Path $Output 'runtime\source-deps.sha256')
. (Join-Path $PSScriptRoot 'windows-tcl-deps.ps1')
Assert-BkTclSourceDeps -Runtime (Join-Path $Output 'runtime')
# Preserve Tk's installed script package and the core Tcl/Tk zip libraries.
Get-ChildItem -LiteralPath (Join-Path $prefix 'lib') | Where-Object {
    $_.Name -in @("tcl$dotSeries","tk$dotSeries") -or
    $_.Name -match '^lib(tcl|tk)[0-9.]+\.zip$'
} | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $lib -Recurse }
# Keep Win32 registry/DDE package directories if they were installed by Tcl.
Get-ChildItem -Directory -LiteralPath (Join-Path $prefix 'lib') | Where-Object {
    $_.Name -match '^(dde|reg)[0-9.]+$'
} | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $lib -Recurse }

$system = Join-Path $env:SystemRoot 'System32'
$env:PATH = "$system;$env:SystemRoot"
foreach ($var in @('TCL_LIBRARY','TCLLIBPATH','TK_LIBRARY')) {
    Remove-Item "Env:$var" -ErrorAction SilentlyContinue
}
& (Join-Path $bin 'tclsh.exe') (Join-Path $PSScriptRoot 'stage-gui.tcl') win32 (Join-Path $root 'src\gui') (Join-Path $Output 'gui')
if ($LASTEXITCODE -ne 0) { throw 'Native GUI assembly failed' }
Copy-RequiredFile (Join-Path $root 'src\utils\registry.tcl') (Join-Path $Output 'gui\lib\registry.tcl')
Set-Content -LiteralPath (Join-Path $Output 'runtime\version.txt') -Value $version -Encoding ascii
# Reject mixed-architecture bundles, including optional Tcl extension DLLs.
. (Join-Path $PSScriptRoot 'windows-pe-machine.ps1')
$images = @(Get-ChildItem -LiteralPath $Output -Recurse -File | Where-Object { $_.Extension -in @('.exe','.dll') })
if ($images.Count -lt 7) { throw 'Incomplete GUI PE inventory' }
foreach ($image in $images) { Assert-BkPEMachine -Path $image.FullName -Architecture $Architecture }
. (Join-Path $PSScriptRoot 'windows-native-layout.ps1')
Assert-BkNativeWindowsLayout -Stage $Output
. (Join-Path $PSScriptRoot 'windows-gui-imports.ps1')
Write-BkGuiImportLedger -Stage $Output -Architecture $Architecture
Assert-BkGuiImportLedger -Stage $Output -Architecture $Architecture
# Both entry points use the private Tcl runtime.
Copy-RequiredFile (Join-Path $PSScriptRoot 'install-windows.tcl') (Join-Path $Output 'install.tcl')
$installerDir = Join-Path $Output 'installer'
$null = New-Item -ItemType Directory -Path $installerDir
Copy-RequiredFile (Join-Path $PSScriptRoot 'windows-setup.tcl') (Join-Path $installerDir 'setup.tcl')
Copy-RequiredFile (Join-Path $PSScriptRoot 'windows-integration.tcl') (Join-Path $installerDir 'integration.tcl')
Copy-RequiredFile (Join-Path $PSScriptRoot 'windows-runtime-probe.tcl') (Join-Path $installerDir 'runtime-probe.tcl')
# Test the staged script using the very same private Tcl before packaging.
& (Join-Path $bin 'tclsh.exe') (Join-Path $PSScriptRoot 'test-windows-setup.tcl') (Join-Path $installerDir 'setup.tcl')
if ($LASTEXITCODE -ne 0) { throw 'Native setup Tcl regression failed' }
. (Join-Path $PSScriptRoot 'windows-payload.ps1')
# GitHub artifact ZIPs do not store empty directories. Normalize the fresh
# stage before recording the exact directory/file inventory.
foreach ($dir in @(Get-BkPayloadEntries $Output | Where-Object PSIsContainer |
    Sort-Object { $_.FullName.Length } -Descending)) {
    if (!(Get-ChildItem -LiteralPath $dir.FullName -Force | Select-Object -First 1)) {
        Remove-Item -LiteralPath $dir.FullName
    }
}
Write-BkPayloadLedger -Root $Output -Architecture $Architecture
$payload = Assert-BkPayloadLedger -Root $Output
Write-Host "BK_WINDOWS_PAYLOAD_OK arch=$Architecture files=$($payload.FileCount)"
Write-Host "BK_WINDOWS_GUI_PE_OK arch=$Architecture images=$($images.Count)"
Write-Host "BK_WINDOWS_GUI_STAGED tcltk=$version arch=$Architecture"
