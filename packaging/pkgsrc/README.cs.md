# Příprava BitKeeperu pro MINIX pkgsrc

[English documentation](README.md)

Společný [MINIX pkgsrc overlay #526](https://github.com/lukascernohorsky/minix3_upgrade/pull/526)
zatím používá přesně ověřený zdrojový archiv kandidáta BitKeeper #303.
Prozatímní nativní i386 test potvrdil spuštění instalovaného MINIX 3.4.0,
ale základní Clang 3.6 neumí C17 a v testované PATH nebyly bmake,
pkg-config a Tcl. Instalace BitKeeperu přes pkgsrc tedy dosud neprošla
nativní kvalifikací. Přesné hashe, požadavky na překladač, knihovny a
licenční evidenci jsou uvedeny v anglickém README.

## Kontrola systémových příkazů

V offline MINIX guestu po přípravě závislostí, s důvěryhodnou PATH
systémových a pkgsrc příkazů (bez privátního adresáře BitKeeperu):

    sh scripts/check-pkgsrc-cli-tools.sh

Kontrola vypíše skutečný systém, absolutní cesty a verze `diff`,
`patch`, `gzip` a `tar`. Vyžaduje GNU diffutils a GNU patch pod
používanými názvy. Na vlastních dočasných textových souborech ověří
návratový stav diff, běžný unified diff a patch, kompresi a dekompresi
gzip přes standardní vstup/výstup a vytvoření, seznam a rozbalení
komprimovaného tar archivu. Nespouští BitKeeper, nemanipuluje s cizím
repozitářem a nepřistupuje k síti.

Úspěch značí `BK_PKGSRC_CLI_TOOLS_OK` spolu s inventářem cest a verzí.
Výstup uložte k evidenci původu a verzí nativních pkgsrc balíčků. Samotná
kontrola nenahrazuje nativní PLIST, licenční kontrolu ani test
nainstalovaného BitKeeperu. Na FreeBSD se používá stávající kontrola
skutečného kernelu a userlandu, nejméně 15.2-RELEASE.

    sh scripts/test-pkgsrc-cli-tools.sh

Tato druhá kontrola ověřuje, že chybějící příkaz, nesprávná implementace
a falešně úspěšný výsledek vedou k selhání. Funkční zkoušky a devět
negativních kontrol prošly lokálně v Linuxu pod sh/dash/bash; nejde o
výsledek nativního MINIXu. Původní zdrojový pin #303 se zatím nemění.

## Evidence skutečných pkgsrc závislostí

Po offline bootstrapu v nativním MINIXu spusťte s důvěryhodnou PATH,
lokální databází balíčků a cestami pkg-config:

    sh scripts/check-pkgsrc-dependency-inventory.sh > dependency-inventory.tsv

Kontrola pouze čte metadata. Vypíše skutečný host, verzi pkg_info a
tabulku 16 položek: běhové příkazy, nástroje sestavení (Perl provizorně)
a čtyři vývojové knihovny. U knihoven ověří vybranou verzi modulu,
konkrétní soubor .pc a minimum libcrypto 3.0. U každé položky zaznamená
konkrétní cestu, název/verzi nainstalovaného pkgsrc balíčku, původ a
deklarovaný LICENSE. Neověřený vlastník neznamená automaticky součást
základního systému. Chybějící či nejednoznačná evidence, nepředpokládaný
původ nebo chybějící metadata vyžadují kontrolu, nikoli falešný úspěch.

`BK_PKGSRC_DEPENDENCY_METADATA_COMPLETE` znamená pouze úplná metadata,
nikoli nativní sestavení, skutečné linkování, nativní PLIST nebo dokončenou
licenční kontrolu. Deklarované licence závislostí a skutečně přibalené
licenční texty zůstávají oddělené.

    sh scripts/test-pkgsrc-dependency-inventory.sh

Lokální regresní kontrola se skutečným pkg-config, izolovanými textovými
metadaty a inertní testovací databází balíčků ověřila jeden kompletní
inventář a čtrnáct negativních případů pro sh, dash i bash. Na skutečném
linuxovém vývojovém hostu pkg_info chybí; nativní důkaz MINIXu zůstává
otevřený. Pin zdrojového archivu #303 se nemění.


## Schopnosti základních nástrojů offline bootstrapu

Výchozí instalační obraz je z posledního úplně kvalifikovaného běhu
i386 CI #123 (19/19, stable/master
`3375d2bb66db34dcae26431893939b9b385214eb`). Dříve zjištěná absence
C17 v Clang 3.6 a ostatních nástrojů pochází z předchozího nativního
předběžného běhu, nikoli z nového testu tohoto obrazu. Kontrolu opakujte
při změně kvalifikovaného obrazu hosta nebo offline nástrojů.

