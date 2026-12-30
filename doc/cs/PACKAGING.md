# Distribuční balíčky BitKeeperu

Původní podklad: 19. 12. 2026. Aktualizace 21. 12. 2026 podle [matice ověřeného checkpointu](DOC-55-SUPPORT-MATRIX.md). Referenční recepty nejsou oficiální balíčky distribucí. Viz [aktuální datovaný záznam nativních balíčkových testů z 27. 12. 2026](RELEASE-QUALIFICATION-2026-12-27.md) s přesnými revizemi a inventářem artefaktů; nejde o nové stable vydání.

## Debian 13+

Společná pravidla Debian/Ubuntu poskytují vlastnímu configure skutečné distribuční `dpkg-buildflags`, zachovávají reprodukovatelné mapování cest a výslovně přidávají `hardening=+bindnow`. Před vytvořením balíčku kontrolují skutečný připravený CLI ELF: PIE, interpreter, NX, RELRO, okamžité vázání symbolů a odkaz na ochranu zásobníku. Kontrola se provádí i při vypnutých běžných testech a kontrolovaný ELF se nespouští. Pokud distribuční `dpkg-buildflags` povolují LTO, přenáší pravidla skutečné kompilátorové prefix mapy i do linkování. Dodatečné jednotky DWARF vznikající při LTO pak neobsahují rozdílné soukromé cesty sestavení. Bez LTO se nastavení linkeru nemění.

Nainstalujte Build-Depends z [packaging/debian/control](../../packaging/debian/control) a dpkg-dev. V čistém commitnutém checkoutu:

```sh
make package-deb
ls -l build/packages
```

Před opakováním sestavení přesuňte všechny předchozí `.deb`, `.ddeb`,
`.changes` a `.buildinfo` mimo výstupní adresář. Skript odmítne
chybějící či neočekávaný binární balíček, ověřuje skutečné jméno,
úplnou verzi (včetně epochy), architekturu a čitelnost obsahu.
Případný odpovídající dbgsym balíček je volitelný. Debian používá `.deb`, Ubuntu může použít `.ddeb`; obě přípony se ověřují a uchovávají, ale z jednoho sestavení se nesmí objevit současně. U `.ddeb` jej `dpkg-genchanges` nezahrnuje do pole `Binary` souboru `.changes`, ale stále jej musí uvádět v kontrolních součtech; `.buildinfo` obsahuje jeho identitu i kontrolní součet.
Doprovodné nepodepsané záznamy Deb822 musí uvádět stejný zdroj,
úplnou verzi, architekturu a přesný inventář binárních balíčků. Ověřují se
velikosti a SHA256 všech očekávaných artefaktů včetně buildinfo
v souboru changes. Před extrakcí se ověří také zkopírovaný zdrojový
archiv. Úplná sada binárních artefaktů se zkopíruje do soukromého
adresáře na stejném souborovém systému jako výstup, ověří se tam a
publikuje pomocí pevných odkazů do stávajících cest `build/packages`
bez přepsání existujících položek. Souběžné publikace koordinuje
dočasný adresář `.debian-publish.lock`. Běžná chyba kopírování,
vytvoření odkazu nebo ověření odstraní pouze vlastní odpovídající
odkazy; nesouvisející artefakty se nemění. Znovu se ověří i
publikovaná sada. Výpadek stroje nebo SIGKILL není atomická operace
nad celou sadou: zůstane-li zámek nebo skrytý adresář
`.debian-stage.*`, zkontrolujte výstup, odložte případnou neúplnou
sadu a teprve poté odstraňte pozůstatky. Neodstraňujte zámek
aktivního sestavení. Test `scripts/test-debian-package-output.sh`
používá skutečné malé testovací balíčky a metadata a ověřuje i
publikaci a řízené chyby kopírování, odkazů a závěrečné kontroly.
Nejde o ověření podpisů ani kvalifikaci nativního sestavení.

Výsledný .deb lze po kontrole nainstalovat příkazem `sudo apt install ./cesta-k-balicku.deb` (nahraďte skutečnou cestou). Metadata lze před instalací zkontrolovat `dpkg-deb --info` a `dpkg-deb --contents`.

## FreeBSD

