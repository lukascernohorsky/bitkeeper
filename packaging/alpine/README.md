# Alpine x86_64 testing recipe

Prepare local inputs with Git, Python 3, GNU coreutils (including GNU mv) and tar from a reviewed
checkout. Use a new output directory for each snapshot.

```sh
out=$(sh scripts/package-community.sh alpine)
cd "$out"
```

Copy the complete directory to a disposable Alpine builder with community
enabled, alpine-sdk and a configured unprivileged abuild account. Run
`abuild -r` under that account using its own signing setup. Do not copy
keys, personal configuration or a home directory into the source inputs.
Do not regenerate checksums to work around a verification failure.

The recipe verifies a single source archive and uses system OpenSSL 3,
Tcl/Tk, PCRE2, LZ4 and zlib.


## Native CI

The native job runs the generated prepare, build, check and package
functions on Alpine 3.23 x86_64 under an unprivileged user. No patches
are needed. CI assembles the staged files with apk mkpkg as one unsigned
test APK including documentation. This does not exercise abuild's normal
subpackage split or key management. Only the local APK is installed with
--allow-untrusted and networking disabled in the disposable container.
The test checks the CLI, Tcl, repository history and removal. The artifact
and SHA256SUMS are for testing only. Check the normal abuild output separately before release.

The opt-in `Native Alpine default GUI package` workflow exercises the
unchanged default recipe. It verifies installed Tcl/Tk >= 8.6 and OpenSSL 3
dependency metadata, the system-runtime GUI layout, native Diff and Check In
inside a disposable Xvfb session, a local repository round trip, removal
and the testing APK checksum. Xvfb and fonts are test-only dependencies;
this does not qualify production signing or the normal abuild subpackages.
A registry failure before container startup is not native test evidence.

## Optional system Tcl CLI variant

Generate a distinct local recipe and output directory for the no-GUI
variant:

```sh
out=$(sh scripts/package-community.sh alpine-cli)
cd "$out"
```

The generated package is named `bitkeeper-cli`; it depends on Tcl 8.6
or newer, not Tk. Its negative dependency `!bitkeeper` prevents
co-installation with the GUI package because both own the same installed
paths. Remove the other variant before switching. Both recipes use the
same verified source archive and system libraries. The CLI recipe uses
`--disable-gui --with-tcl=system` and checks the staged layout.

The optional native Alpine CI job builds, installs and removes a local
unsigned testing APK in a fresh Alpine 3.23 container without Tk.
It validates installed dependency metadata, the absence of private
runtime and GUI assets, Tcl and a local repository round trip.
The normal `abuild -r` packaging/signing workflow and subpackage split
are still separate release qualification steps.
