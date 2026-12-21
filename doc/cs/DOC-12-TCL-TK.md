# DOC-12 — Tcl/Tk runtime a grafické rozhraní

**Podklad:** master `a53249c945e8eaef36de2e6226aea58e9b6fb6b5`, 20. 12. 2026.  
**Stav:** nativní Tcl >= 8.6 je konfigurační předpoklad. Tcl/Tk 8.6 a 9.1 mají dřívější validaci v určitých CI konfiguracích; privátní verze v manifestu je 9.1.0.

## Tcl není totéž co Tk

Tcl zajišťuje běh skriptů a nativní generování součástí sestavení. Tk poskytuje widgety a grafické rozhraní. I CLI-only build potřebuje Tcl; příznak --disable-gui vypíná Tk nástroje, ne celý skriptovací runtime.

| Typ | Nástroj | Role |
|---|---|---|
| Nativní build | BUILD_TCLSH | Generátory běžící na build stroji |
| Native runtime | TCLSH, WISH | Explicitní volba systémových interpretů při configure |
| Cross runtime | TARGET_TCLSH, TARGET_WISH | Jména cílových příkazů, které configure neprovádí |
| Privátní runtime | Verze z vendor/sources.lock | Dvojice Tcl/Tk pro konkrétní platformu |

Nepoužívat TCLSH/WISH jako target override při cross build. Nativní a cílové interprety nesmějí být zaměněny.

## Systémová instalace na FreeBSD

Příklad při dostupnosti tcl86/tk86:

```sh
# Jako správce:
pkg install tcl86 tk86
# Jako běžný uživatel a s ostatními build požadavky:
TCLSH=/usr/local/bin/tclsh8.6 WISH=/usr/local/bin/wish8.6 \
  ./configure --with-deps=system
gmake config-summary
gmake -j4
gmake install DESTDIR="$PWD/pkgroot"
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/local/bin/bk" cli
```

Pokud ports poskytují dvojici 9.1 jako `tcl` a `tk`, ověřit `pkg info tcl tk` a skutečné cesty k tclsh9.1/wish9.1. Teprve potom použít odpovídající dvojici místo 8.6. Systémová Tcl 9.0, jiné nové verze nebo jiné OS se nemají označit za ověřené jen proto, že projdou číselným testem verze.

## Jak kontrolovat runtime

Samotná existence wish není důkazem funkční GUI konfigurace. Configure preferuje verzi odpovídající Tcl; vždy provést funkční test. Na Unixu se staged instalací v grafickém sezení:

```sh
BK="$PWD/pkgroot/usr/local/bin/bk"
"$BK" version
"$BK" tclsh <<'TCL'
puts "Tcl [info patchlevel]"
puts "msgcat [package require msgcat]"
puts "Autoload: [llength [info commands auto_load]]"
exit 0
TCL
sh scripts/smoke-installed.sh "$BK" cli
sh scripts/smoke-installed.sh "$BK" gui
```

Pro X11 headless test, pokud jsou nainstalovány Xvfb a xauth:

```sh
xvfb-run -a sh scripts/smoke-installed.sh "$BK" gui
```

Skript GUI navíc ověřuje Tk, předání argumentů s mezerami, načtení obrázku a repozitářový GUI test. Pro jiný prefix upravit BK. V nativním Windows použít jeho consumer test, nikoliv Unix smoke skript.

## Privátní Tcl/Tk

```sh
make fetch-deps
make check-deps
./configure --with-deps=bundled
make config-summary
make -j4
make install DESTDIR="$PWD/pkgroot"
```

Na FreeBSD použít gmake. Před privátní konfigurací odstranit z prostředí případná explicitní TCLSH/WISH, která by vynucovala systémové interprety. Pro Tk na X11 předem nainstalovat vývojové X11/Xft/HarfBuzz knihovny. Privátní Tcl používá rozbalené script libraries (bez zipfs) pro přemístitelné staging. Tk při sestavení potřebuje privátní Tcl build strom; ten se nedodává uživateli.

## Cross sestavení

Použít BUILD_TCLSH jako funkční nativní interpret >= 8.6. Pro linuxový target lze v ověřovaných konfiguracích použít buď systémový pár target Tcl/Tk, nebo privátní pár. Privátní Tcl/Tk má stále platformní grafické závislosti. U Linux → FreeBSD 15.0 je doložena jen varianta s cílovým systémovým Tcl/Tk.

## Windows

Aktualizace 21. 12. 2026: Setup a portable preview obsahují privátní Tcl/Tk 9.1.x. Samostatný Tcl/Tk ani VC Redistributable není vyžadován. Spravovaná instalace při běžném startu hledá kompatibilní dvojici Tcl/Wish podle určených lokálních cest; nejméně 8.6 se shodnou major/minor verzí a architekturou, s úspěšnou vstupní sondou. Bez kompatibilní dvojice či ve zvýšeném sezení použije privátní runtime. Portable používá privátní dvojici. CI otestovalo externí Tcl/Tk 8.6.18 a 9.0.4 na třech architekturách; skutečný desktopový výběr je samostatná zkouška. Nemíchejte DLL z různých balení. Viz [aktuální výběr Tcl/Tk](../windows-native-preview.md#tcltk-selection-on-windows).

## Diagnostika

| Projev | Kontrola |
|---|---|
| Nelze spustit Tcl | Skutečná cesta, verze, architektura, dynamické knihovny |
| Chybí msgcat nebo auto_load | Script libraries, úplnost distribuce, případný chybný TCL_LIBRARY |
| Tk se neotevře | Tk/Tcl odpovídající série, grafické sezení/DISPLAY, X11 závislosti |
| Nenalezené obrázky/help | Celá runtime/data struktura a relativní odkazy, nikoli jen bk kopírované jinam |
| Chybná verze po aktualizaci | config-summary, čistý build strom, skutečné verze interpretů |
| GUI Windows selže při startu | Ověřit úplnost balíčku a architekturu; u spravované instalace ověřit výběr dvojice podle aktuální Windows příručky. Neinstalovat náhodné VC DLL. |

Neřešit nekompatibilitu vynucením TCL_LIBRARY/TK_LIBRARY na náhodně nalezený runtime, ani kopírováním DLL. Zachovat log a exact commit.

## Podklady

[Configure](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/configure) · [Vendor policy](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/vendor/README.md) · [Smoke test](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/scripts/smoke-installed.sh) · [Windows preview](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/windows-native-preview.md).

Příkazy ověřeny statickou kontrolou; nová exekuce ani CI neproběhly.
