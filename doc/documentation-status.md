# Documentation map and historical material

Historical inventory baseline: `74f05bd83ff89b6ccce2108f8ba225bad934917a` (2026-12-19). Updated 2026-12-21 to include the documentation set and the tested checkpoint [PR #207](https://github.com/lukascernohorsky/bitkeeper/pull/207), commit [`57904f16f162a0f6e83ceea7ae18d4e1fe6c76e1`](https://github.com/lukascernohorsky/bitkeeper/commit/57904f16f162a0f6e83ceea7ae18d4e1fe6c76e1) (11 workflows, 64 jobs, all successful). A documentation review is not an announcement of a new release.

## Current starting points

| Topic | Reference |
| --- | --- |
| Source checkout, build and test overview | [README](../README.md) |
| Full Czech documentation (80 topics) | [DOC-01–DOC-80 index](cs/README.md), [source registry](cs/BITKEEPER-DOCUMENTATION-SOURCES.md) |
| Practical English guides | [User guide](user-guide.md), [server administration](server-administration.md), [nested repositories](nested-repositories.md), [backup and recovery](backup-recovery.md) |
| Platform validation, configured frontend, CI and historical evidence | [Build portability](build-portability.md) |
| Windows native Setup and Portable previews and first-install limitations | [Windows preview](windows-native-preview.md), [native workflow](../.github/workflows/windows-toolchain.yml) |
| System library selection, offline build inputs | [Vendor instructions](../vendor/README.md), [pinned sources](../vendor/sources.lock) |
| Native and distribution testing packages | [Packaging](../packaging/README.md), [additional Linux recipes](installation-guide.md#additional-linux-package-recipes), [CI package validation](bitkeeper-linux-ci-package-validation.md), [snapshot manifest](../packaging/release-manifest.md) |
| Getting started without the historical Test Drive | [Local exercises (Czech)](cs/DOC-79-TUTORIALS.md), [main `bk` manual](../man/man1/bk-bk.1) |
| Command syntax and GUI help | [In-tree manuals](../man/man1), [help manual](../man/man1/bk-help.1), `bk help <topic>`, `bk helptopics`, `bk helptool` |
| License and source-distribution review | [Project license](../LICENSE), [NOTICE](../NOTICE), [dependency license audit](../vendor/LICENSES.md) |

Use the documentation and workflows from the revision that produced the
binary. Historical passing CI jobs validate their recorded revisions, not
every platform or later revision. Debian publication is intended for Debian
13 and newer; additional native recipes have passed the documented testing checkpoint (see [support matrix](cs/DOC-55-SUPPORT-MATRIX.md)). OBS publication remains separate. Windows has separate native Setup and Portable previews. Hosted CI does not certify first installation on a clean desktop or production signing.

## Historical and operational classification

The 2026-12-19 historical inventory recorded 2,090 file entries and 100 directories; those counts are not the current tree. The inventory
includes 64 files under `doc/` (including graphics and build helpers), 195
under `man/man1/` and 105 under `src/Notes/`. This is a path-level inventory;
selected operational and licensing-sensitive texts were inspected in full,
not every command synopsis, embedded image or technical design note.

| Material | Status / use |
| --- | --- |
| [Original release notes](../RELEASE-NOTES.md), [3.2](../RELEASE-NOTES-3.2.x), [4.x](../RELEASE-NOTES-4.x), [5.x](../RELEASE-NOTES-5.x), [6.x](../RELEASE-NOTES-6.x), [non-nested](../RELEASE-NOTES-non-nested) | Historical changelogs. Keep intact; not current platform support or release instructions. |
| [Original nested repository note](../README.nested), [nested specification](nested/nested.doc), [tutorial](tutorial/all.ms) | Design/reference material; original setup is not the modern Git checkout. Validate examples before operational use. |
| [Source development notes](../src/Notes/README.md), [SCCS API synopsis](synopsis) | Historical implementation context. Current code is authoritative; old C signatures and private hosts are not API/support guarantees. |
| [Quickstart](quickstart), [airgap](airgap/airgap.ms), [BAM](bam/bam.ms), [tracking](tracking/track.ms), [tags](tags/tags.ms), [protocols](protocols/bkd_protocols.txt) | Functional/reference documents; command behavior and deployment examples need current tests. Do not run legacy network examples on public or production systems without review. |
| [Reference card source](bk_refcard.tr), [manual sources](../man/man1) | Active generated help/reference input; do not relocate/delete during cleanup. `doc/Makefile` and `man/man2help/Makefile` build these. |
| [Historical upgrade](../man/man1/bk-upgrade.1), [`upgrade_url`](../man/man1/bk-config-etc.1), [`bk latest`](../man/man1/bk-latest.1), [uninstall](../man/man1/bk-uninstall.1) | These describe the legacy installer and its release index. Use the system package manager or a verified manual/portable replacement for current artifacts. The historical public update service is not an update source for this fork. |
| [Old Windows installer](../src/Notes/WINDOWS_INSTALL.adoc), [MSYS](../src/Notes/MSYS.adoc), [MSYS fork issue](../src/Notes/MSYS-FORK-BUG.adoc), [manifest/signing](../src/Notes/WINDOWS_MANIFEST.adoc) | Historical only. No MSYS bootstrap, legacy installer or historical signing certificate is assumed available. |
| [Old release process](../src/Notes/RELEASE.adoc), [gatekeeper](../src/Notes/GATEKEEPER-3.1.x.adoc), [RPM proposal](../src/Notes/RPM.adoc) | Retired operational instructions, retained as historical design records. |

## Retired instructions and their replacements

- Original BitMover build hosts, `make crankturn`, legacy installer images
  and old RPM generation: use the configured frontend, CI and reviewed
  distribution recipes.
- Historical L interpreter and L-based helpers: use the current Tcl/C
  implementation and build generators. Do not interpret old notes as a
  requirement to install L.
- Historical MSYS/Cygwin bootstraps: the native Windows workflow and
  architecture-specific Setup and Portable previews replace that path. Keep preview availability separate from release qualification.
- Original HTTP automatic updates: the command still has legacy code and
  default URL; no functioning or trusted endpoint for this fork is asserted.
  Review the desired source/artifacts and use package-manager upgrades or
  explicitly verified portable replacements. Do not recursively download
  and run historical installer images.
- Historical websites/forum links (bitkeeper.org, bitkeeper.com,
  users.bitkeeper.org, and internal RTI/build hosts) are archival references.
  Their availability and ownership were not established in this review.
  Use the GitHub repository and in-tree manuals as the operational references.

## Maintaining the documents

Preserve copyright and attribution and keep historical release notes and
protocol/design records in place. Mark their scope rather than rewriting the
past. For an interface change, update the user guide, applicable manual/help
source, tests and relevant release note together. Revalidate generated help
when changing man pages; verify all repository links at the target revision.
Do not declare untested operating systems, archived tools or legacy servers
supported. Keep exact source revisions and validation limitations in the PR.

The [license audit](../vendor/LICENSES.md#stable-snapshot-review-doc-04)
records the remaining file-level, binary provenance, DEP-5 and publication
gates. This documentation pass is not legal or distribution approval.
