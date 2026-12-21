# SPDX-License-Identifier: Apache-2.0
#Requires -Version 7.2
param(
    [Parameter(Mandatory)][string]$Directory,
    [Parameter(Mandatory)][ValidateSet('x86_64','i686','aarch64')][string]$Architecture,
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{40}$')][string]$Thumbprint
)
$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'Verify publisher trust on Windows' }
. (Join-Path $PSScriptRoot 'windows-signing.ps1')
$Directory = Get-BkSafeDirectory (Get-Item -LiteralPath $Directory).FullName
$setup = Join-Path $Directory "BitKeeper-Setup-$Architecture.exe"
$zip = Join-Path $Directory "BitKeeper-Portable-$Architecture.zip"
$expected = foreach ($path in $setup,$zip) {
    $hash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
    "$hash  $([IO.Path]::GetFileName($path))"
}
$actual = Get-Content -LiteralPath (Join-Path $Directory 'SHA256SUMS')
if (Compare-Object $expected $actual -CaseSensitive) { throw 'Unexpected release hashes' }
Assert-BkPEMachine -Path $setup -Architecture $Architecture
Assert-BkSigner -Path $setup -Thumbprint $Thumbprint -RequireTimestamp
$work = (New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid().ToString()))).FullName
try {
    [IO.Compression.ZipFile]::ExtractToDirectory($zip,$work)
    $inventory = Assert-BkPayloadLedger -Root $work -Portable
    if ($inventory.Architecture -cne $Architecture) { throw 'Wrong portable architecture' }
    foreach ($image in Get-BkSigningImages $work) {
        Assert-BkSigner -Path $image.FullName -Thumbprint $Thumbprint -RequireTimestamp
    }
} finally {
    Remove-Item -LiteralPath $work -Force -Recurse
}
Write-Host "BK_WINDOWS_RELEASE_VERIFIED arch=$Architecture"
