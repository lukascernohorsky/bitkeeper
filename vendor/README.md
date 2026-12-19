# External source archives

The `vendor/sources.lock` file is pipe-separated: component, upstream release, archive basename,
SHA-256, HTTPS download URL. No archive or extracted source is tracked by Git.
The source archive itself carries its upstream license and notices, which must
be retained when redistributing it. The pinned primary license evidence is
summarized in [LICENSES.md](LICENSES.md): LibTomMath 1.3.0 uses Unlicense;
LibTomCrypt 1.18.2 offers public-domain dedication or WTFPL-2.0; PCRE2 10.49
uses BSD-3-Clause WITH PCRE2-exception for its primary code and distinct JIT
and SLJIT terms; LZ4 1.11.1 uses BSD-2-Clause for lib/ and GPL-2.0-or-later
elsewhere unless stated otherwise; zlib uses Zlib; Tcl/Tk use Tcl terms
with file-specific exceptions. This summary does not replace the original
license files or establish complete release clearance.

Run `sh scripts/vendor.sh fetch` to acquire archives explicitly, then
`sh scripts/vendor.sh extract` to extract verified archives offline.
Optional component names restrict the operation. `check` verifies the cache
without networking or extraction. A corrupt cache entry is not overwritten
automatically. Delete it and fetch again. Archive version changes require
reviewing the upstream release, verifying its checksum and updating the lock
file in a dedicated commit. Do not edit extracted source trees; use reviewed
patches in a future patch workflow.

Hashes: upstream GitHub asset digests (PCRE2, LZ4, zlib); FreeBSD Ports
distfile hashes (LibTomMath and LibTomCrypt); Fossies and FreeBSD Ports
(Tcl/Tk). These pinned upstream releases do not imply absence of security
issues. System libraries with distribution security patches remain preferred.

The source cache is separate from build output. System mode requires no
vendor archives. Configure integrates the selected providers into the
compiler and runtime; use `make config-summary` to inspect the selection.
For direct object builds, fetch archives before making the source read-only,
or set `BK_VENDOR_ARCHIVES` to an absolute cache directory. Each object tree
has its own extracted sources and dependency build output.

Private C dependencies are built into versioned, mutually isolated directories
under build/deps. This prevents a bundled header from shadowing a system
header of another dependency. A completion marker is written only after a
successful build. Tcl and Tk are a paired private runtime under build/runtime.
Configure may build from a verified cached archive if the selected dependency
is missing; it never downloads an archive. The old copies of the four C
libraries have been removed from the tracked source tree. Historical Tcl
conversion helpers used by regression tests live in scripts/legacy instead.

Private Tcl/Tk 9.1 uses unpacked script libraries (`--disable-zipfs`) for
relocatable staging. On X11, Tk 9.1's default bidirectional text support needs
HarfBuzz development headers in addition to the X11 and Xft development tools.
These are platform prerequisites, not managed BitKeeper archives.

The private Tcl build tree is retained under `build/vendor/tcl-<version>`:
Tk's upstream build needs Tcl's private headers and build-time configuration,
not just the installed public headers. This tree is never packaged.

For Linux cross builds, configure with the target triplet before running
`make build-deps`. With no COMPONENTS it builds only the five C libraries
in cross mode. Native Tcl/Tk is not mixed into a target private runtime.
Explicitly select `--with-tcl=bundled --with-tk=bundled` for the private
Linux target runtime, or use system target interpreters. Linux-to-FreeBSD
cross builds use private C libraries and system target Tcl/Tk; private
FreeBSD interpreters are not validated. See [the portability notes](../doc/build-portability.md).
The `.toolchain` stamp records compiler identity, flags and triplets, so
reconfiguration rebuilds private libraries rather than silently reusing
archives for a different target.
