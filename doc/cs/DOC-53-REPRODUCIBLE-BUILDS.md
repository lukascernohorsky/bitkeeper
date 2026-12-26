# DOC-53 — Reprodukovatelná sestavení

**Podklad:** master `a53249c945e8eaef36de2e6226aea58e9b6fb6b5`; 20. 12. 2026.  
**Stav:** existuje historická bitová shoda pro stanovené Unix buildy, source archivy a lokální .deb/.pkg. Tento návod ji nově neměří.

## 1. Co se porovnává

Reprodukovatelnost je schopnost nezávisle sestavit z identických zdrojů a definovaného prostředí totožný výstup. Úspěšný build neprokazuje bitovou shodu. Shoda dvou ZIPů z různých architektur se neočekává.

| Vrstva | Výsledek | Existující mechanizmus |
|---|---|---|
| Source | core/full tar.gz | Git archive z konkrétního commitu, deterministické metadata, gzip -n |
| Unix executable a generované součásti | Odpovídající binárky, help, reference | SOURCE_DATE_EPOCH, compiler file-prefix-map, oddělené build stromy |
| Local .deb a .pkg | Celé binární balíčky | Standardní locale/timezone/umask a deterministická metadata |
| Windows ZIP/installer/podpis | Samostatná kvalifikace | Nepřenášet ověření reprodukovatelnosti Unix balíčků na Windows |

## 2. Zafixovat vstupy

- Stejný commit, nezměněný lock soubor a stejné ověřené archivy.
- Stejný toolchain, flags, libc, systémové knihovny a balíčkové verze.
- Identické configure parametry a výběr providers (config-summary).
- Stejná verze archivátoru a kompresoru.
- Shodný SOURCE_DATE_EPOCH, locale a časová zóna.
- Oddělené clean build stromy; nové vstupní soubory a logy nesmějí ovlivnit produkční hash.

Před sestavením:

```sh
git rev-parse HEAD
git status --porcelain
git show -s --format=%ct HEAD
cc --version
make --version
```

Na FreeBSD použít gmake. Pro package scénář uložit i odpovídající seznam nainstalovaných balíčků (`dpkg-query -W` nebo `pkg info`). Nepoužívat rozpracované zdroje, protože balíčkový skript exportuje committed HEAD.

## 3. Porovnání zdrojových archivů

Vytvořit dva nezávislé checkouty téhož commitu A a B ve stejném prostředí. Každý checkout má připravené ověřené vendor archivy, pokud porovnáváte full variantu.

```sh
# V každém z dvojice checkoutů:
make dist-core
make fetch-deps
make check-deps
make dist-full
```

Pokud je cache již připravena, opětovné stahování není potřebné. Zvolit konkrétní dvojici souborů z build/dist a provést `cmp` (0 = bitová shoda) a vypočítat SHA-256. Linux příklad s proměnnými A a B nastavenými na skutečné cesty:

```sh
cmp "$A" "$B"
sha256sum "$A" "$B"
```

Na FreeBSD `sha256 "$A" "$B"`. Git archive vyžaduje podporu --add-file (dokumentace uvádí Git >= 2.29). Skript přidává .bk-source-revision a .bk-source-epoch, exportuje z commitu, nastavuje tar.umask a gzip -n. Full navíc vyžaduje shodu pracovního lock souboru s commitnutým a přidává ověřené zdrojové archivy.

## 4. Porovnání native buildu

Použijte stejnou systémovou konfiguraci na obou build hostech nebo ve dvou identických VM. Připravte prázdné absolutní objektové adresáře a staging.

```sh
export SOURCE_DATE_EPOCH="$(git show -s --format=%ct HEAD)"
export LC_ALL=C TZ=UTC
umask 022
# Zvolit odlišné, nové cesty pro druhý build.
OBJ=/tmp/bk-repro-a
STAGE=/tmp/bk-repro-stage-a
./configure --objectdir="$OBJ" --with-deps=system
make -C "$OBJ" -j4
make -C "$OBJ" install DESTDIR="$STAGE"
sh scripts/smoke-installed.sh "$STAGE/usr/local/bin/bk" cli
```

