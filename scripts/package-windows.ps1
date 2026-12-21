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
$Output = (New-Item -ItemType Directory -Path $Output).FullName
$exe = Join-Path $Output "BitKeeper-Setup-$Architecture.exe"
$zip = Join-Path $Output "BitKeeper-Portable-$Architecture.zip"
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

# Rebuild the portable inventory after removing all maintenance files.
$portable = Join-Path $Output 'portable-stage'
Copy-Item -LiteralPath $Stage -Destination $portable -Recurse -Force
foreach ($item in 'setup.exe','install.tcl','installer','payload.tsv') {
    Remove-Item -LiteralPath (Join-Path $portable $item) -Recurse -Force
}
$imports = Join-Path $portable 'gui-imports.tsv'
$rows = @(Import-Csv -LiteralPath $imports -Delimiter ([char]9) | Where-Object Module -ne 'setup.exe')
$rows | Export-Csv -LiteralPath $imports -Delimiter ([char]9) -NoTypeInformation -Encoding utf8
Write-BkPayloadLedger -Root $portable -Architecture $Architecture
[IO.Compression.ZipFile]::CreateFromDirectory($portable,$zip)
Remove-Item -LiteralPath $portable -Recurse -Force
Write-Host "BK_WINDOWS_DISTRIBUTIONS_OK arch=$Architecture"
