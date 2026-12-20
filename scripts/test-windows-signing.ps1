# SPDX-License-Identifier: Apache-2.0
# Run only on a fresh hosted Windows runner. Never publish this directory.
param(
    [Parameter(Mandatory)][string]$Stage,
    [Parameter(Mandatory)][string]$Stub,
    [Parameter(Mandatory)][ValidateSet('x86_64','i686','aarch64')][string]$Architecture
)
$ErrorActionPreference = 'Stop'
if (!$IsWindows -or $env:BK_RUNNER_KIND -ne 'github-hosted' -or !$env:RUNNER_TEMP) {
    throw 'Signing tests require a disposable GitHub-hosted Windows runner'
}
. (Join-Path $PSScriptRoot 'windows-payload.ps1')
. (Join-Path $PSScriptRoot 'windows-test-fileops.ps1')
$original = Assert-BkPayloadLedger -Root $Stage
if ($original.Architecture -cne $Architecture) { throw 'Incorrect signing input' }

function Assert-TestSignature([string]$Path) {
    $sig = Get-AuthenticodeSignature -LiteralPath $Path
    if ($sig.Status -ne 'Valid' -or $sig.SignatureType -ne 'Authenticode' -or
        $sig.SignerCertificate.Thumbprint -ne $cert.Thumbprint) {
        throw "Unexpected signature on $Path ($($sig.Status))"
    }
}

function Get-TestImages([string]$Root) {
    $files = @(Get-BkPayloadEntries $Root | Where-Object {
        !$_.PSIsContainer -and $_.Extension -in '.exe','.dll'
    })
    foreach ($ext in '.exe','.dll') {
        if ($files.Extension -notcontains $ext) { throw "Missing $ext in $Root" }
    }
    $files
}

function Invoke-TestImage([string]$Path, [string[]]$Arguments, [int]$Expected) {
    $info = [Diagnostics.ProcessStartInfo]::new($Path)
    $info.UseShellExecute = $false
    foreach ($arg in $Arguments) { $info.ArgumentList.Add($arg) }
    $child = [Diagnostics.Process]::Start($info)
    try {
        if (!$child.WaitForExit(180000)) {
            $child.Kill($true)
            throw "Timeout running $Path"
        }
        if ($child.ExitCode -ne $Expected) { throw "$Path exited $($child.ExitCode)" }
    } finally { $child.Dispose() }
}

$work = (New-Item -ItemType Directory -Path (Join-Path $env:RUNNER_TEMP 'bk-sign-test')).FullName
$copy = Join-Path $work 'stage'
$dist = Join-Path $work 'dist'
$portable = Join-Path $work 'portable'
$setup = Join-Path $dist "BitKeeper-Setup-$Architecture.exe"
$bad = Join-Path $work 'damaged.exe'
try {
    Copy-Item -LiteralPath $Stage -Destination $copy -Recurse
    $null = Assert-BkPayloadLedger -Root $copy
    Remove-Item -LiteralPath (Join-Path $copy 'payload.tsv')
    $params = @{
        Type = 'CodeSigningCert'
        Subject = "CN=BitKeeper CI only $([guid]::NewGuid())"
        CertStoreLocation = 'Cert:\CurrentUser\My'
        KeyExportPolicy = 'NonExportable'
        HashAlgorithm = 'SHA256'
        NotAfter = (Get-Date).AddHours(1)
    }
    $cert = New-SelfSignedCertificate @params
    try {
        # Trust just the public certificate for this check. Remove it before
        # running any packaged executable, including the negative test.
        $root = [Security.Cryptography.X509Certificates.X509Store]::new('Root','LocalMachine')
        try {
            $root.Open('ReadWrite')
            $public = [Security.Cryptography.X509Certificates.X509Certificate2]::new($cert.RawData)
            $root.Add($public)
            try {
                foreach ($image in Get-TestImages $copy) {
                    $null = Set-AuthenticodeSignature -LiteralPath $image.FullName -Certificate $cert -HashAlgorithm SHA256
                    Assert-TestSignature $image.FullName
                }
                Write-BkPayloadLedger -Root $copy -Architecture $Architecture
                & (Join-Path $PSScriptRoot 'package-windows.ps1') -Stage $copy -Stub $Stub -Output $dist -Architecture $Architecture
                $length = (Get-Item -LiteralPath $setup).Length
                $null = Set-AuthenticodeSignature -LiteralPath $setup -Certificate $cert -HashAlgorithm SHA256
                Assert-TestSignature $setup
                $zip = Join-Path $dist "BitKeeper-Portable-$Architecture.zip"
                [IO.Compression.ZipFile]::ExtractToDirectory($zip,$portable)
                $null = Assert-BkPayloadLedger -Root $portable -Portable
                foreach ($image in Get-TestImages $portable) { Assert-TestSignature $image.FullName }

                Copy-Item -LiteralPath $setup -Destination $bad
                $file = [IO.File]::Open($bad,'Open','ReadWrite','None')
                try {
                    $file.Position = $length - 41
                    $value = $file.ReadByte()
                    $file.Position = $length - 41
                    $file.WriteByte($value -bxor 1)
                } finally { $file.Dispose() }
                if ((Get-AuthenticodeSignature -LiteralPath $bad).Status -ne 'HashMismatch') {
                    throw 'Expected a signature hash mismatch after payload damage'
                }
            } finally { $root.Remove($public) }
        } finally { $root.Dispose() }
    } finally {
        Remove-Item -LiteralPath "Cert:\CurrentUser\My\$($cert.Thumbprint)" -DeleteKey
    }

    $trial = (New-Item -ItemType Directory -Path (Join-Path $work 'trial')).FullName
    Invoke-TestImage $bad @('--self-test',$trial) 7
    $result = Join-Path $trial 'result.txt'
    if (Test-Path -LiteralPath $result) { throw 'Damaged setup executed' }
    # Reuse the unsigned test's isolated PATH, exact private Tcl/Tk check,
    # portable launch and install/update/removal checks on the signed copy.
    $tcl = Join-Path $portable 'runtime/bin/tclsh.exe'
    $test = Join-Path $PSScriptRoot 'test-windows-clean.tcl'
    Invoke-TestImage $tcl @($test,$setup,$trial,'--hosted') 0
    if ([IO.File]::ReadAllText($result).Trim() -cne 'BK_SETUP_GUI_LIFECYCLE_OK') {
        throw 'Signed setup did not complete the GUI lifecycle'
    }
    $null = Assert-BkPayloadLedger -Root $portable -Portable
    if ((Assert-BkPayloadLedger -Root $Stage).Sha256 -cne $original.Sha256) {
        throw 'Signing changed the preview stage'
    }
} finally {
    Invoke-BkTestFileOperation -Source $work -Operation {
        Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction Stop
    }
}
Write-Host "BK_WINDOWS_SIGNING_OK arch=$Architecture"
