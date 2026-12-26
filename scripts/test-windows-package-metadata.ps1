# SPDX-License-Identifier: Apache-2.0
# Windows-only offline packaging fixture. All nominal executable inputs are
# inert markers (or a small PE header); no generated package is executed.
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'windows-payload.ps1')
$root = Join-Path ([IO.Path]::GetTempPath()) ('bk-package-metadata-' + [Guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $root
$arch = 'x86_64'
$packer = Join-Path $PSScriptRoot 'package-windows.ps1'
try {
    $stage = Join-Path $root 'stage'
    foreach ($dir in 'runtime/bin','gui/lib','installer') {
        $null = New-Item -ItemType Directory -Path (Join-Path $stage $dir) -Force
    }
    foreach ($file in 'bk.exe','portable.exe','setup.exe','runtime/bin/tclsh.exe',
        'runtime/bin/wish.exe','runtime/version.txt','gui/lib/helptool','install.tcl','installer/setup.tcl') {
        [IO.File]::WriteAllText((Join-Path $stage $file),'inert metadata fixture')
    }
    [IO.File]::WriteAllLines((Join-Path $stage 'gui-imports.tsv'),
        [string[]]@(('Module'+[char]9+'Import'),('setup.exe'+[char]9+'inert'),('portable.exe'+[char]9+'inert')))
    Write-BkPayloadLedger -Root $stage -Architecture $arch
    $initial = Assert-BkPayloadLedger $stage
    $stub = Join-Path $root 'stub-header.bin'
    # Header fields only, no executable section or entry point.
    $bytes = [byte[]]::new(88)
    [BitConverter]::GetBytes([uint16]0x5a4d).CopyTo($bytes,0)
    [BitConverter]::GetBytes([uint32]64).CopyTo($bytes,60)
    [BitConverter]::GetBytes([uint32]0x00004550).CopyTo($bytes,64)
    [BitConverter]::GetBytes([uint16]0x8664).CopyTo($bytes,68)
    [IO.File]::WriteAllBytes($stub,$bytes)
    function Reject-BkPackage([string]$InputStage,[string]$Destination,[string]$Expected) {
        $failure = $null
        try { & $packer -Stage $InputStage -Stub $stub -Output $Destination -Architecture $arch }
        catch { $failure = $_ }
        if ($null -eq $failure -or "$failure" -notlike "*$Expected*") {
            throw "Expected package rejection: $Expected; got $failure"
        }
    }

    $output = Join-Path $root 'dist'
    & $packer -Stage $stage -Stub $stub -Output $output -Architecture $arch
    $files = @(Get-ChildItem -LiteralPath $output -Force | Sort-Object Name)
    if ($files.Count -ne 2 -or $files[0].Name -cne "BitKeeper-Portable-$arch.zip" -or
        $files[1].Name -cne "BitKeeper-Setup-$arch.exe" -or
        @($files | Where-Object { $_.PSIsContainer -or $_.Length -le 0 }).Count) {
        throw 'Expected exactly two nonempty distribution artifacts'
    }
    $expanded = Join-Path $root 'expanded'
    [IO.Compression.ZipFile]::ExtractToDirectory($files[0].FullName,$expanded)
    $portable = Assert-BkPayloadLedger -Root $expanded -Portable
    if ($portable.Architecture -cne $arch -or (Assert-BkPayloadLedger $stage).Sha256 -cne $initial.Sha256) {
        throw 'Unexpected extracted package or source inventory change'
    }
    $before = @($files | ForEach-Object { (Get-FileHash -LiteralPath $_.FullName).Hash })
    Reject-BkPackage $stage $output 'Output already exists'
    $after = @(Get-ChildItem -LiteralPath $output -Force | Sort-Object Name |
        ForEach-Object { (Get-FileHash -LiteralPath $_.FullName).Hash })
    if (($before -join ',') -cne ($after -join ',')) { throw 'Existing distribution changed' }

    $missing = Join-Path $root 'missing'
    Copy-Item -LiteralPath $stage -Destination $missing -Recurse
    Remove-Item -LiteralPath (Join-Path $missing 'portable.exe')
    Remove-Item -LiteralPath (Join-Path $missing 'payload.tsv')
    Write-BkPayloadLedger -Root $missing -Architecture $arch
    # The nonportable ledger explicitly accepts this fixture; the package
    # must reject it when preparing its portable ZIP.
    $null = Assert-BkPayloadLedger $missing
    $rejected = Join-Path $root 'rejected'
    Reject-BkPackage $missing $rejected 'Required payload file missing: portable.exe'
    if (Test-Path -LiteralPath $rejected) { throw 'Partial rejected distribution published' }
    $inside = Join-Path $stage 'dist'
    Reject-BkPackage $stage $inside 'Output parent must be outside the input stage'
    if (Test-Path -LiteralPath $inside) { throw 'Output created under source stage' }
    if (@(Get-ChildItem -LiteralPath $root -Directory -Force -Filter '.bk-dist-*').Count) {
        throw 'Private distribution stage was not cleaned'
    }
    Write-Host 'PASS Windows package metadata: complete pair, exact portable ledger, occupied/missing/inside-stage rejection'
} finally {
    Remove-Item -LiteralPath $root -Recurse -Force
}