Před sestavením balíčku spusťte v offline guestu s důvěryhodnou PATH
systému a pkgsrc:

    sh scripts/check-pkgsrc-bootstrap-toolchain.sh

Kontrola vyhledá skutečné spustitelné soubory `cc`, `gmake`, `tclsh`
a `pkg-config` a zaznamená jejich verze. Ověří skutečné striktní sestavení
a linkování C17, bez spuštění výsledného programu, funkci GNU make
na místním receptu, jazykové vlastnosti Tcl >=8.6 a výběr verze a voleb
pkg-config z izolovaného vytvořeného souboru metadat. Nepřechází na C11
ani BSD make, nic neinstaluje, nemění databázi balíčků a nepoužívá síť.
Chybějící či nefunkční nástroj je chyba; úspěch značí
`BK_PKGSRC_BOOTSTRAP_TOOLCHAIN_OK`. Pro FreeBSD platí ověření skutečného
kernelu i userlandu nejméně 15.2-RELEASE. PATH musí odpovídat vybraným
nativním nástrojům sestavení, nikoli jiným cross-toolům.

    sh scripts/test-pkgsrc-bootstrap-toolchain.sh

Lokálně v Linuxu prošly reálné GNU cc 14.2.0, GNU Make 4.4.1, Tcl
8.6.16 a pkg-config 1.8.1 v sh, dash i bash, včetně dvanácti
negativních kontrol. Jde pouze o předběžnou kontrolu schopností:
ostatní generátory (groff, gperf, bison, flex), skutečné systémové
knihovny libcrypto/PCRE2/LZ4/zlib, vlastnictví balíčků, nainstalovaný
BitKeeper a nativní PLIST zůstávají samostatnými předpoklady.
Nativní MINIX ani FreeBSD se v této kontrole nespouštěly. Pin #303
zdrojového archivu se nemění.


## Přesná kontrola sestavení a linkování systémových knihoven

Po offline bootstrapu spusťte s důvěryhodnými nativními příkazy
`cc`, `pkg-config` a vybranými cestami pkg-config:

    sh scripts/check-pkgsrc-system-linkage.sh > system-linkage.tsv

Kontrola spustí **skutečný produkční skript `src/mkconf.sh`**
v novém dočasném adresáři, bez místa pro lokální konfiguraci nebo
privátní stav sestavení. Striktně ověří sestavení a linkování C17
reálného zdroje BitKeeperu (legacy digest) s OpenSSL 3.x a produkčních
API sond PCRE2, LZ4 a zlib. Přesné vybrané volby z pkg-config pro
PCRE2/LZ4/zlib předá výslovně, takže chybná metadata nemohou potichu vést
k jiné systémové nebo přibalené knihovně. Mimo FreeBSD vyžaduje libcrypto
3.0 <= verze < 4 a zkontroluje shodu vypsaných voleb se skutečně
vybranými metadaty. Na FreeBSD zachovává produkční volbu základního
`-lcrypto` s kontrolou hlavičky a API OpenSSL 3.x; neprokazuje tím
vlastnictví pkgsrc balíčku. Nadále platí kontrola skutečného kernelu
i userlandu FreeBSD nejméně 15.2-RELEASE.