Pro kvalifikaci testů požadujeme FreeBSD 15.2-RELEASE nebo novější RELEASE
pro běžící jádro i instalovaný userland. Recept před přípravou zdrojů
ověří, že oba skutečné příkazy zjištění verze skončily úspěšně.
Nainstalujte závislosti podle [packaging/freebsd/Makefile](../../packaging/freebsd/Makefile).
Použijte samostatný čistý checkout pro každou kombinaci ABI a Tcl/Tk;
stejný commit má pro oba profily totožné jméno balíčku. Starý výstup
BitKeeperu se odmítne, nikoli přepíše.

```sh
export TCL_PACKAGE=tcl86 TK_PACKAGE=tk86
export TCLSH=/usr/local/bin/tclsh8.6 WISH=/usr/local/bin/wish8.6
gmake package-pkg
set -- build/packages/bitkeeper-*.pkg
test "$#" -eq 1 && test -s "$1" && test -f "$1" && test ! -L "$1" || exit 1
sh scripts/freebsd-repo.sh "$1" 8.6 build/pkg-repo
```

Pro variantu pouze s příkazovou řádkou použijte samostatný čistý checkout
a vypněte Tk/Wish:

```sh
unset TK_PACKAGE WISH
export PACKAGE_PROFILE=cli TCL_PACKAGE=tcl86
export TCLSH=/usr/local/bin/tclsh8.6
gmake package-pkg
set -- build/packages/bitkeeper-*.pkg
test "$#" -eq 1 && test -s "$1" && test -f "$1" && test ! -L "$1" || exit 1
sh scripts/freebsd-repo.sh "$1" 8.6 build/pkg-repo cli
```

Pro Tcl 9.1 použijte `TCL_PACKAGE=tcl`, `TCLSH=/usr/local/bin/tclsh9.1`
a řadu `9.1`. Výchozí profil zůstává GUI. CLI neobsahuje Tk ani
soukromý runtime, závisí na pcre2, liblz4 a příslušném Tcl;
katalog i checkout musí být oddělené, názvy balíčků jsou shodné.
Instalační kouřový test používejte v režimu `cli-only`.
Výsledný balíček instalujte pomocí `pkg add` se skutečnou cestou k souboru. Pro Tcl/Tk 9.1 použijte přesně `TCL_PACKAGE=tcl`, `TK_PACKAGE=tk`,
`TCLSH=/usr/local/bin/tclsh9.1`, `WISH=/usr/local/bin/wish9.1` a argument
`9.1` pro tvorbu repozitáře. Konfigurace a seznam závislostí musí souhlasit
s vybraným profilem; příkazy musí patřit odpovídajícím nainstalovaným
balíčkům. Kombinace řad nelze míchat. Kontrola metadat
`sh scripts/test-freebsd-package-profile.sh` a
`sh scripts/test-freebsd-repo-metadata.sh` nenahrazují skutečnou instalaci.
Druhá kontrola používá inertní data a model příkazu pkg. Recept vyžaduje
úspěšné dotazy na identitu a verzi balíčku, kontroluje shodu verze
lokálního katalogu, skutečnou kopii a kontrolní součet. Existující či
souběžně připravovaný výstup spolupracujícího generátoru se odmítne. Podrobnosti viz [nativní balení FreeBSD](../../packaging/freebsd/README.md). Lokální metadata lze upravit pomocí PACKAGE_VERSION a PACKAGE_MAINTAINER.

## Zásady balení

- Použít `--with-deps=system` a `DESTDIR`, nikoli historický `bk _install`; výslovná výjimka pro dvě připnuté Tom knihovny je popsaná v experimentálním Alpine receptu.
- Zachovat relativní symlinky, runtime data, manuály a licenční oznámení.
- Ověřit čistou instalaci, upgrade, odinstalaci a základní operace repozitáře.
- Dokončit inventář autorských práv, zejména Debian DEP-5; Apache-2.0 neplatí automaticky pro každý soubor třetí strany.

## Další testovací balíčky a zdrojové archivy

