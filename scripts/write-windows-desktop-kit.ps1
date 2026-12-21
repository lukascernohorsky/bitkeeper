# SPDX-License-Identifier: Apache-2.0
# Prepare a small validation kit for the exact release files. The package
# artifacts remain separate so this does not duplicate large CI uploads.
param(
    [Parameter(Mandatory=$true)][string]$Distribution,
    [Parameter(Mandatory=$true)][string]$Stage,
    [Parameter(Mandatory=$true)][string]$Output,
    [Parameter(Mandatory=$true)][ValidateSet('x86_64','i686','aarch64')][string]$Architecture,
    [Parameter(Mandatory=$true)][ValidatePattern('^[0-9a-f]{40}$')][string]$Commit,
    [Parameter(Mandatory=$true)][ValidatePattern('^[0-9]+$')][string]$RunId,
    [Parameter(Mandatory=$true)][ValidatePattern('^[1-9][0-9]*$')][string]$RunAttempt
)
$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $Output) { throw 'Validation kit directory already exists' }
$null = New-Item -ItemType Directory -Path $Output
$version = (Get-Content -LiteralPath (Join-Path $Stage 'runtime/version.txt') -Raw).Trim()
if ($version -cnotmatch '^9\.1(?:\.[0-9]+)?(?:(?:a|b)[0-9]+)?$') {
    throw "Unexpected private Tcl/Tk version: $version"
}
$packages = @(foreach ($name in @("BitKeeper-Setup-$Architecture.exe","BitKeeper-Portable-$Architecture.zip")) {
    $file = Get-Item -LiteralPath (Join-Path $Distribution $name)
    if ($file.PSIsContainer -or $file.Length -le 0 -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Invalid package file: $name"
    }
    [ordered]@{name=$name;bytes=$file.Length;sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()}
})
[ordered]@{
    schema=1
    architecture=$Architecture
    tcltk=$version
    commit=$Commit
    runId=$RunId
    runAttempt=$RunAttempt
    packages=$packages
} | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $Output 'desktop-validation.json') -Encoding utf8
foreach ($name in @('test-windows-clean.tcl','test-windows-desktop.ps1')) {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination (Join-Path $Output $name)
}
@"
Windows desktop validation for BitKeeper ($Architecture)
Commit: $Commit
CI run: $RunId, attempt $RunAttempt

Download the matching BitKeeper-Setup-$Architecture.exe and
BitKeeper-Portable-$Architecture.zip from this same CI run. Extract the
outer GitHub artifact ZIPs; keep the actual portable ZIP intact.
Place both release files in the extracted validation kit directory.

Use a disposable, known clean Windows 10/11 desktop with no additional
shared compiler runtimes, no existing BitKeeper state, and an ordinary
(non-elevated) account. Do not remove any installed system DLLs.
From that directory in Command Prompt, run:

powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\test-windows-desktop.ps1 -Work .\desktop-trial

Only run scripts and packages from a trusted source; the process-local
execution policy option does not change Windows policy settings. The
SHA-256 manifest detects mismatched package bytes, not publisher identity.
Keep desktop-result.json and desktop-test.log from the new work directory.
A successful strict=1 result is evidence for this desktop and these exact
package bytes, not for untested systems or manual shell integration.
The -Hosted switch is for CI harness testing only and is not clean-host evidence.
"@ | Set-Content -LiteralPath (Join-Path $Output 'README.txt') -Encoding utf8
Write-Host "BK_WINDOWS_DESKTOP_KIT_OK arch=$Architecture commit=$Commit"
