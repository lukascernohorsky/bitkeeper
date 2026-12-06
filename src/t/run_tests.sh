#!/bin/sh

cd "$(dirname "$0")" || exit 1
PATH=$(cd .. && pwd):$PATH
export PATH
exec ./doit -v "$@"
