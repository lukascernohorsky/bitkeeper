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


### Git checkout inside an ancestor repository

A source checkout can be a Git repository without being a BitKeeper
repository. If an ancestor (for example the user's home directory)
contains `BitKeeper/etc`, ordinary `bk root` discovers that ancestor,
and a default Citool scan would otherwise cover the entire repository.
Citool now refuses implicit discovery across a separate Git checkout
marker (`.git` directory or worktree file), before launching Wish for a
bare command and before creating any GUI or scanning for other implicit
launches. The diagnostic names the checkout and the ancestor. A
BitKeeper root that also has a Git marker, regular BitKeeper subdirectories,
and actual nested components retain their existing scope. Pass an
explicit directory to select an intended ancestor. Ordinary `bk root`
behavior is unchanged.


### Git pracovní strom uvnitř nadřazeného BitKeeper repozitáře

Zdrojový strom může patřit pouze do Gitu, ale nadřazený adresář
(například domovský adresář) může obsahovat `BitKeeper/etc`.
Příkaz `bk root` pak podle dosavadních pravidel vrátí nadřazený
repozitář. Citool již automaticky nepřechází přes hranici samostatného
Git pracovního stromu (`.git` jako adresář nebo soubor worktree);
místo prohledávání celého nadřazeného repozitáře oznámí obě cesty.
Bezargumentové spuštění se zastaví ještě před inicializací Tk.
Běžné podadresáře repozitáře BitKeeper, skutečné komponenty i společný
kořen Git a BitKeeper zůstávají podporovány. Jestliže chce uživatel
skutečně vybrat nadřazený adresář, může jej zadat explicitně.
Chování samostatného příkazu `bk root` se nemění.


### Other repository GUI tools / Další grafické nástroje

Diff Tool, Revision Tool and ChangeSet Tool use the same boundary for
implicit repository selection. Diff Tool checks the boundary before
resolving aliases or starting its repository-wide file listing;
Revision Tool and ChangeSet Tool do so before reading the implicit
ChangeSet history. Standalone selection and options with no positional
path are still checked. Explicit file/directory selection and genuine
nested product navigation retain their historical behavior. Standalone
`bk root` is unchanged.

Stejná kontrola platí při implicitním výběru repozitáře také pro Diff
Tool, Revision Tool a ChangeSet Tool. Kontrola proběhne před načítáním
souborů nebo historie nadřazeného repozitáře, včetně režimu standalone.
Explicitní cesty k souborům/adresářům a navigace ve skutečném vnořeném
repozitáři zůstávají beze změny. Příkaz `bk root` si zachovává dosavadní
chování.
