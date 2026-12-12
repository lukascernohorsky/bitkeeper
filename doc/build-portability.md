# Native build separation and cross-compilation audit

The package targets build a separate copy of the committed source archive.
This is isolated native building, not a VPATH build: the original checkout
is not modified by compilation, but the copy is still built in place.
The package builder sets GIT_CEILING_DIRECTORIES so version and repository
detection cannot accidentally discover the parent checkout.

## Remaining work for true out-of-tree builds

- Introduce distinct source, object and generated-data roots. GNU make
  VPATH alone is insufficient: src/Makefile and sub-makes generate files
  directly beside source files, including Tcl-generated headers, command
  tables, documentation and GUI scripts.
- Make source paths explicit in src/, src/libc/, src/gui/, doc/ and man/.
  Make the regression harness consume the built binary and source tests
  from separate paths. Preserve read-only source operation.
- Keep generated conf.mk and object dependencies in the object tree.
  Test two independent configurations simultaneously from a read-only
  source tree.

## Remaining work for cross-compilation

- Distinguish build machine tools (BUILD_CC, BUILD_CFLAGS, native Tcl)
  from target CC, AR, RANLIB, target libraries and target Tcl/Tk.
- src/Makefile runs utils/bk_version, substvars, and the newly linked bk
  during generation; src/version.sh invokes bk repotype, changes and
  gethost; GUI and help generation also depend on a working bk. Replace
  executable target probes with metadata or native helper executables.
- Replace host uname checks in mkconf.sh and host.mk with explicit target
  platform feature probes; use target pkg-config sysroot and preserve
  build-host tool selection. Do not execute target binaries during build.
- Define --build/--host only once both toolchains are supported. Verify
  x86_64 -> aarch64 Linux cross builds and run target smoke tests separately.

Do not advertise cross compilation or VPATH support before these tests pass.
Native ARM64 CI does not constitute cross-compilation testing.

## Implemented native generator separation

BUILD_TCLSH is independently selected and checked by configure, and BUILD_CC
is used by the native platform identifier helper. `make native-tools` builds
the command table, keyword table, version, help and GUI scripts on Git or
plain source trees without linking or executing the target bk. Native Tcl
filters replace bk base64 and bk undos during generation. The original
BitKeeper-checkout path is retained. The complete build is still native-only;
target platform configuration, compiler/sysroot selection and remaining
legacy installer tools require further work.

## Independent native builds

From a Git checkout, `./configure --builddir=/absolute/path --with-deps=system`
creates a clean snapshot of the committed HEAD, copies available pinned source
archives, and configures the new directory. Run GNU make there. The checkout
can remain read-only; each destination must be empty, and generated files
are not shared. Uncommitted edits are intentionally excluded. Release archives
can instead be extracted independently into multiple directories. Snapshot
revision and timestamp are preserved without a Git repository.

This is source-copy isolation, not a VPATH build. Cross-compilation is still
unsupported. Build directories containing arbitrary uncommitted changes or
previous outputs are deliberately not overwritten.
