# SPDX-License-Identifier: Apache-2.0
# Stable direct/delay import ledger of every distributed Windows GUI image.
# This is not a recursive system DLL audit or an installer.
. (Join-Path $PSScriptRoot 'windows-pe-imports.ps1')
. (Join-Path $PSScriptRoot 'windows-pe-machine.ps1')

function Get-BkGuiImportProvider {
    param([string]$Name,[hashtable]$Private)
    Assert-ImportName $Name
    # Reject shared compiler runtimes even when installed on the build host.
    if ($Name -match '^(msys|cygwin|libgcc|libstdc\+\+|libwinpthread|libclang_rt|clang_rt|libc\+\+|libunwind|(?:lib)?(?:tomcrypt|pcre2|lz4)|vcruntime|msvcp[0-9]|msvcr[0-9]|concrt|vccorlib|vcamp|vcomp)') {
        throw "Unexpected GUI import: $Name"
    }
    if ($Name -match '^(api-ms-win|ext-ms-win)-[a-z0-9-]+\.dll$') {
        return 'api-set-contract'
    }
    if ($Private.ContainsKey($Name)) { return 'private' }
    if ($Name -match '^(?:tcl|tk|(?:lib)?(?:tommath|zlib))') {
        throw "Missing private GUI import: $Name"
    }
    return 'windows-system'
}

function Get-BkGuiImportInventory {
    param([Parameter(Mandatory=$true)][string]$Stage,
          [ValidateSet('x86_64','i686','aarch64')][string]$Architecture)
    $Stage = [IO.Path]::GetFullPath($Stage)
    $hostArch = if ($Architecture -eq 'aarch64') { 'Arm64' } else { 'X64' }
    if ([Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString() -cne $hostArch -or
        [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture.ToString() -cne $hostArch) {
        throw "GUI import audit requires a native $hostArch host"
    }
    $system = if ($Architecture -eq 'i686') { Join-Path $env:SystemRoot 'SysWOW64' } else { Join-Path $env:SystemRoot 'System32' }
    $images = @(Get-ChildItem -LiteralPath $Stage -Force -Recurse -File | Where-Object { $_.Extension -in @('.exe','.dll') })
    if ($images.Count -lt 8 -or !(Test-Path -LiteralPath (Join-Path $Stage 'setup.exe') -PathType Leaf)) { throw 'Incomplete GUI import inventory' }
    $private = @{}
    foreach ($image in $images) {
        Assert-BkPEMachine -Path $image.FullName -Architecture $Architecture
        $rel = [IO.Path]::GetRelativePath($Stage,$image.FullName).Replace('\','/')
        if ($image.Extension -ieq '.dll') {
            # No redistributable or OS DLL may be shipped as a private DLL.
            if ($rel -notmatch '^runtime/(bin|lib)/' -or
                $image.Name -notmatch '^(?:tcl[0-9]|tk[0-9]|tcl9tk[0-9]|tcl(?:win)?dde|tcl(?:win)?reg|dde[0-9]|reg[0-9]|zlib1\.dll$|libtommath\.dll$)') {
                throw "Unexpected private GUI DLL: $rel"
            }
            if ($private.ContainsKey($image.Name)) { throw "Duplicate private GUI DLL name: $($image.Name)" }
            $private[$image.Name] = $rel
        } elseif ($rel -cnotin @('bk.exe','setup.exe','portable.exe','runtime/bin/tclsh.exe','runtime/bin/wish.exe')) {
            throw "Unexpected GUI executable: $rel"
        }
    }
    $rows = [Collections.Generic.List[object]]::new()
    foreach ($image in $images) {
        $rel = [IO.Path]::GetRelativePath($Stage,$image.FullName).Replace('\','/')
        $edges = @(Read-PEImports $image.FullName)
        if (!$edges.Count) { throw "No imports found for GUI image: $rel" }
        foreach ($edge in $edges) {
            $name = $edge.Name
            $provider = Get-BkGuiImportProvider -Name $name -Private $private
            $target = ''
            switch ($provider) {
                'private' {
                    $target = $private[$name]
                    if ($rel -cin @('bk.exe','setup.exe','portable.exe')) { throw "Native bootstrap/CLI unexpectedly imports private GUI DLL: $name" }
                }
            }
            if ($provider -eq 'windows-system') {
                $path = Join-Path $system $name
                if (!(Test-Path -LiteralPath $path -PathType Leaf)) {
                    if ($edge.Kind -eq 'import') {
                        throw "Missing required $provider import $name for $rel"
                    }
                    Write-Warning "Unresolved delay import ($provider): $rel -> $name"
                }
            }
            $rows.Add([pscustomobject][ordered]@{
                Module = $rel
                Kind = $edge.Kind
                Import = $name
                Provider = $provider
                PrivateTarget = $target
            })
        }
    }
    Write-Host "BK_WINDOWS_GUI_IMPORT_INVENTORY arch=$Architecture images=$($images.Count) edges=$($rows.Count) required_redist=0"
    return @($rows | Sort-Object Module,Kind,Import,PrivateTarget)
}

function Write-BkGuiImportLedger {
    param([string]$Stage,[string]$Architecture)
    $rows = @(Get-BkGuiImportInventory -Stage $Stage -Architecture $Architecture)
    $rows | Export-Csv -LiteralPath (Join-Path $Stage 'gui-imports.tsv') -Delimiter ([char]9) -NoTypeInformation -Encoding utf8
}
function Assert-BkGuiImportLedger {
    param([string]$Stage,[string]$Architecture)
    $expected = @(Get-BkGuiImportInventory -Stage $Stage -Architecture $Architecture |
        ConvertTo-Csv -Delimiter ([char]9) -NoTypeInformation)
    $actual = @(Get-Content -LiteralPath (Join-Path $Stage 'gui-imports.tsv') -Encoding utf8)
    if (($actual -join [char]10) -cne ($expected -join [char]10)) {
        throw 'GUI import ledger differs from delivered images'
    }
    Write-Host "BK_WINDOWS_GUI_IMPORT_LEDGER_OK arch=$Architecture"
}
