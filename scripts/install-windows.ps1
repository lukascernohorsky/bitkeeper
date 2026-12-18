# SPDX-License-Identifier: Apache-2.0
# BitKeeper native Windows per-user package installer (preview).
# Run with PowerShell 7 from an extracted, trusted GUI archive.
[CmdletBinding()]
param(
    [ValidateSet('Install','Update','Uninstall')][string]$Action = 'Install',
    [string]$Destination
)
$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -lt 7 -or !$IsWindows) {
    throw 'Use native PowerShell 7 on Windows.'
}
. (Join-Path $PSScriptRoot 'installer/windows-payload.ps1')
if (!$Destination) {
    if (!$env:LOCALAPPDATA) { throw 'LOCALAPPDATA is not set' }
    $Destination = Join-Path $env:LOCALAPPDATA 'BitKeeper'
}
$Destination = [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetFullPath($Destination))
if ($Destination -eq [IO.Path]::GetPathRoot($Destination)) { throw 'Cannot manage a drive root' }
$parent = Get-BkSafeDirectory ([IO.Path]::GetDirectoryName($Destination))
$leaf = [IO.Path]::GetFileName($Destination)
if (!$leaf -or $leaf.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or
    $leaf.EndsWith('.') -or $leaf.EndsWith(' ') -or
    $leaf -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)') {
    throw 'Invalid installation directory name'
}
$Destination = Join-Path $parent $leaf
$source = Get-BkSafeDirectory $PSScriptRoot

function Test-BkSameOrChild {
    param([string]$Path,[string]$Base)
    return $Path.Equals($Base,[StringComparison]::OrdinalIgnoreCase) -or
        $Path.StartsWith($Base.TrimEnd('\')+'\',[StringComparison]::OrdinalIgnoreCase)
}

if ($Action -ne 'Uninstall' -and ((Test-BkSameOrChild $source $Destination) -or
    (Test-BkSameOrChild $Destination $source))) {
    throw 'The extracted archive and installation must not overlap.'
}
# Serialize operations while the process is alive. Never silently remove a
# pre-existing lock; after an interruption the user must inspect recovery data.
$lockPath = $Destination + '.bk-install.lock'
$lock = [IO.File]::Open($lockPath,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
$nonce = [Guid]::NewGuid().ToString('N')
$new = $Destination + '.bk-new-' + $nonce
$old = $Destination + '.bk-old-' + $nonce
$createdNew = $false
$movedOld = $false
$published = $false
try {
    $existing = Test-Path -LiteralPath $Destination
    if ($Action -eq 'Install' -and $existing) { throw 'Destination already exists; use Update for a managed installation.' }
    if ($Action -ne 'Install') {
        if (!$existing) { throw 'No managed installation at the destination.' }
        $previous = Assert-BkPayloadLedger -Root $Destination -Installed
    }
    if ($Action -ne 'Uninstall') {
        $package = Assert-BkPayloadLedger -Root $source
        if ($Action -eq 'Update' -and $previous.Architecture -cne $package.Architecture) {
            throw 'Architecture changes require a separate installation.'
        }
        . (Join-Path $PSScriptRoot 'installer/windows-prerequisite.ps1')
        foreach ($image in @('bk.exe','runtime/bin/tclsh.exe','runtime/bin/wish.exe')) {
            Assert-BkPEMachine -Path (Join-Path $source $image) -Architecture $package.Architecture
        }
        $runtime = Get-BkWindowsRuntimeState -Architecture $package.Architecture
        if (!$runtime.Present) { throw "Install the Microsoft VC v14 Redistributable from $($runtime.OfficialUrl) first." }
        if (Test-Path -LiteralPath $new) { throw 'Unexpected staging path collision' }
        $null = [IO.Directory]::CreateDirectory($new)
        $createdNew = $true
        foreach ($entry in Get-BkPayloadEntries $source) {
            $relative = [IO.Path]::GetRelativePath($source,$entry.FullName)
            $target = Join-Path $new $relative
            if ($entry.PSIsContainer) {
                $null = [IO.Directory]::CreateDirectory($target)
            } else {
                $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
                [IO.File]::Copy($entry.FullName,$target,$false)
            }
        }
        $copied = Assert-BkPayloadLedger -Root $new
        if ($copied.Sha256 -cne $package.Sha256) { throw 'Source payload changed during copying.' }
        $probe = Invoke-BkWindowsTclPrerequisiteProbe -Stage $new -Architecture $package.Architecture
        if (!$probe.Ready) { throw "Staged Tcl loader failed: $($probe.ExitCode) $($probe.ErrorOutput)" }
        $receipt = [ordered]@{
            format='BK-WINDOWS-INSTALL-1'
            architecture=$package.Architecture
            payloadSha256=$package.Sha256
        }
        [IO.File]::WriteAllText((Join-Path $new $script:BkReceiptName),($receipt | ConvertTo-Json -Compress),
            [Text.UTF8Encoding]::new($false))
        $null = Assert-BkPayloadLedger -Root $new -Installed
    }
    # Revalidate existing contents immediately before changing its name.
    # Do not overwrite or delete any user-added or modified path.
    if ($Action -ne 'Install') {
        $checked = Assert-BkPayloadLedger -Root $Destination -Installed
        if ($checked.Sha256 -cne $previous.Sha256) { throw 'Installation changed during the operation.' }
        [IO.Directory]::Move($Destination,$old)
        $movedOld = $true
    }
    if ($Action -ne 'Uninstall') {
        [IO.Directory]::Move($new,$Destination)
        $createdNew = $false
    }
    $published = $true
    Write-Host "BK_WINDOWS_INSTALL_OK action=$Action destination=$Destination"
} catch {
    if ($movedOld -and !$published) {
        # The previous tree stays intact if publication or rollback fails.
        try {
            [IO.Directory]::Move($old,$Destination)
            $movedOld = $false
        } catch { Write-Warning "Rollback failed; restore the previous installation from $old manually." }
    }
    throw
} finally {
    try {
        if ($createdNew -and (Test-Path -LiteralPath $new)) {
            # No recursive traversal of any reparse point in a scratch tree.
            $null = @(Get-BkPayloadEntries $new)
            Remove-Item -LiteralPath $new -Force -Recurse
        }
        if ($published -and $movedOld) {
            try {
                $null = Assert-BkPayloadLedger -Root $old -Installed
                Remove-Item -LiteralPath $old -Force -Recurse
            } catch {
                Write-Warning "Could not remove previous installation; inspect $old before removing it: $_"
            }
        }
    } finally {
        $lock.Dispose()
        Remove-Item -LiteralPath $lockPath -Force
    }
}
