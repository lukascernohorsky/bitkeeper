# SPDX-License-Identifier: Apache-2.0
# Architecture-specific VC v14 prerequisite detection for a native preview.
# No system changes or network access. Do not equate presence with usability.
. (Join-Path $PSScriptRoot 'windows-pe-machine.ps1')
function Get-BkWindowsRuntimeState {
    param([ValidateSet('x86_64','i686','aarch64')][string]$Architecture)
    $hostArch = if ($Architecture -eq 'aarch64') { 'Arm64' } else { 'X64' }
    if ([Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString() -cne $hostArch -or
        [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture.ToString() -cne $hostArch) {
        throw "Use native $hostArch PowerShell for the $Architecture package"
    }
    $system = Join-Path $env:SystemRoot 'System32'
    $targetSystem = if ($Architecture -eq 'i686') { Join-Path $env:SystemRoot 'SysWOW64' } else { $system }
    $redistArch = @{ x86_64='x64'; i686='x86'; aarch64='arm64' }[$Architecture]
    $dll = Join-Path $targetSystem 'vcruntime140.dll'
    $present = Test-Path -LiteralPath $dll -PathType Leaf
    $version = ''
    if ($present) {
        if ($Architecture -ne 'aarch64') { Assert-BkPEMachine -Path $dll -Architecture $Architecture }
        # The ARM64 runtime may use a hybrid PE. Require native execution below.
        $version = (Get-Item -LiteralPath $dll).VersionInfo.FileVersion
    }
    return [pscustomobject]@{
        Architecture=$Architecture
        System=$system
        RuntimePath=$dll
        Present=[bool]$present
        Version=$version
        OfficialUrl="https://aka.ms/vc14/vc_redist.$redistArch.exe"
    }
}
function Invoke-BkWindowsTclPrerequisiteProbe {
    param([Parameter(Mandatory=$true)][string]$Stage,
          [ValidateSet('x86_64','i686','aarch64')][string]$Architecture)
    $state = Get-BkWindowsRuntimeState -Architecture $Architecture
    $Stage = [IO.Path]::GetFullPath($Stage)
    $tcl = Join-Path $Stage 'runtime\bin\tclsh.exe'
    Assert-BkPEMachine -Path $tcl -Architecture $Architecture
    $expectedVersion = (Get-Content -Raw -LiteralPath (Join-Path $Stage 'runtime\version.txt')).Trim()
    if ($expectedVersion -cnotmatch '^\d+\.\d+\.\d+$') { throw 'Invalid staged Tcl version' }
    # The loader must not display a blocking dialog on a missing dependency.
    if (!('BkPrerequisite.Native' -as [type])) {
        Add-Type -Namespace BkPrerequisite -Name Native -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("kernel32.dll")]
public static extern uint SetErrorMode(uint mode);
'@
    }
    $file = [IO.Path]::GetTempFileName()
    try {
        [IO.File]::WriteAllText($file,'puts [info patchlevel]; exit 0',[Text.Encoding]::ASCII)
        $info = [Diagnostics.ProcessStartInfo]::new()
        $info.FileName = $tcl
        $info.ArgumentList.Add($file)
        $info.UseShellExecute = $false
        $info.WorkingDirectory = $state.System
        $info.RedirectStandardOutput = $true
        $info.RedirectStandardError = $true
        $info.Environment['PATH'] = "$($state.System);$env:SystemRoot"
        foreach ($name in @('TCL_LIBRARY','TCLLIBPATH','TK_LIBRARY','MSYSTEM','MSYS','CYGWIN','SHELL','BASH_ENV')) {
            $null = $info.Environment.Remove($name)
        }
        $oldMode = [BkPrerequisite.Native]::SetErrorMode(0x8003)
        try {
            $child = [Diagnostics.Process]::Start($info)
            try {
                $stdout = $child.StandardOutput.ReadToEndAsync()
                $stderr = $child.StandardError.ReadToEndAsync()
                if (!$child.WaitForExit(15000)) { throw 'Tcl prerequisite probe timed out' }
                if (!$stdout.Wait(5000) -or !$stderr.Wait(5000)) { throw 'Tcl prerequisite probe left a stream open' }
                $code = $child.ExitCode
                $output = $stdout.Result.Trim()
                if ($code -eq 0 -and $output -cne $expectedVersion) {
                    throw "Unexpected staged Tcl version: $output"
                }
                return [pscustomobject]@{
                    ExitCode=$code
                    Ready=($code -eq 0)
                    MissingDll=($code -eq -1073741515)
                    Output=$output
                    ErrorOutput=$stderr.Result.Trim()
                }
            } finally {
                if (!$child.HasExited) { $child.Kill($true); $null = $child.WaitForExit(5000) }
                $child.Dispose()
            }
        } finally { $null = [BkPrerequisite.Native]::SetErrorMode($oldMode) }
    } finally { Remove-Item -LiteralPath $file -Force }
}
