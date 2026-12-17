# SPDX-License-Identifier: Apache-2.0
# Run the actual staged bk.exe, discovered Tcl/Tk and native Tk windows.
param(
    [Parameter(Mandatory=$true)][string]$Stage,
    [Parameter(Mandatory=$true)][string]$Work
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$Stage = [IO.Path]::GetFullPath($Stage)
$Work = [IO.Path]::GetFullPath($Work)
if (Test-Path -LiteralPath $Work) { throw "GUI smoke workspace already exists: $Work" }
$null = New-Item -ItemType Directory -Path $Work
# Running after the copy also catches absolute build/stage paths in the runtime.
$relocated = Join-Path $Work 'relocated BitKeeper'
Copy-Item -LiteralPath $Stage -Destination $relocated -Recurse
$homeDir = Join-Path $Work 'home'
$tmp = Join-Path $Work 'temp'
$null = New-Item -ItemType Directory -Path $homeDir,$tmp
Get-ChildItem Env: | Where-Object {
    $_.Name -match '^_?BK_' -or $_.Name -in @('MSYSTEM','MSYS','CYGWIN','SHELL','MAKESHELL',
        'BASH_ENV','TCL_LIBRARY','TCLLIBPATH','TK_LIBRARY')
} | ForEach-Object { Remove-Item -LiteralPath "Env:$($_.Name)" }
$system = Join-Path $env:SystemRoot 'System32'
$env:PATH = "$system;$env:SystemRoot"
$env:ComSpec = Join-Path $system 'cmd.exe'
$env:HOME = $homeDir
$env:BK_TEST_HOME = $homeDir
$env:TEMP = $tmp
$env:TMP = $tmp
$env:BK_NONET = 'YES'
$env:BK_HOST = 'bkci.example.test'
$bk = Join-Path $relocated 'bk.exe'
$wishPath = Join-Path $relocated 'runtime\bin\wish.exe'
$tclPath = Join-Path $relocated 'runtime\bin\tclsh.exe'
$tclVersion = (Get-Content -Raw -LiteralPath (Join-Path $relocated 'runtime\version.txt')).Trim()
$tclProbe = Join-Path $Work 'tcl-probe.tcl'
@'
puts [info patchlevel]
puts [info nameofexecutable]
puts [package require Tk]
wm withdraw .
exit 0
'@ | Set-Content -LiteralPath $tclProbe -Encoding ascii
$tclOut = @(& $bk tclsh $tclProbe)
if ($LASTEXITCODE -ne 0 -or $tclOut.Count -ne 3 -or $tclOut[0] -cne $tclVersion -or $tclOut[2] -cne $tclVersion -or
    [IO.Path]::GetFullPath($tclOut[1]) -ine $tclPath) {
    throw 'bk tclsh did not use the relocated Tcl interpreter'
}

$helpOutput = @(& $bk help -p helptool)
if ($LASTEXITCODE -ne 0 -or !($helpOutput -match '^[ \t]*bk helptool\b') -or
    ($helpOutput -match 'No help for')) {
    throw 'The preview does not have working command help'
}

function Test-GuiWindow {
    param([string[]]$Arguments,[string]$Title,[int]$ExitCode,[switch]$TitlePrefix)
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $bk
    $info.WorkingDirectory = $Work
    $info.UseShellExecute = $false
    foreach ($arg in $Arguments) { $info.ArgumentList.Add($arg) }
    $process = [Diagnostics.Process]::Start($info)
    $wish = $null
    try {
        $elapsed = [Diagnostics.Stopwatch]::StartNew()
        do {
            if ($process.HasExited) { throw "bk $($Arguments[0]) exited early ($($process.ExitCode))" }
            foreach ($candidate in [Diagnostics.Process]::GetProcessesByName('wish')) {
                $recognized = $false
                try {
                    $actual = $candidate.MainWindowTitle
                    $matched = if ($TitlePrefix) {
                        $actual.StartsWith($Title,[StringComparison]::Ordinal)
                    } else { $actual -ceq $Title }
                    $recognized = $candidate.MainWindowHandle -ne [IntPtr]::Zero -and $matched -and
                        $candidate.MainModule.FileName -ieq $wishPath
                } catch [System.ComponentModel.Win32Exception] {
                    # An unrelated process may be inaccessible.
                } catch [System.InvalidOperationException] {
                    # A process may have exited during enumeration.
                }
                if ($recognized) { $wish = $candidate; break }
                $candidate.Dispose()
            }
            if (!$wish) { Start-Sleep -Milliseconds 150 }
        } while (!$wish -and $elapsed.Elapsed.TotalSeconds -lt 25)
        if (!$wish) { throw "The relocated Wish did not show the expected window for $($Arguments[0])" }
        Write-Host "BK_WINDOWS_GUI_WINDOW title=$($wish.MainWindowTitle)"
        if (!$wish.CloseMainWindow() -or !$process.WaitForExit(10000) -or $process.ExitCode -ne $ExitCode) {
            throw "Unexpected exit after closing $($Arguments[0])"
        }
    } finally {
        if (!$process.HasExited) { $process.Kill($true); $null = $process.WaitForExit(5000) }
        if ($wish) { $wish.Dispose() }
        $process.Dispose()
    }
}
$title = "BitKeeper native GUI smoke $PID"
Test-GuiWindow -Arguments @('msgtool','-T',$title,'Native Tcl/Tk message') -Title $title -ExitCode 1
# Help navigates its first real topic during startup and derives the final
# title from that topic, so match the title family used by bkhelp.
Test-GuiWindow -Arguments @('helptool') -Title 'BitKeeper help -- ' -TitlePrefix -ExitCode 0
Write-Host "BK_WINDOWS_NATIVE_GUI_OK tcltk=$tclVersion"
