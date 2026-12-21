# SPDX-License-Identifier: Apache-2.0
# Independent lifecycle test against the actual downloaded GUI archive.
param(
    [Parameter(Mandatory=$true)][string]$Stage,
    [Parameter(Mandatory=$true)][string]$Work,
    [ValidateSet('x86_64','i686','aarch64')][string]$Architecture
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'windows-payload.ps1')
$Stage = Get-BkSafeDirectory $Stage
$Work = [IO.Path]::GetFullPath($Work)
if (Test-Path -LiteralPath $Work) { throw 'Installer test workspace already exists' }
$null = New-Item -ItemType Directory -Path $Work
$original = Assert-BkPayloadLedger -Root $Stage
if ($original.Architecture -cne $Architecture) { throw 'Wrong architecture in downloaded payload' }
$installer = Join-Path $Stage 'install.tcl'
$destination = Join-Path $Work 'installed BitKeeper'
$oldPath = $env:PATH
function Invoke-TclInstall {
    param([string]$Script,[string]$Action = 'Install',[string]$Destination)
    $shell = Join-Path (Split-Path -Parent $Script) 'runtime/bin/tclsh.exe'
    $result = @(& $shell $Script -Action $Action -Destination $Destination 2>&1)
    $code = $LASTEXITCODE
    if ($code -ne 0) { throw ($result -join [Environment]::NewLine) }
    if (!$result.Count -or $result[0] -cne "BK_WINDOWS_INSTALL_OK action=$Action destination=$($Destination.Replace('\','/'))") {
        throw "Incorrect Tcl transaction result: $result"
    }
    Write-Host ($result[0])
}
function Assert-Rejected {
    param([scriptblock]$Operation,[string]$Expected)
    try { & $Operation } catch {
        if ($_.Exception.Message -notlike $Expected) { throw }
        return
    }
    throw "Installer accepted an invalid operation: $Expected"
}
function Assert-Installation {
    param([string]$Digest)
    $state = Assert-BkPayloadLedger -Root $destination -Installed
    if ($state.Sha256 -cne $Digest -or $state.Architecture -cne $Architecture) {
        throw 'Installed payload does not match expected package'
    }
}
# Exercise PATH ownership without changing the user profile.
$pathHarness = Join-Path $PSScriptRoot 'test-windows-path.tcl'
$integrationScript = Join-Path $Stage 'installer/integration.tcl'
& (Join-Path $Stage 'runtime/bin/tclsh.exe') $pathHarness $integrationScript
if ($LASTEXITCODE -ne 0) { throw 'Windows integration ownership test failed' }

# Existing unmanaged destination must never be treated as ours.
$null = New-Item -ItemType Directory -Path $destination
$sentinel = Join-Path $destination 'user.txt'
[IO.File]::WriteAllText($sentinel,'user-owned')
Assert-Rejected { Invoke-TclInstall $installer -Destination $destination } 'Destination already exists*'
Assert-Rejected { Invoke-TclInstall $installer -Action Uninstall -Destination $destination } '*payload.tsv*'
if ([IO.File]::ReadAllText($sentinel) -cne 'user-owned') { throw 'Unmanaged data was changed' }
Remove-Item -LiteralPath $sentinel
Remove-Item -LiteralPath $destination

Invoke-TclInstall $installer -Destination $destination
Assert-Installation $original.Sha256
$bk = Join-Path $destination 'bk.exe'
Push-Location $Work
try {
    $version = @(& $bk version)
    if ($LASTEXITCODE -ne 0 -or !$version.Count) { throw 'Installed bk version failed' }
    # Exercise the actual probe in both interpreters on every architecture.
    $probe = Join-Path $destination 'installer/runtime-probe.tcl'
    $width = if ($Architecture -eq 'i686') { '4' } else { '8' }
    foreach ($exe in 'tclsh.exe','wish.exe') {
        $info = [Diagnostics.ProcessStartInfo]::new()
        $info.FileName = Join-Path $destination "runtime/bin/$exe"
        $info.UseShellExecute = $false
        $info.ArgumentList.Add($probe)
        $info.ArgumentList.Add($width)
        $child = [Diagnostics.Process]::Start($info)
        try {
            if (!$child.WaitForExit(10000)) { throw "$exe probe timed out" }
            if ($child.ExitCode -ne 10901) { throw "$exe failed runtime probe with $($child.ExitCode)" }
        } finally {
            if (!$child.HasExited) { $child.Kill($true) }
            $child.Dispose()
        }
    }
    $report = Join-Path $Work 'runtime selection.tcl'
    @'
puts [info nameofexecutable]
puts [info patchlevel]
puts [package require Tk 8.6-]
exit 0
'@ | Set-Content -LiteralPath $report -Encoding ascii
    $selected = @(& $bk tclsh $report)
    if ($LASTEXITCODE -ne 0 -or $selected.Count -ne 3 -or
        [version]$selected[1] -lt [version]'8.6' -or [version]$selected[2] -lt [version]'8.6') {
        throw "Installed runtime selection failed: $selected"
    }
    Write-Host "BK_WINDOWS_RUNTIME_SELECTION_OK $selected"
} finally { Pop-Location }

