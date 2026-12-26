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
make fetch-deps COMPONENTS="libtommath libtomcrypt pcre2 lz4 zlib"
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
