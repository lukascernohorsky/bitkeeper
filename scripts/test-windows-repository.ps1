# SPDX-License-Identifier: Apache-2.0
# Test an actual staged native executable, not the build tree or an installed bk.
param(
    [Parameter(Mandatory=$true)][string]$Artifact,
    [Parameter(Mandatory=$true)][string]$Work,
    [string]$RuntimeReport,
    [string]$StaticReport,
    [ValidateSet('x86_64','i686','aarch64')][string]$Architecture = 'x86_64'
)
$ErrorActionPreference = 'Stop'
# Exit statuses are checked below, including the fixture's intentional 23.
$PSNativeCommandUseErrorActionPreference = $false
$osArch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
$expectedOS = if ($Architecture -eq 'aarch64') { 'Arm64' } else { 'X64' }
if ($osArch -cne $expectedOS) { throw "Expected $expectedOS OS for $Architecture, got $osArch" }
Write-Host "BK_WINDOWS_RUNTIME_ARCH: target=$Architecture os=$osArch shell=$([System.Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture)"
$root = Split-Path -Parent $PSScriptRoot
$Artifact = [IO.Path]::GetFullPath($Artifact)
$Work = [IO.Path]::GetFullPath($Work)
. (Join-Path $PSScriptRoot 'windows-notices.ps1')
Assert-BkNoticeLedger -Stage $Artifact
if (Test-Path -LiteralPath $Work) { throw "Work directory already exists: $Work" }
$null = New-Item -ItemType Directory -Path $Work
$bin = Join-Path $Work 'runtime'
$homeDir = Join-Path $Work 'home'
$tmp = Join-Path $Work 'tmp'
$repoDir = Join-Path $Work 'workspace'
$null = New-Item -ItemType Directory -Path $bin,$homeDir,$tmp,$repoDir
foreach ($file in @('bk.exe','version','imports.txt')) {
    $source = Join-Path $Artifact $file
    if (-not (Test-Path -LiteralPath $source -PathType Leaf) -or
        (Get-Item -LiteralPath $source).Length -eq 0) { throw "Missing artifact: $file" }
    Copy-Item -LiteralPath $source -Destination $bin
}
# These are the data files used by setup and changes, not shell scripts.
Copy-Item -LiteralPath (Join-Path $root 'src\bkmsg.doc') -Destination (Join-Path $bin 'bkmsg.txt')
foreach ($file in @('dspec-changes','dspec-changes-vv','dspec-log','dspec-prs')) {
    Copy-Item -LiteralPath (Join-Path $root "src\$file") -Destination $bin
}
# Check every direct PE import against the Windows system directory or API sets.
# No private DLLs are installed in the test runtime.
$report = Get-Content -Raw -LiteralPath (Join-Path $bin 'imports.txt')
$imports = @([regex]::Matches($report,'(?im)^\s*Name:\s+([^\s]+\.dll)\s*$') | ForEach-Object { $_.Groups[1].Value.ToLowerInvariant() } | Sort-Object -Unique)
$system = Join-Path $env:SystemRoot 'System32'
# Use the actual target system library directory, not AMD64 DLLs for i686.
$dllDir = if ($Architecture -eq 'i686') { Join-Path $env:SystemRoot 'SysWOW64' } else { $system }
$targetFormat = @{ x86_64 = 'COFF-x86-64'; i686 = 'COFF-i386'; aarch64 = 'COFF-ARM64' }[$Architecture]
$targetMachine = @{ x86_64 = 'AMD64'; i686 = 'I386'; aarch64 = 'ARM64' }[$Architecture]
$targetCode = @{ x86_64 = '0x8664'; i686 = '0x14C'; aarch64 = '0xAA64' }[$Architecture]
if ($report -notmatch "(?m)^Format: $targetFormat\s*$" -or
    $report -notmatch "(?m)^\s*Machine: IMAGE_FILE_MACHINE_$targetMachine \($targetCode\)\s*$" -or
    -not ($imports -match '^(ucrtbase|api-ms-win-crt-.+)\.dll$')) { throw "Invalid $Architecture UCRT import report" }
