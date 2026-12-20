# BitKeeper — distribution build guide

Status: implementation plan and operator runbook; commands for existing functionality are distinguished from proposed packaging. No credentials are included. Target source: `lukascernohorsky/bitkeeper`, development branch `build/deps`. Publish only an explicitly approved, CI-tested immutable commit or tag.

## 1. Targets and policy

| Target | Format | Build infrastructure |
|---|---|---|
| Debian 13 and later | DEB | OBS |
| Ubuntu supported releases | DEB | OBS |
| openSUSE, Fedora, other RPM distributions | RPM | OBS |
| Arch Linux | pkg.tar.zst | OBS if target available; otherwise native clean chroot |
| EndeavourOS | Arch package | Arch baseline plus installation test |
| Manjaro | Arch package | Separate build/test against Manjaro repositories |
| CachyOS | Arch package | Generic x86_64 baseline; optimized variants optional and separately tested |
| FreeBSD | pkg | Poudriere, separate future work |
| Windows/macOS | Native artifacts | GitHub Actions |

Start with x86_64 and add ARM64 only where the distribution and build target support it. Arch Linux ARM is a separate target, not assumed compatible. Do not mix Arch and Manjaro repositories. Verify target availability on the actual OBS instance; derivative-specific repositories may require custom workers or a separate native build pipeline.

## 2. OBS account and project setup

Install `osc` in a Debian jail or Linux workstation (`sudo apt install osc` on Debian). Authenticate interactively with `osc -A https://api.opensuse.org ls`. Use the account's real OBS namespace in place of `YOUR_OBS_USER`. Keep credentials outside the checkout; restrict permissions on the client configuration and never upload it.

```sh
osc meta prj -e home:YOUR_OBS_USER:BitKeeper:Testing
osc meta pkg -e home:YOUR_OBS_USER:BitKeeper:Testing bitkeeper
osc meta prj -e home:YOUR_OBS_USER:BitKeeper:Stable
osc meta pkg -e home:YOUR_OBS_USER:BitKeeper:Stable bitkeeper
osc repositories home:YOUR_OBS_USER:BitKeeper:Testing
```

In the OBS web UI add available distribution repositories and architectures. Disable publishing for Testing if it should remain a staging area. OBS hosted projects may expose sources and logs publicly; do not upload private material. Confirm license and redistribution obligations before publishing.

## 3. Source preparation and manual upload

```sh
git clone https://github.com/lukascernohorsky/bitkeeper.git
cd bitkeeper
git fetch --tags
git checkout --detach APPROVED_COMMIT_OR_TAG
git rev-parse HEAD
git status --porcelain
make dist-core
```

Use a clean checkout and the generated core archive, not a tarball of the working directory. Inspect its contents and calculate SHA-256 (`sha256sum` on Linux, `sha256` on FreeBSD). Record commit, source epoch, archive digest and package version. Do not include `.git`, local configuration, test credentials, private keys or unreviewed files. Existing archive generation uses `scripts/dist.sh core`; inspect the generated filename and top-level directory before packaging.

In a separate directory:

```sh
osc checkout home:YOUR_OBS_USER:BitKeeper:Testing bitkeeper
cd home:YOUR_OBS_USER:BitKeeper:Testing/bitkeeper
# Copy only reviewed source archives and distribution recipes here.
osc addremove
osc status
osc diff
osc commit -m 'Import approved BitKeeper source release'
osc results
osc rebuild
```

Use `osc buildlog REPOSITORY ARCH` from the package checkout. `osc getbinaries REPOSITORY ARCH` downloads results. A rebuild uses the current OBS source revision; it does not fetch a newer Git commit automatically.

## 4. Debian 13+

Existing local binary build: `make package-deb` (or `sh scripts/package-deb.sh`). Current recipe uses debhelper 13, pkgconf, file, perl, gperf, groff >= 1.23, ghostscript, bison, flex, libtommath-dev, libtomcrypt-dev, libpcre2-dev, liblz4-dev, zlib1g-dev, tcl and tk. Existing configure flags: `--prefix=/usr --libexecdir=/usr/lib/bitkeeper --with-deps=system`; tests: `make test-build`; staged install: `make install DESTDIR=...`.

