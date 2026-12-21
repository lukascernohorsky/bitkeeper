# DOC-06 — BitKeeper server administration

Administrator guide for a FreeBSD jail or Linux server. The BitKeeper command
reference was reviewed at stable revision
`74f05bd83ff89b6ccce2108f8ba225bad934917a` (2026-12-19).
This is a proposed deployment procedure; no server or listening port was
created and the security configuration has not been penetration-tested.

## 1. Recommended deployment

```text
Developer workstation
       |
       | OpenSSH, authenticated + encrypted
       v
FreeBSD jail / Linux VM (unprivileged BitKeeper service account)
       |
       +-- /srv/bitkeeper/repos/      authoritative repositories
       +-- /srv/bitkeeper/log/        restricted operational logs
       |
       +-- ZFS / separate backup host (admin-managed)
```

Prefer SSH to an Internet-facing standalone bkd. The bkd manual explicitly
describes the standalone service as lacking general authentication/security.
Disabling push or changing directories is not a substitute for OS isolation,
SSH authentication and access control. Do not expose the unencrypted BK/HTTP
protocol on a public interface. Do not enable unsafe mode (-U), symlink
escape mode (-S), rsh or unrestricted command lists on exposed daemons.

For a FreeBSD host with jails, keep the daemon in a dedicated jail,
mount only necessary datasets, restrict outbound/ingress networking and
manage snapshots on the host. A Linux VM or container can apply equivalent
isolation. Avoid mounting the host's whole filesystem into the service.

## 2. Prepare and verify the host

Install the native package or reviewed build, with a matching client version.
The package is not presumed to be in the official FreeBSD/Debian repositories.
Example setup, as root on the server or inside the jail after reviewing paths:

```sh
# FreeBSD: create a dedicated account with /bin/sh and a private home.
pw useradd bkuser -m -s /bin/sh
install -d -m 0750 -o bkuser -g bkuser /srv/bitkeeper
install -d -m 0750 -o bkuser -g bkuser /srv/bitkeeper/repos
install -d -m 0750 -o bkuser -g bkuser /srv/bitkeeper/log
```

On Debian/Linux use a normal dedicated account creation tool instead, such as
`adduser --disabled-password --gecos "" bkuser` (Debian), then the same directory
creation approach. Verify the group name and filesystem permissions before
using the examples. Do not reuse a system administrator account.

As the service account, create a disposable test repository:

```sh
cd /srv/bitkeeper/repos
command -v bk
bk version
bk setup lab
cd lab
printf 'BitKeeper server lab\n' > README.txt
bk new README.txt
bk commit -y'Initial lab repository'
bk status
bk pending
```

Do not create a fresh empty repository as a replacement for existing
history: clone the verified existing repository into the destination instead.

## 3. SSH transport (recommended)

Configure OpenSSH on the server with per-user or controlled service-account
public keys. Require a verified server host-key fingerprint and prefer
passphrased keys/agent use. Never disable host-key checking. For multi-user
deployments, use separate OS identities and reviewed group/ACL ownership; a
shared SSH account grants shared operating-system rights.

Generate a key on the client when needed:

```sh
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_bitkeeper
```

Install only its public key into the approved account's authorized_keys by a
trusted administrative channel. Keep the private key local. Example client
configuration in ~/.ssh/config:

```sshconfig
Host bk-lab
    HostName bk.example.org
    User bkuser
    IdentityFile ~/.ssh/id_ed25519_bitkeeper
    IdentitiesOnly yes
    StrictHostKeyChecking yes
```

Replace the example domain. Verify the SSH host key out of band and enroll
it securely in known_hosts before connecting. Ensure the actual noninteractive
login environment can find bk. Example client verification:

```sh
ssh bk-lab 'command -v bk && bk version'
```

If changing sshd configuration, validate with `sshd -t` and keep an existing
administrative session open until a new connection succeeds. Limit users,
disable root login, review password/keyboard-interactive authentication and
forwarding policy. Do not copy generic sshd settings into a production jail
without checking existing Match blocks and recovery access.

The BitKeeper manual supports scp-style SSH and ssh:// URLs. For an absolute
path in an ssh:// URL, use two slashes after the hostname.

```sh
bk clone bk-lab:/srv/bitkeeper/repos/lab lab-work
cd lab-work
bk parent
bk status
bk changes -aR
```

Equivalent:

```sh
bk clone ssh://bk-lab//srv/bitkeeper/repos/lab lab-work-2
```

