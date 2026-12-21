# SPDX-License-Identifier: Apache-2.0
# Sourced by test-windows-distributions.ps1. The native launcher is checked
# separately; exercise its portable environment with real repository commands.
function New-BkPortableProcessInfo {
    param([string]$Root,[string]$Directory,[string[]]$Arguments)
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = Join-Path $Root 'bk.exe'
    $info.WorkingDirectory = $Directory
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    foreach ($arg in $Arguments) { $info.ArgumentList.Add($arg) }
    foreach ($name in @($info.Environment.Keys)) {
        if ($name -match '^_?BK_' -or $name -in @('TCL_LIBRARY','TK_LIBRARY','TCLLIBPATH','TCL_PACKAGE_PATH','MSYSTEM','MSYS','CYGWIN','SHELL','BASH_ENV')) {
            $null = $info.Environment.Remove($name)
        }
    }
    $data = "$Root.data"
    foreach ($name in @('HOME','USERPROFILE','APPDATA','LOCALAPPDATA','TEMP','TMP','BK_TEST_HOME')) {
        $info.Environment[$name] = $data
    }
    $system = Join-Path $env:SystemRoot 'System32'
    $info.Environment['PATH'] = "$Root;$system;$env:SystemRoot"
    $info.Environment['ComSpec'] = Join-Path $system 'cmd.exe'
    $info.Environment['BK_PORTABLE'] = '1'
    $info.Environment['BK_NONET'] = 'YES'
    $info.Environment['BK_HOST'] = 'bkci.example.test'
    return $info
}

function Invoke-BkPortableCli {
    param([string]$Root,[string]$Directory,[string[]]$Arguments)
    $info = New-BkPortableProcessInfo $Root $Directory $Arguments
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $child = [Diagnostics.Process]::Start($info)
    try {
        $out = $child.StandardOutput.ReadToEndAsync()
        $err = $child.StandardError.ReadToEndAsync()
        if (!$child.WaitForExit(45000) -or !$out.Wait(5000) -or !$err.Wait(5000)) {
            throw "Portable bk timed out: $($Arguments -join ' ')"
        }
        if ($child.ExitCode -ne 0) {
            throw "Portable bk $($Arguments -join ' ') exited $($child.ExitCode): $($err.Result)"
        }
        if ($out.Result.Length) { $out.Result.TrimEnd() -split '\r?\n' }
    } finally {
        if (!$child.HasExited) { $child.Kill($true); $null = $child.WaitForExit(5000) }
        $child.Dispose()
    }
}

function Test-BkPortableRepository {
    param([string]$Root,[ValidateSet('Create','Update','Verify')][string]$Phase)
    $data = "$Root.data"
    $repo = Join-Path $data 'repository'
    $file = 'portable.txt'
    $portableDotBk = @(Invoke-BkPortableCli $Root $data @('dotbk'))
    if ($portableDotBk.Count -ne 1 -or [IO.Path]::GetFullPath($portableDotBk[0]) -ine (Join-Path $data '_bk')) {
        throw "$Phase portable bk used non-portable state: $portableDotBk"
    }
    if ($Phase -ne 'Create') {
        $content = @(Invoke-BkPortableCli $Root $repo @('get','-p',$file))
        $expected = if ($Phase -eq 'Update') { 'portable first revision' } else { 'portable second revision' }
        if ($content.Count -ne 1 -or $content[0] -cne $expected) {
            throw "$Phase portable repository content changed during relocation: $content"
        }
    }
    if ($Phase -ne 'Verify') {
        # Start and stop the actual local uniq daemon before moving its data.
        # This is the same handshake used by the native repository/GUI tests.
        $server = $null
        $ready = $false
        $completed = $false
        $listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,0)
        try {
            $listener.Start(1)
            $port = $listener.LocalEndpoint.Port
            $accept = $listener.AcceptTcpClientAsync()
            $start = New-BkPortableProcessInfo $Root $data @('uniq_server','--idle=120',"--startsock=$port")
            $server = [Diagnostics.Process]::Start($start)
            if (!$accept.Wait(20000)) { throw 'Portable uniq_server readiness timed out' }
            $client = $accept.Result
            try {
                $reader = [IO.StreamReader]::new($client.GetStream())
                $message = $reader.ReadLineAsync()
                if (!$message.Wait(5000) -or $message.Result -cnotlike 'OK-daemon started in *') {
                    throw 'Portable uniq_server did not acknowledge readiness'
                }
                $ready = $true
            } finally { $client.Dispose() }
            $listener.Stop()
            if ($Phase -eq 'Create') {
                $null = Invoke-BkPortableCli $Root $data @('setup','-Fcheckout=get','repository')
                [IO.File]::WriteAllText((Join-Path $repo $file),"portable first revision`n",[Text.Encoding]::ASCII)
                $null = Invoke-BkPortableCli $Root $repo @('new','-q',$file)
                $null = Invoke-BkPortableCli $Root $repo @('commit','-qyportable first commit')
            } else {
                $null = Invoke-BkPortableCli $Root $repo @('edit',$file)
                [IO.File]::WriteAllText((Join-Path $repo $file),"portable second revision`n",[Text.Encoding]::ASCII)
                $null = Invoke-BkPortableCli $Root $repo @('delta','-yportable second revision',$file)
                $null = Invoke-BkPortableCli $Root $repo @('commit','-qyportable second commit')
            }
            $completed = $true
        } finally {
            $listener.Stop()
            try {
                if ($server -and $ready -and !$server.HasExited) {
                    $ack = @(Invoke-BkPortableCli $Root $data @('uniq_server','--quit'))
                    if ($ack -cnotcontains 'uniq_server stopped' -or !$server.WaitForExit(15000)) {
                        throw 'Portable uniq_server did not stop before relocation'
                    }
                } elseif ($completed) { throw 'Portable uniq_server stopped unexpectedly' }
            } catch {
                if ($completed) { throw }
                Write-Warning "Portable cleanup after failed regression: $_"
            } finally {
                if ($server) {
                    if (!$server.HasExited) { $server.Kill($true); $null = $server.WaitForExit(5000) }
                    $server.Dispose()
                }
            }
        }
    }
    $history = @(Invoke-BkPortableCli $Root $repo @('changes'))
    if (($history -join ' ') -notmatch 'portable first commit' -or
        ($Phase -ne 'Create' -and ($history -join ' ') -notmatch 'portable second commit')) {
        throw "$Phase portable changeset history is incomplete"
    }
    $old = @(Invoke-BkPortableCli $Root $repo @('get','-p','-r1.1',$file))
    if ($old.Count -ne 1 -or $old[0] -cne 'portable first revision') {
        throw "$Phase portable first revision could not be recovered"
    }
    Write-Host "BK_WINDOWS_PORTABLE_REPOSITORY_OK arch=$Architecture phase=$Phase root=$Root"
}
