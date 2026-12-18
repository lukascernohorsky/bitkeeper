# SPDX-License-Identifier: Apache-2.0
# Test the finished native GUI package on a consumer host, not its build tree.
# The clean-host lane must finish without installing a shared runtime.
param(
    [Parameter(Mandatory=$true)][string]$Stage,
    [Parameter(Mandatory=$true)][string]$Tracer,
    [Parameter(Mandatory=$true)][string]$Work,
    [string]$Distribution,
    [ValidateSet('x86_64','i686','aarch64')][string]$Architecture = 'x86_64',
    [switch]$RequireMissingRuntime
)
$ErrorActionPreference = 'Stop'
$Stage = [IO.Path]::GetFullPath($Stage)
$Work = [IO.Path]::GetFullPath($Work)
$Tracer = [IO.Path]::GetFullPath($Tracer)
if (Test-Path -LiteralPath $Work) { throw "Work directory already exists: $Work" }
if (!(Test-Path -LiteralPath (Join-Path $Stage 'WINDOWS.md') -PathType Leaf)) {
    throw 'The preview must include Windows prerequisite instructions.'
}
if (!(Test-Path -LiteralPath $Tracer -PathType Leaf)) { throw 'Missing runtime collector' }
. (Join-Path $PSScriptRoot 'windows-payload.ps1')
$payload = Assert-BkPayloadLedger -Root $Stage
if ($payload.Architecture -cne $Architecture) { throw 'Wrong consumer payload architecture' }
. (Join-Path $PSScriptRoot 'windows-native-layout.ps1')
Assert-BkNativeWindowsLayout -Stage $Stage
. (Join-Path $PSScriptRoot 'windows-notices.ps1')
Assert-BkNoticeLedger -Stage $Stage -Gui
. (Join-Path $PSScriptRoot 'windows-tcl-deps.ps1')
Assert-BkTclSourceDeps -Runtime (Join-Path $Stage 'runtime')
$unexpected = @(Get-ChildItem -LiteralPath $Stage -Force -Recurse -File | Where-Object {
    $_.Name -match '^(vc_redist.*\.exe|trace(?: .*|[-_].*)?\.exe|(?:vcruntime|msvcp|msvcr|concrt|vccorlib|vcamp|vcomp)\d.*\.dll)$'
})
if ($unexpected.Count) { throw "Unexpected system runtime or CI tools in preview: $unexpected" }

. (Join-Path $PSScriptRoot 'windows-prerequisite.ps1')
$state = Get-BkWindowsRuntimeState -Architecture $Architecture
if ($RequireMissingRuntime) {
    if ($state.Present) { throw "First-install host already has $($state.RuntimePath)" }
    Write-Host "BK_WINDOWS_MISSING_RUNTIME_CONFIRMED arch=$Architecture"
}
$probe = Invoke-BkWindowsTclPrerequisiteProbe -Stage $Stage -Architecture $Architecture
if (!$probe.Ready) { throw "Staged Tcl prerequisite probe failed: exit=$($probe.ExitCode) $($probe.ErrorOutput)" }
Write-Host "BK_WINDOWS_CONSUMER_RUNTIME arch=$Architecture version=$($state.Version) first_install=$([bool]$RequireMissingRuntime)"
Write-Host "BK_WINDOWS_PREREQUISITE_OK arch=$Architecture"
# Verify the delivered archive's complete managed install, update and removal.
& (Join-Path $PSScriptRoot 'test-windows-install.ps1') -Stage $Stage -Work ($Work + '-install') -Architecture $Architecture
& (Join-Path $PSScriptRoot 'test-windows-setup.ps1') -Stage $Stage -Tracer $Tracer -Work ($Work + '-setup') -Architecture $Architecture -Distribution $Distribution
& (Join-Path $PSScriptRoot 'test-windows-gui.ps1') -Stage $Stage -Tracer $Tracer -Work $Work -Architecture $Architecture
if ($RequireMissingRuntime -and (Test-Path -LiteralPath $state.RuntimePath)) {
    throw 'Shared runtime appeared during clean-host validation'
}
Write-Host "BK_WINDOWS_CONSUMER_OK arch=$Architecture first_install=$([bool]$RequireMissingRuntime)"
