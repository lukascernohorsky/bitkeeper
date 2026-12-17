# SPDX-License-Identifier: Apache-2.0
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'windows-native-layout.ps1')
$stage = Join-Path ([IO.Path]::GetTempPath()) "bk-layout-$([Guid]::NewGuid().ToString('N'))"
$null = New-Item -ItemType Directory -Path $stage
try {
    foreach ($file in @('bk.exe','wish.exe','tclsh.exe','zlib1.dll','WINDOWS.md')) {
        $null = New-Item -ItemType File -Path (Join-Path $stage $file)
    }
    Assert-BkNativeWindowsLayout -Stage $stage
    foreach ($name in @('GNU','cygwin1.dll','msys-2.0.dll','SH.EXE','rxvt.exe')) {
        $path = Join-Path $stage $name
        $kind = if ($name -eq 'GNU') { 'Directory' } else { 'File' }
        $null = New-Item -ItemType $kind -Path $path
        $rejected = $false
        try {
            Assert-BkNativeWindowsLayout -Stage $stage
        } catch {
            if ($_.Exception.Message -notlike 'Unexpected POSIX runtime in native Windows layout:*') { throw }
            $rejected = $true
        } finally { Remove-Item -LiteralPath $path }
        if (!$rejected) { throw "Accepted unexpected native layout entry: $name" }
    }
    Write-Host 'BK_WINDOWS_NATIVE_LAYOUT_FIXTURES_OK'
} finally { Remove-Item -LiteralPath $stage -Recurse -Force }
