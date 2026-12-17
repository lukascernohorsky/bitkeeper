# SPDX-License-Identifier: Apache-2.0
# Run the actual staged bk.exe, discovered Tcl/Tk and native Tk windows.
param(
    [Parameter(Mandatory=$true)][string]$Stage,
    [Parameter(Mandatory=$true)][string]$Work,
    [ValidateSet('x86_64','i686','aarch64')][string]$Architecture = 'x86_64'
)
$ErrorActionPreference = 'Stop'
$os = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
$expectedOS = if ($Architecture -eq 'aarch64') { 'Arm64' } else { 'X64' }
if ($os -cne $expectedOS) { throw "Expected $expectedOS GUI host for $Architecture, got $os" }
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
. (Join-Path $PSScriptRoot 'windows-pe-machine.ps1')
foreach ($image in @($bk,$wishPath,$tclPath)) { Assert-BkPEMachine -Path $image -Architecture $Architecture }
$tclProbe = Join-Path $Work 'tcl-probe.tcl'
@'
puts [info patchlevel]
puts [info nameofexecutable]
puts [package require Tk]
puts $tcl_platform(pointerSize)
wm withdraw .
exit 0
'@ | Set-Content -LiteralPath $tclProbe -Encoding ascii
$tclOut = @(& $bk tclsh $tclProbe)
if ($LASTEXITCODE -ne 0 -or $tclOut.Count -ne 4 -or $tclOut[0] -cne $tclVersion -or $tclOut[2] -cne $tclVersion -or
    $tclOut[3] -cne $(if ($Architecture -eq 'i686') { '4' } else { '8' }) -or
    [IO.Path]::GetFullPath($tclOut[1]) -ine $tclPath) {
    throw 'bk tclsh did not use the relocated Tcl interpreter'
}

$helpOutput = @(& $bk help -p helptool)
if ($LASTEXITCODE -ne 0 -or !($helpOutput -match '^[ \t]*bk helptool\b') -or
    ($helpOutput -match 'No help for')) {
    throw 'The preview does not have working command help'
}

function Test-GuiWindow {
    param([string[]]$Arguments,[string]$Title,[int]$ExitCode,[switch]$TitlePrefix,
          [string]$Directory = $Work)
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $bk
    $info.WorkingDirectory = $Directory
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

function Invoke-GuiRepoBk {
    param([string[]]$Arguments)
    $out = & $bk @Arguments
    if ($LASTEXITCODE -ne 0) { throw "bk $($Arguments -join ' ') failed with exit $LASTEXITCODE" }
    return $out
}
function Invoke-GuiRepoDriver {
    param([string]$Tool,[string]$Marker)
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $bk
    $info.WorkingDirectory = $repo
    $info.UseShellExecute = $false
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    foreach ($arg in @('tclsh',(Join-Path $PSScriptRoot 'test-gui-repository.tcl'),$Tool,$file,$before,$after)) {
        $info.ArgumentList.Add($arg)
    }
    $process = [Diagnostics.Process]::Start($info)
    try {
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        if (!$process.WaitForExit(45000)) { throw "$Tool repository test timed out" }
        if (!$stdout.Wait(5000) -or !$stderr.Wait(5000)) { throw "$Tool left an output stream open" }
        $stdout.Result | Write-Host
        if ($stderr.Result) { $stderr.Result | Write-Host }
        if ($process.ExitCode -ne 0 -or $stdout.Result -cnotmatch "(?m)^$Marker\s*$") {
            throw "$Tool repository test failed with exit $($process.ExitCode)"
        }
    } finally {
        if (!$process.HasExited) { $process.Kill($true); $null = $process.WaitForExit(5000) }
        $process.Dispose()
    }
}

# One isolated native repo. Only setup and its baseline commit use the CLI.
# Lock and uniq state must not be shared with another BitKeeper installation.
$uniqDir = Join-Path $Work 'uniq'
$null = New-Item -ItemType Directory -Path $uniqDir
$env:_BK_UNIQ_DIR = $uniqDir.Replace('\','/')
$repo = Join-Path $Work 'repository'
$file = 'tracked.txt'
$before = 'native-original-line'
$after = 'native-replacement-line'
Push-Location $Work
try {
    $null = Invoke-GuiRepoBk @('setup','-Fcheckout=get','repository')
    Push-Location $repo
    try {
        $path = Join-Path $repo $file
        [IO.File]::WriteAllText($path,$before+[char]10,[Text.Encoding]::ASCII)
        $null = Invoke-GuiRepoBk @('new','-q',$file)
        $null = Invoke-GuiRepoBk @('commit','-qynative GUI baseline')
        $oldKey = (Invoke-GuiRepoBk @('prs','-hd:KEY:','-r+','ChangeSet')) -join ''
        $oldRevision = (Invoke-GuiRepoBk @('prs','-hd:REV:','-r+',$file)) -join ''
        if (!$oldKey -or !$oldRevision) { throw 'Missing baseline revisions' }
        $null = Invoke-GuiRepoBk @('edit',$file)
        [IO.File]::WriteAllText($path,$after+[char]10,[Text.Encoding]::ASCII)

        Test-GuiWindow -Arguments @('difftool',$file) -Title 'Diff Tool (' -TitlePrefix -ExitCode 0 -Directory $repo
        Invoke-GuiRepoDriver -Tool 'difftool' -Marker 'BK_GUI_REPO_DIFF_OK'
        $unchangedKey = (Invoke-GuiRepoBk @('prs','-hd:KEY:','-r+','ChangeSet')) -join ''
        if ($unchangedKey -cne $oldKey) { throw 'Diff Tool unexpectedly committed a change' }

        Test-GuiWindow -Arguments @('citool') -Title 'Check In Tool' -ExitCode 0 -Directory $repo
        Invoke-GuiRepoDriver -Tool 'citool' -Marker 'BK_GUI_REPO_COMMIT_CONFIRMED'
        $newKey = (Invoke-GuiRepoBk @('prs','-hd:KEY:','-r+','ChangeSet')) -join ''
        $newRevision = (Invoke-GuiRepoBk @('prs','-hd:REV:','-r+',$file)) -join ''
        $comment = (Invoke-GuiRepoBk @('prs','-hd:C:','-r+','ChangeSet')) -join ''
        $fileComment = (Invoke-GuiRepoBk @('prs','-hd:C:','-r+',$file)) -join ''
        $contents = (Invoke-GuiRepoBk @('get','-p','-r+',$file)) -join ''
        if (!$newKey -or $newKey -ceq $oldKey -or !$newRevision -or $newRevision -ceq $oldRevision -or
            $comment -cne 'native GUI changeset' -or $fileComment -cne 'native GUI file revision' -or $contents -cne $after) {
            throw 'Check In Tool did not create the expected changeset and file revision'
        }
        $null = Invoke-GuiRepoBk @('check')
        Write-Host 'BK_WINDOWS_GUI_REPO_OK'
        Write-Host "BK_WINDOWS_GUI_ARCH_OK arch=$Architecture tcltk=$tclVersion os=$os"
    } finally { Pop-Location }
} finally {
    try { $null = & $bk uniq_server --quit } finally { Pop-Location }
}
exit 0
