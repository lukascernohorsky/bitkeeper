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
sudo apt-get install git build-essential pkgconf file perl gperf groff ghostscript bison flex tcl tk libpcre2-dev libtomcrypt-dev libtommath-dev liblz4-dev zlib1g-dev dpkg-dev
./configure --prefix=/usr --libexecdir=/usr/lib/bitkeeper --with-deps=system
make -j4
make install DESTDIR="$PWD/pkgroot"
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/bin/bk" cli
```

Pro skutečnou instalaci preferujte balíček popsaný v PACKAGING.md. Staging s DESTDIR nemění systém.

## FreeBSD

```sh
pkg install gmake gperf groff ghostscript10 bison flex pkgconf tcl86 tk86 pcre2 libtomcrypt libtommath liblz4
./configure --prefix=/usr/local --libexecdir=/usr/local/libexec/bitkeeper --with-deps=system
gmake -j4
gmake install DESTDIR="$PWD/pkgroot"
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/local/bin/bk" cli
```

Instalaci závislostí provádějte jako root, kompilaci a testy jako běžný uživatel. Pro server bez grafického rozhraní přidejte `--disable-gui`. Tcl/Tk 8.6 a 9.1 jsou uvedeny v dokumentované CI matici; dostupnost konkrétních balíčků ověřte v používané větvi ports.

## Fedora (sestavení ze zdrojů)

```sh
sudo dnf install gcc make pkgconf-pkg-config gperf groff ghostscript bison flex tcl tk pcre2-devel libtomcrypt-devel libtommath-devel lz4-devel zlib-devel
./configure --with-deps=system
make -j4
make install DESTDIR="$PWD/pkgroot"
```

Jde o sestavení ze zdrojů, nikoli o instalaci RPM. Pro testovací balíčky použijte samostatné [RPM recepty](../../packaging/rpm/README.md). Další návody: [Ubuntu LTS](../../packaging/ubuntu/README.md), [Arch](../../packaging/arch/README.md), [Alpine](../../packaging/alpine/README.md), [Gentoo](../../packaging/gentoo/README.md). Rozsah validace je v [matici](DOC-55-SUPPORT-MATRIX.md).

## Windows

Použijte nativní ZIP odpovídající architektuře AMD64, i686 nebo ARM64. Rozbalte celý archiv, ponechte adresáře `runtime` a `gui` vedle `bk.exe`. MSYS2 ani samostatný Tcl/Tk nejsou pro preview vyžadovány. Může být nutná instalace odpovídajícího [Microsoft Visual C++ Redistributable](https://learn.microsoft.com/en-us/cpp/windows/latest-supported-vc-redist/).

```powershell
.\bk.exe version
.\bk.exe helptool
```

Samostatný EXE nepřesouvejte mimo distribuční adresář. Grafický instalátor a čistá první instalace nejsou v přečteném podkladu potvrzeny jako dokončené.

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
