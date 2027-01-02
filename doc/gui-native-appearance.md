# Adaptive desktop appearance: BitKeeper GUI roadmap

BitKeeper, IDE and Agent use a standalone GUI-only appearance contract in
pure Tcl, compatible with Tcl/Tk 8.6 and 9.x. BitKeeper does **not** depend on
an installed IDE, Agent, libai, GTK or Qt. The CLI and headless build do not
load the modules or acquire any graphics runtime dependencies.

## First milestone

All staged graphical tools use the same bootstrap before creating their
application windows. With Tk's existing native Windows or macOS theme, the
adapter preserves that theme rather than recoloring it. On X11, desktop
hints only select a read-only settings probe; they do not prove that the
settings service or a native widget engine exists. XFCE (`xfconf-query`),
GNOME-family (`gsettings`) and KDE/Plasma (`kreadconfig6`/`kreadconfig5`)
settings are optional and queried only with the shared bounded timeout
helper. An unavailable/incompatible helper is an ordinary fallback, not a
launch failure. Only validated and recognizable light/dark preference values are used and no system
settings are written.

A successful color/theme read enables a private Tk/ttk `bkAdaptive` chrome
with light/dark palette and contrasted selection colors; a valid UI font
read enables system font defaults. The selected KDE scheme and ordinary
point-sized QFont family/size are read from KDE settings. Existing
third-party themes are not replaced. This is **desktop-adaptive Tk**, not
an actual GTK theme engine or Qt widget renderer. Classic content,
semantic diff/merge/search colors, font overrides in BitKeeper's config and
saved zoom remain unchanged. Live color monitoring is private to the
adaptive Ttk theme; failed later reads retain the last successful values.
The single monitor is cancelled when the root closes. Live content font
changes are not yet enabled, to avoid overriding explicit preferences.

For confirmed native appearance, root/toplevels inherit the platform
pointer instead of being assigned a new fixed X11 arrow, and busy root
windows restore the exact prior cursor. Explicit child cursors and native
Tk dialogs are left alone. BitKeeper does not yet ship the optional native
Xcursor bridge; accurate system cursor size/theme and X11/Wayland behavior
still need platform qualification. No system cursor preferences are changed.

If the adapter cannot verify a system capability, BitKeeper retains the
current GUI appearance and font/cursor behavior for the unavailable role;
no polling occurs without a verified adaptive color theme. For a completely
unchanged experience select the current legacy fallback explicitly:

```sh
BK_GUI_THEME=legacy bk difftool
```

A missing, invalid or unknown preference is not interpreted as a request to change
the entire look. The visual fallback does not affect repository validation,
startup checks, build/debug tools or CLI behavior.

## Shared source and update policy

`src/gui/nativeui/appearance.tcl` and `cursor.tcl` are an unchanged
Apache-2.0 snapshot matching Agent main
`d6baffde01a91162dde0170dd9b9aa5114582576091a7fc268d97e4c4a00d351`
and the matching IDE nativeui sources at selection time:

| File | SHA-256 |
| --- | --- |
| appearance.tcl | `427dd54a4b49236b64deaadd52d1997d6ab42b61ae60759b8c3da04c22bc5416` |
| cursor.tcl | `53a88d46c701320ebc058af536855b110f3d8a63dcf25de6f140dfc028b31422` |

Update both files as a pinned, reviewed pair with explicit provenance and
regressions; application-specific adaptations belong in `bkappearance.tcl`.
The normal staging tool embeds the snapshot in each GUI script, so a sibling
repository is never a runtime requirement. Optional native bridge source is
not installed by this milestone.

## UI-N01–UI-N09 acceptance plan

| Requirement | First milestone | Remaining qualification |
| --- | --- | --- |
| UI-N01 desktop detection | Windowing system; optional desktop-specific settings reads | XSettings/portal and Wayland detection without shell probing, tested on physical desktops |
| UI-N02 widgets/dialogs | Confirmed native Tk themes on Windows/macOS; adaptive Ttk chrome on Unix | Optional capability-tested GTK/Qt renderer/theme adapter and platform file/directory dialogs; parent, cancellation, modal focus and failure behavior preserved |
| UI-N03 fonts/colors/icons | Validated UI font hints, adaptive chrome colors/contrast; existing semantic content and overrides kept | Actual GTK/Qt palette roles, themed system icons with bundled fallback, all classic control pairs and readable diff/merge/search surfaces |
| UI-N04 light/dark | Ttk chrome light/dark with explicit current-look fallback | Complete dark classic controls, dialogs and physical platform contrast checks |
| UI-N05 DPI | Tk-native font scaling used where valid | DPI-aware images, geometry and per-monitor scaling, 1920x1080 and common high-DPI cases |
| UI-N06 cursors | Inherited root/toplevel pointer, exact root busy restoration | Optional shared native Xcursor module, verified cursor themes/sizes, text/resize/drag/busy roles, actual X11/Wayland/macOS/Windows windows and dialogs |
| UI-N07 adaptation | One bounded/cancellable Ttk color monitor | Live fonts, palette, icons, scaling and cursors without affecting user config/zoom or focus |
| UI-N08 Tcl/Tk versions | Pure Tcl 8.6+ and existing Tk native theme mechanisms | Real Tk 8.6 and 9.x hosted and native OS tests for optional adapters |
| UI-N09 regression tests | Headless actual procedures, all 14 GUI bundles on both staging paths, actual Tk fixture wired into current Linux and FreeBSD GUI gates | Windows/macOS desktop runs; XFCE, KDE/Plasma and real GTK/Qt environments; installed/source builds; screen size, keyboard, focus, selection, menu and modal regressions |

Any future GTK/Qt/dialog bridge must be optional, independently tested and
selected from observed capability, not merely desktop name. Continue using
an ordinary Tk dialog if the bridge is not present or cannot resolve a
selection; cancellation must not be reinterpreted as a request to open a
second dialog. No mandatory external runtime graphics dependency may be
added. Native system appearance is qualified only after these actual
platform tests, not by screenshot or headless models alone.
