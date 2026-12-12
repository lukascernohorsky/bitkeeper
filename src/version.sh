#!/bin/sh

# Copyright 2016 BitMover, Inc

# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at

#     http://www.apache.org/licenses/LICENSE-2.0

# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# generate the `bk bin`/version file for the current directory

if [ ! -d ../BitKeeper/etc ] && [ ! -d ../.bk ]; then
	if [ -f bkvers.txt ]; then
		cat bkvers.txt
	else
		stamp=${SOURCE_DATE_EPOCH:-}
		if [ -z "$stamp" ] && [ -f ../.bk-source-epoch ]; then
		    stamp=$(cat ../.bk-source-epoch)
		fi
		stamp=${stamp:-$(git log -1 --format=%ct 2>/dev/null)}
		stamp=${stamp:-$(date +%s)}
		utc=$(BK_BUILD_EPOCH="$stamp" "${BUILD_TCLSH:-${TCLSH:-tclsh}}" <<'EOF'
puts [clock format $::env(BK_BUILD_EPOCH) -gmt 1 -format %Y%m%d%H%M%S]
EOF
		) || exit 1
		printf '@VERS\nnone\n@UTC\n%s\n@TIME\n%s\n@TAG\nnone\n' "$utc" "$stamp"
	fi

else
	echo @VERS
	./bk changes -r+ -nd'$if(:TAGGED:){:TAGGED:}$else{:UTC:}'

	echo @UTC
	./bk changes -r+ -nd':UTC:'

	echo @TIME
	./bk changes -r+ -nd:TIME_T:

	echo @TAG
	./bk describe
fi

echo @BUILD_USER
if [ -n "${SOURCE_DATE_EPOCH:-}" ]; then
    printf '%s\n' 'reproducible@build'
elif [ -d ../BitKeeper/etc ] || [ -d ../.bk ]; then
    echo `./bk getuser -r`@`./bk gethost -r`
else
    printf '%s@%s\n' "$(id -un)" "$(hostname)"
fi
