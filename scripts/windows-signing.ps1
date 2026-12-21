# SPDX-License-Identifier: Apache-2.0
# Signing operations shared by disposable CI packages and manual releases.
. (Join-Path $PSScriptRoot 'windows-payload.ps1')
. (Join-Path $PSScriptRoot 'windows-pe-machine.ps1')

function Assert-BkSigner {
    param([string]$Path, [string]$Thumbprint, [switch]$RequireTimestamp)
    $sig = Get-AuthenticodeSignature -LiteralPath $Path
    if ($sig.Status -ne 'Valid' -or $sig.SignatureType -ne 'Authenticode' -or
        $sig.SignerCertificate.Thumbprint -ne $Thumbprint) {
        throw "Unexpected signature on $Path ($($sig.Status))"
    }
    if ($RequireTimestamp -and !$sig.TimeStamperCertificate) {
        throw "Missing trusted timestamp on $Path"
    }
}

function Get-BkSigningImages([string]$Root) {
    $files = @(Get-BkPayloadEntries $Root | Where-Object {
        !$_.PSIsContainer -and $_.Extension -in '.exe','.dll'
    })
    foreach ($ext in '.exe','.dll') {
        if ($files.Extension -notcontains $ext) { throw "Missing $ext in $Root" }
    }
    $files
}

function New-BkSignedDistribution {
    param(
        [string]$Stage, [string]$Stub, [string]$Architecture, [string]$Work,
        [string]$LedgerSha256, [string]$StubSha256,
        [scriptblock]$SignImage, [scriptblock]$VerifyImage
    )
    $source = Assert-BkPayloadLedger -Root $Stage
    if ($source.Architecture -cne $Architecture -or $source.Sha256 -ne $LedgerSha256) {
        throw 'Unexpected Windows stage or architecture'
    }
    $copy = Join-Path $Work 'stage'
    $dist = Join-Path $Work 'dist'
    $portable = Join-Path $Work 'portable'
    $bootstrap = Join-Path $Work 'sfx.bin'
    Copy-Item -LiteralPath $Stub -Destination $bootstrap
    if ((Get-FileHash -LiteralPath $bootstrap -Algorithm SHA256).Hash -ne $StubSha256) {
        throw 'Unexpected Windows setup stub'
    }
    Assert-BkPEMachine -Path $bootstrap -Architecture $Architecture
    Copy-Item -LiteralPath $Stage -Destination $copy -Recurse -Force
    if ((Assert-BkPayloadLedger -Root $copy).Sha256 -ne $LedgerSha256) {
        throw 'Stage changed during copy'
    }
    Remove-Item -LiteralPath (Join-Path $copy 'payload.tsv')
    foreach ($image in Get-BkSigningImages $copy) {
        & $SignImage $image.FullName
        & $VerifyImage $image.FullName
    }
    Write-BkPayloadLedger -Root $copy -Architecture $Architecture
    & (Join-Path $PSScriptRoot 'package-windows.ps1') -Stage $copy -Stub $bootstrap -Output $dist -Architecture $Architecture
    $setup = Join-Path $dist "BitKeeper-Setup-$Architecture.exe"
    $length = (Get-Item -LiteralPath $setup).Length
    & $SignImage $setup
    & $VerifyImage $setup
    if ((Get-Item -LiteralPath $setup).Length -ge 1GB) { throw 'Signed setup exceeds the loader limit' }
    $zip = Join-Path $dist "BitKeeper-Portable-$Architecture.zip"
    [IO.Compression.ZipFile]::ExtractToDirectory($zip,$portable)
    $null = Assert-BkPayloadLedger -Root $portable -Portable
    foreach ($image in Get-BkSigningImages $portable) { & $VerifyImage $image.FullName }
    if ((Assert-BkPayloadLedger -Root $Stage).Sha256 -ne $LedgerSha256) {
        throw 'Original Windows stage changed'
    }
    $lines = foreach ($path in $setup,$zip) {
        $digest = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
        "$digest  $([IO.Path]::GetFileName($path))"
    }
    [IO.File]::WriteAllLines((Join-Path $dist 'SHA256SUMS'),[string[]]$lines,[Text.Encoding]::ASCII)
    return $length
}
