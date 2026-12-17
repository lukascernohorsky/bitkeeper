# SPDX-License-Identifier: Apache-2.0
# Preserve the existing ARM64 first-install entry point.
param(
    [Parameter(Mandatory=$true)][string]$Stage,
    [Parameter(Mandatory=$true)][string]$Tracer,
    [Parameter(Mandatory=$true)][string]$Work,
    [switch]$RequireMissingRuntime,
    [string]$Redistributable
)
$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'test-windows-consumer.ps1') -Architecture aarch64 -Stage $Stage -Tracer $Tracer -Work $Work -RequireMissingRuntime:$RequireMissingRuntime -Redistributable $Redistributable
Write-Host "BK_WINDOWS_ARM64_CONSUMER_OK first_install=$([bool]$RequireMissingRuntime)"
