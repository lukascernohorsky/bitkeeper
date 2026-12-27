# Local package qualification — 27 December 2026

[Česky](../doc/cs/RELEASE-QUALIFICATION-2026-12-27.md) | [Distribution recipes](README.md)

This dated record is evidence for candidate [PR #295](https://github.com/lukascernohorsky/bitkeeper/pull/295), not a release or a new stable milestone. At review time master remains `31a94a6108ddc2aa95f56c71899ccbfd50a50d92`. A successful job is not a full CI pass or evidence of every platform building the same commit. Ten native Unix package jobs succeeded, including two FreeBSD profiles in one job. Windows covers metadata only.

## Exact tested source identity

| Key | Commit | Git tree |
|---|---|---|
| A | [`80c4de9515168a59ca4f0e3bbbbf8846e6ed9ec6`](https://github.com/lukascernohorsky/bitkeeper/commit/80c4de9515168a59ca4f0e3bbbbf8846e6ed9ec6) | `17e5d39d138e985ed57c5c19f1c659346ac799ed` |
| B | [`12cc481581348aa87c0ddf76090a9e1f98d396bc`](https://github.com/lukascernohorsky/bitkeeper/commit/12cc481581348aa87c0ddf76090a9e1f98d396bc) | `91d2fd8f3fbaf6575ff59f6b54639761e35e5b5f` |
| C | [`178b0110d7ade34c91d91b849ea049a288d7b2f6`](https://github.com/lukascernohorsky/bitkeeper/commit/178b0110d7ade34c91d91b849ea049a288d7b2f6) | `a80ff2bd77af7019a1570e7c8cd7a310c08a8a5a` |
| D | [`4d5b3e93a1b5b79086a6da5bf3f3867717167963`](https://github.com/lukascernohorsky/bitkeeper/commit/4d5b3e93a1b5b79086a6da5bf3f3867717167963) | `e343654bcfc28ec07fcf87991b01579e1f1eef3f` |
| W | [`82dca18b4975420f4388db9d01b943ac46547ff6`](https://github.com/lukascernohorsky/bitkeeper/commit/82dca18b4975420f4388db9d01b943ac46547ff6) | `c408aa7eae3305db6ab33c950041f2386a074093` |

D is the exact candidate head at this checkpoint. The only changes from C to D are the openSUSE RPM recipe and two documents. Linux/FreeBSD evidence from A/B belongs to those original revisions. Shared install logic and DEB/Arch packaging changed between B and D; the Windows inert test additionally changed since A. The W fixture was merged in B. Each proof wrapper has a separate workflow commit and checks out the stated product revision; the wrapper SHA is not the product SHA.

Separate workflow commits (for auditing the wrapper):

- [52102686592](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52102686592): `8b689b29b4a073264f5a4fa45541d9fb6d99035a`
- [52103986910](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52103986910): `9da0bae41b1df6b1fb93d3f3e04c4f47539cd97e`
- [52108197297](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52108197297): `8bf9477a8a05186fcfc3a235b24d7fbd4d4c2fa9`
- [52107324808](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808): `90cdb99794a403cb270d185020afbe918ceb6d79`
- [52101236365](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52101236365): `0b12b787b82e3b58419851873c1d8ed49a98143d`
- [52119297620](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620): `e8389eb676b80978382781bc360f9141eeecca7a`
- [52119916671](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671): `ef408b271f594db65e98f1fbb008dd6be00b7337`
- [52097042196](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52097042196): `0d79e78e49da1d2dfbf84e10260f3907f9eaad3c`

## Successful jobs and scope

| Platform | Revision | Job (run) | Tcl / Tk | Actual scope |
|---|---|---|---|---|
| Debian 13 amd64 | B | [161107085460](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52102686592/job/161107085460) ([52102686592](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52102686592)) | 8.6.16 / 8.6.16 | Independent byte-identical `.deb` builds; source rebuild, installed metadata, GUI and removal; immediate binding not verified. |
| Fedora 44 x86_64 | B | [161111271285](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52103986910/job/161111271285) ([52103986910](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52103986910)) | 9.0.2 / 9.0.2 | SRPM rebuild outside Git, main RPM retained; debug RPMs built but not retained by that proof. |
| AlmaLinux 10 x86_64 | C | [161124820732](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52108197297/job/161124820732) ([52108197297](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52108197297)) | 8.6.13 / 8.6.13 | SRPM + main + debuginfo + debugsource, matching installed ELF build ID. |
| Ubuntu 24.04 amd64 | C | [161122017384](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808/job/161122017384) ([52107324808](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808)) | 8.6.14 / 8.6.14 | Actual `.ddeb`, exact `.buildinfo`/`.changes` hashes and installed ELF build ID. |
| Arch x86_64 | C | [161122017705](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808/job/161122017705) ([52107324808](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808)) | 8.6.16 / 8.6.16 | makepkg, tamper rejection, pre-fakeroot/fakeroot prepared image digest, native package. |
| FreeBSD 15.2-RELEASE amd64 | A | [161102401092](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52101236365/job/161102401092) ([52101236365](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52101236365)) | 8.6.18 / 8.6.18; 9.1.0 / 9.1.0 | Both profiles in one native VNET jail job, local pkg catalogue, install/check/GUI/removal; libcrypto.so.35. |
| openSUSE Tumbleweed x86_64 | D | [161160218632](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620/job/161160218632) ([52119297620](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620)) | 8.6.18 / 8.6.18 | SRPM + main + debuginfo + debugsource, matching build ID; staged and installed PIE/NX/RELRO/NOW/canary. |
| openSUSE Leap 16.0 x86_64 | D | [161160218847](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620/job/161160218847) ([52119297620](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620)) | 8.6.15 / 8.6.13 | Same Tcl/Tk major/minor, not patch; same complete RPM and hardening checks as Tumbleweed. |
| Alpine 3.23 x86_64 | D | [161162141746](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671/job/161162141746) ([52119916671](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671)) | 8.6.17 / 8.6.17 | Native APKBUILD functions, source SHA512, local unsigned `apk mkpkg` install/GUI/removal; not abuild signing/doc split. |
| Gentoo amd64 | D | [161162141350](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671/job/161162141350) ([52119916671](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671)) | 8.6.17 / 8.6.17 | Native Portage ebuild/GPKG, exact thin Manifest and tamper rejection, actual local package install/GUI/removal. |
| Windows x86_64 metadata only | W | [161089004278](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52097042196/job/161089004278) ([52097042196](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52097042196)) | — | Native PowerShell ran inert SFX and portable ledgers; no produced EXE/DLL executed, log artifact only. |

All successful native Unix package lanes ran ordinary installed CLI/GUI repository smoke tests and removal in isolated environments without external candidate network traffic. Linux ELF used direct `libcrypto.so.3`, without direct `libssl`, LibTomCrypt or LibTomMath; native FreeBSD uses `libcrypto.so.35` (system OpenSSL 3). Linux PIE, NX and the RELRO segment passed, with a stack-protector reference observed. Immediate binding was not verified on Debian 13. Fedora and Alma passed as individual jobs within failed matrix runs; their sibling failures are not passes. Later runs fixed Ubuntu/Arch and openSUSE.

## GitHub Actions artifact inventory

The SHA-256 values below are GitHub API digests of the uploaded artifact ZIPs (not individual package checksums). They were unexpired at review; reported expiration is 27 March 2027. Binary payloads were not downloaded and independently rehashed. Before distribution, verify the downloaded ZIP digest, check its inventory in an isolated directory and run native package metadata checks; then emit and verify a per-file manifest from the exact product revision using the [manifest guide](release-manifest.md). Neither the ZIP digest nor the manifest is a distribution signature.

| Platform | Artifact | Bytes | SHA-256 ZIP |
|---|---|---:|---|
| Debian 13 amd64 | [17973257287](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52102686592/artifacts/17973257287) | 24738402 | `36f58f134ceb7c6b942f60fd05a09b656b09df9f1bd247b82bb2b6958105647a` |
| Fedora 44 x86_64 | [17973727470](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52103986910/artifacts/17973727470) | 12460415 | `d3e6902fc254c6baa1ca81175acc288d3371def5db1816182c21ce3fb8dbfdac` |
| AlmaLinux 10 x86_64 | [17975243213](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52108197297/artifacts/17975243213) | 15810344 | `f7d7f8589de5d08cee517bc872d717b84368fdee427c48b02d1d9e3b78d130bd` |
| Ubuntu 24.04 amd64 | [17975163687](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808/artifacts/17975163687) | 15011352 | `8cfbcd0645bea34ce936739e45cf56828b5e09da61d74e4fa7cc526b8a1ed5e8` |
| Arch x86_64 | [17974654781](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808/artifacts/17974654781) | 3737206 | `1e6d60e0cb3026f9a67a1d153785150c0aec24cfc11eb69dfb61da361fe0c9bb` |
| FreeBSD 15.2-RELEASE amd64 | [17972314223](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52101236365/artifacts/17972314223) | 17167880 | `ba3798d55c847464f9c93a45ecd995df58e26a0b44790d7565774953d9db6a15` |
| openSUSE Tumbleweed x86_64 | [17980197428](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620/artifacts/17980197428) | 15229116 | `fd2955fe75580212530d8bda8da11335e5cb1bddd7053bed7929f2253471c56f` |
| openSUSE Leap 16.0 x86_64 | [17980147709](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620/artifacts/17980147709) | 15109046 | `b4ef28962d1b29356a21641baaf616a12a5280838c9350a8c4b8214db9a82c8c` |
| Alpine 3.23 x86_64 | [17979903513](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671/artifacts/17979903513) | 14348607 | `7bdcf30ebc17125ff35d5ff61edd2359deb3dd7bc9c7f671a24b7608ea0a5683` |
| Gentoo amd64 | [17981095415](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671/artifacts/17981095415) | 13727041 | `339e832d8ebd82d798eb3adbad3cf8debbd495f557612d3b69acc5d2286a7748` |
| Windows x86_64 metadata only | [17970099623](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52097042196/artifacts/17970099623) | 375 | `c9db445f6f5cfec328e123b39f1866d3149ac2f3bcd2725c4117236d084de6e2` |

## Outstanding qualification

- Native Windows: real build, installer, portable executable, Tcl/Tk runtime and GUI/CLI, upgrade/removal and signing. Inert metadata is not product execution.
- macOS (Intel/ARM64), Ubuntu 26.04 and Linux ARM64: no corresponding native package qualification in this record.
- Debian rebuild at the same final revision and immediate binding qualification; complete CI and legacy repository regressions for the declared scope. Do not extrapolate Debian reproducibility to every package format.
- Locally generated packages are not signed official distribution packages. GPKG/APK/RPM/DEB/pkg signing and OBS or other external publication are not approved or proven by this record. Rolling distribution snapshots and dependency versions recorded in the job are part of its evidence, not a guarantee of future reproducibility.

Native Windows/macOS runtime qualification needs a clean, isolated target-OS VM with a trusted native toolchain and Tcl/Tk provisioned before importing the source, then disconnected network adapter; no host shared folders, host credentials or remote services. Normal hosted-runner install/GUI execution is not a substitute for an isolated VM. macOS requires an authorized Apple environment; do not weaken runner isolation. If the required isolation is unavailable, native qualification remains open.
