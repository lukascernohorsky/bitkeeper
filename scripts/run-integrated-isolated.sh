#!/bin/sh
# Hosted disposable runner only. Establish a loopback-only namespace;
# never run the tests on the host network, even if isolation fails.
set -eu
[ "$#" -eq 8 ] || exit 2
lane=$1 root=$2 checkout=$3 tree=$4 run=$5 attempt=$6 owner=$7 group=$8
case "$lane" in in-tree|object|gui|defensive-gui|defensive-[0-3]|memcheck-[0-3]) ;; *) exit 2;; esac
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
# Create a valid disposable Unix account with an unpredictable password
# hash. The SSH fixture only permits public-key authentication.
fixture_secret=$(openssl rand -hex 32)
test "${#fixture_secret}" -eq 64
case "$fixture_secret" in *[!0-9a-f]*) exit 1;; esac
fixture_hash=$(printf '%s\n' "$fixture_secret" | openssl passwd -6 -stdin)
unset fixture_secret
case "$fixture_hash" in '$6$'*) ;; *) exit 1;; esac
useradd -m -s /bin/sh -p "$fixture_hash" bkci
unset fixture_hash
passwd -S bkci | grep -Eq '^bkci P '
outer=$(mktemp -d /tmp/bk-integrated.XXXXXX)
chmod 0755 "$outer"
work=$outer/test
mkdir "$work" "$work/results"
source=$outer/source
exportdir=$outer/export
install -d -m 0700 -o bkci -g bkci "$exportdir"
install -d -m 0700 "$outer/sshd"
pid=
finish()
{
    rc=$?
    trap - EXIT
    if [ -n "$pid" ]; then kill "$pid" 2>/dev/null || :; wait "$pid" 2>/dev/null || :; fi
    # Export only generated evidence, not the SSH keys, home or repository.
    mkdir -p "$root/qualification-output"
    # The runner's private ancestors remain private. Stage evidence as the
    # test user, then copy only that evidence from the isolated directory.
    runuser -u bkci -- sh -ec 'cd "$1"; find . -type f -exec cp -P --parents "{}" "$2" \;' sh "$work/results" "$exportdir" || rc=1
    if find "$exportdir" ! -type d ! -type f -print | grep -q .; then
        echo 'Unexpected nonregular qualification evidence' >&2
        rc=1
    else
        cp -RP "$exportdir/." "$root/qualification-output/" || rc=1
    fi
    if find "$root/qualification-output" -type l -print | grep -q .; then
        find "$root/qualification-output" -type l -delete; rc=1
    fi
    # Export diagnostics only, never the transient test keys or hash.
    if [ -f "$outer/sshd/server.log" ]; then
        tail -40 "$outer/sshd/server.log"
        cp "$outer/sshd/server.log" "$root/qualification-output/ssh-fixture.log" || rc=1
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
# ssh refuses a client private key accessible to other users. Enforce the
# fixture permissions explicitly, independently of the runner's defaults.
chmod 0600 /home/bkci/.ssh/id_ed25519
test "$(stat -c '%a:%U:%G' /home/bkci/.ssh/id_ed25519)" = '600:bkci:bkci'
test "$(stat -c '%a:%U:%G' /home/bkci/.ssh)" = '700:bkci:bkci'
cp /home/bkci/.ssh/id_ed25519.pub /home/bkci/.ssh/authorized_keys
chown bkci:bkci /home/bkci/.ssh/authorized_keys
chmod 0600 /home/bkci/.ssh/authorized_keys
ssh-keygen -q -t ed25519 -N '' -f "$outer/sshd/hostkey"
chmod 0600 "$outer/sshd/hostkey"
test "$(stat -c '%a:%U:%G' "$outer/sshd/hostkey")" = '600:root:root'
awk -v hosts="localhost,127.0.0.1,$fqdn,$short" '{print hosts, $1, $2}' \
    "$outer/sshd/hostkey.pub" > /home/bkci/.ssh/known_hosts
chown bkci:bkci /home/bkci/.ssh/known_hosts
chmod 0600 /home/bkci/.ssh/known_hosts
test "$(stat -c '%a:%U:%G' /home/bkci/.ssh/authorized_keys)" = '600:bkci:bkci'
test "$(stat -c '%a:%U:%G' /home/bkci/.ssh/known_hosts)" = '600:bkci:bkci'
cat > "$outer/sshd/config" <<CONFIG
Port 22
AddressFamily inet
ListenAddress 127.0.0.1
HostKey $outer/sshd/hostkey
PidFile $outer/sshd/pid
AuthorizedKeysFile /home/bkci/.ssh/authorized_keys
PubkeyAuthentication yes
AuthenticationMethods publickey
StrictModes yes
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitEmptyPasswords no
PermitRootLogin no
HostbasedAuthentication no
UsePAM yes
AllowUsers bkci
AllowAgentForwarding no
AllowTcpForwarding no
X11Forwarding no
PermitTunnel no
Subsystem sftp internal-sftp
LogLevel VERBOSE
CONFIG
/usr/sbin/sshd -t -f "$outer/sshd/config"
/usr/sbin/sshd -T -f "$outer/sshd/config" -C user=bkci,host=localhost,addr=127.0.0.1 > "$outer/sshd/effective"
for policy in "listenaddress 127.0.0.1:22" "authenticationmethods publickey" "pubkeyauthentication yes" "strictmodes yes" "passwordauthentication no" "kbdinteractiveauthentication no" "permitrootlogin no" "hostbasedauthentication no" "permitemptypasswords no" "allowusers bkci" "authorizedkeysfile /home/bkci/.ssh/authorized_keys"; do
    grep -Fxq "$policy" "$outer/sshd/effective" || { echo "Missing isolated SSH policy: $policy" >&2; exit 1; }
done
/usr/sbin/sshd -D -e -f "$outer/sshd/config" > "$outer/sshd/server.log" 2>&1 &
pid=$!
i=0
until ss -ltn | grep -Eq "LISTEN.*127[.]0[.]0[.]1:22[[:space:]]"; do
    i=$((i+1)); test "$i" -lt 15; kill -0 "$pid"; sleep 1
done
runuser -u bkci -- ssh -o BatchMode=yes -o IdentityAgent=none -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -i /home/bkci/.ssh/id_ed25519 -o ConnectTimeout=2 localhost true
runuser -u bkci -- ssh -o BatchMode=yes -o IdentityAgent=none -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -i /home/bkci/.ssh/id_ed25519 "$fqdn" true
chown bkci:bkci "$work" "$work/results"
# The Actions checkout may sit below a 0700 runner directory. Use a fresh
# independent local clone (no hardlinks, credentials or copied Git config).
# Never change permissions of the runner's home or original checkout.
git -c safe.directory= -c "safe.directory=$root" clone --no-local --no-checkout \
    --depth 1 --no-tags -- "$root" "$source"
chown -R bkci:bkci "$source"
runuser -u bkci -- git -C "$source" -c core.hooksPath=/dev/null checkout --detach "$checkout"
runuser -u bkci -- git -C "$source" remote remove origin
test -z "$(runuser -u bkci -- git -C "$source" remote)"
test -z "$(runuser -u bkci -- git -C "$source" status --porcelain --untracked-files=all)"
cd "$source"
runuser -u bkci -- test -r "$source/scripts/run-integrated-tests.sh"
test "$(runuser -u bkci -- sh scripts/ci-checkout-evidence.sh "$source")" = "$checkout $tree"
printf 'PASS: independent exact checkout readable by test account\n'
# Keep the entire object-lane source tree read-only for the test account.
if [ "$lane" = object ]; then
    chmod -R a-w "$source"
    runuser -u bkci -- test ! -w "$source/scripts/run-integrated-tests.sh"
fi
# env -i prevents ambient CI credentials and proxy configuration reaching tests.
tini -s -- runuser -u bkci -- env -i PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin \
    HOME=/home/bkci USER=bkci LOGNAME=bkci LANG=C LC_ALL=C BK_NONET=YES \
    sh "$source/scripts/run-integrated-tests.sh" "$lane" "$source" "$work" "$checkout" "$tree" "$run" "$attempt"
