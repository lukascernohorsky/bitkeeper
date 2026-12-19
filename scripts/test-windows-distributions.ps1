# SPDX-License-Identifier: Apache-2.0
# Sourced by test-windows-setup.ps1 with its isolated process harness.
$standalone = Join-Path $Distribution "BitKeeper-Setup-$Architecture.exe"
$zip = Join-Path $Distribution "BitKeeper-Portable-$Architecture.zip"
Assert-BkPEMachine -Path $standalone -Architecture $Architecture
$trial = (New-Item -ItemType Directory -Path (Join-Path $Work 'Standalone lifecycle')).FullName
$bad = Join-Path $Work 'damaged.exe'
Copy-Item -LiteralPath $standalone -Destination $bad
$file = [IO.File]::Open($bad,'Open','ReadWrite','None')
try {
    $file.Position = $file.Length - 41
    $value = $file.ReadByte()
    $file.Position = $file.Length - 41
    $file.WriteByte($value -bxor 1)
} finally { $file.Dispose() }
Invoke-SetupProcess -Executable $bad -Arguments @('--self-test',$trial) -ExpectedCode 7
if (Test-Path -LiteralPath (Join-Path $trial 'result.txt')) { throw 'Damaged setup executed' }
$usb = (New-Item -ItemType Directory -Path (Join-Path $Work 'USB')).FullName
$first = Join-Path $Work 'First location'
[IO.Compression.ZipFile]::ExtractToDirectory($zip,$first)
$original = Assert-BkPayloadLedger -Root $first -Portable
if ($original.Architecture -cne $Architecture) { throw 'Wrong portable architecture' }
$testScript = Join-Path $PSScriptRoot 'test-windows-clean.tcl'
Invoke-SetupProcess -Executable (Join-Path $first 'runtime\bin\tclsh.exe') -Arguments @($testScript,$standalone,$trial,'--hosted')
if ([IO.File]::ReadAllText("$trial\result.txt").Trim() -cne 'BK_SETUP_GUI_LIFECYCLE_OK') {
    throw 'Single-file GUI lifecycle failed'
}
Write-Host "BK_WINDOWS_STANDALONE_OK arch=$Architecture"

Invoke-SetupProcess -Executable (Join-Path $first 'portable.exe') -Arguments @('--check')
. (Join-Path $PSScriptRoot 'test-windows-portable-repository.ps1')
Test-BkPortableRepository -Root $first -Phase Create
[IO.File]::WriteAllText("$first.data\marker.txt",'persist')
# A child can still be releasing directory handles after the launcher
# signals exit. Retry only Win32 sharing violations, never skip the move.
function Move-BkPortableFolder([string]$From,[string]$To) {
    $timer = [Diagnostics.Stopwatch]::StartNew()
    while ($true) {
        try {
            [IO.Directory]::Move($From,$To)
            Write-Host "Portable move completed after $($timer.ElapsedMilliseconds) ms"
            return
        } catch {
            $cause = $_.Exception.GetBaseException()
            if (($cause.HResult -band 0xffff) -ne 32 -or $timer.Elapsed.TotalSeconds -ge 15) {
                throw
            }
            Start-Sleep -Milliseconds 200
        }
    }
}
Move-BkPortableFolder "$first.data" (Join-Path $usb 'Portable.data')
Move-BkPortableFolder $first (Join-Path $usb 'Portable')
$drive = 90..69 | ForEach-Object { ([char]$_).ToString() + ':' } |
    Where-Object { [IO.DriveInfo]::GetDrives().Name -notcontains "$_\" } | Select-Object -First 1
if (!$drive) { throw 'No free test drive letter' }
$subst = Join-Path $env:SystemRoot 'System32\subst.exe'
& $subst $drive $usb
if ($LASTEXITCODE) { throw 'Cannot map portable test drive' }
try {
    Invoke-SetupProcess -Executable "$drive\Portable\portable.exe" -Arguments @('--check')
    Test-BkPortableRepository -Root "$drive\Portable" -Phase Update
    Write-Host "BK_WINDOWS_DRIVE_CHANGE_OK arch=$Architecture"
    Move-BkPortableFolder (Join-Path $usb 'Portable.data') (Join-Path $usb 'Česká cesta.data')
    Move-BkPortableFolder (Join-Path $usb 'Portable') (Join-Path $usb 'Česká cesta')
    $moved = "$drive\Česká cesta"
    Invoke-SetupProcess -Executable "$moved\portable.exe" -Arguments @('--check')
    Test-BkPortableRepository -Root $moved -Phase Verify
    if ([IO.File]::ReadAllText("$moved.data\marker.txt") -cne 'persist' -or
        [IO.Directory]::Exists("$first.data") -or
        $userPath -cne [Environment]::GetEnvironmentVariable('Path','User') -or
        $ownedBefore -ne (Test-Path -LiteralPath $integrationKey)) {
        throw 'Portable relocation changed integration or lost data'
    }
} finally {
    & $subst $drive /D
    if ($LASTEXITCODE) { throw 'Cannot release portable test drive' }
}
$relocated = Assert-BkPayloadLedger -Root (Join-Path $usb 'Česká cesta') -Portable
if ($relocated.Sha256 -cne $original.Sha256) { throw 'Portable payload changed' }
Write-Host "BK_WINDOWS_PORTABLE_RELOCATION_OK arch=$Architecture"