# Model a second release with different package bytes and a newly generated
# ledger (never change the original downloaded artifact).
$update = Join-Path $Work 'update source'
Copy-Item -LiteralPath $Stage -Destination $update -Recurse -Force
$updateInstaller = Join-Path $update 'install.tcl'
$note = Join-Path $update 'WINDOWS.md'
[IO.File]::AppendAllText($note,"`r`nInstaller update regression fixture.`r`n")
Assert-Rejected { Invoke-TclInstall $updateInstaller -Action Update -Destination $destination } 'Payload inventory differs*'
Assert-Installation $original.Sha256
Remove-Item -LiteralPath (Join-Path $update 'payload.tsv')
Write-BkPayloadLedger -Root $update -Architecture $Architecture
$replacement = Assert-BkPayloadLedger -Root $update
if ($replacement.Sha256 -ceq $original.Sha256) { throw 'Update fixture did not change the payload' }
# A different architecture cannot be installed over the managed package.
$ledger = Join-Path $update 'payload.tsv'
$ledgerBytes = [IO.File]::ReadAllBytes($ledger)
$other = if ($Architecture -eq 'i686') { 'x86_64' } else { 'i686' }
try {
    $lines = [IO.File]::ReadAllLines($ledger)
    $lines[0] = "BK-WINDOWS-PAYLOAD`t1`t$other"
    [IO.File]::WriteAllLines($ledger,$lines,[Text.UTF8Encoding]::new($false))
    Assert-Rejected { Invoke-TclInstall $updateInstaller -Action Update -Destination $destination } 'Architecture changes require*'
} finally { [IO.File]::WriteAllBytes($ledger,$ledgerBytes) }
Assert-Installation $original.Sha256


# Extra and modified files must block both update and uninstall.
[IO.File]::WriteAllText($sentinel,'keep this')
Assert-Rejected { Invoke-TclInstall $updateInstaller -Action Update -Destination $destination } 'Payload inventory differs*'
Assert-Rejected { Invoke-TclInstall $installer -Action Uninstall -Destination $destination } 'Payload inventory differs*'
if ([IO.File]::ReadAllText($sentinel) -cne 'keep this') { throw 'User-added file was changed' }
Remove-Item -LiteralPath $sentinel
$extraDir = Join-Path $destination 'personal empty directory'
$null = New-Item -ItemType Directory -Path $extraDir
try {
    Assert-Rejected { Invoke-TclInstall $installer -Action Uninstall -Destination $destination } 'Payload inventory differs*'
} finally { Remove-Item -LiteralPath $extraDir }
$installedNote = Join-Path $destination 'WINDOWS.md'
$bytes = [IO.File]::ReadAllBytes($installedNote)
try {
    [IO.File]::AppendAllText($installedNote,'user modification')
    Assert-Rejected { Invoke-TclInstall $updateInstaller -Action Update -Destination $destination } 'Payload inventory differs*'
    Assert-Rejected { Invoke-TclInstall $installer -Action Uninstall -Destination $destination } 'Payload inventory differs*'
    if (![IO.File]::ReadAllText($installedNote).EndsWith('user modification')) { throw 'Modified file overwritten' }
} finally { [IO.File]::WriteAllBytes($installedNote,$bytes) }
Assert-Installation $original.Sha256
try {
    Remove-Item -LiteralPath $installedNote
    Assert-Rejected { Invoke-TclInstall $installer -Action Uninstall -Destination $destination } 'Payload inventory differs*'
} finally { [IO.File]::WriteAllBytes($installedNote,$bytes) }
$receipt = Join-Path $destination '.bk-installed.json'
$receiptBytes = [IO.File]::ReadAllBytes($receipt)
try {
    [IO.File]::WriteAllText($receipt,'{}')
    Assert-Rejected { Invoke-TclInstall $installer -Action Uninstall -Destination $destination } 'Installation receipt does not match*'
} finally { [IO.File]::WriteAllBytes($receipt,$receiptBytes) }
Assert-Installation $original.Sha256

