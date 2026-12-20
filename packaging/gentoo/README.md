# Gentoo amd64 local overlay

Use Git, Python 3, Bash, GNU date and tar in a reviewed checkout.

```sh
out=$(sh scripts/package-community.sh gentoo)
cd "$out"
```

Copy overlay to /var/db/repos/bitkeeper-local on a disposable Gentoo
builder. Register that local path in /etc/portage/repos.conf/bitkeeper-local.conf
with the following settings. Keep the system gentoo repository available.

```ini
[bitkeeper-local]
location = /var/db/repos/bitkeeper-local
auto-sync = no
```

Copy the generated distfiles archive to the configured DISTDIR. The thin
Manifest records the file size, BLAKE2B and SHA-512. The ebuild deliberately
disables remote fetching. Review the local repository and test it with
the following commands on a builder accepting ~amd64 for this package.

```sh
emerge --pretend --verbose dev-vcs/bitkeeper::bitkeeper-local
FEATURES="test buildpkg" emerge --oneshot dev-vcs/bitkeeper::bitkeeper-local
bk version
bk help bk
emerge --unmerge dev-vcs/bitkeeper
```

The CI job checks generation, syntax, hashes and overwrite protection.
Native Portage resolution, package tests and GUI validation remain separate.
