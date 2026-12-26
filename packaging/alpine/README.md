# Alpine x86_64 testing recipe

Prepare local inputs with Git, Python 3, GNU coreutils (including GNU mv) and tar from a reviewed
checkout. Use a new output directory for each snapshot.

```sh
sh scripts/vendor.sh fetch libtommath libtomcrypt
out=$(sh scripts/package-community.sh alpine)
cd "$out"
```

Copy the complete directory to a disposable Alpine builder with community
enabled, alpine-sdk and a configured unprivileged abuild account. Run
`abuild -r` under that account using its own signing setup. Do not copy
keys, personal configuration or a home directory into the source inputs.
Do not regenerate checksums to work around a verification failure.

This experimental recipe overrides the system-library policy for the two
Tom libraries to avoid assuming Alpine has matching binary packages. Both
archives are checked against the committed SHA-256 lock before generating
abuild SHA-512 entries. Their notices are included. Tcl/Tk, PCRE2, LZ4
and zlib use system packages.

## Native CI

The native job runs the generated prepare, build, check and package
functions on Alpine 3.23 x86_64 under an unprivileged user. No patches
are needed. CI assembles the staged files with apk mkpkg as one unsigned
test APK including documentation. This does not exercise abuild's normal
subpackage split or key management. Only the local APK is installed with
--allow-untrusted and networking disabled in the disposable container.
The test checks the CLI, Tcl, repository history and removal. The artifact
and SHA256SUMS are for testing only. Check the normal abuild output and GUI
separately before release.
