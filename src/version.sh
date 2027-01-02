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

legacy=0
if [ ! -e ../.git ] && { [ -d ../BitKeeper/etc ] || [ -d ../.bk ]; }; then
    legacy=1
fi
bk=${BK_VERSION_COMMAND:-./bk}
if [ "$legacy" -eq 0 ]; then
	if [ -f bkvers.txt ]; then
		cat bkvers.txt
	else
		stamp=${SOURCE_DATE_EPOCH:-}
		if [ -z "$stamp" ] && [ -f ../.bk-source-epoch ]; then
		    stamp=$(cat ../.bk-source-epoch)
		fi
        if [ -z "$stamp" ] && [ -e ../.git ]; then
            stamp=$(git log -1 --format=%ct 2>/dev/null)
        fi
		stamp=${stamp:-$(date +%s)}
		utc=$(BK_BUILD_EPOCH="$stamp" "${BUILD_TCLSH:-${TCLSH:-tclsh}}" <<'EOF'
puts [clock format $::env(BK_BUILD_EPOCH) -gmt 1 -format %Y%m%d%H%M%S]
EOF
		) || exit 1
		printf '@VERS\nnone\n@UTC\n%s\n@TIME\n%s\n@TAG\nnone\n' "$utc" "$stamp"
	fi

else
    if [ ! -x "$bk" ]; then
        printf '%s\n' 'Legacy source version requires the newly built bk executable.' >&2
        exit 1
    fi
    echo @VERS
    "$bk" changes -r+ -nd'$if(:TAGGED:){:TAGGED:}$else{:UTC:}' || exit 1
    echo @UTC
    "$bk" changes -r+ -nd':UTC:' || exit 1
    echo @TIME
    "$bk" changes -r+ -nd:TIME_T: || exit 1
    echo @TAG
    "$bk" describe || exit 1
fi

echo @BUILD_USER
if [ -n "${SOURCE_DATE_EPOCH:-}" ]; then
    printf '%s\n' 'reproducible@build'
elif [ "$legacy" -eq 1 ]; then
    user=$("$bk" getuser -r) || exit 1
    host=$("$bk" gethost -r) || exit 1
    printf '%s@%s\n' "$user" "$host"
else
    printf '%s@%s\n' "$(id -un)" "$(hostname)"
fi
