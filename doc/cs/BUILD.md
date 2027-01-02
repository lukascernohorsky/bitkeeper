# Sestavení BitKeeperu a závislosti

Podklad: master, 19. 12. 2026. Příkazy převzaty nebo odvozeny z dokumentovaných rozhraní; nebyly zde spuštěny.

## Režimy závislostí

| Režim | Význam |
|---|---|
| auto | Preferuje kompatibilní systémové knihovny, jinak lokální ověřené archivy. |
| system | Pouze systémové závislosti, bez fallbacku. |
| bundled | Privátní připnuté verze závislostí. |

Pro distribuce používejte system. Pro samostatnou distribuci lze použít bundled. Na FreeBSD nahraďte make příkazem gmake.

```sh
make fetch-deps
make check-deps
./configure --with-deps=bundled
make -j4
make config-summary
make install DESTDIR="$PWD/pkgroot"
```

Síťové stahování je explicitní krok fetch-deps. Zbytek má být proveditelný offline s dostupnými archivy a nástroji. Nezaměňujte privátní Tcl/Tk za plně statický runtime bez systémových grafických knihoven.

## Oddělené objekty

```sh
./configure --objectdir=/tmp/bk-objects --with-deps=system
make -C /tmp/bk-objects -j4
make -C /tmp/bk-objects install DESTDIR=/tmp/bk-stage
```

Cílový adresář musí být prázdný, mimo zdrojový strom. Alternativa `--builddir` kopíruje commitnutý snapshot a nezahrnuje necommitnuté změny. Pro změnu toolchainu používejte nový adresář.

## Zdrojové archivy

```sh
make dist-core
make fetch-deps
make check-deps
make dist-full
```

Core je vhodný pro systémové balíčky; full zahrnuje ověřené upstream archivy. Zaznamenejte commit, toolchain a verze závislostí. Reprodukovatelnost je podmíněna shodným prostředím.

## Cross-build

Dokumentovaný Linux AMD64 → ARM64 používá nativní generátory a oddělený cílový toolchain. Pro nové testy FreeBSD je minimem 15.2-RELEASE, s konkrétním sysrootem (nové CI čeká na ověření):

```sh
make fetch-deps COMPONENTS="pcre2 lz4 zlib"
TARGET_TCLSH=tclsh8.6 TARGET_WISH=wish8.6 \
  ./configure --objectdir=/tmp/bk-freebsd \
  --host=x86_64-unknown-freebsd15.2 --with-sysroot=/opt/freebsd15.2-sysroot \
  --with-deps=bundled --with-tcl=system --with-tk=system
make -C /tmp/bk-freebsd -j4
```

Vyžaduje připravený Clang/LLD, sysroot a cílové Tcl/Tk. Uvedené názvy odpovídají ověřené cílové dvojici 8.6; pro jinou dvojici nastavte skutečné cílové názvy. Nejde o univerzální cross-build pro libovolný OS.

## Podklady

- https://github.com/lukascernohorsky/bitkeeper/blob/master/README.md
- https://github.com/lukascernohorsky/bitkeeper/blob/master/doc/build-portability.md

## Kontrola inkrementálních generátorů

Generování `cmd.h`, `cmd.c` a `kw2val_lookup.c` probíhá v samostatném
dočasném adresáři sestavení. Neprázdné soubory z předchozího běhu nemohou
zakrýt chybějící nový výstup. Celá očekávaná sada se zkontroluje před
publikací; při neúspěchu se staré či částečné výstupy odstraní stejně jako
v dřívějším make pravidle. Beze změny obsahu zůstane čas souboru zachován.

Lokální offline fixture používá výhradně umělé textové generátory:

```sh
tclsh scripts/test-run-generator.tcl scripts/run-generator.tcl
```

## Čisté sestavení bez nainstalovaného BitKeeperu