- Debian: `make package-deb-source` vytváří unsigned zdrojovou sadu pro testy v `build/debian-source/<SHA>`. Před publikací samostatně ověří formát, zdroj, jméno binárního balíčku, architekturu a přesnou verzi v .dsc, úplnost tří výstupů, velikosti a SHA-256 obou archivů a shodu původního archivu s commitnutou verzí. Skutečné rozbalení dpkg-source musí reprodukovat celý strom zdrojů i metadat, cíle symlinků a soupis spustitelných souborů; povolují se pouze přesné běžné vlastní soubory quilt .pc bez aplikovaných patchů. Samostatnou kontrolu přenesené sady proveďte pomocí `perl scripts/check-debian-source-metadata.pl <adresář> <očekávaná-verze>`; úspěch označí `BK_DEBIAN_SOURCE_METADATA_OK`. Nevzniká nový runtime požadavek ani se nic neinstaluje. Regresní test se skutečným dpkg-source a příkazem make je `sh scripts/test-debian-source-package.sh` (spouští ho také stávající Debian test metadat). Není to ověření podpisu, schválené vydání ani kvalifikace nativního binárního balíčku.
- [Arch Linux](../../packaging/arch/README.md), [Ubuntu LTS](../../packaging/ubuntu/README.md), [RPM](../../packaging/rpm/README.md), [Alpine](../../packaging/alpine/README.md) a [Gentoo](../../packaging/gentoo/README.md) mají samostatné recepty a testovací postupy. Arch používá systémový kompatibilní balíček `openssl-3` s vlastní cestou pkg-config; výchozí OpenSSL 4.x ani přibalená náhrada se nepoužívají. Úplný instalační strom se připraví běžným uživatelem (`make prepare-install`), ověří se jeho obsah, oprávnění a odkazy, a ve fakeroot se pouze zkopíruje (`make install-prepared`).
- [Manifest](../../packaging/release-manifest.md) spojuje artefakty, revizi a kontrolní součty; samotný hash nepotvrzuje původ vydavatele. Vytvoření i samostatné ověření podporují systémové `sha256sum`, BSD `sha256 -q` a `shasum -a 256` (včetně macOS); bez dostupného nástroje skončí chybou.
- Pro pkgsrc lze do manifestu zahrnout skutečný binární balíček `bitkeeper-<verze>.tgz`. Kontrolní součet není důkaz kvalifikace instalace, PLIST či ABI na MINIXu.

Samostatný test `tests/bitkeeper-arch-gui-*` ověřuje nativní
výchozí balíček Arch Linux x86_64. Kontroluje revizi, skutečný
`.PKGINFO` s povinnými Tcl/Tk >= 8.6 a OpenSSL 3, úplný instalační
strom, operace Diff a Check In v místním repozitáři a odinstalaci.
Soukromá kopie konfigurace pacman pro test odstraňuje pouze výjimky
`NoExtract`; ověřování balíčků, podpisů i původní konfigurace zůstávají
beze změny. `sh scripts/test-arch-gui-profile.sh` je lokální test
kontroly metadat, nikoliv důkaz nativního sestavení.

## Open Build Service – budoucí integrace

Používejte jediný aktuální [návod pro vzdálené build služby](../../packaging/build-services.md). Před nahráním zdrojů je třeba schválit identitu správce, licence, metadata, cílové repozitáře a instalační testy. Dosud provedené CI neprokazuje veřejnou publikaci ani podpis balíčků. OBS zůstává odděleným krokem.

## Podklady

- https://github.com/lukascernohorsky/bitkeeper/blob/master/packaging/README.md
- https://github.com/lukascernohorsky/bitkeeper/blob/master/README.md

Recept RPM pro openSUSE zachovává distribuční `optflags` a politiku linkeru a výslovně vyžaduje PIE, ochranu zásobníku, NX a okamžité vyhodnocování relokací (plné RELRO). Před zabalením se kontroluje skutečný připravený spustitelný soubor CLI.

Generátory lokálních receptů pro Arch, RPM, Debian source, Alpine a Gentoo
publikují připravený adresář přes GNU `mv -nT` bez přepsání existujícího
výstupu. Kontrolují i případ, kdy přesun skončil bez provedení; souběžný
výstup se nesmí vnořit do cizího adresáře. Lokální test
`sh scripts/test-package-publish-dir.sh` používá pouze dočasná data.


Generátory Arch/RPM vyžadují úspěšný výpočet SHA-256 vlastní kopie (64
malých hexadecimálních znaků). Chybějící povinné nebo neznámé položky
šablony zastaví přípravu před publikací adresáře. Lokální test
`scripts/test-package-recipe-outputs.sh` používá skutečné generátory
a malý testovací Git repozitář, nikoli sestavení balíčků.

### Zdrojový archiv

