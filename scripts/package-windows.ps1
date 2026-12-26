# SPDX-License-Identifier: Apache-2.0
# Package the verified Windows stage without a compiler on the consumer host.
param(
    [Parameter(Mandatory)][string]$Stage,
    [Parameter(Mandatory)][string]$Stub,
    [Parameter(Mandatory)][string]$Output,
    [Parameter(Mandatory)][string]$Architecture
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'windows-payload.ps1')
. (Join-Path $PSScriptRoot 'windows-pe-machine.ps1')
$Stage = Get-BkSafeDirectory $Stage
$payload = Assert-BkPayloadLedger $Stage
if ($payload.Architecture -cne $Architecture) { throw 'Incorrect stage architecture' }
Assert-BkPEMachine -Path $Stub -Architecture $Architecture
# Refuse an occupied destination and never publish a partial pair. The
# private directory is on the same local drive as the final output.
$Output = [IO.Path]::GetFullPath($Output)
$parent = Get-BkSafeDirectory ([IO.Path]::GetDirectoryName($Output))
if (Test-Path -LiteralPath $Output) { throw "Output already exists: $Output" }
$relative = [IO.Path]::GetRelativePath($Stage,$parent)
if (![IO.Path]::IsPathRooted($relative) -and $relative -ne '..' -and !$relative.StartsWith('..\')) {
    throw 'Output parent must be outside the input stage'
}
$work = Join-Path $parent ('.bk-dist-' + [Guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $work
try {
    $dist = Join-Path $work 'dist'
    $null = New-Item -ItemType Directory -Path $dist
    $exe = Join-Path $dist "BitKeeper-Setup-$Architecture.exe"
    $zip = Join-Path $dist "BitKeeper-Portable-$Architecture.zip"
    # Prepare and verify the portable stage before assembling either
    # published artifact. Only the portable ledger requires portable.exe.
    $portable = Join-Path $work 'portable-stage'
    Copy-Item -LiteralPath $Stage -Destination $portable -Recurse -Force
    foreach ($item in 'setup.exe','install.tcl','installer','payload.tsv') {
        Remove-Item -LiteralPath (Join-Path $portable $item) -Recurse -Force
    }
    $imports = Join-Path $portable 'gui-imports.tsv'
    $rows = @(Import-Csv -LiteralPath $imports -Delimiter ([char]9) | Where-Object Module -ne 'setup.exe')
    $rows | Export-Csv -LiteralPath $imports -Delimiter ([char]9) -NoTypeInformation -Encoding utf8
    Write-BkPayloadLedger -Root $portable -Architecture $Architecture
    $portableLedger = Assert-BkPayloadLedger -Root $portable -Portable
    if ($portableLedger.Architecture -cne $Architecture) { throw 'Incorrect portable architecture' }
    [IO.Compression.ZipFile]::CreateFromDirectory($portable,$zip)
    $expanded = Join-Path $work 'expanded'
    [IO.Compression.ZipFile]::ExtractToDirectory($zip,$expanded)
    $expandedLedger = Assert-BkPayloadLedger -Root $expanded -Portable
    if ($expandedLedger.Architecture -cne $Architecture -or $expandedLedger.Sha256 -cne $portableLedger.Sha256) {
        throw 'Portable ZIP inventory differs from prepared payload'
    }

    # Little endian records: u32 UTF-8 path length, u32 data length (FFFFFFFF
    # for a directory), path, bytes. Enumerate parents before children.
    $stream = [IO.File]::Open($exe,'CreateNew','ReadWrite','None')
    $writer = [IO.BinaryWriter]::new($stream)
    try {
        $writer.Write([IO.File]::ReadAllBytes($Stub))
        $offset = [uint32]$stream.Position
        foreach ($entry in Get-BkPayloadEntries $Stage) {
            $name = [Text.Encoding]::UTF8.GetBytes([IO.Path]::GetRelativePath($Stage,$entry.FullName))
            $writer.Write([uint32]$name.Length)
            if ($entry.PSIsContainer) { $writer.Write([uint32]::MaxValue) }
            else { $writer.Write([uint32]$entry.Length) }
            $writer.Write($name)
            if (!$entry.PSIsContainer) {
                $source = $entry.OpenRead()
                try { $source.CopyTo($stream) } finally { $source.Dispose() }
            }
        }
        $writer.Flush()
        if ($stream.Length + 40 -ge 1GB) { throw 'Setup exceeds the mapped image limit' }
        $stream.Position = $offset
        $digest = [Security.Cryptography.SHA256]::HashData($stream)
        $writer.Write($digest)
        $writer.Write($offset)
        $writer.Write([Text.Encoding]::ASCII.GetBytes('BKS1'))
    } finally { $writer.Dispose() }
    # Recheck the original input after assembly, so a changing stage
    # cannot get credit for a complete metadata-qualified distribution.
    $finalPayload = Assert-BkPayloadLedger $Stage
    if ($finalPayload.Architecture -cne $Architecture -or $finalPayload.Sha256 -cne $payload.Sha256) {
        throw 'Input stage changed during packaging'
    }
    if ((Get-Item -LiteralPath $zip).Length -le 0 -or (Get-Item -LiteralPath $exe).Length -le 0) {
        throw 'Missing distribution artifact'
    }
    # Directory.Move on a local drive refuses an existing destination.
    [IO.Directory]::Move($dist,$Output)
} finally {
    Remove-Item -LiteralPath $work -Recurse -Force
}
Write-Host "BK_WINDOWS_DISTRIBUTIONS_OK arch=$Architecture"
