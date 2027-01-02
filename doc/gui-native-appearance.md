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
The single monitor is cancelled when the root closes. The third milestone
below extends it only to owned UI font roles, not content fonts.

For confirmed native appearance, root/toplevels inherit the platform
pointer instead of being assigned a new fixed X11 arrow, and busy root
windows restore the exact prior cursor. Explicit child cursors and native
Tk dialogs are left alone. This first milestone was qualified by CI #38
for Linux and FreeBSD Tcl/Tk 8.6 and 9.1 before the second-stage cursor
adapter below. No system cursor preferences are changed.

If the adapter cannot verify a system capability, BitKeeper retains the
current GUI appearance and font/cursor behavior for the unavailable role;
no color polling occurs without a verified adaptive color theme. For a completely
unchanged experience select the current legacy fallback explicitly:

```sh
BK_GUI_THEME=legacy bk difftool
```

A missing, invalid or unknown preference is not interpreted as a request to change
the entire look. The visual fallback does not affect repository validation,
startup checks, build/debug tools or CLI behavior.

## Second milestone: optional native X11 cursor bridge

Native system-Tk GUI builds detect a compatible Tcl/Tk development SDK and
X11 headers through pkg-config. The optional module is built only when the
selected interpreter series matches both SDK versions and the actual
header ABI matches. It links Tcl/Tk **stubs**, not a specific shared Tcl/Tk
runtime; it loads libXcursor from the system dynamically only inside Wish.
Linux/BSD native builds support automatic selection; cross builds, private
Tcl/Tk runtimes, other platforms and missing development files retain the
current fallback. Neither the core executable nor CLI-only builds link X11,
Tk or libXcursor as a result of this change. No new mandatory runtime
package, sibling checkout, or system configuration change is required.

The optional module can be required for qualification or omitted at build
time. Pass the same option to the install target if rebuilding:

```sh
make NATIVE_CURSOR=yes
make NATIVE_CURSOR=yes install DESTDIR=/absolute/stage
make NATIVE_CURSOR=no
```

The default is `NATIVE_CURSOR=auto`. A missing/incompatible SDK or failed
optional build has no stale module; `yes` reports failure instead of
silently accepting fallback. Source builds load only their generated module
from `gui/lib/nativeui`. Install images place the architecture-specific
module under the private BitKeeper executable tree (`BKDIR/nativeui`), with
a checked relative symlink from the shareable GUI data tree. This also
works without the legacy compatibility symlinks, after relocation, and when
reinstalling without the optional module. `BK_GUI_THEME=legacy` bypasses
runtime module loading entirely, even if a compiled module is present.

BitKeeper launches Wish, so Tk is already initialized when a tool script
runs. The adapter reuses shared nativeui's bounded, validated desktop
cursor preference probes without changing the environment at that point.
Explicit `XCURSOR_THEME` and `XCURSOR_SIZE` values take precedence. A
withdrawn temporary client window confirms the actual cursor library/image
can be applied before any visible native behavior is enabled. The root
receives its cursor immediately while withdrawn; a successful Tcl
`toplevel` creation trace applies it before the caller can map the new
client window. Map/Enter handling also covers Tk-managed windows. Native
OS dialogs, explicit widget/resource cursors, text, resize, drag and busy
roles are not replaced. Root busy restoration reapplies the inherited
cursor, and originally-unlocked theme/size preferences are monitored using
the shared bounded/cancellable sampler without changing display-global
Xcursor preferences. Root destruction cancels polling and removes the
creation trace. On any unavailable native capability, the preceding
BitKeeper appearance policy remains in effect.

Locally the exact module compiled with `-Wall -Wextra -Werror` against
privately extracted matching official Debian Tcl/Tk 8.6.16 and X11 SDK
files. The actual GUI Make entry built all tools and the optional module;
ELF dependencies were only libX11 and libc. The same C source compiled
and linked against official Tcl/Tk 9.1 headers and stubs, including the
SDK's external-TomMath flag; the newer Debian interpreter itself could not
run on this host (newer glibc and runtime libraries required). Neither
local result is claimed as a live Tk 9.1 qualification. Actual Adwaita
48/24 and Breeze 24 reference images were read locally. The host cannot
provide an isolated X11 socket, so rendered-cursor verification remains
required in the existing Linux Xvfb 1920x1080 GUI gate and real FreeBSD
Tk 8.6/9.1 GUI gates. Linux compares actual XFixes server pixels,
dimensions and hotspots for root/dialog at first map and after theme/size
changes (with the original content/selection preserved). FreeBSD tests
native module load, pre-map application and explicit/Busy restoration in
its own display. Runtime installation and architecture separation are
also tested. Physical XFCE/KDE desktop windows, window-manager decorations,
native Wayland and full GTK/Qt dialogs remain independent qualifications.

## Third milestone: owned live UI fonts, DPI icons and classic menu contrast