foreach ($dll in $imports) {
    if ($dll -notmatch '^[a-z0-9._-]+\.dll$') { throw "Invalid DLL name: $dll" }
    if ($dll -match '^(msys|cygwin|libgcc|libstdc\+\+|libwinpthread|(?:lib)?(?:tomcrypt|tommath|pcre2|lz4|zlib)).*\.dll$') {
        throw "Forbidden runtime dependency: $dll"
    }
    if ($dll -match '^(api-ms-win|ext-ms-win)-[a-z0-9-]+\.dll$') { continue }
    if (-not (Test-Path -LiteralPath (Join-Path $dllDir $dll) -PathType Leaf)) { throw "Non-system DLL import: $dll" }
}
Write-Host "BK_WINDOWS_SYSTEM_IMPORTS: $($imports -join ', ')"
# Isolate BitKeeper state from the host and use only the staged binary.
Get-ChildItem Env: | Where-Object { $_.Name -match '^_?BK_' -or $_.Name -in @('MSYSTEM','MSYS','CYGWIN','SHELL','MAKESHELL','BASH_ENV','TCL_LIBRARY','TCLLIBPATH','TK_LIBRARY') } | ForEach-Object {
    Remove-Item -LiteralPath "Env:$($_.Name)" -ErrorAction Stop
}
$env:PATH = "$bin;$system;$env:SystemRoot"
$env:ComSpec = Join-Path $system 'cmd.exe'
$env:HOME = $homeDir
$env:BK_TEST_HOME = $homeDir
$env:TEMP = $tmp
$env:TMP = $tmp
$env:BK_NONET = 'YES'
# Hosted Windows runners need not have a DNS suffix. Supply a valid test
# identity via BitKeeper's supported override, not a bypass of chk_host().
$env:BK_HOST = 'bkci.example.test'
$bk = Join-Path $bin 'bk.exe'
if (!$RuntimeReport) { $RuntimeReport = Join-Path $Work 'runtime-modules.tsv' }
$RuntimeReport = [IO.Path]::GetFullPath($RuntimeReport)
if (Test-Path -LiteralPath $RuntimeReport) { throw "Runtime report already exists: $RuntimeReport" }
$traceTools = Join-Path $Artifact 'runtime-trace-tools'
$tracer = Join-Path $traceTools 'trace.exe'
$fixture = Join-Path $traceTools 'trace fixture.exe'
$fixtureDll = Join-Path $traceTools 'trace fixture.dll'
$fixtureReport = Join-Path $Work 'trace-fixture.tsv'
$auditRuntime = Join-Path $PSScriptRoot 'audit-windows-runtime.ps1'
foreach ($tool in @($tracer,$fixture,$fixtureDll)) {
    if (!(Test-Path -LiteralPath $tool -PathType Leaf)) { throw "Missing runtime trace fixture: $tool" }
}
$env:BK_TRACE_FIXTURE_DLL = $fixtureDll
try {
    $out = & $tracer $fixtureReport $fixture 'argument with spaces' 'tail'
    if ($LASTEXITCODE -ne 23 -or ($out -join '') -cne 'BK_WINDOWS_TRACE_FIXTURE_OK') {
        throw 'Trace fixture failed to preserve arguments, stdout or the child exit status'
    }
} finally { Remove-Item Env:BK_TRACE_FIXTURE_DLL }
$fixtureRows = @(Get-Content -LiteralPath $fixtureReport -Encoding utf8)
$childRows = @($fixtureRows | Where-Object { $_ -match '^[0-9]+\tchild\t' })
if ($childRows.Count -ne 1) { throw 'Expected exactly one traced fixture child' }
$childPid = ($childRows[0].Split([char]9))[0]
$dynamicRows = @($fixtureRows | Where-Object { $_ -match "^$childPid\tdll\t.*trace fixture\.dll$" })
if ($dynamicRows.Count -ne 1) { throw 'Did not observe the transient DLL in the fixture child' }
$rejected = $false
try {
    & $auditRuntime -Report $fixtureReport -Executable $fixture
} catch {
    if ($_.Exception.Message -notmatch 'Runtime module policy rejected: unexpected dll image: .*trace fixture\.dll$') { throw }
    $rejected = $true
}
if (!$rejected) { throw 'Runtime policy accepted the fixture DLL outside Windows system paths' }
$cleanFixtureReport = Join-Path $Work 'trace-fixture-system-only.tsv'
$fixtureRows | Where-Object { $_ -cne $dynamicRows[0] } |
    Set-Content -LiteralPath $cleanFixtureReport -Encoding utf8
