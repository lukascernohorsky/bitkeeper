# Dependency license audit

Scope: vendor/sources.lock at f3e8c6bb9060a6ad09b8dbb429348c07bfab3943 (blob 50129f487ec0c2c8f3afda4fe71d821aed334e9e).
The following records primary license files read from version-specific upstream repository refs, not a file-level audit of the release archives.

| Component | Version | Main license | Upstream evidence |
| --- | --- | --- | --- |
| libtommath | 1.3.0 | Unlicense | [LICENSE](https://github.com/libtom/libtommath/blob/v1.3.0/LICENSE) |
| libtomcrypt | 1.18.2 | Public domain dedication OR WTFPL-2.0 | [LICENSE](https://github.com/libtom/libtomcrypt/blob/v1.18.2/LICENSE) |
| lz4 | 1.11.1 | BSD-2-Clause (lib/); GPL-2.0-or-later elsewhere unless otherwise stated | [LICENSE](https://github.com/lz4/lz4/blob/v1.11.1/LICENSE), [lib/LICENSE](https://github.com/lz4/lz4/blob/v1.11.1/lib/LICENSE) |
| zlib | 1.4 | Zlib | [LICENSE](https://github.com/madler/zlib/blob/v1.4/LICENSE) |
| tcl | 9.1.0 | TCL | [license.terms](https://github.com/tcltk/tcl/blob/core-9-1-0/license.terms) |
| tk | 9.1.0 | TCL | [license.terms](https://github.com/tcltk/tk/blob/core-9-1-0/license.terms) |
| pcre2 | 10.49 | Pending primary evidence | LICENCE and LICENSE at pcre2-10.49 returned HTTP 404; inspect pinned release archive |

LZ4 binary redistribution requires the library copyright and license notice. Tcl and Tk require retention of existing copyright notices and verbatim license terms; individual files may differ. zlib requires retention of its notice in source distributions and marking altered source versions. Preserve upstream notices rather than replacing them with this summary. The full source archives can contain components under different terms from the linked libraries.

## Closing audit checklist

- [x] Identify six main upstream licenses at pinned version refs.
- [ ] Verify PCRE2 10.49 license and JIT terms from the pinned archive.
- [ ] Compare all seven SHA-256-verified release archives with upstream license evidence; inventory file-level exceptions and installed notices.
- [ ] Audit tracked third-party source, GNU diffutils/patch, WinCtl and 61 historical MSYS binaries; establish corresponding-source availability.
- [ ] Complete Debian DEP-5 and packaging metadata; see packaging/README.md and doc/build-portability.md.
- [ ] Map acceptance requirements to CI jobs/steps and close uncovered cases.
- [ ] Extend POSIX shell/GNU make audit beyond filename-based scan.
- [ ] Final validation and review PR without merge.

Baseline CI at f3e8c6bb9060a6ad09b8dbb429348c07bfab3943: [build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49112815833), [reproducibility](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49112815863), [Linux cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49112815812), [FreeBSD cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49112815773), [legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49112815786): all successful. These results do not certify licensing compliance.

## Private dependency notice collection review

Reviewed scripts/build-deps.sh at 1bf6a74561d7e1d3084842143895001eaffac1b9, lines 155–169. It copies existing LICENSE, LICENSE.md, LICENSE.txt, LICENCE, COPYING, README, license.terms, lib/LICENSE and zlib.h into the component-specific licenses directory (slash replaced with underscore). This covers the six identified primary upstream notice paths, including LZ4's distinct library notice. However, the loop silently skips missing files and writes the completion/toolchain stamps without requiring any license file. A successful build therefore does not prove that the required notices exist. The list also does not establish coverage of nested third-party notices. scripts/install.sh lines 9–12 and 89–91 separately require and install project LICENSE and NOTICE; this is not evidence of private notice completeness. scripts/package-deb.sh lines 34–40 now preserves existing Debian copyright metadata and rejects empty metadata, but still generates provisional text if none exists.

- [x] Audit private dependency notice collection and identify missing mandatory-notice validation.
- [ ] Require nonempty version-appropriate primary notices before dependency completion; test missing notices and verify propagation through both image layouts. Do not treat README alone as proof of license coverage.

CI at 1bf6a74561d7e1d3084842143895001eaffac1b9: [build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49194549940), [reproducibility](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49194549853), [Linux cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49194549909), [FreeBSD cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49194549912), [legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49194549885): all successful.

Next: implement mandatory primary notice validation for the six verified components, and establish PCRE2's actual release notice path before extending that check to PCRE2. This inventory is not a complete DEP-5 or a release approval.