Použije `cc` z důvěryhodné PATH, bez přebírání CFLAGS a libovolných
uživatelských přepisů závislostí. Nespouští vytvořený program ani
BitKeeper, nic neinstaluje, nestahuje a nevyhodnocuje vygenerovanou
konfiguraci. Každá povinná položka konfigurace musí být právě jednou
s očekávaným systémovým původem a volbami. Úspěch značí
`BK_PKGSRC_SYSTEM_LINKAGE_OK` a doprovází jej host, překladač, cesta
pkg-config a skutečně vybrané volby; při chybě tato značka nevznikne.
Výstup uložte k samostatné evidenci původu a verzí balíčků.

    sh scripts/test-pkgsrc-system-linkage.sh

Regrese ověřuje skutečné produkční sondy sestavení/linkování a dvanáct
odmítnutí chyb metadat nebo překladače/linkeru mimo FreeBSD (jedenáct
na FreeBSD, kde se používá základní libcrypto). Běžnému lokálnímu
Linuxu chyběl liblz4.pc; kontrola správně selhala. Pro kladný referenční
hostitelský test byla využita již lokálně rozbalená hlavička z Debian
liblz4-dev 1.10.0-4 a odpovídající nativní liblz4.so.1 na hostu,
s výslovně relokovanými testovacími metadaty. Skutečné libcrypto
3.5.10, PCRE2 10.46 a zlib 1.3.1 byly vybrány obvyklým způsobem.
Sondy i odmítnutí prošly v sh, dash a bash. Nejde o důkaz instalace
balíčku pkgsrc ani o nativní zkoušku MINIXu či FreeBSD. Nativní
instalace MINIXu, PLIST a kvalifikace FreeBSD stále vyžadují skutečné
vybrané nativní knihovny, metadata a kompletní sestavení balíčku.
Pin zdrojového archivu #303 zůstává beze změny do nové kvalifikace.


## Přesný zdrojový archiv #321 a hostitelské sestavení CLI

Skutečné lokální sestavení na Linuxu x86_64 použilo přesný kandidát
#321 `1bd40034808ee8563e3f3a92008b3b13de5f6f47`
(strom `983e69692e56d1d36879db6dc3866635912559ac`).
Produkční `make dist-core` vytvořilo dvakrát bajtově shodný archiv
`bitkeeper-1bd40034808e-core.tar.gz` (9 353 082 bajtů, SHA-256
`b463105b14137887a7943439590fbe9a2ae07c712aff6459ce09e59288d6f4ca`).
Produkční kontrola archivu ověřila přesnou revizi a čas sestavení.
Jde o nově ověřený zdrojový snímek, nikoli vydaný nativní balíček
pkgsrc ani změnu původního pinu #303.

Po rozbalení tohoto skutečného archivu proběhly s offline dostupnými
systémovými nástroji a knihovnami:

    export SOURCE_DATE_EPOCH=$(cat .bk-source-epoch)
    export BK_NONET=YES
    ./configure --with-deps=system --disable-gui --prefix=/usr/local
    make -j2 prepare-install
    make install-prepared DESTDIR="$stage"
    sh scripts/smoke-installed.sh "$stage/usr/local/bin/bk" cli-only \
        "$stage/usr/local/libexec/bitkeeper" "$stage/usr/local/share/bitkeeper"
    sh scripts/test-installed-relocation.sh "$stage" usr/local cli-only system

Sestavení vytvořilo 405 objektů a do cílového adresáře připravilo
562 běžných souborů. Skutečný ELF64 byl slinkován se systémovými
libcrypto, PCRE2, LZ4, zlib a libc, nikoli s Tk. Prošla zkouška
interpretu Tcl 8.6.16 i nepřítomnosti GUI a soukromého Tk.
Všechny čtyři instalované licenční texty (projekt LICENSE/NOTICE,
diffutils COPYING a patch COPYING) bajtově odpovídaly zdrojům.
Stávající test relokace přesunul instalaci dvakrát a ověřil veřejný
i privátní spustitelný soubor, dvě běžné revize a nezměněný kořenový
klíč repozitáře. Prošel i samostatný lokální setup, commit, delta,
načtení revizí a kontrola konzistence.

