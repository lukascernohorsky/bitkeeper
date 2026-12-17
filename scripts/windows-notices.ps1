# SPDX-License-Identifier: Apache-2.0
# Windows distribution notices: keep upstream bytes and verify the delivered set.
$script:BkStaticNotices = [ordered]@{
    libtommath = @('LICENSE')
    libtomcrypt = @('LICENSE')
    pcre2 = @('LICENCE.md','deps_sljit_LICENSE','cmake_COPYING-CMAKE-SCRIPTS')
    lz4 = @('LICENSE','lib_LICENSE','contrib_djgpp_LICENSE','examples_COPYING','programs_COPYING','tests_data_COPYING')
    zlib = @('LICENSE','contrib_dotzlib_LICENSE_1_0.txt','contrib_minizip_LICENSE.Info-Zip')
}
$script:BkGuiNotices = [ordered]@{
    tcl = @('license.terms','compat/zlib/LICENSE','compat/zlib/contrib/dotzlib/LICENSE_1_0.txt',
        'compat/zlib/contrib/minizip/LICENSE.Info-Zip','libtommath/LICENSE',
        'tests/unicodeTestVectors/license.txt','tests/zipfiles/LICENSE-libzip','utf8proc/LICENSE.md')
    tk = @('license.terms','unix/bidi/LICENSE_SHEENBIDI')
}
function Assert-BkNoticeFile {
    param([string]$Path)
    if (!(Test-Path -LiteralPath $Path -PathType Leaf) -or
        (Get-Item -LiteralPath $Path).Length -eq 0) { throw "Missing or empty distribution notice: $Path" }
}
function Copy-BkNotice {
    param([string]$Source,[string]$Destination)
    Assert-BkNoticeFile $Source
    if (Test-Path -LiteralPath $Destination) { throw "Distribution notice collision: $Destination" }
    $null = New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Destination)
    Copy-Item -LiteralPath $Source -Destination $Destination
    if ((Get-FileHash -LiteralPath $Source -Algorithm SHA256).Hash -cne
        (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash) {
        throw "Distribution notice bytes changed: $Destination"
    }
}
function Get-BkNoticeHashes {
    param([string]$Stage)
    $base = Join-Path ([IO.Path]::GetFullPath($Stage)) 'licenses'
    $files = @(Get-ChildItem -LiteralPath $base -Recurse -File)
    if (!$files.Count) { throw 'Empty distribution notice directory' }
    foreach ($file in $files) {
        Assert-BkNoticeFile $file.FullName
        $rel = [IO.Path]::GetRelativePath($base,$file.FullName).Replace('\','/')
        # Generated names are simple relative paths; no traversal or tabs.
        if ($rel -notmatch '^[a-zA-Z0-9._/-]+$' -or ($rel.Split('/') -contains '..')) {
            throw "Invalid distribution notice path: $rel"
        }
        "$((Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant())  $rel"
    }
}
function Assert-BkRequiredNotices {
    param([string]$Stage,[switch]$Gui)
    $base = Join-Path $Stage 'licenses'
    foreach ($name in @('BitKeeper.txt','BitKeeper-NOTICE.txt','GNU-diffutils-COPYING','GNU-patch-COPYING','sources.lock','toolchain.txt')) {
        Assert-BkNoticeFile (Join-Path $base $name)
    }
    foreach ($name in $script:BkStaticNotices.Keys) {
        foreach ($file in $script:BkStaticNotices[$name]) {
            Assert-BkNoticeFile (Join-Path $base "static\$name\$file")
        }
    }
    if ($Gui) {
        foreach ($name in $script:BkGuiNotices.Keys) {
            foreach ($file in $script:BkGuiNotices[$name]) {
                Assert-BkNoticeFile (Join-Path $base "gui\$name\$($file.Replace('/','_'))")
            }
        }
    }
}
function Write-BkNoticeLedger {
    param([string]$Stage,[switch]$Gui)
    Assert-BkRequiredNotices -Stage $Stage -Gui:$Gui
    @(Get-BkNoticeHashes $Stage | Sort-Object -CaseSensitive) |
        Set-Content -LiteralPath (Join-Path $Stage 'licenses.sha256') -Encoding ascii
}
function Assert-BkNoticeLedger {
    param([string]$Stage,[switch]$Gui)
    Assert-BkRequiredNotices -Stage $Stage -Gui:$Gui
    $ledger = Join-Path $Stage 'licenses.sha256'
    Assert-BkNoticeFile $ledger
    $expected = @(Get-Content -LiteralPath $ledger)
    $actual = @(Get-BkNoticeHashes $Stage | Sort-Object -CaseSensitive)
    if (($expected -join [char]10) -cne ($actual -join [char]10)) {
        throw 'Distribution notice ledger differs from delivered files'
    }
    Write-Host "BK_WINDOWS_NOTICES_OK gui=$([bool]$Gui) files=$($actual.Count)"
}
