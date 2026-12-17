# SPDX-License-Identifier: Apache-2.0
# Reused at packaging and after relocation. Runtime trace checks loaded images
# separately: this gate also rejects dormant copies in the distribution.
function Assert-BkNativeWindowsLayout {
    param([Parameter(Mandatory=$true)][string]$Stage)
    if (!(Test-Path -LiteralPath (Join-Path $Stage 'bk.exe') -PathType Leaf)) {
        throw 'Missing bk.exe in native Windows layout.'
    }
    foreach ($entry in Get-ChildItem -LiteralPath $Stage -Force -Recurse) {
        if ($entry.Name -match '^(msys|cygwin)(?:[0-9._-].*)?$' -or
            ($entry.PSIsContainer -and $entry.Name -ieq 'gnu') -or
            (!$entry.PSIsContainer -and $entry.Name -match '^(?:sh|bash|dash|ash|zsh|ksh|rxvt|msys-.*|cygwin.*)\.(?:exe|dll|bat|cmd)$')) {
            throw "Unexpected POSIX runtime in native Windows layout: $($entry.FullName)"
        }
    }
}