# A junction inside the installed tree is not traversed or removed.
$outside = Join-Path $Work 'outside'
$null = New-Item -ItemType Directory -Path $outside
$outsideFile = Join-Path $outside 'preserve.txt'
[IO.File]::WriteAllText($outsideFile,'outside')
$junction = Join-Path $destination 'foreign-junction'
$null = New-Item -ItemType Junction -Path $junction -Target $outside
try {
    Assert-Rejected { Invoke-TclInstall $installer -Action Uninstall -Destination $destination } 'Reparse point is not supported*'
    if ([IO.File]::ReadAllText($outsideFile) -cne 'outside') { throw 'Junction target was changed' }
} finally { [IO.Directory]::Delete($junction) }

# A lock owned by another operation must not be deleted or bypassed.
$lockPath = $destination + '.bk-install.lock'
[IO.File]::WriteAllText($lockPath,'foreign lock')
try {
    $rejected = $false
    try { Invoke-TclInstall $updateInstaller -Action Update -Destination $destination } catch { $rejected = $true }
    if (!$rejected -or [IO.File]::ReadAllText($lockPath) -cne 'foreign lock') {
        throw 'Concurrent-operation lock was not respected'
    }
} finally { Remove-Item -LiteralPath $lockPath }
Assert-Installation $original.Sha256

# Exercise failures after the staged update has reached the real path.
$rollback = Join-Path $PSScriptRoot 'test-windows-rollback.tcl'
$runtime = Join-Path $update 'runtime/bin/tclsh.exe'
foreach ($mode in 'activation','changed-backup') {
    $result = @(& $runtime $rollback $updateInstaller $destination $mode)
    if ($LASTEXITCODE -ne 0 -or $result -cnotcontains "BK_WINDOWS_ROLLBACK_OK mode=$mode") {
        throw "Rollback fixture failed: $mode"
    }
    Write-Host "BK_WINDOWS_ROLLBACK_OK mode=$mode arch=$Architecture"
    $failed = @(Get-ChildItem -LiteralPath $Work -Directory -Filter 'installed BitKeeper.bk-failed-*')
    $old = @(Get-ChildItem -LiteralPath $Work -Directory -Filter 'installed BitKeeper.bk-old-*')
    if ($mode -eq 'activation') {
        Assert-Installation $original.Sha256
        if ($failed.Count -ne 1 -or $old.Count -or
            (Assert-BkPayloadLedger -Root $failed[0].FullName -Installed).Sha256 -cne $replacement.Sha256) {
            throw 'Unexpected failed update inventory'
        }
        Remove-Item -LiteralPath $failed[0].FullName -Recurse -Force
    } else {
        Assert-Installation $replacement.Sha256
        if ($old.Count -ne 1 -or $failed.Count) { throw 'Expected a retained backup' }
        # Remove only the injected fixture, then validate both trees before resetting.
        Remove-Item -LiteralPath (Join-Path $old[0].FullName 'preserve.txt')
        if ((Assert-BkPayloadLedger -Root $old[0].FullName -Installed).Sha256 -cne $original.Sha256) {
            throw 'Previous installation changed'
        }
        Remove-Item -LiteralPath $destination -Recurse -Force
        [IO.Directory]::Move($old[0].FullName,$destination)
        Assert-Installation $original.Sha256
    }
}

Invoke-TclInstall $updateInstaller -Action Update -Destination $destination
Assert-Installation $replacement.Sha256
Invoke-TclInstall $installer -Action Uninstall -Destination $destination
if (Test-Path -LiteralPath $destination) { throw 'Managed installation was not removed' }
if (Get-ChildItem -LiteralPath $Work -Force | Where-Object { $_.Name -like 'installed BitKeeper.bk-*' }) {
    throw 'Installer left transaction files after successful operations'
}
if ($env:PATH -cne $oldPath) { throw 'Installer changed PATH' }
$checkSource = Assert-BkPayloadLedger -Root $Stage
if ($checkSource.Sha256 -cne $original.Sha256) { throw 'Source package changed' }
Write-Host "BK_WINDOWS_INSTALL_LIFECYCLE_OK arch=$Architecture files=$($original.FileCount)"
