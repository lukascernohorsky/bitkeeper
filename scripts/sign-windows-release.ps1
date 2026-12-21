# SPDX-License-Identifier: Apache-2.0
#Requires -Version 7.2
# Manual use on a dedicated signing workstation. No build or upload here.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Stage,
    [Parameter(Mandatory)][string]$Stub,
    [Parameter(Mandatory)][ValidateSet('x86_64','i686','aarch64')][string]$Architecture,
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{64}$')][string]$LedgerSha256,
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{64}$')][string]$StubSha256,
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{40}$')][string]$Thumbprint,
    [Parameter(Mandatory)][uri]$TimestampUrl,
    [Parameter(Mandatory)][string]$SignTool,
    [Parameter(Mandatory)][string]$Output
)
$ErrorActionPreference = 'Stop'
if (!$IsWindows -or $env:GITHUB_ACTIONS -eq 'true') { throw 'Use a Windows signing workstation' }
. (Join-Path $PSScriptRoot 'windows-signing.ps1')
if (!$TimestampUrl.IsAbsoluteUri -or $TimestampUrl.Scheme -ne 'https' -or
    !$TimestampUrl.Host -or $TimestampUrl.UserInfo -or $TimestampUrl.Query -or $TimestampUrl.Fragment) {
    throw 'Use a public HTTPS RFC 3161 endpoint without credentials, query or fragment'
}
$tool = Get-Item -LiteralPath $SignTool
if ($tool.Name -ine 'signtool.exe' -or $tool.PSIsContainer) { throw 'Select Windows SDK signtool.exe' }
$toolSig = Get-AuthenticodeSignature -LiteralPath $tool.FullName
if ($toolSig.Status -ne 'Valid' -or $toolSig.SignerCertificate.Subject -notmatch '(^|, )O=Microsoft Corporation(,|$)') {
    throw 'Expected a trusted Microsoft SignTool binary'
}
$cert = Get-Item -LiteralPath "Cert:\CurrentUser\My\$Thumbprint"
$now = Get-Date
$eku = $cert.Extensions | Where-Object { $_.Oid.Value -eq '2.5.29.37' }
if (!$cert.HasPrivateKey -or $cert.NotBefore -gt $now -or $cert.NotAfter -le $now -or
    $cert.Subject -eq $cert.Issuer -or
    $eku.EnhancedKeyUsages.Value -notcontains '1.3.6.1.5.5.7.3.3') {
    throw 'Select a currently valid, CA-issued code signing certificate with a private key'
}
$Stage = Get-BkSafeDirectory (Get-Item -LiteralPath $Stage).FullName
$Output = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Output)
$parent = Get-BkSafeDirectory ([IO.Path]::GetDirectoryName($Output))
if ((Test-Path -LiteralPath $Output) -or $Output.StartsWith("$Stage\",[StringComparison]::OrdinalIgnoreCase)) {
    throw 'Select a new output directory outside the input stage'
}
$sign = {
    param($File)
    & $tool.FullName sign /s My /sha1 $Thumbprint /fd SHA256 /tr $TimestampUrl.AbsoluteUri /td SHA256 $File | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "Signing or timestamping failed for $File" }
}
$verify = {
    param($File)
    & $tool.FullName verify /pa /all /tw $File | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "SignTool verification failed for $File" }
    Assert-BkSigner -Path $File -Thumbprint $Thumbprint -RequireTimestamp
}
$work = (New-Item -ItemType Directory -Path (Join-Path $parent ("bk-sign-" + [guid]::NewGuid()))).FullName
try {
    $params = @{
        Stage = $Stage
        Stub = $Stub
        Architecture = $Architecture
        Work = $work
        LedgerSha256 = $LedgerSha256
        StubSha256 = $StubSha256
        SignImage = $sign
        VerifyImage = $verify
    }
    $null = New-BkSignedDistribution @params
    [IO.Directory]::Move((Join-Path $work 'dist'),$Output)
} finally {
    Remove-Item -LiteralPath $work -Recurse -Force
}
Write-Host "Verified Windows release candidates in $Output"