& $auditRuntime -Report $cleanFixtureReport -Executable $fixture
Write-Host 'BK_WINDOWS_RUNTIME_TRACE_FIXTURE_OK'
function Invoke-Bk {
    param([string[]]$Arguments)
    Write-Host "bk $($Arguments -join ' ')"
    $result = & $tracer $RuntimeReport $bk @Arguments
    $status = $LASTEXITCODE
    if ($result) { $result | ForEach-Object { Write-Host $_ } }
    if ($status -ne 0) { throw "bk $($Arguments -join ' ') failed with exit $status" }
    return $result
}
function Assert-BkContents {
    param([string]$File, [string]$Expected, [string]$Revision = '+')
    $lines = @(Invoke-Bk @('get','-p',"-r$Revision",$File))
    if ($lines.Count -ne 1 -or $lines[0] -cne $Expected) {
        throw "Unexpected content in $File at revision $Revision"
    }
}
function Get-BkKey {
    param([string]$File)
    $keys = @(Invoke-Bk @('prs','-hd:KEY:','-r+',$File))
    if ($keys.Count -ne 1 -or [string]::IsNullOrWhiteSpace($keys[0])) {
        throw "Missing or ambiguous tip key for $File"
    }
    return $keys[0]
}
function Assert-BkTip {
    param([string]$Expected)
    if ((Get-BkKey 'ChangeSet') -cne $Expected) {
        throw 'Changeset tip differs from the expected repository'
    }
}
function Assert-BkCheckoutGet {
    $mode = @(Invoke-Bk @('config','checkout'))
    if ($mode.Count -ne 1 -or $mode[0] -cne 'get') {
        throw 'Expected checkout=get for the explicit edit lifecycle test'
    }
}
function Assert-BkReadOnly {
    param([string]$File, [bool]$Expected)
    $item = Get-Item -LiteralPath $File -ErrorAction Stop
    if ($item.PSIsContainer -or $item.IsReadOnly -ne $Expected) {
        throw "Unexpected working file attributes for $File (expected readonly=$Expected, actual=$($item.Attributes))"
    }
}
function Add-BkRevision {
    param([string]$File, [string]$Payload, [string]$Marker)
    $before = Get-BkKey 'ChangeSet'
    Assert-BkCheckoutGet
    Assert-BkReadOnly -File $File -Expected $true
    $null = Invoke-Bk @('edit',$File)
    Assert-BkReadOnly -File $File -Expected $false
    [IO.File]::WriteAllText((Join-Path (Get-Location).Path $File), $Payload+[char]10, [Text.Encoding]::ASCII)
    $null = Invoke-Bk @('delta',"-y$Marker",$File)
    $null = Invoke-Bk @('commit',"-y$Marker")
    Assert-BkReadOnly -File $File -Expected $true
    $history = @(Invoke-Bk @('changes'))
    if (($history -join ' ') -notmatch [regex]::Escape($Marker)) {
        throw "Missing changeset comment: $Marker"
    }
    Assert-BkContents -File $File -Expected $Payload
    $after = Get-BkKey 'ChangeSet'
    if ($after -ceq $before) { throw 'Commit did not advance the changeset tip' }
    return $after
}
# Setup normally starts uniq_server as a detached descendant with a ten-minute
# idle lifetime. Tracing that whole tree per command would wait for the daemon,
# not just setup. Give the same production daemon a separately traced lifecycle,
# an isolated DB, its real readiness handshake and an explicit acknowledged stop.
$uniqDir = Join-Path $Work 'uniqdb'
$null = New-Item -ItemType Directory -Path $uniqDir
$env:_BK_UNIQ_DIR = $uniqDir.Replace('\','/')
$serverReport = Join-Path $Work 'trace-uniq-server.tsv'
$ready = $false
$completed = $false
$server = $null
Push-Location $repoDir
try {
    $listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
    try {
        $listener.Start(1)
        $port = $listener.LocalEndpoint.Port
        $accept = $listener.AcceptTcpClientAsync()
        $start = [Diagnostics.ProcessStartInfo]::new()
        $start.FileName = $tracer
        $start.WorkingDirectory = $repoDir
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

    $null = Invoke-Bk @('version','-s')
    $effectiveHost = @(Invoke-Bk @('gethost'))
    if ($effectiveHost.Count -ne 1 -or $effectiveHost[0] -cne $env:BK_HOST) {
        throw 'BitKeeper did not accept the configured test hostname'
    }
    try {
        # Setup normally writes checkout:edit. Test explicit edit transitions
        # using checkout=get, which leaves clean working files read-only.
        $null = Invoke-Bk @('setup','-Fcheckout=get','repo')
    } catch {
        $failedRepo = Join-Path $repoDir 'repo'
        if (Test-Path -LiteralPath $failedRepo -PathType Container) {
            Push-Location $failedRepo
            try {
                Write-Host 'Diagnostic: direct gfiles after failed setup'
                & $bk gfiles -vpC | ForEach-Object { Write-Host $_ }
                Write-Host "Diagnostic gfiles exit: $LASTEXITCODE"
            } finally { Pop-Location }
        }
        throw
    }
    Push-Location (Join-Path $repoDir 'repo')
    try {
        Assert-BkCheckoutGet
        $file = 'file.txt'
        $payload = "native-windows-repository-test"
        $marker = "native-windows-commit"
        [IO.File]::WriteAllText((Join-Path (Get-Location).Path $file), "$payload"+[char]10, [Text.Encoding]::ASCII)
        $null = Invoke-Bk @('new','-q',$file)
        $null = Invoke-Bk @('commit',"-qy$marker")
        Assert-BkReadOnly -File $file -Expected $true
        $changes = @(Invoke-Bk @('changes'))
        if (($changes -join ' ') -notmatch [regex]::Escape($marker)) { throw 'Committed changeset not found' }
        # Exercise the actual shipped template in both byte encodings.
        $template = Join-Path $bin 'dspec-changes'
        $original = [IO.File]::ReadAllBytes($template)
        $lf = [Text.Encoding]::ASCII.GetString($original).Replace("`r`n","`n")
        try {
            [IO.File]::WriteAllText($template, $lf, [Text.Encoding]::ASCII)
            $lfChanges = @(Invoke-Bk @('changes'))
            [IO.File]::WriteAllText($template, $lf.Replace("`n","`r`n"), [Text.Encoding]::ASCII)
            $crlfChanges = @(Invoke-Bk @('changes'))
            if (($lfChanges -join "`n") -cne ($crlfChanges -join "`n") -or
                ($crlfChanges -join ' ') -notmatch [regex]::Escape($marker)) {
                throw 'LF and CRLF dspec output differs'
            }
            Write-Host 'BK_WINDOWS_DSPEC_EOL_OK'
        } finally { [IO.File]::WriteAllBytes($template, $original) }
        $contents = @(Invoke-Bk @('get','-p',$file))
        if ($contents.Count -ne 1 -or $contents[0] -cne $payload) { throw 'Retrieved file content differs' }
        Write-Host 'BK_WINDOWS_REPOSITORY_OK'

        # Save the actual original revision, then verify both old and new content.
        $revisions = @(Invoke-Bk @('prs','-hnd:REV:','-r+',$file))
        if ($revisions.Count -ne 1 -or $revisions[0] -notmatch '^\d+(?:\.\d+)+$') {
            throw 'Cannot determine original file revision'
        }
        $firstRevision = $revisions[0]
        $payload2 = 'native-windows-second-revision'
        $cloneTip = Add-BkRevision -File $file -Payload $payload2 -Marker 'native-windows-second-commit'
        Assert-BkContents -File $file -Expected $payload -Revision $firstRevision
        Write-Host 'BK_WINDOWS_DELTA_OK'
    } finally { Pop-Location }

    # Use only explicit local filesystem paths; no external repository or server.
    $sourceRepo = (Join-Path $repoDir 'repo').Replace('\','/')
    $peerRepo = (Join-Path $repoDir 'peer').Replace('\','/')
    $null = Invoke-Bk @('clone','--checkout=get',$sourceRepo,$peerRepo)
    Push-Location $peerRepo
    try {
        Assert-BkCheckoutGet
        Assert-BkReadOnly -File $file -Expected $true
        Assert-BkTip $cloneTip
        Assert-BkContents -File $file -Expected $payload2
        Assert-BkContents -File $file -Expected $payload -Revision $firstRevision
        Write-Host 'BK_WINDOWS_CLONE_OK'
    } finally { Pop-Location }

    $payload3 = 'native-windows-pull-revision'
    Push-Location $sourceRepo
    try {
        $pullTip = Add-BkRevision -File $file -Payload $payload3 -Marker 'native-windows-pull-commit'
    } finally { Pop-Location }
    Push-Location $peerRepo
    try {
        Assert-BkTip $cloneTip
        $null = Invoke-Bk @('pull','-q',$sourceRepo)
        Assert-BkTip $pullTip
        Assert-BkContents -File $file -Expected $payload3
        Write-Host 'BK_WINDOWS_PULL_OK'

        $payload4 = 'native-windows-push-revision'
        $pushTip = Add-BkRevision -File $file -Payload $payload4 -Marker 'native-windows-push-commit'
        $null = Invoke-Bk @('push','-q',$sourceRepo)
        Assert-BkTip $pushTip
        Write-Host 'BK_WINDOWS_PUSH_SENT'
    } finally { Pop-Location }
    Push-Location $sourceRepo
    try {
        Assert-BkTip $pushTip
        Assert-BkContents -File $file -Expected $payload4
        Assert-BkContents -File $file -Expected $payload -Revision $firstRevision
        Write-Host 'BK_WINDOWS_SYNC_OK'
        Write-Host "BK_WINDOWS_ARCH_REPOSITORY_OK arch=$Architecture"
    } finally { Pop-Location }
    $completed = $true
} finally {
    try {
        if ($server -and $ready -and !$server.HasExited) {
            $ack = @(Invoke-Bk @('uniq_server','--quit'))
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
& $auditRuntime -Report $serverReport -Executable $bk -StaticReport $StaticReport
& $auditRuntime -Report $RuntimeReport -Executable $bk -StaticReport $StaticReport
