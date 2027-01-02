# Instalace BitKeeperu

Původní podklad: 19. 12. 2026. Pro aktuální rozsah podpory viz [anglická instalační příručka](../installation-guide.md) a [matice platformní podpory](DOC-55-SUPPORT-MATRIX.md).

## Zdrojové kódy

```sh
git clone https://github.com/lukascernohorsky/bitkeeper.git
cd bitkeeper
git checkout master
git rev-parse HEAD
```

Pro reprodukovatelné sestavení zaznamenejte konkrétní commit.

## Debian 13 a novější

```sh
sudo apt-get update
sudo apt-get install git build-essential pkgconf file perl gperf groff ghostscript bison flex tcl tk libpcre2-dev libssl-dev liblz4-dev zlib1g-dev dpkg-dev
./configure --prefix=/usr --libexecdir=/usr/lib/bitkeeper --with-deps=system
make -j4
make install DESTDIR="$PWD/pkgroot"
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/bin/bk" cli
```

Pro skutečnou instalaci preferujte balíček popsaný v PACKAGING.md. Staging s DESTDIR nemění systém.

## FreeBSD

```sh
pkg install gmake gperf groff ghostscript10 bison flex pkgconf tcl86 tk86 pcre2 liblz4
./configure --prefix=/usr/local --libexecdir=/usr/local/libexec/bitkeeper --with-deps=system
gmake -j4
gmake install DESTDIR="$PWD/pkgroot"
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/local/bin/bk" cli
```

Instalaci závislostí provádějte jako root, kompilaci a testy jako běžný uživatel. Pro server bez grafického rozhraní přidejte `--disable-gui`. Při přechodu z GUI na variantu pouze CLI použijte čistý `DESTDIR` nebo nový prefix. Přímý `make install` odmítne existující GUI data, kompatibilní odkazy i soukromé Wish/Tk soubory před změnou instalačního stromu; odmítne i neplatné adresáře GUI/runtime. Staré soubory se automaticky nemažou. Stejný profil lze znovu nainstalovat a kompatibilní GUI lze doplnit k CLI. Spravovanou instalaci měňte postupem balíčkového správce, jinak původní instalaci před migrací nejprve zkontrolujte. Existující popisovač `.bk-data-path` musí být běžný soubor, nikoli odkaz, a obsahovat přesně relativní cestu vypočtenou instalátorem a jeden koncový nový řádek. Před kopírováním se odmítne rozdílný nebo neplatný popisovač, kolize nadřazených adresářů, nekompatibilní typy položek instalačního stromu i kolize manuálů a dokumentace. Platné systémové odkazy na adresáře zůstávají podporované. Nejde o atomický rollback při pozdější chybě disku či I/O; každý nativní balíček sestavujte v čistém `DESTDIR`. Tcl/Tk 8.6 a 9.1 jsou uvedeny v dokumentované CI matici; dostupnost konkrétních balíčků ověřte v používané větvi ports.

## Fedora (sestavení ze zdrojů)

```sh
sudo dnf install gcc make pkgconf-pkg-config gperf groff ghostscript bison flex tcl tk pcre2-devel openssl-devel lz4-devel zlib-devel
./configure --with-deps=system
make -j4
make install DESTDIR="$PWD/pkgroot"
```

Jde o sestavení ze zdrojů, nikoli o instalaci RPM. Pro testovací balíčky použijte samostatné [RPM recepty](../../packaging/rpm/README.md). Další návody: [Ubuntu LTS](../../packaging/ubuntu/README.md), [Arch](../../packaging/arch/README.md), [Alpine](../../packaging/alpine/README.md), [Gentoo](../../packaging/gentoo/README.md). Rozsah validace je v [matici](DOC-55-SUPPORT-MATRIX.md).

## Windows

Vyberte odpovídající `BitKeeper-Setup-<arch>.exe` nebo `BitKeeper-Portable-<arch>.zip` (x86_64, i686, aarch64) podle [DOC-06](DOC-06-WINDOWS.md). Rozbalte vnější CI archiv; Setup spusťte přímo, Portable rozbalte celý a spusťte `portable.exe`. Při přesunu portable zachovejte aplikaci i sourozenecký `.data` adresář.

```powershell
bk version
bk helptool
```

Pro současné preview se nevyžaduje MSYS2, samostatný Tcl/Tk ani Microsoft Visual C++ Redistributable. Spravovaný klient může najít kompatibilní systémový Tcl/Tk, jinak použije privátní runtime. První instalace na čisté klientské stanici a produkční podpis jsou samostatné kvalifikační brány.

## Ověření instalace

```sh
bk version
bk help
bk helptool
```

Poslední příkaz vyžaduje GUI. Solaris, macOS a další historické platformy nelze z přečtené matice označit za aktuálně ověřené.

## Podklady

- https://github.com/lukascernohorsky/bitkeeper/blob/master/README.md
- https://github.com/lukascernohorsky/bitkeeper/blob/master/doc/windows-native-preview.md

## Vzhled grafických nástrojů

Viz [adaptivní nativní vzhled a současný fallback](DOC-83-NATIVE-GUI.md).

## Vytvoření repozitáře

Použijte `bk setup adresar` v terminálu nebo `bk setuptool adresar` pro
grafického průvodce. Pokud jsou standardní vstup, výstup a chybový výstup
připojeny k terminálu, vypíše úspěšný CLI setup na stderr
`setup: repository successfully created: /plna/cesta/repozitare`. Hláška
se objeví až po počátečním commitu a případném dokončeném připojení
komponenty, s cestou ke skutečně novému repozitáři, nikoli k nadřazenému
produktu. Neúspěšný setup ji nevypíše. Přesměrované výstupy, `bk setup -p`,
nápověda i grafický průvodce se nadále chovají stejně. Skripty běžící
s terminálem mohou hlášku vypnout nastavením `BK_NOTTY=1`.

