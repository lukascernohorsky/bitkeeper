# Local package qualification — 27 December 2026

[Česky](../doc/cs/RELEASE-QUALIFICATION-2026-12-27.md) | [Distribution recipes](README.md)

This dated record is evidence for successive candidates [PR #295](https://github.com/lukascernohorsky/bitkeeper/pull/295), [#298](https://github.com/lukascernohorsky/bitkeeper/pull/298), [#299](https://github.com/lukascernohorsky/bitkeeper/pull/299) and [#302](https://github.com/lukascernohorsky/bitkeeper/pull/302), not a release or a new stable milestone. At review time master remains `31a94a6108ddc2aa95f56c71899ccbfd50a50d92`. A successful job is not a full CI pass or evidence of every platform building the same commit. Fourteen native Unix package jobs succeeded across ten distinct targets; Debian, Ubuntu and FreeBSD have successful follow-up jobs, and each FreeBSD job covers two profiles. Windows covers metadata only.

## Exact tested source identity

| Key | Commit | Git tree |
|---|---|---|
| A | [`80c4de9515168a59ca4f0e3bbbbf8846e6ed9ec6`](https://github.com/lukascernohorsky/bitkeeper/commit/80c4de9515168a59ca4f0e3bbbbf8846e6ed9ec6) | `17e5d39d138e985ed57c5c19f1c659346ac799ed` |
| B | [`12cc481581348aa87c0ddf76090a9e1f98d396bc`](https://github.com/lukascernohorsky/bitkeeper/commit/12cc481581348aa87c0ddf76090a9e1f98d396bc) | `91d2fd8f3fbaf6575ff59f6b54639761e35e5b5f` |
| C | [`178b0110d7ade34c91d91b849ea049a288d7b2f6`](https://github.com/lukascernohorsky/bitkeeper/commit/178b0110d7ade34c91d91b849ea049a288d7b2f6) | `a80ff2bd77af7019a1570e7c8cd7a310c08a8a5a` |
| D | [`4d5b3e93a1b5b79086a6da5bf3f3867717167963`](https://github.com/lukascernohorsky/bitkeeper/commit/4d5b3e93a1b5b79086a6da5bf3f3867717167963) | `e343654bcfc28ec07fcf87991b01579e1f1eef3f` |
| E | [`794d4993b5028ba6636042e09478d727f7783c45`](https://github.com/lukascernohorsky/bitkeeper/commit/794d4993b5028ba6636042e09478d727f7783c45) | `4a69948ce68e85beeb2f57346f25faa4bd55f19b` |
| F | [`931f49441065aecf393b39c48de8d7afcb4d6052`](https://github.com/lukascernohorsky/bitkeeper/commit/931f49441065aecf393b39c48de8d7afcb4d6052) | `5f6d919f889710c5fc4078fa96a5746a89a85004` |
| G | [`e5672ce99a40723d86ddf334f4e7291c7da99428`](https://github.com/lukascernohorsky/bitkeeper/commit/e5672ce99a40723d86ddf334f4e7291c7da99428) | `5783531773793185b536ff48b1166136e858fd04` |
| W | [`82dca18b4975420f4388db9d01b943ac46547ff6`](https://github.com/lukascernohorsky/bitkeeper/commit/82dca18b4975420f4388db9d01b943ac46547ff6) | `c408aa7eae3305db6ab33c950041f2386a074093` |

G is the exact tested #302 candidate head at this checkpoint. F was the previous #299 candidate. The only changes from C to D are the openSUSE RPM recipe and two documents. Linux/FreeBSD evidence from A/B belongs to those original revisions. Shared install logic and DEB/Arch packaging changed between B and D; the Windows inert test additionally changed since A. The W fixture was merged in B. Between D and E the artifact inventory and shared Debian/Ubuntu hardening rules were added. E is the exact earlier successful Debian revision; F changes only conditional LTO link flags in that shared recipe, its regression and associated documentation. F's native regression confirmed the standard non-LTO linker policy was unchanged; this is not another native Debian F build. Between F and G the evidence documentation and two installer preflight corrections with regressions were added; Debian and FreeBSD were newly qualified natively on exact G. Other platforms remain evidenced at their original revisions. Each proof wrapper has a separate workflow commit and checks out the stated product revision; the wrapper SHA is not the product SHA.

Separate workflow commits (for auditing the wrapper):

- [52102686592](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52102686592): `8b689b29b4a073264f5a4fa45541d9fb6d99035a`
- [52103986910](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52103986910): `9da0bae41b1df6b1fb93d3f3e04c4f47539cd97e`
- [52108197297](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52108197297): `8bf9477a8a05186fcfc3a235b24d7fbd4d4c2fa9`
- [52107324808](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808): `90cdb99794a403cb270d185020afbe918ceb6d79`
- [52101236365](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52101236365): `0b12b787b82e3b58419851873c1d8ed49a98143d`
- [52119297620](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620): `e8389eb676b80978382781bc360f9141eeecca7a`
- [52119916671](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671): `ef408b271f594db65e98f1fbb008dd6be00b7337`
- [52097042196](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52097042196): `0d79e78e49da1d2dfbf84e10260f3907f9eaad3c`

- [52123882437](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52123882437): `75650473697a5491a0c1b3583dfb858b501263f5`
- [52125006643](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52125006643): `d759424e4467701d146495c80c2b4b38a51e8314`

- [52131688962](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52131688962): `acdb55c46d69f79159ecd7fdbd09dbcc092260a0` (proof wrapper tree `0f0f5954735ca972cfa1be8f40fb46c4b0d788ca`)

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
| Debian 13 amd64 | E | [161174788613](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52123882437/job/161174788613) ([52123882437](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52123882437)) | 8.6.16 / 8.6.16 | Repeated native main/debug `.deb` byte-identical; source rebuild and inventories; mandatory staged/extracted/installed NOW and canary; matching debug Build ID; GUI/removal. |
| Ubuntu 24.04 amd64 | F | [161178410096](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52125006643/job/161178410096) ([52125006643](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52125006643)) | 8.6.14 / 8.6.14 | Native main `.deb` and debug `.ddeb` byte-identical after LTO link prefix-map fix; source rebuild and inventories; mandatory staged/extracted/installed NOW and canary; matching debug Build ID; GUI/removal. |
| Debian 13 amd64 | G | [161199824454](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52131688962/job/161199824454) ([52131688962](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52131688962)) | 8.6.16 / 8.6.16 | Follow-up actual installer profiles/preflight; clean native main/debug `.deb` byte-identical, source rebuild, inventories, staged/installed canonical descriptor, mandatory hardening, matching debug Build ID, GUI/removal. |
| FreeBSD 15.2-RELEASE amd64 | G | [161199824108](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52131688962/job/161199824108) ([52131688962](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52131688962)) | 8.6.18 / 8.6.18; 9.1.0 / 9.1.0 | Follow-up actual installer profiles/preflight, both local `.pkg`/catalogue and manifests, installed canonical descriptor, `libcrypto.so.35`, pkg integrity, GUI/removal with VNET isolation. |
| Windows x86_64 metadata only | W | [161089004278](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52097042196/job/161089004278) ([52097042196](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52097042196)) | — | Native PowerShell ran inert SFX and portable ledgers; no produced EXE/DLL executed, log artifact only. |

All successful native Unix package lanes ran ordinary installed CLI/GUI repository smoke tests and removal in isolated environments without external candidate network traffic. Linux ELF used direct `libcrypto.so.3`, without direct `libssl`, LibTomCrypt or LibTomMath; native FreeBSD uses `libcrypto.so.35` (system OpenSSL 3). Linux PIE, NX and the RELRO segment passed, with a stack-protector reference observed. Immediate binding was not verified on the original Debian 13 revision B, but the follow-up Debian E/G and Ubuntu F passed mandatory NOW/canary checks on staged, extracted and installed ELF. Fedora and Alma passed as individual jobs within failed matrix runs; their sibling failures are not passes. Later runs fixed Ubuntu/Arch and openSUSE.

## Debian/Ubuntu reproducibility follow-up

In run [52123882437](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52123882437), Debian E succeeded but [Ubuntu job 161174788306](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52123882437/job/161174788306) failed the debug `.ddeb` byte comparison; hardening and inventory checks before comparison passed. The two ELF Build IDs reported by dh_strip differed (`638f108bff901c38b86004511f5a57af4fe3374c` and `d64fcf53428ea5ca04bac963dd625fe74e6e07b2`). The failed-job artifact [17982121079](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52123882437/artifacts/17982121079) contained a log only (16,497 bytes, ZIP SHA-256 `33d299e8bfb890f0d898d0d728daa1fdf9d847b64d226cda498ed0ad96455857`), not native package payloads. Revision F retains native LTO, carries prefix maps into the link and verifies independent LTO builds with actual native dpkg flags; the later Ubuntu F job passed byte equality of both binary artifacts. Debian E was not repeated.

The individual package SHA-256 values below are the native CI values after comparing two independent builds, not the uploaded artifact ZIP hashes. All listed runs also verified the extracted debug ELF Build ID matched the installed CLI.

| Revision / distribution | Main `.deb` SHA-256 | Debug SHA-256 | Installed ELF Build ID |
|---|---|---|---|
| E / Debian 13 | `dc1c2b1fd92226810b9607631ff21abccb3cd64fe180def21e9a19ac4f6f2471` | `.deb` `5c426e5bc52414a8f9265b2a3ac9cd5578c8eee0cea820148bc85e7d951751f4` | `165609f11fea493eb6786456837559950dc4c6c6` |
| F / Ubuntu 24.04 | `ef6b1b6920e01a1a535729cdc6e5e6675aa7ab521bb303f0373d7622501c5159` | `.ddeb` `44ac898a375cce0b3680ceebf1a3939db5bcfde546701d92c3c1dbf2b6321813` | `ce86b2360ceef5396204fa12266934f83dc7bf58` |
| G / Debian 13 | `a5e71896cd698d38718dcc7ca71eb5dc63aa7e1cd476b9fafdc9af8c52034eba` | `.deb` `742e2f521f470e4cfc82145f6ee66c347481b1db15533befabb57287a3272b73` | `6396e4c471bd4b64a58703c76e6c337d980ff966` |

## Native installer follow-up G

Run [52131688962](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52131688962) completed both exact pinned jobs successfully (2/2). Native Debian and FreeBSD shells passed the 22 incompatible profile/layout cases and 35 invalid-descriptor/known destination-type preflight cases without observed changes to the installation tree. These checks are not an atomic rollback guarantee for later disk or I/O failures.

- Debian 13: actual independent main and debug binary packages byte-identical, source package rebuilt outside Git, per-file manifest verification, full RELRO and canary before packaging and after installation, matching debug ELF Build ID, canonical relative `.bk-data-path` with one trailing LF after extraction and installation, GUI repository and removal in a disconnected container.
- FreeBSD 15.2-RELEASE: actual 15.2 kernel and userland, loopback-only VNET without remote IPv4/IPv6 routes, local catalogue accessible to unprivileged nobody, both Tcl/Tk 8.6.18 and 9.1.0 profiles, real single-`.pkg` manifests separately for each profile, installed canonical descriptor, `libcrypto.so.35`, pkg integrity, GUI and removal. Both profiles have the same package basename but different configuration; they are not claimed byte-identical. Manifest payloads were not independently downloaded.

## GitHub Actions artifact inventory

The SHA-256 values below are GitHub API digests of the uploaded artifact ZIPs (not individual package checksums). They were unexpired at review; reported expiration is 27 March 2027. Binary payloads were not downloaded and independently rehashed. Before distribution, verify the downloaded ZIP digest, check its inventory in an isolated directory and run native package metadata checks; then emit and verify a per-file manifest from the exact product revision using the [manifest guide](release-manifest.md). Neither the ZIP digest nor the manifest is a distribution signature.

| Platform | Artifact | Bytes | SHA-256 ZIP |
|---|---|---:|---|
| Debian 13 amd64 (B) | [17973257287](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52102686592/artifacts/17973257287) | 24738402 | `36f58f134ceb7c6b942f60fd05a09b656b09df9f1bd247b82bb2b6958105647a` |
| Fedora 44 x86_64 | [17973727470](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52103986910/artifacts/17973727470) | 12460415 | `d3e6902fc254c6baa1ca81175acc288d3371def5db1816182c21ce3fb8dbfdac` |
| AlmaLinux 10 x86_64 | [17975243213](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52108197297/artifacts/17975243213) | 15810344 | `f7d7f8589de5d08cee517bc872d717b84368fdee427c48b02d1d9e3b78d130bd` |
| Ubuntu 24.04 amd64 (C) | [17975163687](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808/artifacts/17975163687) | 15011352 | `8cfbcd0645bea34ce936739e45cf56828b5e09da61d74e4fa7cc526b8a1ed5e8` |
| Arch x86_64 | [17974654781](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808/artifacts/17974654781) | 3737206 | `1e6d60e0cb3026f9a67a1d153785150c0aec24cfc11eb69dfb61da361fe0c9bb` |
| FreeBSD 15.2-RELEASE amd64 (A) | [17972314223](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52101236365/artifacts/17972314223) | 17167880 | `ba3798d55c847464f9c93a45ecd995df58e26a0b44790d7565774953d9db6a15` |
| openSUSE Tumbleweed x86_64 | [17980197428](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620/artifacts/17980197428) | 15229116 | `fd2955fe75580212530d8bda8da11335e5cb1bddd7053bed7929f2253471c56f` |
| openSUSE Leap 16.0 x86_64 | [17980147709](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620/artifacts/17980147709) | 15109046 | `b4ef28962d1b29356a21641baaf616a12a5280838c9350a8c4b8214db9a82c8c` |
| Alpine 3.23 x86_64 | [17979903513](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671/artifacts/17979903513) | 14348607 | `7bdcf30ebc17125ff35d5ff61edd2359deb3dd7bc9c7f671a24b7608ea0a5683` |
| Gentoo amd64 | [17981095415](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671/artifacts/17981095415) | 13727041 | `339e832d8ebd82d798eb3adbad3cf8debbd495f557612d3b69acc5d2286a7748` |
| Debian 13 amd64 (E) | [17981549615](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52123882437/artifacts/17981549615) | 24761895 | `6fc960b1ca2b5415b1e12ae07c3a5870da27b881c8d683405982fe29d89d9368` |
| Ubuntu 24.04 amd64 (F) | [17981838559](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52125006643/artifacts/17981838559) | 26456361 | `98052d89e1b547d3dce2b95f7adbe40d41da75b55285064f6b3709d7137d7dbe` |
| Debian 13 amd64 (G) | [17985585572](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52131688962/artifacts/17985585572) | 24787438 | `3d387c31f706f5eafaf9ee9942c80c297d0d7a9614f28e22b7f043705de65491` |
| FreeBSD 15.2-RELEASE amd64 (G) | [17985337000](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52131688962/artifacts/17985337000) | 17168339 | `dffef5be57eab0de8f40ba176347d6204e24fc3473ca93792fa312c6c4c89106` |
| Windows x86_64 metadata only | [17970099623](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52097042196/artifacts/17970099623) | 375 | `c9db445f6f5cfec328e123b39f1866d3149ac2f3bcd2725c4117236d084de6e2` |

## Outstanding qualification

- Native Windows: real build, installer, portable executable, Tcl/Tk runtime and GUI/CLI, upgrade/removal and signing. Inert metadata is not product execution.
- macOS (Intel/ARM64), Ubuntu 26.04 and Linux ARM64: no corresponding native package qualification in this record.
- Complete CI and legacy repository regressions for the declared scope are not established on one common final commit across all platforms. Debian E/G and Ubuntu F qualified full RELRO and reproducible native main/debug packages; do not extrapolate that reproducibility to every other package format. G's native installer follow-up is proven on Debian 13 and FreeBSD 15.2, not every platform.
- Locally generated packages are not signed official distribution packages. GPKG/APK/RPM/DEB/pkg signing and OBS or other external publication are not approved or proven by this record. Rolling distribution snapshots and dependency versions recorded in the job are part of its evidence, not a guarantee of future reproducibility.

Native Windows/macOS runtime qualification needs a clean, isolated target-OS VM with a trusted native toolchain and Tcl/Tk provisioned before importing the source, then disconnected network adapter; no host shared folders, host credentials or remote services. Normal hosted-runner install/GUI execution is not a substitute for an isolated VM. macOS requires an authorized Apple environment; do not weaken runner isolation. If the required isolation is unavailable, native qualification remains open.
