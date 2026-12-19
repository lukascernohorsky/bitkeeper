# SPDX-License-Identifier: Apache-2.0
# Run the matching, CI-tested Windows distributions on a disposable desktop.
# Compatible with inbox Windows PowerShell 5.1; no installation prerequisites.
param(
    [string]$PackageDirectory = $PSScriptRoot,
    [Parameter(Mandatory=$true)][string]$Work,
    [switch]$Hosted
)
$ErrorActionPreference = 'Stop'
$manifest = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'desktop-validation.json') -Raw -Encoding utf8 | ConvertFrom-Json
$arch = [string]$manifest.architecture
if ($manifest.schema -ne 1 -or $arch -cnotin @('x86_64','i686','aarch64') -or
    $manifest.commit -cnotmatch '^[0-9a-f]{40}$' -or
    $manifest.runId -notmatch '^[0-9]+$' -or $manifest.runAttempt -notmatch '^[1-9][0-9]*$' -or
    $manifest.tcltk -cnotmatch '^9\.1(?:\.[0-9]+)?(?:(?:a|b)[0-9]+)?$' -or
    @($manifest.packages).Count -ne 2) {
    throw 'Invalid desktop validation manifest'
}
$PackageDirectory = [IO.Path]::GetFullPath($PackageDirectory)
$Work = [IO.Path]::GetFullPath($Work)
if (Test-Path -LiteralPath $Work) { throw 'Use a fresh, nonexistent work directory' }
$null = [IO.Directory]::CreateDirectory($Work)
$reportPath = Join-Path $Work 'desktop-result.json'
$logPath = Join-Path $Work 'desktop-test.log'
$report = [ordered]@{
    schema = 1
    commit = $manifest.commit
    runId = $manifest.runId
    runAttempt = $manifest.runAttempt
    architecture = $arch
    tcltk = $manifest.tcltk
    strict = !$Hosted.IsPresent
    startedUtc = [DateTime]::UtcNow.ToString('o')
    status = 'failed'
    host = $null
    packages = @()
}
try {
    # Verify both exact package files before extracting or executing anything.
    $setupName = "BitKeeper-Setup-$arch.exe"
    $zipName = "BitKeeper-Portable-$arch.zip"
    foreach ($name in @($setupName,$zipName)) {
        $rows = @($manifest.packages | Where-Object { $_.name -ceq $name })
        if ($rows.Count -ne 1 -or $rows[0].sha256 -cnotmatch '^[0-9a-f]{64}$' -or
            $rows[0].bytes -le 0) { throw "Invalid manifest entry for $name" }
        $file = Join-Path $PackageDirectory $name
        $item = Get-Item -LiteralPath $file
        if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
            $item.Length -ne [long]$rows[0].bytes) { throw "Wrong package size or file type: $name" }
        $digest = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($digest -cne $rows[0].sha256) { throw "SHA-256 mismatch: $name" }
        $report.packages += [ordered]@{name=$name;bytes=$item.Length;sha256=$digest}
    }
    $os = Get-CimInstance -ClassName Win32_OperatingSystem
    $cpu = Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1
    $current = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $principal = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
    $admin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    $report.host = [ordered]@{
        caption = $os.Caption
        version = $os.Version
        build = $os.BuildNumber
        revision = $current.UBR
        cpuArchitecture = [int]$cpu.Architecture
        elevated = $admin
        productType = [int]$os.ProductType
    }
    if (!$Hosted -and ($admin -or $os.ProductType -ne 1 -or [int]$os.BuildNumber -lt 10240)) {
        throw 'Strict validation requires an ordinary, non-elevated Windows 10/11 desktop session'
    }
    $supported = switch ($arch) {
        'i686' { [int]$cpu.Architecture -in @(0,9) }
        'x86_64' { [int]$cpu.Architecture -eq 9 }
        'aarch64' { [int]$cpu.Architecture -eq 12 }
    }
    if (!$supported) { throw "Wrong native desktop architecture for $arch" }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $portable = Join-Path $Work 'portable'
    [IO.Compression.ZipFile]::ExtractToDirectory((Join-Path $PackageDirectory $zipName), $portable)
    $trial = Join-Path $Work 'trial'
    $null = [IO.Directory]::CreateDirectory($trial)
    $tcl = Join-Path $portable 'runtime\bin\tclsh.exe'
    $driver = Join-Path $PSScriptRoot 'test-windows-clean.tcl'
    $setup = Join-Path $PackageDirectory $setupName
    # Framework ProcessStartInfo does not have ArgumentList. These are all
    # fully qualified file paths or a fresh directory, without trailing slash
    # or double quotes. Do not interpolate them into a shell command.
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $tcl
    $info.Arguments = '"' + $driver + '" "' + $setup + '" "' + $trial + '"'
    if ($Hosted) { $info.Arguments += ' --hosted' }
    $info.WorkingDirectory = $Work
    $info.UseShellExecute = $false
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $info.CreateNoWindow = $true
    $system = Join-Path $env:SystemRoot 'System32'
    $info.EnvironmentVariables['PATH'] = "$system;$env:SystemRoot"
    foreach ($name in @($info.EnvironmentVariables.Keys)) {
        if ($name -match '^_?BK_' -or $name -in @('TCL_LIBRARY','TK_LIBRARY','TCLLIBPATH','TCL_PACKAGE_PATH','MSYSTEM','MSYS','CYGWIN','SHELL','BASH_ENV')) {
            $info.EnvironmentVariables.Remove($name)
        }
    }
    $child = [Diagnostics.Process]::Start($info)
    try {
        $stdout = $child.StandardOutput.ReadToEndAsync()
        $stderr = $child.StandardError.ReadToEndAsync()
        if (!$child.WaitForExit(120000) -or !$stdout.Wait(5000) -or !$stderr.Wait(5000)) {
            throw 'Desktop test timed out; discard the test VM snapshot before retrying'
        }
        [IO.File]::WriteAllText($logPath, $stdout.Result + [Environment]::NewLine + $stderr.Result, [Text.Encoding]::UTF8)
        $strict = if ($Hosted) { 0 } else { 1 }
        $expected = "BK_WINDOWS_DISTRIBUTION_TEST_OK strict=$strict tcltk=$($manifest.tcltk)"
        if ($child.ExitCode -ne 0 -or ($stdout.Result -split '\r?\n') -cnotcontains $expected) {
            throw "Desktop lifecycle failed (exit $($child.ExitCode)); consult desktop-test.log"
        }
        $report.status = 'success'
        $report.lifecycleMarker = $expected
    } finally {
        if (!$child.HasExited) { $child.Kill(); $null = $child.WaitForExit(5000) }
        $child.Dispose()
    }
} catch {
    $report.status = 'failed'
    $report.error = $_.Exception.Message
    throw
} finally {
    $report.finishedUtc = [DateTime]::UtcNow.ToString('o')
    $report | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $reportPath -Encoding utf8
    Write-Host "Desktop validation report: $reportPath"
}
Write-Host $report.lifecycleMarker
