#!/bin/sh
# Read commit/tree identity from the exact trusted Actions checkout. Container
# ownership may differ from the action's user. Do not edit Git configuration
# or widen safe.directory to any other path; limit the exception to these
# three read-only rev-parse invocations.
set -eu
[ "$#" -eq 1 ] || { echo "usage: $0 trusted-checkout-root" >&2; exit 2; }
root=$(CDPATH= cd -- "$1" && pwd -P)
[ "$(pwd -P)" = "$root" ] || { echo "Not running in the expected checkout root" >&2; exit 1; }
trusted_git()
{
    git -c safe.directory= -c "safe.directory=$root" -C "$root" "$@"
}
[ "$(trusted_git rev-parse --show-toplevel)" = "$root" ] || {
    echo "Expected checkout directory is not the Git root" >&2
    exit 1
}
commit=$(trusted_git rev-parse --verify HEAD)
tree=$(trusted_git rev-parse --verify 'HEAD^{tree}')
for hash in "$commit" "$tree"; do
    case "$hash" in *[!0-9a-f]*|'') exit 1;; esac
    case "${#hash}" in 40|64) ;; *) exit 1;; esac
done
[ "${#commit}" -eq "${#tree}" ] || exit 1
printf '%s %s\n' "$commit" "$tree"