`archive=$(sh scripts/dist.sh core)` vrací přesnou cestu k ověřenému
archivu. Shodný výstup se znovu použije, odlišný soubor, adresář nebo
symbolický odkaz na jeho místě se odmítne. Pro lokální plný archiv lze
nastavit absolutní cestu `BK_VENDOR_ARCHIVES`; kontroluje se skutečná
soukromá kopie závislostí, nikoliv jiná mezipaměť. Také FreeBSD recept
ověřuje vlastní kopii zdrojového archivu před rozbalením.
Lokální test používá jen dočasný Git repozitář a neprovádí síťové
stahování ani sestavení BitKeeperu. Viz [identita archivů](../../packaging/release-manifest.md).

### Volitelný CLI balíček pro Debian/Ubuntu

Výchozí balíček obsahuje GUI. Pro sestavení pouze příkazové varianty se
systémovým Tcl bez Tk aktivujte standardní profil Debianu:

```sh
DEB_BUILD_PROFILES=nogui make package-deb
```

Lokální sestavení dostane příponu verze `+nogui`. Pokud zadáte vlastní
`PACKAGE_VERSION`, musí v tomto profilu končit stejně; výchozí GUI
varianta tuto příponu odmítá. Jméno balíčku je stále `bitkeeper`, proto
jde o alternativy, nikoliv souběžnou instalaci. Ze zdrojového balíčku
lze v odděleném čistém adresáři použít `dpkg-buildpackage -Pnogui -b -us -uc`.