Toto je výchozí prostředí pro porovnání, nikoliv kompletní recept z workflow na zaručenou shodu. Pro skutečný audit použít stejné mapování cest kompilátoru jako CI, např. -ffile-prefix-map pro zdrojové i objektové adresáře (přesné flags zkoumaného workflow). SOURCE_DATE_EPOCH sám cesty nevynuluje. Porovnat skutečné soubory, relativní symlinky, generovaný help, dokumentaci, binárku a obsah staging. Použít druhý čistý adresář; nepronášet závěr z opakovaného make v témže stromu.

## 5. Distribuční balíčky

Na dvou identických Debian prostředích, respektive dvou FreeBSD prostředích a ze stejného commitu:

```sh
# Debian:
make package-deb
# FreeBSD:
gmake package-pkg
```

Sjednotit PACKAGE_VERSION, PACKAGE_MAINTAINER, SOURCE_DATE_EPOCH, Tcl/Tk balíčky a toolchain. Výchozí SOURCE_DATE_EPOCH je čas exportovaného commitu. Porovnávat konkrétní .deb nebo .pkg jako celek, nikoliv soubory s různými architekturami nebo různým balíčkovým názvem. .changes a .buildinfo mají samostatný význam a nejsou součástí doložené bitové shody binárních artefaktů.

## 6. Pokud se hashe neshodují

1. Prověřit, zda se shodují commit, manifest, systémové závislosti, flags a externí generátory.
2. Extrahovat oba balíčky do dočasných adresářů, porovnat seznam členů, časy, práva, symlinky a obsah.
3. Identifikovat nenormalizované timestampy, absolutní cesty, build identity, kompresor, pořadí souborů nebo paralelní generování.
4. Zdokumentovat rozdíl; neoznačit sestavení za reprodukovatelné, dokud neprojde nezávislé porovnání.
5. Oddělit reprodukovatelnost nepodepsaného artefaktu od následného podpisu a timestampingu. Správný kryptografický podpis není důkaz bitové reprodukovatelnosti, a naopak.

## Historická evidence

[Reproducible native build, run 49086167836](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49086167836) pro commit c31c009ebfef5b488dd232c6d4f4152d5ef24d0c, dle auditního dokumentu: nezávislé nativní buildy, read-only object builds, relocation a byte-identical lokální Debian/FreeBSD balíčky s odpovídajícím toolchainem.

## Podklady

[Build portability](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/build-portability.md) · [Dist skript](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/scripts/dist.sh) · [Debian builder](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/scripts/package-deb.sh) · [FreeBSD builder](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/scripts/package-pkg.sh).

### Shodná metadata verze pro Unix a Windows

Čistý zdrojový strom nyní používá stejný Tcl generátor souboru `version`
v přímém i odděleném objektovém sestavení a v nativním Windows.
`SOURCE_DATE_EPOCH` se ověřuje a převádí na kanonický desetinný čas
(včetně nul na začátku); nesprávná hodnota nesmí vytvořit zdánlivě
platnou prázdnou časovou položku. Pokud export obsahuje historický
`bkvers.txt`, identita jeho verze a neznámé položky zůstávají zachované,
ale staré záznamy `BUILD_USER` nahradí jediný aktuální záznam.
Reprodukovatelné sestavení používá `reproducible@build`.
Unix zachovává místní Git čas jako náhradní zdroj, pokud chybí
výslovný čas i čas exportu. Nezměněná metadata se znovu nezapisují;
neúspěšné generování zachová předchozí dokončenou verzi.

Lokální kontrola `tclsh scripts/test-version-metadata.tcl` ověřuje skutečný
generátor, unixový obal a izolované původní produkční pravidlo Make pro
oba typy sestavení, včetně zachování starých dat, selhání a shody výstupů.
Nejde o spuštění BitKeeperu ani o potvrzení binární reprodukovatelnosti.
