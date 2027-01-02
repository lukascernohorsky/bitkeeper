# SPDX-License-Identifier: Apache-2.0
# Run the actual staged bk.exe, discovered Tcl/Tk and native Tk windows.
param(
    [Parameter(Mandatory=$true)][string]$Stage,
    [Parameter(Mandatory=$true)][string]$Work,
    [Parameter(Mandatory=$true)][string]$Tracer,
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
. (Join-Path $PSScriptRoot 'windows-notices.ps1')
Assert-BkNoticeLedger -Stage $relocated -Gui
. (Join-Path $PSScriptRoot 'windows-native-layout.ps1')
Assert-BkNativeWindowsLayout -Stage $relocated
. (Join-Path $PSScriptRoot 'windows-gui-imports.ps1')
Assert-BkGuiImportLedger -Stage $relocated -Architecture $Architecture
# Keep Windows inbox libraries distinct from redistributable DLLs.
foreach ($fixture in @(
    @{ Name='msvcrt.dll'; Provider='windows-system' },
    @{ Name='msvcp_win.dll'; Provider='windows-system' },
    @{ Name='api-ms-win-crt-runtime-l1-1-0.dll'; Provider='api-set-contract' },
    @{ Name='zlib1.dll'; Provider='private' }
)) {
    if ((Get-BkGuiImportProvider -Name $fixture.Name -Private @{ 'zlib1.dll'='runtime/bin/zlib1.dll' }) -cne $fixture.Provider) {
        throw "Wrong GUI import provider for $($fixture.Name)"
    }
}
foreach ($name in @('vcruntime140.dll','vcruntime140_1.dll','msvcp140_1.dll','concrt140.dll','msys-2.0.dll','cygwin1.dll','libgcc_s_seh-1.dll','msvcr120.dll','libtommath.dll')) {
    $rejected = $false
    try { $null = Get-BkGuiImportProvider -Name $name -Private @{} } catch { $rejected = $true }
    if (!$rejected) { throw "Forbidden or missing private import accepted: $name" }
}
$importLedger = Join-Path $relocated 'gui-imports.tsv'
$importBytes = [IO.File]::ReadAllBytes($importLedger)
try {
    [IO.File]::AppendAllText($importLedger,"tampered import ledger",[Text.Encoding]::ASCII)
    $rejected = $false
    try { Assert-BkGuiImportLedger -Stage $relocated -Architecture $Architecture } catch {
        if ($_.Exception.Message -cne 'GUI import ledger differs from delivered images') { throw }
        $rejected = $true
    }
    if (!$rejected) { throw 'Altered GUI import ledger accepted' }
} finally { [IO.File]::WriteAllBytes($importLedger,$importBytes) }
Assert-BkGuiImportLedger -Stage $relocated -Architecture $Architecture
Write-Host 'BK_WINDOWS_GUI_IMPORT_FIXTURES_OK'
# Exercise the validator on real distributed bytes. Restore the exact file
# before continuing with the existing GUI and loader tests.
$notice = Join-Path $relocated 'licenses\static\lz4\lib_LICENSE'
$original = [IO.File]::ReadAllBytes($notice)
try {
    [IO.File]::AppendAllText($notice,'notice tampering fixture',[Text.Encoding]::ASCII)
    $rejected = $false
    try { Assert-BkNoticeLedger -Stage $relocated -Gui } catch {
        if ($_.Exception.Message -cne 'Distribution notice ledger differs from delivered files') { throw }
        $rejected = $true
    }
    if (!$rejected) { throw 'Altered distribution notice was accepted' }
    Remove-Item -LiteralPath $notice
    $rejected = $false
    try { Assert-BkNoticeLedger -Stage $relocated -Gui } catch {
        if ($_.Exception.Message -notlike 'Missing or empty distribution notice:*') { throw }
        $rejected = $true
    }
    if (!$rejected) { throw 'Missing distribution notice was accepted' }
} finally {
    [IO.File]::WriteAllBytes($notice,$original)
}
Assert-BkNoticeLedger -Stage $relocated -Gui
Write-Host 'BK_WINDOWS_NOTICE_FIXTURES_OK'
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
$Tracer = [IO.Path]::GetFullPath($Tracer)
if (!(Test-Path -LiteralPath $Tracer -PathType Leaf)) { throw "Missing runtime collector: $Tracer" }
$runtimeReport = Join-Path $Work 'gui-runtime-modules.tsv'
$serverReport = Join-Path $Work 'gui-uniq-server.tsv'
$auditRuntime = Join-Path $PSScriptRoot 'audit-windows-runtime.ps1'
$wishPath = Join-Path $relocated 'runtime\bin\wish.exe'
$tclPath = Join-Path $relocated 'runtime\bin\tclsh.exe'
$tclVersion = (Get-Content -Raw -LiteralPath (Join-Path $relocated 'runtime\version.txt')).Trim()
. (Join-Path $PSScriptRoot 'windows-tcl-deps.ps1')
Assert-BkTclSourceDeps -Runtime (Join-Path $relocated 'runtime')
. (Join-Path $PSScriptRoot 'windows-pe-machine.ps1')
foreach ($image in @($bk,$wishPath,$tclPath)) { Assert-BkPEMachine -Path $image -Architecture $Architecture }
$tclProbe = Join-Path $Work 'tcl-probe.tcl'
@'
foreach variable {PATH BK_OLDPATH} {
    if {![info exists env($variable)]} {error "missing $variable"}
    foreach entry [split [string map [list [format %c 92] /] $env($variable)] {;}] {
        if {[string match -nocase */gnu/bin [string trimright $entry /]]} {
            error "legacy GNU tools injected into $variable: $entry"
        }
    }
}
puts [info patchlevel]
puts [info nameofexecutable]
puts [package require Tk]
puts $tcl_platform(pointerSize)
wm withdraw .
exit 0
'@ | Set-Content -LiteralPath $tclProbe -Encoding ascii
# An unpacked package must ignore external interpreter overrides.
$savedOverride = $env:BK_TCLSH
try {
    $env:BK_TCLSH = Join-Path $Work 'missing external Tcl.exe'
    $tclOut = @(& $Tracer $runtimeReport $bk tclsh $tclProbe)
} finally { $env:BK_TCLSH = $savedOverride }
if ($LASTEXITCODE -ne 0 -or $tclOut.Count -ne 4 -or $tclOut[0] -cne $tclVersion -or $tclOut[2] -cne $tclVersion -or
    $tclOut[3] -cne $(if ($Architecture -eq 'i686') { '4' } else { '8' }) -or
    [IO.Path]::GetFullPath($tclOut[1]) -ine $tclPath) {
    throw 'bk tclsh did not use the relocated Tcl interpreter'
}

$dependencyOut = @(& $Tracer $runtimeReport $bk tclsh (Join-Path $PSScriptRoot 'check-tcl-native-deps.tcl'))
if ($LASTEXITCODE -ne 0 -or ($dependencyOut -join '') -cne 'BK_TCL_NATIVE_DEPS_OK') {
    throw 'Relocated Tcl compression or bignum regression failed'
}
Write-Host $dependencyOut
$helpOutput = @(& $Tracer $runtimeReport $bk help -p helptool)
if ($LASTEXITCODE -ne 0 -or !($helpOutput -match '^[ \t]*bk helptool\b') -or
    ($helpOutput -match 'No help for')) {
    throw 'The preview does not have working command help'
}

function Test-GuiWindow {
    param([string[]]$Arguments,[string]$Title,[int]$ExitCode,[switch]$TitlePrefix,
          [string]$Directory = $Work)
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $Tracer
    $info.WorkingDirectory = $Directory
    $info.UseShellExecute = $false
    foreach ($arg in @($runtimeReport,$bk) + $Arguments) { $info.ArgumentList.Add($arg) }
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
# Native startup before any repository exists; unlike the ordinary Unix
# terminal invocation, Windows presents a visible, closeable error window.
$outside = Join-Path $Work 'outside repository'
$null = New-Item -ItemType Directory -Path $outside
Remove-Item Env:BK_REGRESSION -ErrorAction SilentlyContinue
Remove-Item Env:BK_GUI_LEVEL -ErrorAction SilentlyContinue
Test-GuiWindow -Arguments @('citool') -Title 'BitKeeper Error' -ExitCode 1 -Directory $outside
if (Test-Path -LiteralPath (Join-Path $outside 'BitKeeper')) { throw 'Citool initialized a repository unexpectedly' }
Write-Host 'BK_WINDOWS_CITOOL_OUTSIDE_OK'
Write-Host "BK_WINDOWS_NATIVE_GUI_OK tcltk=$tclVersion"

function Invoke-GuiRepoBk {
    param([string[]]$Arguments)
    $out = & $Tracer $runtimeReport $bk @Arguments
    if ($LASTEXITCODE -ne 0) { throw "bk $($Arguments -join ' ') failed with exit $LASTEXITCODE" }
    return $out
}
function Invoke-GuiRepoDriver {
    param([string]$Tool,[string]$Marker,[string]$Driver = 'test-gui-repository.tcl')
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $Tracer
    $info.WorkingDirectory = $repo
    $info.UseShellExecute = $false
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    foreach ($arg in @($runtimeReport,$bk,'tclsh',(Join-Path $PSScriptRoot $Driver),$Tool,$file,$before,$after)) {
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
$ready = $false
$completed = $false
$server = $null
Push-Location $Work
try {
    $listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
    try {
        $listener.Start(1)
        $port = $listener.LocalEndpoint.Port
        $accept = $listener.AcceptTcpClientAsync()
        $start = [Diagnostics.ProcessStartInfo]::new()
        $start.FileName = $Tracer
        $start.WorkingDirectory = $Work
        $start.UseShellExecute = $false
        $start.Environment['BK_RUNTIME_TRACE_TIMEOUT_MS'] = '440000'
        foreach ($arg in @($serverReport,$bk,'uniq_server','--idle=120',"--startsock=$port")) {
            $start.ArgumentList.Add($arg)
        }
        $server = [Diagnostics.Process]::Start($start)
        if (!$accept.Wait(20000)) { throw 'Traced uniq_server readiness connection timed out' }
        $client = $accept.Result
        try {
            $reader = [IO.StreamReader]::new($client.GetStream())
            $handshake = $reader.ReadLineAsync()
            if (!$handshake.Wait(5000) -or $handshake.Result -cnotlike 'OK-daemon started in *') {
                throw 'Traced uniq_server did not acknowledge a fresh ready instance'
            }
            $ready = $true
            Write-Host 'BK_WINDOWS_TRACED_UNIQ_READY'
        } finally { $client.Dispose() }
    } finally { $listener.Stop() }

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
        # Classify every staged GUI entry point. A new tool needs an explicit test.
        $interactive = @('msgtool','helptool','difftool','citool')
        $functional = @('outputtool','revtool','csettool')
        $loadOnly = @('bugform','supportform','fmtool','fm3tool','renametool','setuptool','installtool')
        $tools = @(Get-ChildItem -LiteralPath (Join-Path $relocated 'gui/lib') -File |
            Where-Object Name -cne 'registry.tcl' | ForEach-Object Name)
        $delta = Compare-Object -ReferenceObject ($interactive + $functional + $loadOnly) -DifferenceObject $tools -CaseSensitive
        if ($delta) { throw "GUI tool classification mismatch: $delta" }
        $failedTools = @()
        foreach ($tool in ($functional + $loadOnly)) {
            try {
                Invoke-GuiRepoDriver -Tool $tool -Marker "BK_GUI_TOOL_OK $tool" -Driver 'test-windows-tools.tcl'
            } catch {
                $failedTools += $tool
                Write-Warning "$tool failed: $_"
            }
        }
        if ($failedTools) { throw "Failed GUI tools: $failedTools" }
        $tip = (Invoke-GuiRepoBk @('prs','-hd:KEY:','-r+','ChangeSet')) -join ''
        if ($tip -cne $newKey) {
            throw 'GUI inspection changed the repository tip'
        }
        Write-Host "BK_WINDOWS_GUI_COVERAGE_OK arch=$Architecture windows=7 load_only=7"
        $null = Invoke-GuiRepoBk @('check')
        Write-Host 'BK_WINDOWS_GUI_REPO_OK'
        Write-Host "BK_WINDOWS_GUI_ARCH_OK arch=$Architecture tcltk=$tclVersion os=$os"
    } finally { Pop-Location }
    $completed = $true
} finally {
    try {
        if ($server -and $ready -and !$server.HasExited) {
            $ack = @(Invoke-GuiRepoBk @('uniq_server','--quit'))
            if ($ack -cnotcontains 'uniq_server stopped' -or !$server.WaitForExit(15000)) {
                throw 'Traced uniq_server did not acknowledge and finish shutdown'
            }
            # info_server_main returns the last select() count after an
            # acknowledged shutdown; one ready socket is normal.
            if ($server.ExitCode -notin @(0,1)) { throw "uniq_server trace exited $($server.ExitCode)" }
            Write-Host 'BK_WINDOWS_TRACED_UNIQ_STOPPED'
        } elseif ($completed) {
            throw 'Traced uniq_server exited before the shutdown request'
        }
    } catch {
        if ($completed) { throw }
        Write-Warning "Cleanup after failed regression: $_"
    } finally {
        if ($server) {
            if (!$server.HasExited) {
                # Kill only the collector we started. Windows terminates its
                # debuggees on debugger exit if a graceful stop failed.
                $server.Kill()
                $null = $server.WaitForExit(5000)
            }
            $server.Dispose()
        }
        Remove-Item Env:_BK_UNIQ_DIR
        Pop-Location
    }
}
& $auditRuntime -Report $serverReport -Executable $bk
& $auditRuntime -Report $runtimeReport -Executable $bk -GuiStage $relocated
# Require both shells and the main Tcl/Tk DLLs to have actually loaded, not
# just been present in the preview. Check exact resolved paths.
$tracePaths = @(Get-Content -LiteralPath $runtimeReport -Encoding utf8 | ForEach-Object {
    $path = ($_ -split "\t",3)[2]
    if ($path.StartsWith('\\?\',[StringComparison]::Ordinal)) { $path = $path.Substring(4) }
    $path
})
foreach ($path in @($tclPath,$wishPath)) {
    if ($tracePaths -inotcontains $path) { throw "GUI trace did not observe staged shell $path" }
}
$runtimeBin = Split-Path -Parent $tclPath
foreach ($dll in Get-ChildItem -LiteralPath $runtimeBin -File -Filter '*.dll') {
    if (($dll.Name -match '^(tcl[0-9]|tk[0-9])' -or $dll.Name -in @('zlib1.dll','libtommath.dll')) -and
        $tracePaths -inotcontains $dll.FullName) {
        throw "GUI trace did not observe Tcl/Tk core $($dll.Name)"
    }
}
# Negative fixture: exact same name outside the staged tree must fail.
$badReport = Join-Path $Work 'gui-runtime-negative.tsv'
Copy-Item -LiteralPath $runtimeReport -Destination $badReport
Add-Content -LiteralPath $badReport -Encoding utf8 -Value ("1" + [char]9 + "dll" + [char]9 + (Join-Path $Work 'zlib1.dll'))
$rejected = $false
try {
    & $auditRuntime -Report $badReport -Executable $bk -GuiStage $relocated
} catch {
    if ($_.Exception.Message -notmatch 'Runtime module policy rejected: unexpected dll image: .*zlib1\.dll') { throw }
    $rejected = $true
}
if (!$rejected) { throw 'GUI audit accepted zlib outside its private runtime' }
Write-Host "BK_WINDOWS_GUI_RUNTIME_OK arch=$Architecture"
exit 0
