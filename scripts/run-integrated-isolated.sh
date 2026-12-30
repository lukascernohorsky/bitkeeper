#!/bin/sh
# Hosted disposable runner only. Establish a loopback-only namespace;
# never run the tests on the host network, even if isolation fails.
set -eu
[ "$#" -eq 8 ] || exit 2
lane=$1 root=$2 checkout=$3 tree=$4 run=$5 attempt=$6 owner=$7 group=$8
case "$lane" in in-tree|object|gui|defensive) ;; *) exit 2;; esac
test "$(id -u)" -eq 0
test "$(pwd -P)" = "$root"
test "$(sh scripts/ci-checkout-evidence.sh "$root")" = "$checkout $tree"
test ! -e "$root/qualification-output"
test ! -L "$root/qualification-output"
# unshare must supply a namespace with exactly the isolated loopback NIC.
test "$(ip -o link show | wc -l)" -eq 1
ip -o link show | grep -Eq '^[0-9]+: lo:'
ip link set lo up
test -z "$(ip -4 route show default)"
test -z "$(ip -6 route show default)"
printf 'PASS: isolated loopback network, no default route\n'
# A dedicated ephemeral account and SSH key, never real user credentials.
if id bkci >/dev/null 2>&1; then echo 'Unexpected existing test account' >&2; exit 1; fi
useradd -m -s /bin/sh bkci
outer=$(mktemp -d /tmp/bk-integrated.XXXXXX)
chmod 0755 "$outer"
work=$outer/test
mkdir "$work" "$work/results"
install -d -m 0700 "$outer/sshd"
pid=
finish()
{
    rc=$?
    trap - EXIT
    if [ -n "$pid" ]; then kill "$pid" 2>/dev/null || :; wait "$pid" 2>/dev/null || :; fi
    # Export only generated evidence, not the SSH keys, home or repository.
    mkdir -p "$root/qualification-output"
    chown bkci:bkci "$root/qualification-output" || rc=1
    runuser -u bkci -- sh -ec 'cd "$1"; find . -type f -exec cp -P --parents "{}" "$2" \;' sh "$work/results" "$root/qualification-output" || rc=1
    if find "$root/qualification-output" -type l -print | grep -q .; then
        find "$root/qualification-output" -type l -delete; rc=1
    fi
    chown -R "$owner:$group" "$root/qualification-output" || rc=1
    rm -rf "$outer"
    exit "$rc"
}
trap finish EXIT
trap 'exit 1' HUP INT TERM
short=$(hostname)
fqdn=bkci.example.test
{ printf '127.0.0.1 %s %s\n' "$fqdn" "$short"; cat /etc/hosts; } > "$outer/hosts"
mount --bind "$outer/hosts" /etc/hosts
test "$(getent hosts "$short" | head -1 | awk '{print $2}')" = "$fqdn"
install -d -m 0755 /run/sshd
install -d -m 0700 -o bkci -g bkci /home/bkci/.ssh
runuser -u bkci -- ssh-keygen -q -t ed25519 -N '' -f /home/bkci/.ssh/id_ed25519
cp /home/bkci/.ssh/id_ed25519.pub /home/bkci/.ssh/authorized_keys
chown bkci:bkci /home/bkci/.ssh/authorized_keys
chmod 0600 /home/bkci/.ssh/authorized_keys
ssh-keygen -q -t ed25519 -N '' -f "$outer/sshd/hostkey"
awk -v hosts="localhost,127.0.0.1,$fqdn,$short" '{print hosts, $1, $2}' \
    "$outer/sshd/hostkey.pub" > /home/bkci/.ssh/known_hosts
chown bkci:bkci /home/bkci/.ssh/known_hosts
/usr/sbin/sshd -D -f /dev/null -o "HostKey=$outer/sshd/hostkey" \
    -o "PidFile=$outer/sshd/pid" -o ListenAddress=127.0.0.1 \
    -o AddressFamily=inet -o PasswordAuthentication=no -o KbdInteractiveAuthentication=no \
    -o PermitRootLogin=no -o UsePAM=yes -o AllowUsers=bkci -o "Subsystem sftp internal-sftp" &
pid=$!
i=0
until runuser -u bkci -- ssh -o BatchMode=yes -o IdentityAgent=none -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -i /home/bkci/.ssh/id_ed25519 -o ConnectTimeout=2 localhost true; do
    i=$((i+1)); test "$i" -lt 15; kill -0 "$pid"; sleep 1
done
runuser -u bkci -- ssh -o BatchMode=yes -o IdentityAgent=none -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -i /home/bkci/.ssh/id_ed25519 "$fqdn" true
chown bkci:bkci "$work" "$work/results"
chown -R bkci:bkci "$root"
# Keep the entire object-lane source tree read-only for the test account.
if [ "$lane" = object ]; then chmod -R a-w "$root"; fi
# env -i prevents ambient CI credentials and proxy configuration reaching tests.
tini -s -- runuser -u bkci -- env -i PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin \
    HOME=/home/bkci USER=bkci LOGNAME=bkci LANG=C LC_ALL=C BK_NONET=YES \
    sh "$root/scripts/run-integrated-tests.sh" "$lane" "$root" "$work" "$checkout" "$tree" "$run" "$attempt"