Tk je vynecháno pouze u tohoto profilu; Tcl a všechny ostatní závislosti
zůstávají. Kontrola připraveného ELF stále vyžaduje původní hardening.
CLI odmítá grafické soubory i soukromý runtime včetně neplatných odkazů;
GUI varianta kontroluje požadované soubory a relokační odkaz. Skutečnou nativní instalaci, místní změnu repozitáře a odinstalaci
na Debianu 13 a Ubuntu 24.04 následně ověřilo CI
[Native Debian-family CLI package #1](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52361755245)
(2/2). Jiné distribuce zůstávají samostatnými kvalifikačními kroky.

### Nativní ověření výchozího GUI balíčku RPM

Větev `tests/bitkeeper-rpm-gui-*` spustí čtyři nativní cíle RPM,
nejvýše dvě úlohy současně. Kontroluje se přesný checkout, distribuce,
povinné závislosti Tcl a Tk ve skutečném RPM, profil GUI bez soukromého
runtime, instalace, operace Diff a Check In v lokálním repozitáři a
odinstalace. `sh scripts/test-rpm-gui-profile.sh` ověřuje pouze kontrolu
metadata na neaktivních testovacích souborech, nikoli nativní sestavení.

### Volitelný CLI balíček RPM (bez Tk)

Výchozí RPM stále obsahuje Tcl/Tk GUI. Pro variantu příkazové řádky
ponechte systémové Tcl a zvolte standardní podmínku RPM `--without gui`
při obou sestaveních:

```sh
top=$(sh scripts/package-rpm.sh)
rpmbuild --define "_topdir $top" --without gui -bs "$top/SPECS/bitkeeper.spec"
set -- "$top"/SRPMS/bitkeeper-*.src.rpm
test "$#" -eq 1
rebuild=$(mktemp -d)
(cd "$rebuild" && rpmbuild --define "_topdir $rebuild" --without gui --rebuild "$1")
```

CLI má příponu release `1.nogui`, jméno balíčku je stále `bitkeeper`.
Obě varianty nelze instalovat vedle sebe. CLI nevyžaduje Tk ani Xvfb,
zachovává Tcl, ostatní systémové knihovny, běžné testy a původní kontrolu
ELF na openSUSE. Kontroluje se skutečný připravený strom bez soukromého
runtime a bez grafických souborů či odkazů včetně neplatných odkazů.
Lokální testy pracují s inertními soubory. Skutečné sestavení
zdrojového a binárního CLI RPM, místní repozitář a odinstalaci na
Fedora 44 ověřilo [nativní CI #1](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52402091150).
Workflow ověřuje vždy jeden cíl: výchozí Fedora 44, openSUSE Leap
16.0 pro větev `tests/bitkeeper-rpm-nogui-opensuse-leap-*`, AlmaLinux 10
pro větev `tests/bitkeeper-rpm-nogui-almalinux-*` nebo openSUSE Tumbleweed
pro větev `tests/bitkeeper-rpm-nogui-opensuse-tumbleweed-*`; ruční
spuštění umožňuje vybrat cíl. Leap ověřuje skutečnou verzi OS, makro
SUSE RPM a zachování kontroly hardeningu v expandovaném CLI spec.
Leap prošel [nativním CI #3](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52427145051).
AlmaLinux ověřuje verzi 10 a RPM makro RHEL, používá závislosti EPEL/CRB
bez Tk a Xvfb a stejný postup sestavení, instalace, kontroly místního
repozitáře a odinstalace. AlmaLinux prošel [nativním CI #4](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52435421860).
Tumbleweed ověřuje identitu distribuce, skutečné datum snapshotu
v VERSION_ID, RPM makro SUSE a zachování kontrol hardeningu v CLI spec.
Tumbleweed prošel [nativním CI #5](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52443598791) se snapshotem VERSION_ID=20261227; pohyblivý tag neprokazuje pevnou verzi vydání. Viz [přehled nativních linuxových testů](../../packaging/qualification/README.cs.md).

### Nativní ověření výchozího GUI balíčku Gentoo

Samostatný workflow `gentoo-gui.yml` se spouští pouze pomocí větve
`tests/bitkeeper-gentoo-gui-*` nebo ručně. Používá výchozí recept
`+tk` a skutečné sestavení Portage ze zdroje, bez vynucení USE
balíčku. Virtuální X server a fonty jsou jen závislosti testu v
dočasném kontejneru. Ověřuje metadata skutečně instalovaného gpkg
(lokální repozitář, USE tk, Tcl/Tk alespoň 8.6 a OpenSSL 3), systémový
GUI runtime, skutečné Diff a Check In v izolovaném lokálním repozitáři,
běžnou práci z CLI, odinstalaci a SHA-256 artefaktu. Lokální
`sh scripts/test-gentoo-gui-profile.sh` používá pouze testovací
metadata; sám o sobě neověřuje nativní instalaci.

### Gentoo bez Tk

Výchozí ebuild má příznak USE `+tk`. Pro CLI-only variantu zapište
`dev-vcs/bitkeeper::bitkeeper-local -tk` do
`/etc/portage/package.use/bitkeeper-local`. Používejte systémové Tcl;
Tk ani GUI prostředky BitKeeperu se do této varianty nepřidávají.
Sestavení a kontrola: `FEATURES="test buildpkg" emerge --oneshot dev-vcs/bitkeeper::bitkeeper-local`.
Pro instalaci již sestaveného balíčku použijte
`emerge --oneshot --usepkgonly --binpkg-respect-use=y dev-vcs/bitkeeper::bitkeeper-local`.
GUI a CLI výstupy držte odděleně: jméno/verze jsou shodné, USE příznaky
jsou součástí metadat. Samostatný nativní CI test ověřuje i skutečný
lokální repozitář a odinstalování.

### Nativní ověření výchozího GUI balíčku Alpine

Samostatný volitelný běh `Native Alpine default GUI package` ověřuje
nezměněný výchozí recept Alpine 3.23: nainstalované závislosti Tcl/Tk
nejméně 8.6 a OpenSSL 3, systémový GUI runtime, skutečné Diff a Check In
v izolovaném Xvfb, místní repozitář, odinstalaci a kontrolní součet APK.
Xvfb a písma patří jen do testovacího prostředí. Nejde o kvalifikaci podpisů
ani běžného rozdělení podbalíčků abuild. Pokud registry odmítne stažení
obrazu, nativní test nebyl proveden.

### Alpine bez Tk

`sh scripts/package-community.sh alpine-cli` vytvoří samostatný
recept a výstupní adresář. Balíček nese jméno `bitkeeper-cli`,
vyžaduje systémové Tcl (8.6+) bez Tk a deklaruje konflikt
`!bitkeeper` s GUI variantou, protože obě vlastní stejné instalační
cesty. Při změně varianty nejdřív odinstalujte původní balíček.

Nativní izolovaný test Alpine 3.23 ověřuje sestavení, metadatové
závislosti, instalaci z lokálního testovacího APK, absenci GUI a
soukromého runtime, Tcl, lokální repozitář a odinstalování.
Testovací APK není podepsaný distribuční balíček; standardní
`abuild -r`, rozdělení podbalíčků a podpis se kvalifikují zvlášť.

### Volitelný Arch Linux bez Tk

Výchozí `bitkeeper` s GUI zůstává beze změny. Příkaz
`sh scripts/package-arch.sh cli` vytvoří samostatný lokální recept
`bitkeeper-cli` do `build/arch-cli/<commit>` ze stejného ověřeného
zdrojového archivu. Recept vyžaduje systémový Tcl >= 8.6 a `openssl-3`,
nikoli Tk; využívá `--disable-gui --with-tcl=system`. Instalační obraz
připraví běžný uživatel a následná fáze fakeroot ho pouze zkopíruje.
Kontroluje se, že v obrazu ani balíčku nejsou GUI prostředky či soukromý
runtime. Balíčky se vzájemně vylučují kvůli společným cestám. Nativní CI
ověří metadata obou variant, skutečné sestavení CLI, instalaci, lokální
repozitář bez Tk a odinstalaci. Výsledný balíček je nepodepsaný testovací
výstup, nikoli publikace do AUR. Viz [návod Arch](../../packaging/arch/README.md).

### FreeBSD bez Tk

Na FreeBSD 15.2-RELEASE či novějším RELEASE použijte
`PACKAGE_PROFILE=cli TCL_PACKAGE=tcl86 TCLSH=/usr/local/bin/tclsh8.6`
bez proměnných `TK_PACKAGE` a `WISH`, potom `gmake package-pkg`.
Pro Tcl 9.1 zvolte `TCL_PACKAGE=tcl TCLSH=/usr/local/bin/tclsh9.1`.
Oba CLI profily mají nově vlastní položku v CI vedle původních GUI
variant. Sdílená kontrola instalačního obrazu odmítá chybné nebo neúplné
GUI prostředky a u CLI nepovoluje GUI ani soukromý runtime.
Artefakty CLI mají příponu `-nogui`, nikoli samostatnou identitu
balíčku pkg; uchovávejte oddělené čisté sestavení a katalogy.
Nativní kvalifikace nových CLI běhů zatím čeká.
Viz [návod FreeBSD](../../packaging/freebsd/README.md).

### Úplná kvalifikace před povýšením do stable

`packaging/qualification/workflow-matrix.tsv` zahrnuje 22 workflow,
87 variant kandidáta a jednu historickou referenci. Dvanáct CLI
variant bez Tk tvoří samostatné povinné položky, včetně dvou FreeBSD
profilů Tcl 8.6 a 9.1 a čtyř RPM cílů
spouštěných jednotlivě. Kontrola `scripts/check-workflow-inventory.sh`
váže přesné SHA-256 definic a matice; `scripts/check-workflow-evidence.tcl`
vyžaduje skutečný výsledek pro přesný commit každé varianty. Starší zelený
běh ani přeskočená úloha se nepočítají jako úspěch nového kandidáta.
Samostatné CI Snapshot manifest ověřuje inventář a zdrojové archivy,
nikoli celou platformní matici nebo stabilitu. Viz [postup](../../packaging/release-manifest.md).


### Ověření CLI na nativním Ubuntu 24.04

Po skutečném sestavení CLI balíčku kontroluje `make package-deb` před
publikací i konečný .deb: povinný systémový Tcl, žádnou závislost ani
doporučení Tk, očekávaný veřejný odkaz a obsah, oprávnění souborů, absenci
privátních GUI dat/runtime a přímé ELF závislosti na Tk. Samostatnou
kontrolu bez instalace a spuštění proveďte pomocí
`sh scripts/check-debian-cli-profile.sh balicek.deb amd64`.

Pro Ubuntu 24.04 je připraven běžný nativní GitHub runner s kontrolou
skutečného vydání OS; nevyžaduje tahání obrazu kontejneru ani odstraňování
předinstalovaných balíčků. Sestavení a test repozitáře probíhá pod běžným
uživatelem, sudo se používá pouze k normální instalaci závislostí a
instalaci/odinstalaci testovaného BitKeeperu. Případná přítomnost
systémového Wish se výslovně zaznamená. Výsledek kvalifikuje CLI balíček
bez vlastní Tk závislosti nebo obsahu, nikoli celý host bez Tk. Debian 13
a Ubuntu 26.04 zachovávají přísnější kontejnerový test bez Wish.
Větev s prefixem `tests/bitkeeper-debian-nogui-ubuntu24-host-` spouští
pouze hostitelský test; ostatní běhy CLI provádějí oba kontejnerové
testy sériově a poté hostitelský test. Úspěch jedné platformy nelze
použít k potvrzení neprovedených testů ostatních platforem.
