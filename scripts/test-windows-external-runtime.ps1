# SPDX-License-Identifier: Apache-2.0
# Test real external Tcl/Tk releases against the production selector and GUI.
# On hosted CI the elevated runner must not bypass the production policy.
param(
    [Parameter(Mandatory)][string]$Stage,
    [Parameter(Mandatory)][string]$Tester,
    [Parameter(Mandatory)][string]$ExternalWork,
    [Parameter(Mandatory)][string]$Work,
    [Parameter(Mandatory)][ValidateSet('8.6.18','9.0.4')][string]$Version,
    [Parameter(Mandatory)][ValidateSet('x86_64','i686','aarch64')][string]$Architecture
)
$ErrorActionPreference = 'Stop'
$Stage = [IO.Path]::GetFullPath($Stage)
$Tester = [IO.Path]::GetFullPath($Tester)
$Work = [IO.Path]::GetFullPath($Work)
if (Test-Path -LiteralPath $Work) { throw 'External runtime test workspace exists' }
$null = New-Item -ItemType Directory -Path $Work
$pair = Get-Content -Raw -LiteralPath (Join-Path $ExternalWork 'runtime.json') | ConvertFrom-Json
if ($pair.version -cne $Version -or (Split-Path -Parent $pair.tcl) -ine (Split-Path -Parent $pair.wish)) {
    throw 'Wrong external Tcl/Tk pair metadata'
}
$system = Join-Path $env:SystemRoot 'System32'
$env:PATH = "$system;$env:SystemRoot"
Get-ChildItem Env: | Where-Object {
    $_.Name -match '^_?BK_' -or $_.Name -in @('TCL_LIBRARY','TK_LIBRARY','TCLLIBPATH','TCL_PACKAGE_PATH')
} | ForEach-Object { Remove-Item -LiteralPath "Env:$($_.Name)" }
$env:HOME = $Work
$env:BK_NONET = 'YES'
$probe = Join-Path $Stage 'installer/runtime-probe.tcl'
$key = 'Software\BitKeeperExternalRuntimeTest-' + [guid]::NewGuid().ToString()
$regPath = 'HKCU:\' + $key
try {
    $null = New-Item -Path $regPath
    $null = New-ItemProperty -LiteralPath $regPath -Name Path -Value (Split-Path -Parent $pair.tcl) -PropertyType String
    & $Tester $key $probe $pair.tcl $pair.wish
    if ($LASTEXITCODE -ne 0) { throw 'Production selector rejected external Tcl/Tk' }
    Write-Host "BK_WINDOWS_EXTERNAL_SELECTOR_OK arch=$Architecture version=$Version"
} finally {
    if (Test-Path -LiteralPath $regPath) { Remove-Item -LiteralPath $regPath -Recurse -Force }
}

# Use a disposable development copy with no package marker, so the existing
# development-only overrides exercise the real bk Tcl/Wish dispatch. The
# managed/portable package and its registry security policy stay unchanged.
$app = Join-Path $Work 'compatibility app'
Copy-Item -LiteralPath $Stage -Destination $app -Recurse
Remove-Item -LiteralPath (Join-Path $app 'runtime/version.txt')
$env:BK_TCLSH = $pair.tcl
$env:BK_WISH = $pair.wish
$bk = Join-Path $app 'bk.exe'
$report = Join-Path $Work 'version probe.tcl'
@'
package require Tk 8.6-
package require registry
wm withdraw .
puts [info nameofexecutable]
puts [info patchlevel]
puts [package require Tk]
exit 0
'@ | Set-Content -LiteralPath $report -Encoding ascii
function Invoke-CompatTcl([string[]]$Arguments) {
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $bk
    $info.UseShellExecute = $false
    $info.WorkingDirectory = $Work
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    foreach ($arg in @('tclsh') + $Arguments) { $info.ArgumentList.Add($arg) }
    $child = [Diagnostics.Process]::Start($info)
    try {
        $out = $child.StandardOutput.ReadToEndAsync()
        $err = $child.StandardError.ReadToEndAsync()
        if (!$child.WaitForExit(45000)) { throw "External Tcl test timed out: $Arguments" }
        if (!$out.Wait(5000) -or !$err.Wait(5000)) { throw 'External Tcl left output streams open' }
        if ($child.ExitCode -ne 0) { throw "External Tcl failed: $($err.Result) $($out.Result)" }
        return $out.Result.TrimEnd() -split '\r?\n'
    } finally {
        if (!$child.HasExited) { $child.Kill($true); $null = $child.WaitForExit(5000) }
        $child.Dispose()
    }
}
$actual = @(Invoke-CompatTcl @($report))
if ($actual.Count -ne 3 -or [IO.Path]::GetFullPath($actual[0]) -ine $pair.tcl -or
    $actual[1] -cne $Version -or $actual[2] -cne $Version) { throw "Unexpected external Tcl/Tk: $actual" }
foreach ($tool in @('outputtool','bugform','supportform','fmtool','fm3tool','renametool','setuptool','installtool')) {
    $result = @(Invoke-CompatTcl @((Join-Path $PSScriptRoot 'test-windows-tools.tcl'),$tool,'unused'))
    if ($result -cnotcontains "BK_GUI_TOOL_OK $tool") { throw "External GUI test failed: $tool" }
    Write-Host "BK_WINDOWS_EXTERNAL_GUI_TOOL_OK arch=$Architecture version=$Version tool=$tool"
}
# The public GUI command must launch the specified external Wish, not the
# bundled executable. Confirm the live window belongs to that exact image.
$title = "BitKeeper external Tcl/Tk $Version $PID"
$info = [Diagnostics.ProcessStartInfo]::new()
$info.FileName = $bk
$info.UseShellExecute = $false
$info.WorkingDirectory = $Work
foreach ($arg in @('msgtool','-T',$title,'External Tcl/Tk test')) { $info.ArgumentList.Add($arg) }
$child = [Diagnostics.Process]::Start($info)
$window = $null
try {
    $timer = [Diagnostics.Stopwatch]::StartNew()
    do {
        if ($child.HasExited) { throw 'External Wish GUI exited early' }
        foreach ($candidate in [Diagnostics.Process]::GetProcessesByName([IO.Path]::GetFileNameWithoutExtension($pair.wish))) {
            try {
                if ($candidate.MainWindowTitle -ceq $title -and $candidate.MainModule.FileName -ieq $pair.wish) {
                    $window = $candidate
                    break
                }
            } catch [System.ComponentModel.Win32Exception] {} catch [System.InvalidOperationException] {}
            $candidate.Dispose()
        }
        if (!$window) { Start-Sleep -Milliseconds 150 }
    } while (!$window -and $timer.Elapsed.TotalSeconds -lt 25)
    if (!$window -or !$window.CloseMainWindow() -or !$child.WaitForExit(10000) -or $child.ExitCode -ne 1) {
        throw 'External Wish window did not complete normally'
    }
} finally {
    if (!$child.HasExited) { $child.Kill($true); $null = $child.WaitForExit(5000) }
    if ($window) { $window.Dispose() }
    $child.Dispose()
}
Write-Host "BK_WINDOWS_EXTERNAL_TCLTK_OK arch=$Architecture version=$Version"
