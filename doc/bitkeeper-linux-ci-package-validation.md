# Verify BitKeeper Linux snapshot packages from CI

Use this guide to validate a specific **development package** in a clean VM. It complements the build instructions: if you need to rebuild, follow the versioned [Arch recipe](https://github.com/lukascernohorsky/bitkeeper/blob/1f9be148595febfa65e8422b028bda04617c825a/packaging/arch/README.md), [Ubuntu recipe](https://github.com/lukascernohorsky/bitkeeper/blob/1f9be148595febfa65e8422b028bda04617c825a/packaging/ubuntu/README.md), or [RPM recipe](https://github.com/lukascernohorsky/bitkeeper/blob/1f9be148595febfa65e8422b028bda04617c825a/packaging/rpm/README.md). Nothing in this guide publishes to a distribution repository or to OBS.

## Start with one revision

Take all packages and evidence for a comparison from the same GitHub Actions revision. Record the full head SHA, workflow run and attempt, distro release, package architecture and exact filename. For a pull-request run, distinguish the PR head listed on the run from the actual checked-out commit; Actions can build a synthetic merge commit. The CI checkout log is the source for that distinction. On a rerun, compare the actual checkout and the package artifact again rather than relying on a filename.

The following seven targets passed together for [PR #110](https://github.com/lukascernohorsky/bitkeeper/pull/110) at head `1f9be148595febfa65e8422b028bda04617c825a`. This is a dated example, not a moving support matrix or a release recommendation. The links go to the test artifacts; GitHub may require sign-in, and expired artifacts must be rebuilt from the recorded revision.

| Target | Architecture | Test artifact |
| --- | --- | --- |
| Arch Linux | Arch x86_64 | [`bitkeeper-arch-x86_64-testing`](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50646198439/artifacts/17373529985) |
| Ubuntu 24.04 LTS | amd64 | [`bitkeeper-ubuntu-24.04-amd64-testing`](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50646198424/artifacts/17374233094) |
| Ubuntu 26.04 LTS | amd64 | [`bitkeeper-ubuntu-26.04-amd64-testing`](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50646198424/artifacts/17374043508) |
| Fedora 44 | x86_64 | [`bitkeeper-fedora-44-x86_64-testing`](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50646198413/artifacts/17374442026) |
| AlmaLinux 10 | x86_64 | [`bitkeeper-almalinux-10-x86_64-testing`](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50646198413/artifacts/17374302819) |
| openSUSE Leap 16.0 | x86_64 | [`bitkeeper-opensuse-leap-16.0-x86_64-testing`](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50646198413/artifacts/17374246309) |
| openSUSE Tumbleweed | x86_64 | [`bitkeeper-opensuse-tumbleweed-x86_64-testing`](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50646198413/artifacts/17373739534) |

**Not covered by these runs:** Ubuntu ARM64, Manjaro, EndeavourOS and CachyOS. The Arch job exercises plain Arch x86_64, not its derivatives. A green container test does not prove installation on a physical desktop, upgrade from an older package, package signatures, or readiness for OBS. Windows and Debian have separate validation paths; neither is inferred from this table.

## Inspect before installing

1. Start a VM matching the target release and architecture, and take a snapshot. Use a disposable regular account and a separate test repository. Do not mount real repositories, an SSH agent, or production credentials.
2. Extract the GitHub artifact ZIP. On RPM targets, pick the **binary** `.rpm` for the target; a `.src.rpm` is a rebuild input, not an installable BitKeeper binary.
3. Set `pkg` to the exact path to the single file you selected. Record the SHA-256 of that file, not just the ZIP. A locally recorded hash establishes which bytes were tested; it does not authenticate the publisher. If there is a trusted checksum or signature for a release, verify it separately.
4. Inspect the package metadata and compare the reported name, version and architecture to the expected target. Fedora's RPM, for example, is not a substitute for AlmaLinux or openSUSE.

```sh
# Replace this with the exact path to your downloaded package.
pkg='./bitkeeper-package-from-ci'
test -f "$pkg" || exit 1
sha256sum "$pkg"

# Run only the matching line.
pacman -Qip "$pkg"                             # Arch
dpkg-deb --field "$pkg" Package Version Architecture  # Ubuntu
rpm -qip "$pkg"                                # RPM targets
```

Install via the target's own package manager in the VM: `sudo pacman -U "$pkg"` (Arch), `sudo apt install "$pkg"` (Ubuntu, with a path starting with `./` or `/`), `sudo dnf install "$pkg"` (Fedora or AlmaLinux), or `sudo zypper install "$pkg"` (openSUSE). Read the transaction summary before accepting it. If policy rejects the unsigned snapshot, stop; do not lower verification globally. Use a trusted package or a package signed with your test environment's authorized trust configuration.

## Verify the installed copy

Run the following checks as the regular test account, starting in a fresh temporary directory. The goal is to catch dependency, PATH and packaging issues that are invisible when running a binary from the source checkout.

| Check | Expected result |
| --- | --- |
| `command -v bk` and `bk version` | `bk` resolves to the package-owned executable, not an older local copy; version matches the intended build. |
| [Installed smoke script](https://github.com/lukascernohorsky/bitkeeper/blob/1f9be148595febfa65e8422b028bda04617c825a/scripts/smoke-installed.sh), invoked from the matching checkout as `sh scripts/smoke-installed.sh /usr/bin/bk gui` | CLI, disposable repository operations and GUI checks complete. Run inside a graphical session or with `xvfb-run -a` as shown by CI. If your distro installs elsewhere, pass the actual package-owned executable. |
| Remove BitKeeper using the same package manager | The package-owned executable is removed. Verify that the test repository and its files remain on disk. Reinstall the same trusted version in the disposable VM to verify that its history remains readable. |
| Optional release-candidate upgrade test | Revert to a clean VM snapshot, install the previous **trusted** package, make a throwaway repo with recorded history, then upgrade to the candidate. Verify existing history and files, CLI and GUI, and uninstall. Record this separately from CI. |

Use the [Arch workflow](https://github.com/lukascernohorsky/bitkeeper/blob/1f9be148595febfa65e8422b028bda04617c825a/.github/workflows/arch-package.yml), [Ubuntu workflow](https://github.com/lukascernohorsky/bitkeeper/blob/1f9be148595febfa65e8422b028bda04617c825a/.github/workflows/ubuntu-packages.yml) and [RPM workflow](https://github.com/lukascernohorsky/bitkeeper/blob/1f9be148595febfa65e8422b028bda04617c825a/.github/workflows/rpm-packages.yml) as the exact reference for what CI does. Arch verifies the source archive, confirms a modified archive is rejected, builds unprivileged, then installs, runs the CLI/GUI smoke check and removes the package. Ubuntu builds a binary from the Debian source package outside Git, then exercises the installed CLI, Tcl/Tk and repository operations. The RPM jobs rebuild binaries from a source RPM outside Git and test the installed CLI and GUI.

## Classify failures before changing code

| Where it failed | What to record or try next |
| --- | --- |
| Container did not start | Record the image, registry and precise error. In [one Ubuntu 24.04 attempt](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50636803230/job/156247756560), Amazon ECR Public returned `toomanyrequests: Data limit exceeded` before the build. Do not classify that as a BitKeeper build failure. Rerun the same revision to separate infrastructure from code; the later combined run reached both build and installed smoke. If changing the registry, verify the official image and keep the test stages unchanged. |
| Source or binary package did not build | Save the first failing command and log excerpt. For Ubuntu/RPM, reproduce the build from the exported source package outside Git, not only from a working checkout. |
| Package installs but GUI or CLI fails | Record the exact package hash, resolved `bk` path and relevant dependency versions. Compare against the installed smoke test, not a binary under `src/`. |
| One target was skipped | Mark it **not tested**. Another target or older successful revision does not supply evidence for it. |

For a report, keep the full revision, run URL and attempt, package filename and SHA-256, OS release and CPU architecture, and the result of install, CLI, GUI, upgrade (if run) and removal. Share only redacted logs; do not attach signing keys, credentials, or data from real repositories.

Test qualification must distinguish a successful command from missing output.
The installed Tcl smoke executes a script file, required ELF dependency readers
must succeed before their output is inspected, and reproducibility symbol
inventories cannot be empty. An explicitly requested GUI test run must fail
if Wish cannot initialize; an empty legacy test selection is not a pass.
These checks do not replace the full platform regression runs.

For staged and relocated installations, the smoke test can take the expected
internal executable directory and shared-data directory as two additional
arguments. It compares the physical directories actually selected by BitKeeper,
not just whether a help file exists. Missing or unrelated existing paths fail;
symlink aliases of the correct physical directory are accepted. This guards
against a relocated installation silently using another installation's data.

The relocation integration fixture copies a dedicated installation stage into
temporary storage, creates a disposable repository outside it, and moves the
copy twice. It verifies both exact historical file revisions, unchanged root
identifier, newest changeset, bk check, public symlink and private executable.
An inherited path pointing at the removed first stage must not change the
selected installation. The existing GUI lane performs its actual GUI smoke in
the final location; the bundled lane also asserts the actual Tcl and Tk script
library directories and Tcl 9.1 minimum. System installations use their OS
libraries. The original installation stage and user's repositories are untouched.