Host využil již dostupné nativní knihovny, dříve rozbalenou hlavičku
Debian LZ4 a odpovídající běhovou knihovnu s výslovně relokovanými
metadaty a již rozbalený GNU groff 1.23.0. Na host se nic neinstalovalo.
Gperf, bison ani flex nebyly dostupné; produkční generátor příkazů
má Tcl fallback a generátor klíčových slov je celý Tcl. Jde o konkrétní
důkaz, že běžné CLI sestavení na tomto hostu tyto nástroje nevyžaduje.
Sdílený pkgsrc recept je zatím uvádí provizorně; jejich odstranění
musí potvrdit skutečné nativní sestavení MINIXu. Výsledek neprokazuje
totéž pro ostatní recepty ani GUI.

Připravený cílový adresář není sestavený či nainstalovaný balíček .deb.
Na tomto hostu chybí obvyklá databáze dpkg a debhelper, takže zde
nelze kvalifikovat balíček Debianu. Nativní bootstrap MINIX pkgsrc,
vlastnictví závislostí, PLIST, kompletní nativní sestavení a instalace
i kvalifikace FreeBSD 15.2-RELEASE nebo novější zůstávají otevřené.
Výchozí GUI ani pin #303 pro nativní pkgsrc se nemění.

Obecná kontrola syntaxe v `make test-build` používá interpret uvedený v každém skriptu. Bash není běhovou závislostí BitKeeperu. Specifické testy receptů Gentoo/Arch používají Bash; na hostu bez Bash se jejich syntaxe výslovně neoznačí za ověřenou a nastavení `BK_REQUIRE_BASH_SYNTAX=yes` při požadované kvalifikaci způsobí selhání testu, pokud Bash chybí.

## Vlastnictví vybraných nainstalovaných knihoven a hlaviček

Běžný inventář eviduje vlastníky příkazů a vybraných metadat `.pc`.
Nově odmítá i libcrypto 4.x (podporovaná řada je 3.x). Po ověření skutečné
volby překladače/linkeru lze předat další třísloupcový TSV bez záhlaví:
`název`, absolutní cesta k souboru, očekávaný původ pkgsrc. Například
(nahraďte ukázkové cesty skutečně zvolenými soubory):

```sh
printf 'crypto-library\t%s\tsecurity/openssl\n' /usr/pkg/lib/libcrypto.so.3 > selected-files.tsv
printf 'pcre-header\t%s\tdevel/pcre2\n' /usr/pkg/include/pcre2.h >> selected-files.tsv
sh scripts/check-pkgsrc-dependency-inventory.sh --selected-files selected-files.tsv > dependency-inventory.tsv
```

