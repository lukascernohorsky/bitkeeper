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
