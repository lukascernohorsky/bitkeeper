# SPDX-License-Identifier: Apache-2.0
# Run on a real, disposable desktop after a managed installation.
# No registry edits, installer modifications or runtime removal.
param(
    [Parameter(Mandatory)][string]$InstalledRoot,
    [string]$ExpectedTcl,
    [string]$ExpectedWish,
    [string]$ExpectedVersion
)
$ErrorActionPreference = 'Stop'
$InstalledRoot = [IO.Path]::GetFullPath($InstalledRoot)
$bk = Join-Path $InstalledRoot 'bk.exe'
if (!(Test-Path -LiteralPath (Join-Path $InstalledRoot '.bk-installed.json') -PathType Leaf)) {
    throw 'Expected an installed (not portable or unpacked) BitKeeper'
}
$bundledTcl = [IO.Path]::GetFullPath((Join-Path $InstalledRoot 'runtime/bin/tclsh.exe'))
$bundledWish = [IO.Path]::GetFullPath((Join-Path $InstalledRoot 'runtime/bin/wish.exe'))
$bundledVersion = (Get-Content -Raw -LiteralPath (Join-Path $InstalledRoot 'runtime/version.txt')).Trim()
if ($ExpectedTcl -or $ExpectedWish -or $ExpectedVersion) {
    if (!$ExpectedTcl -or !$ExpectedWish -or !$ExpectedVersion) { throw 'Supply all three external-runtime expectations' }
    $ExpectedTcl = [IO.Path]::GetFullPath($ExpectedTcl)
    $ExpectedWish = [IO.Path]::GetFullPath($ExpectedWish)
    $principal = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
    if ($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Use an ordinary non-elevated terminal for the system runtime test'
    }
} else {
    $ExpectedTcl = $bundledTcl
    $ExpectedWish = $bundledWish
    $ExpectedVersion = $bundledVersion
}
$report = Join-Path ([IO.Path]::GetTempPath()) ("bk-runtime-" + [guid]::NewGuid().ToString() + '.tcl')
$savedPortable = $env:BK_PORTABLE
function Assert-Runtime([string]$Tcl,[string]$Wish,[string]$Version,[string]$Case) {
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $bk
    $info.UseShellExecute = $false
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    foreach ($arg in @('tclsh',$report)) { $info.ArgumentList.Add($arg) }
    $child = [Diagnostics.Process]::Start($info)
    try {
        $stdout = $child.StandardOutput.ReadToEndAsync()
        $stderr = $child.StandardError.ReadToEndAsync()
        if (!$child.WaitForExit(45000) -or !$stdout.Wait(5000) -or !$stderr.Wait(5000)) { throw "$Case Tcl timed out" }
        $out = @($stdout.Result.TrimEnd() -split '\r?\n')
        if ($child.ExitCode -ne 0 -or $out.Count -ne 3 -or [IO.Path]::GetFullPath($out[0]) -ine $Tcl -or
            $out[1] -cne $Version -or $out[2] -cne $Version) { throw "$Case selected unexpected Tcl/Tk: $out $($stderr.Result)" }
    } finally {
        if (!$child.HasExited) { $child.Kill($true); $null = $child.WaitForExit(5000) }
        $child.Dispose()
    }
    $title = "BitKeeper runtime $Case $PID"
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $bk
    $info.UseShellExecute = $false
    foreach ($arg in @('msgtool','-T',$title,'Runtime selection test')) { $info.ArgumentList.Add($arg) }
    $child = [Diagnostics.Process]::Start($info)
    $window = $null
    try {
        $timer = [Diagnostics.Stopwatch]::StartNew()
        do {
            if ($child.HasExited) { throw "$Case Wish exited early" }
            foreach ($candidate in [Diagnostics.Process]::GetProcessesByName([IO.Path]::GetFileNameWithoutExtension($Wish))) {
                try {
                    if ($candidate.MainWindowTitle -ceq $title -and $candidate.MainModule.FileName -ieq $Wish) {
                        $window = $candidate
                        break
                    }
                } catch [System.ComponentModel.Win32Exception] {} catch [System.InvalidOperationException] {}
                $candidate.Dispose()
            }
            if (!$window) { Start-Sleep -Milliseconds 150 }
        } while (!$window -and $timer.Elapsed.TotalSeconds -lt 25)
        if (!$window -or !$window.CloseMainWindow() -or !$child.WaitForExit(10000) -or $child.ExitCode -ne 1) {
            throw "$Case did not open and close the expected Wish"
        }
    } finally {
        if (!$child.HasExited) { $child.Kill($true); $null = $child.WaitForExit(5000) }
        if ($window) { $window.Dispose() }
        $child.Dispose()
    }
    Write-Host "BK_WINDOWS_MANAGED_RUNTIME_OK case=$Case version=$Version tcl=$Tcl wish=$Wish"
}
try {
    @'
package require Tk 8.6-
wm withdraw .
puts [info nameofexecutable]
puts [info patchlevel]
puts [package require Tk]
exit 0
'@ | Set-Content -LiteralPath $report -Encoding ascii
    Remove-Item Env:BK_PORTABLE -ErrorAction SilentlyContinue
    Assert-Runtime $ExpectedTcl $ExpectedWish $ExpectedVersion 'managed'
    # Test the explicit bundled-only policy on the same installed copy.
    # This is not a replacement for the separate portable ZIP/launcher test.
    $env:BK_PORTABLE = 'YES'
    Assert-Runtime $bundledTcl $bundledWish $bundledVersion 'portable-policy'
} finally {
    $env:BK_PORTABLE = $savedPortable
    if (Test-Path -LiteralPath $report) { Remove-Item -LiteralPath $report }
}
