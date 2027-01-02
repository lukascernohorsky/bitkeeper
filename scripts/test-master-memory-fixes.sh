#!/bin/sh
# Exact selected memory ownership regressions. Run instrumentation with
# standard leak detection enabled; no excluded sanitizer checks.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cd "$root"
mode=${1:-0}
case "$mode" in 0|1|2) ;; *) exit 2;; esac
for spec in \
    GRAPH_COMP_SANITIZE:test-graph-compression-ownership-native.sh \
    CONSOLIDATED_LOG_SANITIZE:test-consolidated-log-ownership-native.sh \
    SHELLSPLIT_SANITIZE:test-shellsplit-growth-native.sh \
    MERGE_DB_SANITIZE:test-merge-db-ownership-native.sh \
    GET_OUTPUT_SANITIZE:test-get-output-ownership-native.sh
do
    var=${spec%:*}; file=${spec#*:}
    printf 'Running %s (sanitizer mode %s)\n' "$file" "$mode"
    env "$var=$mode" sh "scripts/$file"
done
printf 'PASS: all five selected memory regressions (mode %s)\n' "$mode"