The optional appearance monitor now follows a verified system UI font even
when no color adapter is available. It updates only the default Tk UI font
roles and BitKeeper's default button/bold/notice fonts. Full font snapshots
are compared before each change: an explicit global or tool-specific
`config-gui` font, saved per-screen font, or manually changed named font is
not overwritten. Tool-specific font values take precedence over a global
font preference. Fixed/proportional content choices deliberately made in
configuration, fixed diff/merge fonts and saved zoom are unchanged. Invalid
or unsuccessful later settings reads retain the last verified profile.
A newly verified color preference is recognized even if its light palette
matches the generic fallback; a font-only change does not recreate Ttk
styles. No extra polling occurs when the desktop capabilities are unknown.

Small bundled previous/next navigation and close controls now use the
shared nativeui DPI calculation from Tk's measured `tk scaling`, when a
native appearance capability has been confirmed. They use a bounded
integer nearest-pixel enlargement (1–4×, rounded from the native scale),
so their original image pixels/transparency and button bindings remain
intact. The images are sampled at creation; logos, history/merge semantic
images, arbitrary custom content, and live per-monitor raster resampling
are outside this milestone. Exact original asset sizes remain in legacy
or unavailable-adapter fallback. This is DPI-aware bundled icon rendering,
not an assertion that the system's GTK/Qt icon theme is loaded.

Classic default menus now use a paired frame/foreground, hover/foreground,
and disabled-label contrast with a matching check/radio indicator. To
avoid unreadable custom or semantic content, only menus with the original
unchanged colors and no explicit constructor, resource or entry colors
are adopted. The app's own existing classic default background is the sole
recognized background resource; every other resource remains explicit.
Menu ownership is checked after ordinary construction and on live palette
changes. If a widget or entry later receives explicit colors, the adapter
releases ownership and restores only the still-owned original defaults,
never overriding the newly requested options. Menu idle callbacks and
creation traces are cancelled on window/root destruction. Other classic
controls and diff, merge and search surfaces retain their existing paired
legacy colors, so an incomplete dark-content conversion cannot make them
unreadable. Native Windows/macOS Ttk themes and explicit third-party
styles are not recolored or replaced by this menu adapter.

This change starts at master
`fe33224ae89bb7d0a699f679e36196c683e6bd72` (CI #39, five successful jobs:
Linux XFixes six image matches and real FreeBSD Tcl/Tk 8.6/9.1 native
first-map). Third-milestone local headless tests exercise the production
font ownership, menu traces/entry styles and bounded image helpers, and
both staging layouts retain all fourteen GUI tools. Actual widget
behavior is required in the existing Linux and FreeBSD real Tk gates;
physical desktop font/DPI and full GTK/Qt rendering remain to be verified.
No external font or icon library is mandatory.

## Fourth milestone: optional installed Freedesktop PNG icons

