# DOC-18 — Vydávání stabilních verzí BitKeeperu

**Podklad:** master `a53249c945e8eaef36de2e6226aea58e9b6fb6b5`; 20. 12. 2026.  
**Stav:** existující source a local packaging cíle + návrh release procesu. Není schválením release, nezakládá tag, PR ani publikaci.

## 1. Stabilní zdroj

- `7.3.3-source` zachovat jako historický referenční výchozí zdroj.
- `master` má podle projektového rozhodnutí představovat stabilní základ. Před vydáním ověřit skutečnou revizi a její CI; jméno branche samo nezaručuje stabilitu.
- Kandidát na release je přesný commit; verze se nesmí měnit po sestavení artefaktů.
- Uchovat tagy již potvrzených release/snapshotů. Nový tag a publikaci vytváří správce až po schválení kontrolní brány.
- Vývojářské větve mohou obsahovat novější změny, které do release nepatří.

Evidence před sestavením pouze read-only:

```sh
git rev-parse HEAD
git status --porcelain
git log -1 --format=fuller
git tag --points-at HEAD
```

Připravit clean checkout release kandidáta bez lokálních editací. Neodvozovat aktuální produkční tag z dočasné vývojové větve.

## 2. Složení release

| Artefakt | Existující cesta / stav |
|---|---|
| Core zdroje | make dist-core |
| Full zdroje + připnuté archivy | make fetch-deps, make check-deps, make dist-full |
| Debian lokální balíček | make package-deb (Debian 13+, ne oficiální distribuce) |
| FreeBSD lokální balíček | gmake package-pkg |
| Windows CLI/GUI preview | Nativní workflow, architektury x86_64/i686/aarch64 |
| Windows Setup/Portable a podpis | Na novějším checkpointu existují oba preview balíčky; čistý desktop a produkční podpis zůstávají samostatné kvalifikační brány |
| SBOM, kontrolní součty, release notes | Požadovaná release evidence, SBOM automatizace návrh |
| Další distribuční recepty a OBS publikace | [Novější testované recepty](../../packaging/README.md); OBS a publikace zůstávají samostatnou etapou |

## 3. Sestavení Unix zdrojů a balíčků

```sh
make dist-core
make fetch-deps
make check-deps
make dist-full
```

Vytvoří build/dist soubory s identifikátorem revize. Full i core jsou výstupy z committed source; core stále může obsahovat historické tracked součásti vyžadující review. Full navíc obsahuje ověřené pinned archivy, nikoli kompletní package repo nebo platformní SDK.

Na Debianu po instalaci Build-Depends z packaging/debian/control a dpkg-dev spustit:

```sh
make package-deb
ls -lh build/packages/
```

Na FreeBSD po instalaci odpovídajících build závislostí:

```sh
gmake package-pkg
ls -lh build/packages/
```

Lokální default package verze odvozené od commitu nejsou schválené oficiální release verze. Pro skutečné vydání nastavit schválené PACKAGE_VERSION a PACKAGE_MAINTAINER dle formátu konkrétního balíčkového skriptu. Placeholder maintainer a provisional copyright/changelog metadata opravit před distribucí.

## 4. Kvalifikace

1. Zaznamenat kompletní výsledky CI pro přesný commit a testované cíle. Přeskočený job není úspěšný test.
2. Ověřit CLI/GUI v instalovaných či přemístěných artefaktech a ověřit existující repozitáře na kopii.
3. Pro čistou instalaci Windows použít oddělenou testovací VM bez VC runtime, doložit skutečné první spuštění i případné reboot chování.
4. Prověřit licence podle DOC-51; pro všechny source a binary výstupy uzavřít provenance a distribuční podmínky.
5. Ověřit reprodukovatelnost tam, kde se tvrdí (DOC-53). U nedoložené architektury deklarovat omezení.
6. Vypočítat SHA-256 finálních souborů. Podpisy tvořit pouze schválenými projektem spravovanými klíči; není potvrzeno, že jsou v tomto snapshotu dostupné.
7. Ověřit podpis z nezávislého prostředí a spojit každý checksum, SBOM a release note s konečným artefaktem. Kontrolní součet sám bez důvěryhodného distribučního kanálu není autentičnost.
8. Doplnit release notes: změny, opravy, platformy, známé problémy, kompatibilita, migrační a rollback postup.

## 5. Upgrade a rollback

Před změnou produkční verze vytvořit ověřenou zálohu dat, nejen kopii binárky. Nainstalovat kandidáta do testovacího prostředí, otestovat čtení i zápis v kopii starého repozitáře a součinnost s dosavadním serverem. Po upgrade ověřit historii, integrity checks, clone/pull/push na testovacích adresách, GUI a oprávnění.

Pro systémové balíčky používat package manager. Pro portable ZIP rozbalit do nové složky a přepnout po testu. Při neúspěchu se řídit záložním plánem: předchozí verze programu sama nemusí umět číst změněná data; obnovit kompatibilní kopii repozitáře a konfigurace. Neprovádět nevratné formátové konverze bez rollback zkoušky.

## 6. Publikační rozhodnutí

Před publikací musí správce schválit kontrolní seznam DOC-60. Veřejný tag, upload do release, OBS/Copr, distribuce balíčků a další publikace jsou explicitní samostatné kroky. Tato příručka je pouze plán procesu a žádný takový krok neprovádí.

## Podklady

[Makefile](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/Makefile) · [Packaging guide](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/packaging/README.md) · [Windows preview](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/windows-native-preview.md) · [Licenční audit](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/vendor/LICENSES.md).
