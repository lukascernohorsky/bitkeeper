# SPDX-License-Identifier: Apache-2.0
# Shared PE import and delay-import parser for CLI and GUI audits.
Add-Type -AssemblyName System.Reflection.Metadata
function Assert-ImportName {
    param([string]$Name)
    # Windows PE modules can have other extensions, e.g. winspool.drv.
    # Accept only a bare, non-device filename; resolution is still restricted
    # to the target system directory and each concrete image is PE-parsed.
    if ($Name -notmatch '^[a-z0-9_-][a-z0-9._-]*\.[a-z0-9]+$' -or
        $Name -match '^(con|prn|aux|nul|com[0-9]|lpt[0-9])\.' -or
        $Name.Contains('..')) {
        throw "Invalid PE import name: $Name"
    }
}
function Read-DllName {
    param($PE, [uint32]$Rva)
    if ($Rva -eq 0 -or $Rva -gt [int]::MaxValue) { throw "Invalid DLL name RVA: $Rva" }
    $block = $PE.GetSectionData([int]$Rva)
    $length = [Math]::Min(512, $block.Length)
    if ($length -lt 2) { throw "Invalid DLL name block at RVA $Rva" }
    [byte[]]$bytes = $block.GetContent(0, $length)
    $end = [Array]::IndexOf($bytes,[byte]0)
    if ($end -le 0) { throw 'Unterminated or empty DLL import name' }
    $name = [Text.Encoding]::ASCII.GetString($bytes,0,$end).ToLowerInvariant()
    Assert-ImportName $name
    return $name
}
function Read-ImportDirectory {
    param($PE, $Directory, [bool]$Delay)
    $rva = $Directory.RelativeVirtualAddress
    if ($rva -eq 0 -and $Directory.Size -eq 0) { return }
    $stride = if ($Delay) { 32 } else { 20 }
    if ($rva -le 0 -or $Directory.Size -lt $stride) { throw 'Invalid PE import directory' }
    $block = $PE.GetSectionData($rva)
    if ($block.Length -lt $Directory.Size) { throw 'Truncated PE import directory' }
    [byte[]]$data = $block.GetContent(0,$Directory.Size)
    for ($i = 0; $i -le $data.Length - $stride; $i += $stride) {
        $allZero = $true
        for ($j = 0; $j -lt $stride; $j += 4) {
            if ([BitConverter]::ToUInt32($data,$i+$j) -ne 0) { $allZero = $false; break }
        }
        if ($allZero) { return }
        if ($Delay) {
            $attr = [BitConverter]::ToUInt32($data,$i)
            [uint64]$nameRva = [BitConverter]::ToUInt32($data,$i+4)
            if ($attr -eq 0) {
                [uint64]$base = $PE.PEHeaders.PEHeader.ImageBase
                if ($nameRva -lt $base) { throw 'Invalid VA-based delay import' }
                $nameRva -= $base
            } elseif ($attr -ne 1) { throw "Unknown delay import attributes: $attr" }
        } else {
            [uint64]$nameRva = [BitConverter]::ToUInt32($data,$i+12)
        }
        if ($nameRva -gt [int]::MaxValue) { throw 'DLL name RVA outside supported PE range' }
        [pscustomobject]@{
            Name = (Read-DllName $PE ([uint32]$nameRva))
            Kind = $(if ($Delay) { 'delay' } else { 'import' })
        }
    }
    throw 'Missing terminating import descriptor'
}
function Read-PEImports {
    param([string]$Path)
    $stream = [IO.File]::OpenRead($Path)
    try {
        $pe = [System.Reflection.PortableExecutable.PEReader]::new($stream)
        try {
            $header = $pe.PEHeaders.PEHeader
            if ($null -eq $header) { throw "Not a PE image: $Path" }
            Read-ImportDirectory $pe $header.ImportTableDirectory $false
            Read-ImportDirectory $pe $header.DelayImportTableDirectory $true
        } finally { $pe.Dispose() }
    } finally { $stream.Dispose() }
}
