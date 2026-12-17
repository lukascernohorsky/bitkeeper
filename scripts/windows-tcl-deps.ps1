# SPDX-License-Identifier: Apache-2.0
# Check the exact native dependency DLLs at staging and after relocation.
function Assert-BkTclSourceDeps {
    param([Parameter(Mandatory=$true)][string]$Runtime)
    $rows = @(Get-Content -LiteralPath (Join-Path $Runtime 'source-deps.sha256'))
    if ($rows.Count -ne 2) { throw 'Expected two source-built Tcl dependency hashes' }
    $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($row in $rows) {
        if ($row -cnotmatch '^([0-9a-f]{64})  (zlib1\.dll|libtommath\.dll)$') {
            throw "Malformed Tcl dependency hash: $row"
        }
        $hash = $Matches[1]
        $name = $Matches[2]
        if (!$seen.Add($name)) { throw "Duplicate Tcl dependency hash: $name" }
        $path = Join-Path $Runtime "bin\$name"
        if ($hash -cne (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()) {
            throw "Tcl source-built dependency hash mismatch: $name"
        }
    }
    Write-Host 'BK_WINDOWS_TCL_SOURCE_DEP_HASHES_OK'
}