For OBS, prepare a real Debian source package (not yet implemented by the binary-only script): reviewed `debian/changelog`, `debian/copyright`, `debian/control`, `debian/rules`, `debian/source/format` with `3.0 (quilt)`, and correctly named `bitkeeper_VERSION.orig.tar.gz`. From the prepared source tree run `dpkg-buildpackage -S -us -uc`. Upload the `.dsc`, original tarball and Debian tarball referenced by the `.dsc`. Verify with `dpkg-source -x FILE.dsc`. Replace placeholder maintainer with an approved public packaging identity. Ubuntu requires separate dependency validation.

## 5. RPM targets

Prepare `packaging/rpm/bitkeeper.spec` with explicit Source0, version/release, reviewed SPDX license expression, per-distribution BuildRequires and runtime requirements, `%build`, `%install`, `%check` and `%files`. Use the same configure flags and staged install as Debian, with the appropriate RPM macros for paths. Validate with `rpmbuild -ba bitkeeper.spec` in a suitable build environment or OBS. Do not assume Fedora and openSUSE package dependency names match. Check ownership, executable paths, GUI resources, man pages and license files. No RPM recipe is claimed to be complete yet.

## 6. Arch Linux and derivatives

### Native build preparation

On a disposable Arch build host, as an ordinary user:

```sh
sudo pacman -Syu --needed base-devel devtools git
```

Prepare `packaging/arch/PKGBUILD` and generated `.SRCINFO` in a dedicated packaging directory. The recipe must pin a source archive SHA-256, use a reviewed license expression, define `pkgver`, `pkgrel`, `arch`, `depends`, `makedepends`, `source` and `sha256sums`. Candidate dependencies to verify against target repositories: `tcl`, `tk`, `libtommath`, `libtomcrypt`, `pcre2`, `lz4`, `zlib`, `diffutils`, `patch`, `gzip`, `perl`, `gperf`, `groff`, `ghostscript`, `bison`, `flex`, `pkgconf`. Classify runtime dependencies using actual ELF linkage and tool usage; do not assume every library is available in every derivative.

Proposed recipe function bodies (not a complete PKGBUILD):

```bash
build() {
  cd "$srcdir/$source_directory"
  ./configure --prefix=/usr --libexecdir=/usr/lib/bitkeeper --with-deps=system
  make
}
check() {
  cd "$srcdir/$source_directory"
  make test-build
}
package() {
  cd "$srcdir/$source_directory"
  make install DESTDIR="$pkgdir"
}
```

Set `source_directory` to the verified archive directory. Use a generic x86_64 build, not `-march=native`. Include required license notices and ensure no files are installed outside `$pkgdir`. Do not run makepkg as root.

After completing and reviewing the recipe:

```sh
makepkg --verifysource
makepkg --printsrcinfo > .SRCINFO
extra-x86_64-build
```

The devtools clean-chroot helper builds against Arch repositories; verify the installed devtools version and available helper names. Inspect the resulting package with `pacman -Qip ./PACKAGE.pkg.tar.zst` and `pacman -Qlp ./PACKAGE.pkg.tar.zst`. Install only in a disposable target VM using `sudo pacman -U ./PACKAGE.pkg.tar.zst`. Run CLI, GUI, repository lifecycle and uninstall tests.

### OBS integration

Check whether the chosen OBS instance offers an Arch repository and architecture. If available, create a separate Arch package container if needed, upload the PKGBUILD and source files in the layout required by that OBS target, and test the build. Do not assume the public instance supports every derivative or that a successful Arch build certifies Manjaro.

