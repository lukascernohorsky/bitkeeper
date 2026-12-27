#!/bin/sh
# Pure local Git fixture, no remotes and no configuration changes outside
# an independent temporary tree. Simulate the Actions ownership mismatch
# with Git's built-in test switch.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' 0
trap 'exit 1' HUP INT TERM
mkdir "$tmp/checkout with spaces"
export GIT_CONFIG_GLOBAL="$tmp/global"
export GIT_CONFIG_NOSYSTEM=1
export LC_ALL=C
mkdir "$tmp/empty-template"
: > "$GIT_CONFIG_GLOBAL"
cd "$tmp/checkout with spaces"
git init -q --template="$tmp/empty-template"
git -c commit.gpgsign=false -c user.email=fixture@example.invalid -c user.name=fixture commit --allow-empty -qm fixture
expected="$(git rev-parse HEAD) $(git rev-parse 'HEAD^{tree}')"
[ "$(sh "$root/scripts/ci-checkout-evidence.sh" "$PWD")" = "$expected" ]
export GIT_TEST_ASSUME_DIFFERENT_OWNER=1
if git -c safe.directory= rev-parse HEAD > "$tmp/untrusted" 2>&1; then
    echo "Ownership mismatch negative control not exercised" >&2; exit 1
fi
grep -q 'dubious ownership' "$tmp/untrusted"
[ "$(sh "$root/scripts/ci-checkout-evidence.sh" "$PWD")" = "$expected" ]
test ! -s "$GIT_CONFIG_GLOBAL"
if git -c safe.directory= rev-parse HEAD > "$tmp/still-untrusted" 2>&1; then exit 1; fi
grep -q 'dubious ownership' "$tmp/still-untrusted"
mkdir child
if sh "$root/scripts/ci-checkout-evidence.sh" child > "$tmp/mismatch" 2>&1; then exit 1; fi
grep -q 'Not running in the expected checkout root' "$tmp/mismatch"
(cd child
    if sh "$root/scripts/ci-checkout-evidence.sh" . > "$tmp/not-root" 2>&1; then exit 1; fi
)
test ! -s "$GIT_CONFIG_GLOBAL"
echo 'PASS: trusted exact checkout identity, original ownership guard and global settings unchanged'
