# SPDX-License-Identifier: Apache-2.0
# Test an extracted ARM64 distribution, not the build tree. The optional
# first-install lane is for an explicitly prepared disposable ARM64 desktop.
param(
    [Parameter(Mandatory=$true)][string]$Stage,
    [Parameter(Mandatory=$true)][string]$Tracer,
    [Parameter(Mandatory=$true)][string]$Work,
    [switch]$RequireMissingRuntime,
    [string]$Redistributable
)
$ErrorActionPreference = 'Stop'
if ([Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString() -cne 'Arm64' -or
    [Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture.ToString() -cne 'Arm64') {
    throw 'Use native PowerShell on Windows ARM64.'
}
if ([bool]$RequireMissingRuntime -ne [bool]$Redistributable) {
    throw 'First-install validation requires both -RequireMissingRuntime and -Redistributable.'
}
$Stage = [IO.Path]::GetFullPath($Stage)
$Work = [IO.Path]::GetFullPath($Work)
$Tracer = [IO.Path]::GetFullPath($Tracer)
if (Test-Path -LiteralPath $Work) { throw "Work directory already exists: $Work" }
if (!(Test-Path -LiteralPath (Join-Path $Stage 'WINDOWS.md') -PathType Leaf)) {
    throw 'The preview must include Windows prerequisite instructions.'
}
$unexpected = @(Get-ChildItem -LiteralPath $Stage -Recurse -File | Where-Object {
    $_.Name -match '^(vc_redist.*\.exe|trace\.exe|(?:vcruntime|msvcp|msvcr|concrt)\d.*\.dll)$'
})
if ($unexpected.Count) { throw "Unexpected system runtime or CI tools in preview: $unexpected" }

$system = Join-Path $env:SystemRoot 'System32'
$installed = Join-Path $system 'vcruntime140.dll'
$tcl = Join-Path $Stage 'runtime\bin\tclsh.exe'
if ($RequireMissingRuntime) {
    if (Test-Path -LiteralPath $installed) { throw "First-install host already has $installed" }
    $Redistributable = [IO.Path]::GetFullPath($Redistributable)
    $signature = Get-AuthenticodeSignature -LiteralPath $Redistributable
    if ($signature.Status -ne 'Valid' -or
        $signature.SignerCertificate.Subject -notmatch '(^|,\s*)O=Microsoft Corporation(,|$)') {
        throw 'The prerequisite must be a valid Microsoft-signed offline installer.'
    }

    # Suppress the native loader's interactive missing-DLL dialog for this one
    # child. It inherits the process error mode; restore the previous value.
    Add-Type -Namespace BkConsumer -Name Native -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("kernel32.dll")]
public static extern uint SetErrorMode(uint mode);
'@
    $oldMode = [BkConsumer.Native]::SetErrorMode(0x8003)
    try {
        $info = [Diagnostics.ProcessStartInfo]::new()
        $info.FileName = $tcl
        $info.UseShellExecute = $false
        $info.WorkingDirectory = $system
        $info.Environment['PATH'] = "$system;$env:SystemRoot"
        $child = [Diagnostics.Process]::Start($info)
        try {
            if (!$child.WaitForExit(15000)) { throw 'Tcl did not return a missing-DLL status.' }
            # STATUS_DLL_NOT_FOUND (0xC0000135), as a signed process exit code.
            if ($child.ExitCode -ne -1073741515) {
                throw "Expected a missing DLL before setup; got exit $($child.ExitCode)."
            }
        } finally {
            if (!$child.HasExited) { $child.Kill($true); $null = $child.WaitForExit(5000) }
            $child.Dispose()
        }
    } finally { $null = [BkConsumer.Native]::SetErrorMode($oldMode) }
    Write-Host 'BK_WINDOWS_ARM64_MISSING_RUNTIME_CONFIRMED'

    $setup = Start-Process -FilePath $Redistributable -ArgumentList '/install','/quiet','/norestart' -Wait -PassThru
    if ($setup.ExitCode -ne 0) { throw "Microsoft runtime setup returned $($setup.ExitCode)." }
}
if (!(Test-Path -LiteralPath $installed -PathType Leaf)) {
    throw 'Install the ARM64 Visual C++ v14 Redistributable from Microsoft; see WINDOWS.md.'
}
$version = (Get-Item -LiteralPath $installed).VersionInfo.FileVersion
Write-Host "BK_WINDOWS_ARM64_RUNTIME version=$version first_install=$([bool]$RequireMissingRuntime)"
& (Join-Path $PSScriptRoot 'test-windows-gui.ps1') -Stage $Stage -Tracer $Tracer -Work $Work -Architecture aarch64
if ($LASTEXITCODE -ne 0) { throw 'ARM64 consumer GUI validation failed.' }
Write-Host "BK_WINDOWS_ARM64_CONSUMER_OK first_install=$([bool]$RequireMissingRuntime)"
