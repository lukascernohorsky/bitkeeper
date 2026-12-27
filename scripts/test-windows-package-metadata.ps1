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
    $fixtureDirs = @('runtime','runtime/bin','gui','gui/lib','installer','empty-reference')
    $fixtureFiles = @('bk.exe','portable.exe','setup.exe','runtime/bin/tclsh.exe',
        'runtime/bin/wish.exe','runtime/version.txt','gui/lib/helptool','install.tcl',
        'installer/setup.tcl','gui/lib/Český text.txt')
    foreach ($dir in $fixtureDirs) {
        $null = New-Item -ItemType Directory -Path (Join-Path $stage $dir) -Force
    }
    foreach ($file in $fixtureFiles) {
        [IO.File]::WriteAllText((Join-Path $stage $file),"inert metadata fixture: $file")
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
    function Reject-BkPackage([string]$InputStage,[string]$Destination,[string]$Expected,[string]$InputStub=$stub) {
        $failure = $null
        try { & $packer -Stage $InputStage -Stub $InputStub -Output $Destination -Architecture $arch }
        catch { $failure = $_ }
        if ($null -eq $failure -or "$failure" -notlike "*$Expected*") {
            throw "Expected package rejection: $Expected; got $failure"
        }
    }

    # Inspect the inert standalone format without launching it. Compare each
    # record to the explicit fixture inventory and the original source bytes;
    # validating only the ZIP or the embedded digest is insufficient.
    function Assert-BkInertSfx([string]$Image,[string]$Stub,[string]$Stage,[string[]]$Expected) {
        $bytes = [IO.File]::ReadAllBytes($Image)
        $prefix = [IO.File]::ReadAllBytes($Stub)
        if ($bytes.Length -le ($prefix.Length + 40)) { throw 'Truncated inert SFX fixture' }
        $footer = $bytes.Length - 40
        $offset = [BitConverter]::ToUInt32($bytes,$footer + 32)
        if ($offset -ne $prefix.Length -or $offset -ge $footer -or
            [Text.Encoding]::ASCII.GetString($bytes,$footer + 36,4) -cne 'BKS1') {
            throw 'Unexpected inert SFX footer or payload offset'
        }
        $actualPrefix = [byte[]]::new($prefix.Length)
        [Array]::Copy($bytes,0,$actualPrefix,0,$actualPrefix.Length)
        if ([Convert]::ToHexString($actualPrefix) -cne [Convert]::ToHexString($prefix)) {
            throw 'Inert SFX stub differs from source bytes'
        }
        $expectedDigest = [byte[]]::new(32)
        [Array]::Copy($bytes,$footer,$expectedDigest,0,$expectedDigest.Length)
        $payload = [byte[]]::new($footer - [int]$offset)
        [Array]::Copy($bytes,[int]$offset,$payload,0,$payload.Length)
        if ([Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($payload)) -cne
            [Convert]::ToHexString($expectedDigest)) {
            throw 'Inert SFX payload digest mismatch'
        }
        $pending = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        foreach ($name in $Expected) {
            if (!$pending.Add($name.Replace('/','\'))) { throw 'Duplicate fixture expectation' }
        }
        $directories = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        $utf8 = [Text.UTF8Encoding]::new($false,$true)
        $stream = [IO.MemoryStream]::new($payload,$false)
        $reader = [IO.BinaryReader]::new($stream,$utf8,$false)
        try {
            while ($stream.Position -lt $stream.Length) {
                if ($stream.Length - $stream.Position -lt 8) { throw 'Incomplete inert SFX record header' }
                $nameLength = $reader.ReadUInt32()
                $size = $reader.ReadUInt32()
                if ($nameLength -eq 0 -or $nameLength -gt 4096 -or
                    $nameLength -gt ($stream.Length - $stream.Position)) {
                    throw 'Invalid inert SFX path length'
                }
                $nameBytes = $reader.ReadBytes([int]$nameLength)
                if ($nameBytes.Length -ne $nameLength) { throw 'Truncated inert SFX path' }
                $name = $utf8.GetString($nameBytes)
                if (!$pending.Remove($name)) { throw "Unexpected or duplicate inert SFX entry: $name" }
                $parent = [IO.Path]::GetDirectoryName($name)
                if ($parent -and !$directories.Contains($parent)) { throw "Missing prior directory record: $name" }
                $item = Get-Item -LiteralPath (Join-Path $Stage $name) -Force
                if ($size -eq [uint32]::MaxValue) {
                    if (!$item.PSIsContainer) { throw "Wrong inert SFX directory type: $name" }
                    $null = $directories.Add($name)
                } else {
                    if ($item.PSIsContainer -or $size -ne $item.Length -or
                        $size -gt ($stream.Length - $stream.Position)) {
                        throw "Wrong inert SFX file size or type: $name"
                    }
                    $data = $reader.ReadBytes([int]$size)
                    if ($data.Length -ne $size -or
                        [Convert]::ToHexString($data) -cne [Convert]::ToHexString([IO.File]::ReadAllBytes($item.FullName))) {
                        throw "Inert SFX record content differs: $name"
                    }
                }
            }
        } finally { $reader.Dispose() }
        if ($pending.Count -ne 0) { throw 'Inert SFX fixture inventory incomplete' }
    }

    $output = Join-Path $root 'dist'
    & $packer -Stage $stage -Stub $stub -Output $output -Architecture $arch
    $files = @(Get-ChildItem -LiteralPath $output -Force | Sort-Object Name)
    if ($files.Count -ne 2 -or $files[0].Name -cne "BitKeeper-Portable-$arch.zip" -or
        $files[1].Name -cne "BitKeeper-Setup-$arch.exe" -or
        @($files | Where-Object { $_.PSIsContainer -or $_.Length -le 0 }).Count) {
        throw 'Expected exactly two nonempty distribution artifacts'
    }
    $expectedRecords = @($fixtureDirs) + @($fixtureFiles) + @('gui-imports.tsv','payload.tsv')
    Assert-BkInertSfx -Image $files[1].FullName -Stub $stub -Stage $stage -Expected $expectedRecords
    # A deliberately changed inert payload must fail independent digest
    # validation; this is only an in-memory marker file, never executed.
    $badImage = Join-Path $root 'changed-inert-sfx.bin'
    $changed = [IO.File]::ReadAllBytes($files[1].FullName)
    $changed[$bytes.Length] = [byte]($changed[$bytes.Length] -bxor 1)
    [IO.File]::WriteAllBytes($badImage,$changed)
    $failure = $null
    try { Assert-BkInertSfx -Image $badImage -Stub $stub -Stage $stage -Expected $expectedRecords }
    catch { $failure = $_ }
    if ($null -eq $failure -or "$failure" -notlike '*Inert SFX payload digest mismatch*') {
        throw "Changed inert payload was not rejected by digest validation: $failure"
    }
    Write-Host "PASS Windows metadata SFX: $($expectedRecords.Count) exact directory/file records, changed digest rejected"

    $expanded = Join-Path $root 'expanded'
    [IO.Compression.ZipFile]::ExtractToDirectory($files[0].FullName,$expanded)
    $portable = Assert-BkPayloadLedger -Root $expanded -Portable
    if ($portable.Architecture -cne $arch -or (Assert-BkPayloadLedger $stage).Sha256 -cne $initial.Sha256) {
        throw 'Unexpected extracted package or source inventory change'
    }
    # The regenerated portable ledger must not legitimize an omitted input.
    # Check every expected non-installer path against the original fixture,
    # including empty directories and UTF-8 filenames.
    $portableDirs = @($fixtureDirs | Where-Object { $_ -cne 'installer' })
    $portableFiles = @($fixtureFiles | Where-Object { $_ -cnotin @('setup.exe','install.tcl','installer/setup.tcl') })
    foreach ($name in $portableDirs) {
        if (!(Test-Path -LiteralPath (Join-Path $expanded $name) -PathType Container)) {
            throw "Expected portable directory missing: $name"
        }
    }
    foreach ($name in $portableFiles) {
        $delivered = Join-Path $expanded $name
        if (!(Test-Path -LiteralPath $delivered -PathType Leaf) -or
            (Get-FileHash -LiteralPath $delivered -Algorithm SHA256).Hash -cne
            (Get-FileHash -LiteralPath (Join-Path $stage $name) -Algorithm SHA256).Hash) {
            throw "Expected portable input missing or changed: $name"
        }
    }
    if (@(Get-BkPayloadEntries $expanded).Count -ne ($portableDirs.Count + $portableFiles.Count + 2)) {
        throw 'Unexpected portable distribution inventory size'
    }
    $portableImports = @(Import-Csv -LiteralPath (Join-Path $expanded 'gui-imports.tsv') -Delimiter ([char]9))
    if ($portableImports.Count -ne 1 -or $portableImports[0].Module -cne 'portable.exe' -or
        $portableImports[0].Import -cne 'inert') {
        throw 'Portable import inventory retained setup or lost the portable entry'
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
    $wrongStub = Join-Path $root 'wrong-machine-header.bin'
    $wrongBytes = [byte[]]($bytes.Clone())
    [BitConverter]::GetBytes([uint16]0x014c).CopyTo($wrongBytes,68)
    [IO.File]::WriteAllBytes($wrongStub,$wrongBytes)
    $wrongMachineOut = Join-Path $root 'wrong-machine-dist'
    Reject-BkPackage $stage $wrongMachineOut 'Expected x86_64 PE image' $wrongStub
    if (Test-Path -LiteralPath $wrongMachineOut) { throw 'Wrong-machine package published' }
    $wrongArch = Join-Path $root 'wrong-architecture'
    Copy-Item -LiteralPath $stage -Destination $wrongArch -Recurse
    Remove-Item -LiteralPath (Join-Path $wrongArch 'payload.tsv')
    Write-BkPayloadLedger -Root $wrongArch -Architecture i686
    $wrongArchOut = Join-Path $root 'wrong-architecture-dist'
    Reject-BkPackage $wrongArch $wrongArchOut 'Incorrect stage architecture'
    if (Test-Path -LiteralPath $wrongArchOut) { throw 'Wrong-architecture package published' }
    $changedStage = Join-Path $root 'changed-stage'
    Copy-Item -LiteralPath $stage -Destination $changedStage -Recurse
    [IO.File]::WriteAllText((Join-Path $changedStage 'bk.exe'),'changed inert marker')
    $changedOut = Join-Path $root 'changed-stage-dist'
    Reject-BkPackage $changedStage $changedOut 'Payload inventory differs from delivered files'
    if (Test-Path -LiteralPath $changedOut) { throw 'Changed-stage package published' }
    if (@(Get-ChildItem -LiteralPath $root -Directory -Force -Filter '.bk-dist-*').Count) {
        throw 'Private distribution stage was not cleaned'
    }
    Write-Host 'PASS Windows package metadata: complete pair, exact SFX and portable ledgers, occupied/missing/inside-stage/architecture/changed-stage rejection'
} finally {
    Remove-Item -LiteralPath $root -Recurse -Force
}