Starting with qualified master `7a0f1e4b8af8f3355dd0e719b49c8c646d394001`
(CI #41, all five jobs passed, including real Tk 8.6/9.1), optional desktop
settings probes read XFCE `/Net/IconThemeName`, GNOME interface `icon-theme`,
or KDE `Icons/Theme`. A desktop name alone is insufficient. A validated
setting must resolve to an installed icon theme with a declared,
exact-sized PNG. Only previous/next/close controls opt in to `go-previous`,
`go-next` and `window-close`; semantic history, diff/merge, logos and
user-provided content remain unchanged.

The X11 resolver checks XDG and home/system icon roots in order, declared
size/scale, bounded inheritance and `hicolor`, and verifies ordinary PNG
headers and square pixel sizes 16/32/48/64 before Tk decoding. It does not
recursively scan directories, send theme text to a shell, require SVG
support, load GTK/Qt, add a runtime package or change system settings.
Missing/invalid data, unsupported formats/sizes and decoder errors retain
existing bundled/scaled icons; `BK_GUI_THEME=legacy` retains the exact
original pixels. Windows/macOS keep their current Tk themes. This is a
bounded subset of the icon-theme specification, not general native GTK/Qt
rendering. The existing observer updates the preference for newly created
controls, not existing image objects.

The headless regression uses actual temporary `index.theme`/PNG files,
XDG precedence (including spaces), inheritance/cycles, exact-size checks,
missing data and validated preference retention. The real Tk gate creates
an independent PNG and checks known RGB pixels and the original bundled
fallback in both Tk 8.6 and Tk 9.1. Physical desktop appearance and live
replacement of existing icons remain a separate qualification.

## Fifth milestone: complete, verified desktop color roles

Starting with qualified master `f1d525d5ac57dfbb143d9e68040f0ccc2e46de77`
(CI #42, five successful jobs including real Tk system-icon pixels), the
X11 adapter accepts actual complete desktop color roles, rather than only
a light/dark theme-name approximation. KDE provides concrete RGB roles
from the user's local `kdeglobals` Colors:Window, Colors:View and
Colors:Selection sections (XDG_CONFIG_HOME or HOME/.config, maximum 64 KiB,
no arbitrary theme loading). XFCE provides optional exported named colors
from `/Gtk/ColorScheme` through the existing bounded XSettings query.
This capability is not present on every GTK/XFCE configuration. Other GTK
settings or incomplete configuration continue to use the previous verified
hint or the legacy theme; no GTK/Qt library or settings write is required.

A complete frame, field and selection foreground/background tuple must
meet a 4.5:1 contrast ratio for each pair. The optional hover and disabled
colors are independently checked (4.5:1 and 3:1 respectively); legible
locally derived alternatives are used where the desktop does not provide
those roles. Ttk fields and selected text now retain independent native
roles instead of sharing the window text color. Default owned menus use
window roles and only contrast-qualified hover/disabled values, with
explicit user colors, resources, third-party themes, and classic semantic
content untouched. A complete invalid or partial nonempty role read is
not mixed with an older tuple; it returns to the exact prior hint palette.
A transient unavailable read retains the last verified tuple unless the
known theme changes. With no remaining hint and no complete role capability,
owned menus are released and the original Tk theme is restored. The same
observer recognizes changes to selection text even when the five principal
colors are identical, and no new monitor or dependency is introduced.

Headless regression reads a real private `kdeglobals` fixture and exercises
actual XSettings data, separate field/selection roles, live selection-only
changes, partial and unreadable palettes, missing settings, fallback
ownership and explicit user themes. Real Tk regression additionally checks
Ttk selection and default menu colors, explicit menu styles and unchanged
diff content through the existing Linux/FreeBSD 8.6/9.1 gate. These are
verified color roles, not a claim of full native GTK/Qt rendering, all
platform appearance notifications or all classic-control dark conversion.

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
The normal staging tool embeds the Tcl snapshot in each GUI script, so a
sibling repository is never a runtime requirement. The optional native C
bridge and CI-only image verifier are also unchanged Apache-2.0 snapshots
from Agent main `86b7520bcb5f68459d16c1515ad0c8214baa9df7c4c82ecb2090964d78c8cc1a`:

| File | SHA-256 |
| --- | --- |
| nativecursor.c | `ec12afe48e1ed733143bc7c9726d5c9ae6b5ebdd81eaab3aeba30c6c5cdad8f8` |
| test-nativecursor-image.py | `f29f560f6c6290fab09dcf55fe19c38e7fccc2e1b742c0baefd0211a5630d9da` |

Only the C extension is installed when built; Python is an existing
CI-only image comparison method, never a product runtime dependency.

## UI-N01–UI-N09 acceptance plan

| Requirement | Implemented milestones | Remaining qualification |
| --- | --- | --- |
| UI-N01 desktop detection | Windowing system; optional desktop-specific settings reads | XSettings/portal and Wayland detection without shell probing, tested on physical desktops |
| UI-N02 widgets/dialogs | Confirmed native Tk themes on Windows/macOS; adaptive Ttk chrome on Unix | Optional capability-tested GTK/Qt renderer/theme adapter and platform file/directory dialogs; parent, cancellation, modal focus and failure behavior preserved |
| UI-N03 fonts/colors/icons | Validated live owned UI font hints, adaptive Ttk/default classic menu colors/contrast including complete KDE/XFCE exported roles, DPI-scaled bundled navigation icons, optional installed exact-size Freedesktop PNGs; semantic content and overrides kept | Full GTK/Qt role resolution/rendering, additional native icon formats/roles and live replacement, all classic control pairs and readable diff/merge/search surfaces |
| UI-N04 light/dark | Ttk chrome and default classic menus light/dark with explicit current-look fallback | Complete dark classic controls, dialogs and physical platform contrast checks |
| UI-N05 DPI | Tk-native font scaling and bounded integer enlargement of bundled navigation/close icons | DPI-aware remaining images, geometry and live per-monitor scaling, 1920x1080 and common high-DPI cases |
| UI-N06 cursors | Optional shared native Xcursor client-window bridge, validated theme/size, pre-map root/dialog and busy restoration | Hosted actual image verification, physical X11/Wayland/macOS/Windows windows and system dialogs; resize/drag/text roles across platforms |
| UI-N07 adaptation | Bounded/cancellable Ttk/default menu color, owned UI font and native cursor monitors, explicit overrides protected | Live remaining palette, icons, scaling and physical desktop cursor changes without affecting user config/zoom or focus |
| UI-N08 Tcl/Tk versions | Pure Tcl 8.6+ and existing Tk native theme mechanisms | Real Tk 8.6 and 9.x hosted and native OS tests for optional adapters |
| UI-N09 regression tests | Headless actual procedures, all 14 GUI bundles on both staging paths, actual Tk fixture wired into current Linux and FreeBSD GUI gates | Windows/macOS desktop runs; XFCE, KDE/Plasma and real GTK/Qt environments; installed/source builds; screen size, keyboard, focus, selection, menu and modal regressions |

Any future GTK/Qt/dialog bridge must be optional, independently tested and
selected from observed capability, not merely desktop name. Continue using
an ordinary Tk dialog if the bridge is not present or cannot resolve a
selection; cancellation must not be reinterpreted as a request to open a
second dialog. No mandatory external runtime graphics dependency may be
added. Native system appearance is qualified only after these actual
platform tests, not by screenshot or headless models alone.
