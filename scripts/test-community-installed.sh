#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Run only as the unprivileged test user inside the throwaway container.
set -eu
test "$(id -u)" -ne 0
export BK_NONET=YES BK_HOST=bkci.example.test BK_TEST_HOME="$HOME"
cd "$HOME"
bk=/usr/bin/bk
sh /test/scripts/smoke-installed.sh "$bk" cli
"$bk" setup -Fcheckout=get repository
cd repository
trap '"$bk" uniq_server --quit >/dev/null 2>&1 || :' EXIT
printf 'local package test\n' > tracked
"$bk" new -q tracked
"$bk" commit -qycommunity-test
"$bk" changes > history
grep -q community-test history
test "$("$bk" get -p -r1.1 tracked)" = 'local package test'