If OBS lacks a target, use a dedicated Linux runner with devtools for Arch or a native clean environment for the derivative. Publish only verified package artifacts to a separate repository. EndeavourOS may reuse the generic Arch package after testing. Manjaro should use its own repository snapshot and branch. CachyOS should test the generic package first; optimized builds must be separate and explicitly labelled.

For an independently hosted Arch repository, generate a database in a staging directory with `repo-add bitkeeper.db.tar.gz ./PACKAGE.pkg.tar.zst`, sign packages and database using a separately provisioned signing environment, then publish atomically. Do not disable pacman signature verification. AUR publication is optional and separate: publish reviewed PKGBUILD and `.SRCINFO`, not credentials or binary artifacts; check for existing package ownership and naming conflicts first.

## 7. GitHub integration (proposed)

Create `.github/workflows/obs-build.yml` on the default branch with `workflow_dispatch` inputs `revision` and `target` (testing/stable). Resolve the revision to an immutable SHA, require successful CI for that SHA, and use an explicit allowlist of OBS projects. Stable requires an approved protected environment. Generate source artifacts in a job without OBS credentials; a separate publishing job receives only the reviewed artifacts. Use `permissions: contents: read`, pinned action revisions, concurrency per OBS project, and no secret-bearing jobs on untrusted PRs. Do not interpolate user inputs into shell source. Use an OBS-supported authentication method verified for the instance, with least privilege; store credentials only in GitHub environment secrets or a dedicated secret store. No secret values in YAML.

Once implemented, manual invocation:

```sh
gh workflow run obs-build.yml -f revision=APPROVED_TAG -f target=testing
gh run list --workflow obs-build.yml
```

Alternatively configure OBS SCM source services for a pinned commit, and trigger `osc service remoterun PROJECT PACKAGE`. This imports source only; recipes and source naming still need validation. Webhooks are optional and should not publish stable builds automatically. Do not expose webhook secrets in URLs or logs.

## 8. Security and publication gates

- Never commit OBS client configuration, tokens, private SSH/GPG keys, certificates with private keys, `.env` files, or secret-bearing logs. Keep signing keys separate from build workers. Public verification keys may be distributed after approval.
- Use explicit upload allowlists rather than uploading an entire checkout. Inspect staged changes and archives before every upload. Disable shell tracing around credentials; do not print environment variables or authorization headers. Do not rely solely on log masking.
- Use short-lived or scoped credentials where supported; rotate and revoke immediately if exposed. Removing a secret from the latest commit does not remove it from history.
- Record SHA-256, source commit, target, architecture, build result, package version, dependency inventory and SBOM. Checksums do not authenticate publishers; use signed repository metadata and appropriate package signatures.
- Test clean installation, upgrade, removal, CLI and GUI, repository creation, commit and clone. Keep Windows desktop testing deferred and explicitly unverified.
- Promote identical tested source revisions from Testing to Stable only after all selected targets pass. Keep prior package versions available for rollback; do not silently replace published bytes under the same version.

## 9. Implementation sequence

1. Source archive and version manifest; review licenses.
2. Debian source recipe and OBS testing project.
3. Manual OBS upload and reproducible build validation.
4. Arch PKGBUILD, clean chroot and derivative validation; OBS availability check.
5. RPM recipes and target-specific validation.
6. Manual GitHub workflow with protected publishing credentials.
7. Package installation tests, signing, SBOM, stable promotion and rollback.

References: https://openbuildservice.org/help/manuals/obs-user-guide/ ; https://wiki.archlinux.org/title/PKGBUILD ; https://wiki.archlinux.org/title/DeveloperWiki:Building_in_a_clean_chroot ; https://wiki.archlinux.org/title/Pacman/Tips_and_tricks ; https://docs.github.com/en/actions/security-for-github-actions/security-guides/using-secrets-in-github-actions .

Limitations: OBS account, target availability, derivative repositories and credentials have not been inspected or configured. Debian recipe facts were checked against the public BitKeeper development branch; the new source, RPM and Arch recipes and workflow remain proposed, not executed or certified.