Skript zjišťuje vlastníka v místní databázi přes `pkg_info -Fe`, ověří
instalaci hlášeného balíčku a eviduje jeho deklarovaný původ a licenci
(`pkg_info -Q`, viz [manuál](https://man.netbsd.org/pkg_info.1)). Chybějící
soubor, odlišný původ, neověřený vlastník nebo symbolický odkaz na poslední
díl cesty vyžaduje kontrolu; není důkazem vlastnictví cíle ani základního
systému. Použijte odlišné skutečné soubory a explicitní očekávané původy.
Úspěch pokrývá jen zadaný seznam, nikoli jeho úplnost, skutečné runtime
linkování, instalaci či PLIST. Test používá neaktivní soubory a modelovanou
místní databázi; nativní kvalifikace MINIX/pkgsrc a zdrojový pin se nemění.

## Porovnání vybraných knihoven s identitami ELF

Na nativním ELF systému použijte skutečně linkerem vybrané běžné
soubory knihoven (nikoli symbolické odkazy) a skutečný CLI program.
Tři sloupce TSV obsahují přímý DT_NEEDED název, absolutní cestu
instalovaného souboru a očekávaný původ pkgsrc. Kontrola vyžaduje čtyři
systémové poskytovatele: libcrypto (SONAME libcrypto.so.3), PCRE2-8,
LZ4 a zlib. U posledních tří zadejte skutečné verzované SONAME.

```sh
sh scripts/check-pkgsrc-elf-map.sh "$(command -v readelf)" \
    /usr/pkg/libexec/bitkeeper/bk selected-libraries.tsv > qualified-libraries.tsv
sh scripts/check-pkgsrc-dependency-inventory.sh \
    --selected-files qualified-libraries.tsv > dependency-inventory.tsv
```

První příkaz ověřuje ELF interpreter, právě jednu přímou závislost
každého poskytovatele, její SONAME, třídu ELF, endianitu a architekturu.
Odmítá přímou závislost na libssl, TomCrypt nebo TomMath, nejednoznačné
verze, chybné mapy a selhání čtení metadat. Žádný kontrolovaný soubor
nespouští ani nenačítá. Značka `BK_PKGSRC_ELF_IDENTITIES_COMPLETE`
potvrzuje pouze shodu identit; výsledný TSV použijte pro samostatnou
kontrolu vlastnictví v lokální databázi pkgsrc. Jiné přímé závislosti
(například libc) tato kontrola nekvalifikuje. Ani shoda SONAME a vlastnictví
neprokazuje skutečné rozlišení cesty dynamickým loaderem, tranzitivní
závislosti, kompletní PLIST či nativní instalaci. Skutečnou volbu linkeru
ověřte nezávisle před sestavením mapy.

`sh scripts/test-pkgsrc-elf-map.sh` testuje neškodné skutečné ELF
soubory i poruchy čtečky a rozdílnou architekturu na ELF hostu
s nativním C překladačem a readelf. Předchozí připravený linuxový
program #321 prošel kontrolou čtyř lokálních verzovaných knihoven.
Jde pouze o statický důkaz na hostu; nativní MINIX/pkgsrc není
kvalifikován a zdrojový pin #303 zůstává beze změny.

## Porovnání nativního stagingu s rozvinutým souborem PLIST

Po skutečném sestavení CLI balíčku použijte absolutní instalační prefix
ve stagingu a nezávisle vzniklý rozvinutý soubor pkgsrc PLIST:

    sh scripts/check-pkgsrc-stage-plist.sh "$DESTDIR$PREFIX" expanded-PLIST

Kontrola pouze čte a porovnává všechny běžné soubory a symbolické odkazy
s dodanými relativními cestami. Adresáře porovná s odvozenými nadřazenými
cestami a explicitními položkami `@pkgdir`; chybějící nebo neuvedené prázdné
adresáře jsou chybou. Vyžaduje veřejnou a privátní cestu bk a všechny čtyři
běžné instalační licence/notices. Ignoruje prázdné řádky a `@comment`;
podporuje pouze rozvinuté cesty a `@pkgdir`. Nerozvinuté proměnné, příkazy,
jiné direktivy a nepodporované znaky názvů odmítá. Použijte skutečně rozvinutý
PLIST, nikoli seznam generovaný z Linuxu. Teprve po úplné shodě vypíše počty
a značku `BK_PKGSRC_STAGE_PLIST_MATCH`. Nesleduje symlinky, nespouští
instalační příkazy, nerozbaluje ani neinstaluje balíček. Neověřuje obsah,
oprávnění, cíle symlinků, metadata balíčku, závislosti ani nativní funkčnost;
k tomu použijte ostatní nezávislé kontroly vydání.

Běžná sada build testů nyní spouští inertní regresní testy pomocí
`sh scripts/test-pkgsrc-stage-plist.sh`. Samostatný hostitelský soupis
dřívějšího Linux CLI stagingu #321 se shodoval ve všech 577 položkách
souborů a symlinků; vynechání veřejné cesty bk selhalo. Jde o kontrolu
mechanismu soupisu, nikoli úplnosti nativního MINIX PLIST. Pin #303 zůstává
beze změny do nativní kvalifikace.
