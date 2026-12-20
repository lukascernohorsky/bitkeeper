# Alpine x86_64 testing recipe

Prepare local inputs with Git, Python 3, GNU date and tar from a reviewed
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
and zlib use system packages. The job verifies recipe inputs only.
Before release, build on musl, inspect the APK contents and dependencies,
then test installation, CLI, GUI under Xvfb and removal in a clean jail
or container. Do not infer native compatibility from the recipe check.