`gmake` z úplného Git checkoutu nebo Git worktree nepotřebuje nainstalované
`bk`. Při určení typu zdrojů má adresář či soubor `.git` v přesném kořeni
přednost i v případě, že existuje další `.bk` nebo `BitKeeper/etc`. Nehledá
se nadřazený repozitář a při sestavení Git zdrojů se nevolají historické
checkout příkazy ani metadata z BitKeeperu.

Soubor `src/libc/system.h` je součástí úplných zdrojů, nikoli nově
generovaná hlavička. Starý `bk get -qS` má smysl jen při skutečně chybějícím
pracovním souboru v čistém BitKeeper repozitáři, s dostupným reálným `bk`
(nebo `INSTALLED_BK`). U existující neprázdné hlavičky se nevolá. Pokud
hlavička chybí a nelze ji standardně obnovit, sestavení oznámí přesnou
chybu, nevytvoří prázdný soubor. Při nativním Windows se vyžadují úplné
zdroje. Metadata skutečného BK repozitáře se získají až po sestavení
nového spustitelného souboru a jeho potřebných dat. Oddělené objektové
sestavení nadále vyžaduje úplné Git nebo release zdroje, Git checkout
s dalším markerem je přijat a používá dosavadní reprodukovatelná metadata
Git/zdrojového archivu.

`sh scripts/test-source-bootstrap.sh` ověřuje skutečné generátory
fslayer a C řetězců, shodu bajtů hlavičky, Git adresář/worktree soubor,
úplné BK-only zdroje, odmítnutí chybějící hlavičky a verzi bez `bk` v PATH.
Volitelná absolutní cesta k nově sestavenému `bk` ověřuje také skutečný
lokální BK repozitář, obnovení chybějící sledované hlavičky a reálná
metadata ChangeSet. Test je součástí stávajících Linux/FreeBSD CI bran;
nevytváří falešný příkaz `bk`, nic se nemusí globálně instalovat a test
nepotřebuje síť.

Místní ověření opravilo skutečný Git worktree s dalším adresářem `.bk`
bez nainstalovaného `bk`; chybějící systémové vývojové knihovny byly
nahrazeny kontrolním součtem ověřenými existujícími archivy libtommath
1.3.0, libtomcrypt 1.18.2 a LZ4 1.11.1. Skutečné sestavení CLI a verze
prošlo, stejně jako manuálový checkout bez legacy příkazu a oddělené
vytvoření verze ještě před vznikem objektového `bk`. Skutečný BK-only
fixture s novou binárkou prošel, stejně jako úplné offline testy a
konfigurační/verzovací testy nativního Windows. Výchozí sestavení na
FreeBSD a plná dokumentace/GUI musí ještě potvrdit hostovaná CI.

Předchozí doklad závislostí patří kvalifikované opravě masteru. Integrovaná
větev dále vyžaduje nativní libcrypto a skutečnou digest hlavičku, kterou
bootstrap fixture také přenáší. Sloučení zachovává kvalifikovaný kanonický
Tcl parser verze, archivní metadata, transakční publikaci a všechny přísné
kontroly. Git má přednost pouze v přesném kořeni; nevlastní Git historie
se nepoužije u obyčejných release zdrojů. Integrovaná běžná in-tree úloha
navíc používá skutečnou novou binárku pro lokální legacy fixture.

Na sloučeném integrovaném kandidátovi prošlo 50 kontrol metadat verze,
včetně přednosti Git markeru a odmítnutí historie nadřazeného repozitáře.
Skutečná CLI binárka se slinkovala s libcrypto, bez Tcl/Tk/X11 i starých
kryptografických knihoven. V reálném Git checkoutu s dalším `.bk` a bez
nainstalovaného bk prošel generátor hlavičky, CLI/verze, manuálový get i
skutečný BK-only fixture. Oddělený objektový cíl vygeneroval kanonickou
epochu 123 z `000123` ještě před vznikem objektového bk. Jde o místní
výsledky, úplná hostovaná přísná a GUI kvalifikace zůstává povinná.