Grafický průvodce zachová zadanou nebo explicitně předanou cílovou cestu a
zobrazí její absolutní náhled. Tlačítko Browse vybere existující adresář,
ke kterému lze připsat název nového repozitáře. Automaticky nabídne aktuální
adresář pouze tehdy, je-li vhodný, prázdný a mimo existující repozitáře.
Například `/home/cerluk/Projekty/bkTest` a `/home/Projekty/bkTest` jsou
odlišné cíle. Neexistující cílový adresář je platný: `setup` se pokusí
chybějící adresáře vytvořit. Náhled rozlišuje neexistující cíl, existující
adresář, komponentu cesty, která není adresářem, a cestu, kterou nelze
ověřit. Pokud je známý nejbližší existující adresář, zobrazí jej. Varování
před možným nezapisovatelným adresářem je informativní. Definitivní kontrolu
provádí `setup`, jenž při neúspěšném vytvoření vypíše skutečně zkoušenou
komponentu cesty, pokud je známá, a původní systémovou chybu. Nepřístupnou
cestu automaticky nepovažuje za neexistující.
Výsledek se určuje podle skutečného návratového stavu procesu, včetně
jeho chybového výstupu, nikoliv podle pouhé přítomnosti textu.

## `bk setup` čeká na zámek uniqdb

Při zakládání repozitáře `bk setup` nyní používá stejnou kontrolu hostname
jako `sane` a `commit` ještě před kontrolou a inicializací cíle a před
vytvořením první revize, jež jinak spouští démon uniqdb. Nepovolený krátký
název či localhost proto skončí dříve, než setup zapíše stav repozitáře
nebo uniqdb. Jde o prevenci, nikoliv automatické odstraňování zámku po
starší verzi. Pravidla hostname se nemění (včetně platného `BK_HOST`
a dříve pouze varovných případů); pouze čtecí `bk setup -p` a nápověda
zůstávají dostupné i při opravách hostname.

Démon uniqdb musí po celou dobu používání databáze držet kompatibilní
historický zámek. Zápis vlastníka obsahuje pouze PID, název stroje a čas.
Při odlišném `real` (současném) a `host` (zapsaném) názvu, a to i při
zdánlivě odpovídajícím krátkém názvu a FQDN, lokální výpis procesů není
důkazem ukončení vlastníka. DNS a nastavení hostname se mohou měnit a
`/tmp` může být sdílený s jiným strojem nebo jailem. Diagnostika proto
nepoužívá cizí či nejednoznačný hostname k rozhodnutí o nepřítomnosti PID.
Získávání zámku, pravidla jeho zastarání a intervaly opakování se nemění.

Na FreeBSD zkontrolujte stejnou binárku (například `./src/bk` ve zdrojovém
stromu). V posledních příkazech pro proces a soubor dosaďte **skutečné PID
a cestu ze zobrazeného varování**:

```sh
./src/bk gethost -r
hostname
hostname -s
ps -p ZAPSANE_PID -o pid,command
ls -l CESTA_ZAMKU
cat CESTA_ZAMKU
df -T /tmp
mount -p
```

Při krátkém názvu může `bk gethost -r` vypsat hodnotu a vrátit nenulový
stav. S administrátorem ověřte, zda jsou adresář zámku i uniqdb soukromé,
zda starý hostname patří skutečně tomuto stroji a zda v prostředí vlastníka
neběží BitKeeper. PID se ověřuje v tomto prostředí, nikoli pouze na jiném
stroji či v jiném jailu. Nemažte zámek ani databázi na základě toho, že
lokální PID chybí nebo souhlasí začátek názvu. Živý proces nechte dokončit;
o ruční obnovu požádejte až po ověření výhradního vlastnictví a ukončení
procesu. Sjednoťte nastavení hostname a DNS, aby se kanonický název neměnil.

### Nová identita lokálního zámku uniqdb (pouze návrh)

Historický záznam `PID HOST TIME` i získání pevným odkazem zůstávají
kompatibilní; starý parser očekává přesně dvě mezery. Verzi v2 lze přidat
jako vedlejší metadata nejprve **pouze pro diagnostiku**: identita stroje,
bootu, prostoru viditelnosti procesů, PID a generace startu procesu a přesná
vazba na původní záznam. Zapisovat až po získání historického zámku v nezávisle
ověřeném privátním adresáři vlastníka; ověřovat obsah a identitu souboru,
vlastnictví, typ a původ metadat. Chybějící či nejednoznačný důkaz neopravňuje
automatické odstranění, ani po pádu během zápisu metadat.

Budoucí lokální protokol v2 by měl používat kernelový zámek držící démon po
celou dobu běhu. Automatické odstranění vlastního zastaralého záznamu lze
zavést teprve při ověřeném používání této brány všemi účastníky, skutečně
privátním úložišti a prostoru viditelnosti PID a ověřené nepřítomnosti nebo
odlišné generaci přesného procesu v jednoznačné identitě. Pouhý hostname,
IP, identifikátor stroje, čas bootu nebo znovupoužitelný JID/PID nestačí.
Linuxový boot ID a PID namespace a zařízení FreeBSD/jail potřebují nezávisle
ověřené adaptéry; při neznámých údajích se zámek ponechá. Nutné jsou zkoušky
restartu, opakovaného PID, klonovaných identit, viditelnosti jailu, souběhu,
starého klienta, přerušeného zápisu a výměny zámku. Staré verze novou bránu
neznají, takže vedlejší metadata v kombinovaném provozu nezmocňují k odstranění
historického zámku. Historickou bránu je nutné zachovat a změnu aktivovat až
po řízené migraci. Tento návrh zatím nemění rozhodování o zámcích.
