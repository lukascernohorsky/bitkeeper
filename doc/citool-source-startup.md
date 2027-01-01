# Citool from the source build / Citool z vývojového stromu

The installed-package GUI tests passed, but the reported command executed
`src/bk citool` in a directory with no BitKeeper repository. The native
launcher previously searched for Wish and required a display before Citool
could discover the missing repository. It also ignores interrupt signals
for a write-capable Citool. The bare top-level Unix invocation now performs
repository discovery in the native executable before any of those steps.
It returns status 1 and the existing two-line repository diagnostic, even
without a display or a configured Wish. Explicit arguments and nested GUI
launches retain the normal Tcl parser and visible error dialog. A failed
GUI child no longer initiates an upgrade notification.

The regression runs the actual source-tree executable (`src/bk`, not
an installed package). The previously built master fails the new headless
check; the corrected Linux executable passes with no display, with a
missing or controlled fixture Wish, with a nonconnected display value,
and with explicit and nested arguments. Source data-root resolution was
also checked against inherited stale installation variables. Native GUI
execution with a real display additionally checks a clean local repository
and an explicit directory from outside that repository. CI runs both
on Linux and FreeBSD with Tcl/Tk 8.6 and 9.1.

## Česky

Při spuštění `src/bk citool` mimo repozitář nyní samotný nativní spouštěč
skončí kódem 1 dříve, než začne spouštět Tk nebo vypínat běžné přerušení.
Zůstává zachováno chování vnořených GUI, explicitních adresářů i skutečná
práce s čistým repozitářem. Původní stav neprošel regresí bez DISPLAY;
opravený skutečný zdrojový binární soubor touto regresí prošel. Nové
nativní testy kontrolují zdrojový spouštěč samostatně vedle stávajících
testů instalovaného BitKeeperu; skutečný X server ověří CI.
