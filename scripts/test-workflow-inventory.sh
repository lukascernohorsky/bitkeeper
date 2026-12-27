#!/bin/sh
# Test only inert fixture files; never run workflow commands or BitKeeper.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
check="$root/scripts/check-workflow-inventory.sh"
reviewed="$root/packaging/qualification/workflow-source.tsv"
sh "$check" "$root" "$reviewed"
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
mkdir -p "$work/fixture/.github" "$work/fixture/packaging/qualification"
cp -R "$root/.github/workflows" "$work/fixture/.github/"
cp "$root/packaging/qualification/workflow-matrix.tsv" "$work/fixture/packaging/qualification/"
fixture="$work/fixture"
casefile="$fixture/.github/workflows/release-manifest.yml"
cp "$casefile" "$work/original"
cp "$fixture/packaging/qualification/workflow-matrix.tsv" "$work/matrix"
reject() {
    if sh "$check" "$fixture" "$reviewed" > "$work/out" 2>&1; then
        echo "Unexpected acceptance: $1" >&2; exit 1
    fi
}
sh "$check" "$fixture" "$reviewed"
printf '\n# changed workflow\n' >> "$casefile"
reject workflow-change
cp "$work/original" "$casefile"
rm "$casefile"; reject missing-workflow
cp "$work/original" "$casefile"
cp "$work/original" "$fixture/.github/workflows/new.yaml"; reject extra-workflow
rm "$fixture/.github/workflows/new.yaml"
printf '\n' >> "$fixture/packaging/qualification/workflow-matrix.tsv"; reject matrix-change
cp "$work/matrix" "$fixture/packaging/qualification/workflow-matrix.tsv"
rm "$fixture/packaging/qualification/workflow-matrix.tsv"; reject matrix-missing
cp "$work/matrix" "$fixture/packaging/qualification/workflow-matrix.tsv"
rm "$casefile"; ln -s "$work/original" "$casefile"; reject workflow-symlink
rm "$casefile"; cp "$work/original" "$casefile"
ln -s "$work/absent" "$fixture/.github/workflows/dangling.yaml"; reject dangling-workflow
rm "$fixture/.github/workflows/dangling.yaml"
sh "$check" "$fixture" "$reviewed"
printf 'PASS: original inventory, isolated copy and seven changed/incomplete inventories rejected\n'
