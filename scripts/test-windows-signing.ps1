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
. (Join-Path $PSScriptRoot 'windows-signing.ps1')
. (Join-Path $PSScriptRoot 'windows-test-fileops.ps1')
$original = Assert-BkPayloadLedger -Root $Stage
if ($original.Architecture -cne $Architecture) { throw 'Incorrect signing input' }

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
$dist = Join-Path $work 'dist'
$portable = Join-Path $work 'portable'
$setup = Join-Path $dist "BitKeeper-Setup-$Architecture.exe"
$bad = Join-Path $work 'damaged.exe'
try {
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
                $build = @{
                    Stage = $Stage
                    Stub = $Stub
                    Architecture = $Architecture
                    Work = $work
                    LedgerSha256 = $original.Sha256
                    StubSha256 = (Get-FileHash -LiteralPath $Stub -Algorithm SHA256).Hash
                    SignImage = {
                        param($File)
                        $null = Set-AuthenticodeSignature -LiteralPath $File -Certificate $cert -HashAlgorithm SHA256
                    }
                    VerifyImage = {
                        param($File)
                        Assert-BkSigner -Path $File -Thumbprint $cert.Thumbprint
                    }
                }
                foreach ($field in 'LedgerSha256','StubSha256') {
                    $invalid = $build.Clone()
                    $invalid[$field] = '0' * 64
                    $invalid.Work = (New-Item -ItemType Directory -Path (Join-Path $work $field)).FullName
                    $invalid.SignImage = { throw 'Signing started before input validation' }
                    $expectedError = if ($field -eq 'LedgerSha256') {
                        'Unexpected Windows stage or architecture'
                    } else { 'Unexpected Windows setup stub' }
                    try {
                        $null = New-BkSignedDistribution @invalid
                        throw "Accepted incorrect $field"
                    } catch {
                        if ($_.Exception.Message -cne $expectedError) { throw }
                    }
                }
                $length = New-BkSignedDistribution @build
                try {
                    Assert-BkSigner -Path $setup -Thumbprint $cert.Thumbprint -RequireTimestamp
                    throw 'Accepted an untimestamped setup'
                } catch {
                    if ($_.Exception.Message -notlike 'Missing trusted timestamp on *') { throw }
                }
                try {
                    Assert-BkSigner -Path $setup -Thumbprint ('0' * 40)
                    throw 'Accepted the wrong signer'
                } catch {
                    if ($_.Exception.Message -notlike 'Unexpected signature on *') { throw }
                }
                $expected = foreach ($name in "BitKeeper-Setup-$Architecture.exe","BitKeeper-Portable-$Architecture.zip") {
                    $hash = (Get-FileHash -LiteralPath (Join-Path $dist $name) -Algorithm SHA256).Hash.ToLowerInvariant()
                    "$hash  $name"
                }
                $sums = Get-Content -LiteralPath (Join-Path $dist 'SHA256SUMS')
                if (Compare-Object $expected $sums -CaseSensitive) { throw 'Incorrect release checksums' }
                try {
                    & (Join-Path $PSScriptRoot 'verify-windows-release.ps1') -Directory $dist -Architecture $Architecture -Thumbprint $cert.Thumbprint
                    throw 'Production verification accepted a test-only package'
                } catch {
                    if ($_.Exception.Message -notlike 'Missing trusted timestamp on *') { throw }
                }
                Write-Host "BK_SIGNING_POLICY_OK arch=$Architecture"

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
