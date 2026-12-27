#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Actual test snippets with inert commands; no BK, network or DNS.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' 0
trap 'exit 1' HUP INT TERM
sed -n '/^pull_push_count() ($/,/^)/p' "$root/src/t/t.pull-push" > "$work/count"
. "$work/count"
mkdir "$work/bin"
cat > "$work/bin/bk" <<'MOCK'
#!/bin/sh
case "$1" in
    prs)
        printf '1.1\n1.2\n'
        [ "$CASE" != countfail ]; exit $?;;
    gfiles)
        [ "$CASE" != pendinggfilesfail ] || exit 77
        echo tracked.txt; exit 0;;
    pending)
        n=15; [ "$CASE" != pendingshort ] || n=14
        while [ "$n" -gt 0 ]; do echo fixture; n=$((n-1)); done
        [ "$CASE" != pendingfail ]; exit $?;;
    push|pull)
        if [ "${BK_RSH:-}" = 'bk _usleep 1000' ]; then
            if [ "$CASE" != rshnotinvoked ] && [ "${BK_DEBUG:-}" = 1 ]; then
                printf 'CMD[0]=bk\nCMD[1]=_usleep\nCMD[2]=1000\nCMD[6]=bk-rsh-fixture.invalid\n' >&2
            fi
            printf '%s: no data?\n' "$1" >&2
            [ "$CASE" = rshzerosuccess ] && exit 0
            exit 1
        fi
        printf "Cannot resolve host 'bk-pull-push-unresolvable.invalid'.\n" >&2
        case "$CASE" in dnszero) exit 0;; dnswrong) exit 77;; esac
        [ "$1" = push ] && exit 4
        exit 255;;
esac
exit 99
MOCK
chmod +x "$work/bin/bk"
PATH="$work/bin:$PATH"; export PATH
cd "$work"
for CASE in countok countfail; do
    export CASE
    rc=0; pull_push_count 2 bk prs || rc=$?
    if [ "$CASE" = countok ]; then test "$rc" -eq 0; else test "$rc" -eq 1; fi
    echo "PASS: actual revision count $CASE"
done
# Existing historic pipeline wrongly accepts producer failure with two lines.
CASE=countfail; export CASE
actual=$(bk prs | wc -l); test "$actual" -eq 2
echo 'PASS: historical revision count falsely accepted producer failure'
for CASE in pendingok pendingfail pendinggfilesfail pendingshort; do
    export CASE
    rc=0; sh "$root/src/t/clone-pending-check.sh" 15 2>/dev/null || rc=$?
    if [ "$CASE" = pendingok ]; then test "$rc" -eq 0; else test "$rc" -eq 1; fi
    echo "PASS: pending 15 fixture $CASE"
done
# Actual DNS and inert remote-shell test blocks, with no external commands.
for prefix in 'Try pushing to an illegal hostname' 'Make sure illegal hostname error' 'And the same for pull -q' 'Push to something that is not there using BK_RSH' 'Pull from something that is not there using BK_RSH'; do
    awk -v prefix="$prefix" '/^echo \$N /{if(p)exit; if(index($0,prefix))p=1}p{print; if($0=="echo OK")exit}' "$root/src/t/t.pull-push" > "$work/block"
    test -s "$work/block"
    case "$prefix" in *BK_RSH) cases='rshok rshnotinvoked rshzerosuccess';; *) cases='dnsok dnszero dnswrong';; esac
    for CASE in $cases; do
        export CASE
        rc=0; (N= NL= Q=; fail(){ exit 1; }; . "$work/block") > "$work/fixture.log" 2>&1 || rc=$?
        case "$CASE" in *ok) test "$rc" -eq 0;; *) test "$rc" -eq 1;; esac
        echo "PASS: actual $prefix: $CASE"
    done
done
