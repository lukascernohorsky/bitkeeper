# DOC-54 — Offline sestavení BitKeeperu

**Podklad:** master `a53249c945e8eaef36de2e6226aea58e9b6fb6b5`; 20. 12. 2026.  
**Stav:** doložené rozhraní Unix configure a Makefile, scriptová kontrola. Příklady nebyly v této konverzaci vykonány.

Cílem je sestavit BitKeeper bez přístupu k internetu v okamžiku kompilace. Potřebné zdrojové archivy, nástroje, systémové balíčky a cílové SDK musejí být připraveny předem.

## 1. Získání a kontrola vstupů on-line

Použít důvěryhodný checkout konkrétního commitu. Pro samostatnou distribuci zahrnout připnuté upstream archivy; pro systémový balíček není vendor sada nutná, ale všechny systémové Build-Depends musejí být dostupné offline.

```sh
git clone --branch master https://github.com/lukascernohorsky/bitkeeper.git
cd bitkeeper
git rev-parse HEAD
git status --short
make fetch-deps
make check-deps
make dist-full
ls -lh build/dist/
```

Na FreeBSD všude místo make použít gmake. Před vytvořením full archivu neponechat změněný manifest; musí se shodovat s commitnutou verzí. Neprovádět fetch při čistě offline fázi. Výstup má název bitkeeper-<12 znaků commitu>-full.tar.gz v build/dist. Zkopírovat výsledný soubor na offline stroj spolu s jeho kontrolním součtem vytvořeným na důvěryhodném stroji (Linux např. sha256sum, FreeBSD sha256).

`make dist-core` naopak přidává revizi a čas commitu k exportu sledovaných zdrojů, nikoliv privátní archivy. `dist-full` používá konkrétní interní cache vendor/archives při kopírování archivů; pro jeho vytvoření naplnit právě tuto cache. Externí BK_VENDOR_ARCHIVES je užitečný pro configure a object build, nezaměňovat jeho chování s aktuálním dist skriptem.

### Připravit platformní balíčky

- Debian 13: potřebné build nástroje, systémové knihovny, odpovídající verze Tcl/Tk, případně dpkg-dev a balíčky z packaging/debian/control. Pro privátní Tk X11 také libx11-dev, libxft-dev, libharfbuzz-dev a ostatní platformní předpoklady.
- FreeBSD: gmake, gperf, groff >= 1.23, Ghostscript, bison, flex, pkgconf, Tcl pro generátory a další potřebné balíčky. Pro Tk X11 libX11, libXft, harfbuzz.
- Pro cross build: cílový toolchain, sysroot a závislosti v cílové architektuře; nativní generátory na hostiteli.
- Windows: samostatná cesta dle nativního workflow (LLVM-MinGW, GNU make, Tcl/Tk, target dependencies, VS/NMAKE a jejich ověřené vstupy). Unixový full archiv nepředstavuje kompletní offline Windows bootstrap.

Před odpojením sítě ověřit, že budou dostupné také transitivní závislosti. Doplňte lokální repozitář balíčků příslušné platformy nebo připravte VM snapshot se všemi potřebnými nástroji.

## 2. Kontrola offline archivu

Příklad práce v POSIX shellu. Ručně nahraďte hodnotu ARCHIVE konkrétním přeneseným souborem; vytvořte čerstvý pracovní adresář mimo produkční zdrojový strom.

```sh
ARCHIVE=/path/to/bitkeeper-COMMIT-full.tar.gz
tar -tzf "$ARCHIVE" | head
mkdir /tmp/bk-offline-src
tar -xzf "$ARCHIVE" -C /tmp/bk-offline-src
cd /tmp/bk-offline-src/bitkeeper-COMMIT
cat .bk-source-revision .bk-source-epoch
make check-deps
```

Před rozbalením ověřte hash přeneseného archivu proti důvěryhodnému záznamu. `COMMIT` zde znamená skutečný 12znakový identifikátor ve jménu výstupu, nikoli pevně daný soubor. Kontrola vendor archivu se provede i bez Git repozitáře, z lock souboru v rozbaleném stromu. Poškozený archiv odmítnout; opravu provádět z důvěryhodného on-line prostředí, ne vypnutím kontroly.

## 3. Sestavení bez sítě

```sh
./configure --with-deps=bundled
make config-summary
make -j4
make install DESTDIR="$PWD/pkgroot"
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/local/bin/bk" cli
```

Pokud potřebujete pouze CLI, zvolte --disable-gui při configure (oddělený strom pro tuto konfiguraci). V GUI variantě v grafickém sezení proveďte také:

```sh
sh scripts/smoke-installed.sh "$PWD/pkgroot/usr/local/bin/bk" gui
```

Bez grafického sezení použijte na X11 již připravený Xvfb a xauth. Sestavení i testy spouštět pod běžným uživatelem. DESTDIR je staging, ne instalace do běžícího OS.

## 4. Externí cache a read-only zdroje

Je-li potřeba opakovaně použít společné ověřené vstupy, zvolte absolutní adresář cache, například na připojeném read-only médiu. Předpoklad: obsah přesně odpovídá vendor/sources.lock.

```sh
export BK_VENDOR_ARCHIVES=/mnt/bk-inputs/archives
make check-deps
./configure --objectdir=/tmp/bk-offline-objects --with-deps=bundled
make -C /tmp/bk-offline-objects -j4
make -C /tmp/bk-offline-objects install DESTDIR=/tmp/bk-offline-stage
sh scripts/smoke-installed.sh /tmp/bk-offline-stage/usr/local/bin/bk cli
```

Objectdir musí být prázdný, mimo zdroje, s existujícím rodičem. Každý build má své mutovatelné dependency stromy, neklonovat rozpracovaný build mezi toolchainy. Sdílet jen ověřené původní archivy, ne modifikovaný rozbalený strom.

## 5. Prokázání offline režimu a evidence

- Sestavovací fázi provozovat v izolované VM se zakázaným externím připojením nebo jinou kontrolovanou síťovou izolací.
- Zapsat přesný commit, manifest a hash full archivu, platformu, toolchain a seznam systémových balíčků.
- Uložit config-summary, kompletní build log, CLI/GUI smoke a regresní výsledky.
- make test-build ověřuje mimo jiné offline infrastrukturní fixture; nenahrazuje skutečný offline build.
- Úplná historická regresní sada vyžaduje místní hostname, localhost SSH a síťové utility; izolace od internetu nemá automaticky zakázat testované lokální smyčky.
- Připnuté privátní součásti nejsou synonymem statického programu ani nulových platformních runtime závislostí.

## Podklady

[Vendor skript](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/scripts/vendor.sh) · [Dist skript](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/scripts/dist.sh) · [Instalační příručka](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/installation-guide.md) · [Vendor policy](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/vendor/README.md).
