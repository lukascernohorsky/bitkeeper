# SPDX-License-Identifier: Apache-2.0
# Walk concrete PE import and delay-import edges of the staged CLI and system DLLs.
# API-set contracts are recorded as contracts, not claimed to be physical files.
param(
    [Parameter(Mandatory=$true)][string]$Artifact,
    [Parameter(Mandatory=$true)][string]$Report,
    [ValidateSet('x86_64','i686','aarch64')][string]$Architecture = 'x86_64'
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Reflection.Metadata
$os = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
$expectedOS = if ($Architecture -eq 'aarch64') { 'Arm64' } else { 'X64' }
if ($os -cne $expectedOS) { throw "Unexpected OS architecture: $os" }
if ([System.Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture.ToString() -cne $expectedOS) {
    throw 'PE audit requires a native host PowerShell process'
}
$system = if ($Architecture -eq 'i686') { Join-Path $env:SystemRoot 'SysWOW64' } else { Join-Path $env:SystemRoot 'System32' }
$exe = Join-Path $Artifact 'bk.exe'
$rootReport = Get-Content -Raw -LiteralPath (Join-Path $Artifact 'imports.txt')
$forbidden = '^(msys|cygwin|libgcc|libstdc\+\+|libwinpthread|(?:lib)?(?:tomcrypt|tommath|pcre2|lz4|zlib))'
$apiSet = '^(api-ms-win|ext-ms-win)-[a-z0-9-]+\.dll$'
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
foreach ($valid in @('kernel32.dll','winspool.drv','example.ocx','example.acm')) {
    Assert-ImportName $valid
}
foreach ($invalid in @('../kernel32.dll','C:\temp\bad.dll','\\server\bad.dll','nul.dll','foo..dll','foo.dll:bar','bad dll.dll')) {
    $rejected = $false
    try { Assert-ImportName $invalid } catch { $rejected = $true }
    if (-not $rejected) { throw "PE name validation fixture accepted: $invalid" }
}
Write-Host 'BK_WINDOWS_PE_NAME_FIXTURES_OK'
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
# Cross-check our parser against the independently generated LLVM report.
$rootImports = @(Read-PEImports $exe)
$expected = @([regex]::Matches($rootReport,'(?im)^\s*Name:\s+([^\s]+\.[a-z0-9]+)\s*$') |
    ForEach-Object { $_.Groups[1].Value.ToLowerInvariant() } | Sort-Object -Unique)
$actual = @($rootImports | ForEach-Object { $_.Name } | Sort-Object -Unique)
if ($expected.Count -eq 0 -or ($expected -join ',') -cne ($actual -join ',')) {
    throw 'PE parser disagrees with llvm-readobj direct import inventory'
}
$queue = [System.Collections.Generic.Queue[string]]::new()
$seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$rows = [System.Collections.Generic.List[object]]::new()
$queue.Enqueue($exe)
$null = $seen.Add($exe)
$errors = 0
$module = $exe
try {
while ($queue.Count -gt 0) {
    $module = $queue.Dequeue()
    $edges = if ($module -ceq $exe) { $rootImports } else { @(Read-PEImports $module) }
    foreach ($edge in $edges) {
        $name = $edge.Name
        $status = 'system'
        $path = ''
        if ($name -match $forbidden) {
            $status = 'forbidden'
            $errors++
        } elseif ($name -match $apiSet) {
            $status = 'api-set-contract'
        } else {
            $path = Join-Path $system $name
            if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
                if ($edge.Kind -eq 'delay') {
                    # OS delay-load dependencies may be optional. Preserve evidence.
                    $status = 'unresolved-delay'
                } else {
                    $status = 'unresolved-required'
                    $errors++
                }
            } elseif ($seen.Add($path)) {
                $queue.Enqueue($path)
            }
        }
        $rows.Add([pscustomobject]@{
            Module = [IO.Path]::GetFileName($module)
            Kind = $edge.Kind
            Import = $name
            Resolution = $status
            Path = $path
        })
    }
} 
} catch {
    $rows.Add([pscustomobject]@{
        Module = [IO.Path]::GetFileName($module)
        Kind = 'audit'
        Import = ''
        Resolution = 'parse-error'
        Path = $module
    })
    Write-Host "PE audit failed while parsing $module"
    throw
} finally {
    $rows | Sort-Object Module,Kind,Import | Export-Csv -LiteralPath $Report -Delimiter ([char]9) -NoTypeInformation -Encoding utf8
}
$summary = @($rows | Group-Object Resolution | Sort-Object Name | ForEach-Object { "$($_.Name)=$($_.Count)" })
Write-Host "BK_WINDOWS_PE_CLOSURE arch=$Architecture modules=$($seen.Count) edges=$($rows.Count) $($summary -join ' ')"
if ($errors) { throw "$errors forbidden or unresolved required import edges; see $Report" }
Write-Host "BK_WINDOWS_PE_CLOSURE_OK arch=$Architecture"
