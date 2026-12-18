# SPDX-License-Identifier: Apache-2.0
# Exact local payload inventory. This detects corruption and accidental edits;
# it is not a signature or a replacement for obtaining a trusted archive.
$script:BkPayloadName = 'payload.tsv'
$script:BkReceiptName = '.bk-installed.json'

function Get-BkSafeDirectory {
    param([Parameter(Mandatory=$true)][string]$Path)
    $full = [IO.Path]::GetFullPath($Path)
    if ([IO.Path]::GetPathRoot($full) -cnotmatch '^[A-Za-z]:\\$') {
        throw "Expected a local drive path: $full"
    }
    $dir = Get-Item -LiteralPath $full -Force
    if (!$dir.PSIsContainer) { throw "Expected a directory: $full" }
    for ($parent = $dir; $null -ne $parent; $parent = $parent.Parent) {
        if ($parent.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "Reparse point is not supported: $($parent.FullName)"
        }
    }
    return $dir.FullName
}

function Get-BkPayloadEntries {
    param([Parameter(Mandatory=$true)][string]$Root)
    $pending = [Collections.Generic.Stack[string]]::new()
    $pending.Push((Get-BkSafeDirectory $Root))
    while ($pending.Count) {
        $base = $pending.Pop()
        foreach ($entry in Get-ChildItem -LiteralPath $base -Force) {
            if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw "Reparse point is not supported: $($entry.FullName)"
            }
            $entry
            if ($entry.PSIsContainer) { $pending.Push($entry.FullName) }
        }
    }
}

function Get-BkPayloadRows {
    param([string]$Root,[switch]$Installed)
    $Root = Get-BkSafeDirectory $Root
    $rows = [Collections.Generic.List[string]]::new()
    foreach ($entry in Get-BkPayloadEntries $Root) {
        $relative = [IO.Path]::GetRelativePath($Root,$entry.FullName).Replace('\','/')
        if ($relative -match '[\x00-\x1f\x7f]' -or $relative.Split('/') -contains '..') {
            throw "Invalid payload path: $relative"
        }
        if ($relative -ieq $script:BkPayloadName -or $relative -ieq $script:BkReceiptName) {
            if ($entry.PSIsContainer -or ($relative -ieq $script:BkReceiptName -and !$Installed)) {
                throw "Unexpected payload metadata: $relative"
            }
            continue
        }
        if ($entry.PSIsContainer) {
            $rows.Add("D`t$relative")
        } else {
            $hash = (Get-FileHash -LiteralPath $entry.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
            $rows.Add("F`t$hash`t$relative")
        }
    }
    $rows.Sort([StringComparer]::Ordinal)
    return $rows.ToArray()
}

function Write-BkPayloadLedger {
    param([string]$Root,[ValidateSet('x86_64','i686','aarch64')][string]$Architecture)
    $Root = Get-BkSafeDirectory $Root
    $ledger = Join-Path $Root $script:BkPayloadName
    if (Test-Path -LiteralPath $ledger) { throw "Payload ledger already exists: $ledger" }
    $rows = @("BK-WINDOWS-PAYLOAD`t1`t$Architecture") + @(Get-BkPayloadRows $Root)
    [IO.File]::WriteAllLines($ledger,[string[]]$rows,[Text.UTF8Encoding]::new($false,$true))
}

function Assert-BkPayloadLedger {
    param([string]$Root,[switch]$Installed,[switch]$Portable)
    $Root = Get-BkSafeDirectory $Root
    $actual = @(Get-BkPayloadRows -Root $Root -Installed:$Installed)
    $ledger = Join-Path $Root $script:BkPayloadName
    $metadata = Get-Item -LiteralPath $ledger -Force
    if ($metadata.PSIsContainer -or ($metadata.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Invalid payload ledger: $ledger"
    }
    $expected = [IO.File]::ReadAllLines($ledger,[Text.UTF8Encoding]::new($false,$true))
    if ($expected.Length -lt 2 -or $expected[0] -cnotmatch '^BK-WINDOWS-PAYLOAD\t1\t(x86_64|i686|aarch64)$') {
        throw 'Invalid payload ledger header'
    }
    $arch = $expected[0].Split([char]9)[2]
    if (($expected[1..($expected.Length-1)] -join "`n") -cne ($actual -join "`n")) {
        throw "Payload inventory differs from delivered files: $Root"
    }
    $requiredFiles = @('bk.exe','runtime/bin/tclsh.exe','runtime/bin/wish.exe',
        'runtime/version.txt','gui/lib/helptool')
    if ($Portable) {
        if ($Installed) { throw 'A portable package cannot be installed' }
        $requiredFiles += 'portable.exe'
        foreach ($name in 'setup.exe','install.tcl','installer') {
            if (Test-Path -LiteralPath (Join-Path $Root $name)) { throw "Installer in portable ZIP: $name" }
        }
    } else { $requiredFiles += @('install.tcl','installer/setup.tcl','setup.exe') }
    foreach ($required in $requiredFiles) {
        if (!(Test-Path -LiteralPath (Join-Path $Root $required) -PathType Leaf)) {
            throw "Required payload file missing: $required"
        }
    }
    $digest = (Get-FileHash -LiteralPath $ledger -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($Installed) {
        $receiptPath = Join-Path $Root $script:BkReceiptName
        $receiptItem = Get-Item -LiteralPath $receiptPath -Force
        if ($receiptItem.PSIsContainer -or ($receiptItem.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw 'Invalid installation receipt'
        }
        $receipt = Get-Content -Raw -LiteralPath $receiptPath | ConvertFrom-Json
        if ($receipt.format -cne 'BK-WINDOWS-INSTALL-1' -or
            $receipt.architecture -cne $arch -or $receipt.payloadSha256 -cne $digest) {
            throw "Installation receipt does not match the payload: $Root"
        }
    }
    return [pscustomobject]@{ Architecture=$arch; Sha256=$digest; FileCount=@($actual | Where-Object { $_.StartsWith("F`t") }).Count }
}
