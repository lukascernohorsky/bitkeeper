#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Offline qualification of system command names used by the CLI profile.
# Run with the trusted system/pkgsrc runtime PATH. No bk or network access.
set -eu
test "$#" -eq 0 || { echo "usage: $0 (use the actual trusted runtime PATH)" >&2; exit 2; }
export LC_ALL=C
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
sh "$root/scripts/check-freebsd-test-release.sh" --if-freebsd
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
fail() { printf '%s\n' "pkgsrc CLI tools: $*" >&2; exit 1; }
path_for() {
    command_path=$(command -v "$1") || fail "missing executable $1 in runtime PATH"
    case "$command_path" in /*) ;; *) fail "non-absolute executable for $1";; esac
    test -f "$command_path" && test -x "$command_path" || fail "not an executable file: $command_path"
    # The inventory is TSV. Do not silently misrepresent a path with
    # embedded separators or controls.
    case "$command_path" in *"$(printf '\t')"*|*'
'*) fail "unsupported tab or newline in executable path for $1";; esac
    printf '%s\n' "$command_path"
}
record() {
    name=$1; executable=$2
    "$executable" --version > "$work/$name.version" 2> "$work/$name.err" ||
        fail "$name --version failed ($executable)"
    IFS= read -r version < "$work/$name.version" || fail "empty or incomplete version for $name"
    test -n "$version" || fail "empty version for $name"
    case "$version" in *"$(printf '\t')"*) fail "tab in version for $name";; esac
    case "$name" in
      diff) case "$version" in *'GNU diffutils'*) ;; *) fail "GNU diffutils required at diff ($executable)";; esac;;
      patch) case "$version" in *'GNU patch'*) ;; *) fail "GNU patch required at patch ($executable)";; esac;;
    esac
    printf '%s\t%s\t%s\n' "$name" "$executable" "$version" >> "$work/inventory"
}
diff_cmd=$(path_for diff)
patch_cmd=$(path_for patch)
gzip_cmd=$(path_for gzip)
tar_cmd=$(path_for tar)
for name in diff patch gzip tar; do
    case "$name" in diff) path=$diff_cmd;; patch) path=$patch_cmd;; gzip) path=$gzip_cmd;; tar) path=$tar_cmd;; esac
    record "$name" "$path"
done

# All inputs are small, ordinary text files created here. Nothing from a
# repository or an external archive is passed to the command probes.
mkdir "$work/changes" "$work/archive-input" "$work/archive-output"
(
    cd "$work/changes"
    printf 'first line\noriginal value\nlast line\n' > before
    printf 'first line\nupdated value\nlast line\n' > after
    "$diff_cmd" -u before before > same.diff || fail "diff failed for equal text"
    test ! -s same.diff || fail "diff reported change for equal text"
    rc=0
    "$diff_cmd" -u before after > change.diff || rc=$?
    test "$rc" = 1 && test -s change.diff || fail "diff -u did not report an ordinary change"
    "$patch_cmd" -p0 -i change.diff before > patch.log 2>&1 || fail "patch could not apply ordinary unified diff"
    cmp before after || fail "patch output differs from expected text"
    # Both production Unix gzip wrappers use stdin/stdout and bare gzip -d.
    "$gzip_cmd" < after > data.gz || fail "gzip stdin compression failed"
    test -s data.gz || fail "gzip produced no stream"
    "$gzip_cmd" -d < data.gz > restored || fail "gzip stdin decompression failed"
    cmp after restored || fail "gzip stream roundtrip mismatch"
)
printf 'ordinary archive fixture\n' > "$work/archive-input/sample"
"$tar_cmd" -czf "$work/sample.tar.gz" -C "$work/archive-input" sample || fail "tar -czf failed"
"$tar_cmd" -tzf "$work/sample.tar.gz" > "$work/archive.list" || fail "tar listing failed"
test "$(cat "$work/archive.list")" = sample || fail "tar member inventory mismatch"
"$tar_cmd" -xzf "$work/sample.tar.gz" -C "$work/archive-output" || fail "tar extraction failed"
cmp "$work/archive-input/sample" "$work/archive-output/sample" || fail "tar roundtrip mismatch"
printf '%s\n' "CLI_TOOL_HOST=$(uname -srm)" 'tool	path	version'
cat "$work/inventory"
printf '%s\n' 'BK_PKGSRC_CLI_TOOLS_OK'