Run the clone examples in new directories. SSH starts the remote bkd for a
specific operation and closes the connection afterward; a persistent bkd
listener is unnecessary for this method. Verify first on the isolated test
server that the local ssh configuration alias/identity is honored. The URL
manual describes an old rsh fallback; ensure OpenSSH really is available and
do not configure BK_RSH to use rsh.

## 4. Access control and review policy

| Role | Access proposal |
| --- | --- |
| Repository administrator | dedicated account, maintainer rights to repo data |
| Developer | authenticated write access only to approved repositories |
| CI | dedicated minimal account/key, no deployment credentials |
| Read-only user | no write permission; separate reviewed read-only export or clone |
| Backup operator | limited backup privileges, unrelated to user authentication |

Repository write access is powerful. Establish separate directories/accounts
or groups for different projects and verify permissions with actual clone,
pull and denied push cases. The native SSH method launches the remote command
under the account's rights; it is not itself a per-repository authorization
layer. Restrict command/shell access only after testing the exact BitKeeper
SSH invocation; a generic forced shell may break synchronization or allow
more access than intended.

Before production, test authorization for nested components as well as the
product and BAM server. Do not expose keys or credentials via repository
configuration, command logs or triggers.

## 5. Optional isolated bkd / BK-Web

Only for an isolated lab or a carefully reviewed read-only mirror. Run as
the dedicated account at the exact repository root. Start in the foreground
so its lifecycle is visible:

```sh
cd /srv/bitkeeper/repos/lab
bk bkd -D -C -xcd -xpush -p127.0.0.1:14690
```

The bkd manual documents -D (foreground debug), -C (directory confinement),
-xcd (exclude cd), -xpush (exclude push) and the explicit address:port
binding. Confirm the listening socket on the server (FreeBSD: sockstat;
Linux: ss) and confirm a clone succeeds and a push is rejected from the
intended test client. Use a disposable copy for tests.

From a client with authorized SSH access, optionally establish a local
forward through the reviewed SSH server (only where forwarding policy permits):

```sh
ssh -N -L 127.0.0.1:14691:127.0.0.1:14690 bk-lab
```

With the tunnel active, in another shell:

```sh
bk clone bk://127.0.0.1:14691 lab-mirror-test
```

BK/Web can be viewed through the same local tunnel at
http://127.0.0.1:14691/ if the workflow and web feature are available.
Do not assume the historical HTTP service supports modern TLS or arbitrary
reverse-proxy configurations. Use an SSH tunnel or private VPN rather than
publishing this port on HAProxy/Internet. None of these flags constitutes a
security certification.

## 6. Logs, monitoring and service lifecycle

Prefer the SSH-on-demand model in production. For the optional persistent
lab listener, use your OS service manager to supervise an unprivileged,
foreground process, a fixed working directory and restricted logs.
The manual documents -l LOG and -P PIDFILE for bkd; prefer supervisor-owned
lifecycle over ad hoc PID-file scripts. Do not enable the old Red Hat init
example or Windows legacy service installation by default.

Monitor:

- SSH authentication failures and unexpected source addresses;
- disk space, inode availability, filesystem/pool health;
- failed push/pull, lock errors, repository checks and backup age;
- repository version, product/component and BAM availability;
- unexpected configuration drift and old runnable artifacts.

Keep logs accessible only to maintainers and rotate them according to local
policy. Avoid writing access logs into version-controlled directories.

## 7. Upgrade and operational acceptance

1. Announce maintenance and pause writes and CI.
2. Check pending work, repository locks, full component availability and BAM.
3. Create a verified independent backup; test restoration.
4. Install the selected local package/build through its package manager or
   documented native installation. Do not use the historical HTTP upgrade.
5. On a test restore verify clone, pull, push, conflict behavior and checks.
6. Reopen service only after review; retain the old application artifact and
   the backup until rollback/restore has been tested.

## References

[BitKeeper bkd manual](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-bkd.1),
[URL syntax](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/man/man1/bk-url.1),
[bkd regression](https://github.com/lukascernohorsky/bitkeeper/blob/74f05bd83ff89b6ccce2108f8ba225bad934917a/src/t/t.bkd),
[OpenSSH client configuration](https://man.openbsd.org/ssh_config),
[OpenSSH server configuration](https://man.openbsd.org/sshd_config).
See also nested-repositories.md and backup-recovery.md. The BitKeeper syntax
was verified against source documentation; deployment, ACL and compatibility
testing remains required in a disposable environment.
