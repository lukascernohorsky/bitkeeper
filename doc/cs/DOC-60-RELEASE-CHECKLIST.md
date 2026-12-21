# DOC-60 — Kontrolní seznam před vydáním BitKeeperu

**Podklad:** master `a53249c945e8eaef36de2e6226aea58e9b6fb6b5`; 20. 12. 2026.  
**Stav:** vyplnitelná šablona, nikoliv vyplněný protokol. Žádné políčko není automaticky splněno dřívějším CI jiného commitu.

## Identifikace kandidáta

| Položka | Hodnota |
|---|---|
| Release verze | |
| Přesný commit | |
| Větev/tag kandidáta | |
| Datum | |
| Správce release | |
| Vendor manifest SHA | |
| Schválené cíle OS / architektury | |
| URL evidence CI | |
| Předchozí stabilní release | |

## A. Zdroje, build, testy

- [ ] Čistý zdrojový checkout a konkrétní revize; žádné externí necommitnuté opravy.
- [ ] Manifest verze/archivy/hash ověřený; systémové providers skutečně zjištěné.
- [ ] Nativní build Linux AMD64/ARM64 pro zvolený rozsah.
- [ ] FreeBSD build a CLI/GUI smoke dle vyhlášené matice.
- [ ] CLI-only a GUI varianty rozlišeny.
- [ ] Cross buildy otestovány na target systému, pokud se vydávají.
- [ ] System/bundled varianty prověřeny dle skutečného scope.
- [ ] Objektový a in-tree build ověřeny tam, kde jsou slibovány.
- [ ] Regresní sada prošla, případné výjimky popsány a schváleny; raw logy zachovány.
- [ ] Existující repozitáře a historie prověřeny na bezpečné kopii.
- [ ] Všechny požadované joby dokončeny; skipped, cancelled a pending nejsou pass.
- [ ] Zveřejněné limity podpory odpovídají skutečnému pokrytí.

## B. Unix distribuce

- [ ] Core source archiv vytvořen z approved commitu.
- [ ] Full archive obsahuje přesné ověřené upstream archivy a povinná oznámení, pokud je vydáváno.
- [ ] Debian 13 .deb / FreeBSD .pkg založené na system dependencies, pokud jsou součástí release.
- [ ] Ověřené DESTDIR, relativní symlinky, help, runtime a manual file list.
- [ ] Clean install, upgrade, uninstall, retence uživatelských dat.
- [ ] Skutečná maintainer metadata, release verze, changelog a copyright.
- [ ] Distribuční policy checks zvlášť pro každý publikační cíl.
- [ ] Reprodukovatelnost ověřena nezávislým buildem nebo jednoznačně neprohlašována.

## C. Nativní Windows

Vyplnit pro každý z vydávaných artefaktů; i686/WOW64 není důkaz nativního 32bit Windows.

| Brána | AMD64 | i686 | ARM64 | Evidence |
|---|---|---|---|---|
| CLI repo smoke | čeká | čeká | čeká | |
| GUI help/diff/commit | čeká | čeká | čeká | |
| Přemístění ZIP | čeká | čeká | čeká | |
| Kontrola PE importů a runtime trace | čeká | čeká | čeká | |
| Odpovídající Tcl/Tk runtime | čeká | čeká | čeká | |
| Consumer bez kompilátoru | čeká | čeká | čeká | |
| První instalace bez VC runtime na čisté klientské VM | čeká | čeká | čeká | |
| Installer upgrade/uninstall, pokud se vydává | čeká | čeká | čeká | |
| Ověření podpisu, pokud se vydává podepsaný artefakt | čeká | čeká | čeká | |

- [ ] Není přibalen MSYS/Cygwin, nástroje CI ani kopie systémových VC DLL.
- [ ] Microsoft prerequisite doložen pro danou architekturu.
- [ ] Notices, zdrojové a toolchain hashe, GUI import ledger prošly verifikací.
- [ ] Windows 10/11 klientské ověření skutečně proběhlo pro deklarované verze; žádné záměny s hosted runnerem.
- [ ] Preview označen jako preview, pokud installer/čistá klientská brána ještě není dokončena.
- [ ] Portable varianta zachována bez vynucení instalace Tk/Tcl zvlášť (pozor: VC prerequisite může být nutný).

## D. Bezpečnost, licence a distribuce

- [ ] Přezkum známých zranitelností a neuzavřených bezpečnostních nálezů pro skutečné verze.
- [ ] Skutečný souborový copyright inventář a zdrojová provenance.
- [ ] Projekt LICENSE/NOTICE i third-party notices a potřebné zdroje přítomny.
- [ ] Prověřeny historické tracked binárky i rozsah full source archivů.
- [ ] Schválené licence compiler/runtime komponent a všech distribuovaných součástí.
- [ ] SBOM konkrétních artefaktů se správnou verzí a hashem, nebo výslovně zaznamenán jeho stav/mezery.
- [ ] SHA-256 každého finálního artefaktu.
- [ ] Signatures/timestamps, pokud jsou vydávány, ověřeny nezávisle; žádné uložené privátní klíče.
- [ ] Instalace, upgrade a rollback popsány; zkušební obnova repozitáře provedena.

## E. Dokumentace

- [ ] Aktuální README a instalační kroky.
- [ ] Matice OS, architektur, Tcl/Tk a build/runtime providers.
- [ ] Known issues, preview a experimentální funkce jasně označeny.
- [ ] Migrace starších repozitářů, zálohování a řešení problémů.
- [ ] Release notes mají přesnou verzi, revizi a bezpečnostní/kompatibilitní změny.
- [ ] Odkazy na zdroje a artefakty ověřeny.

## F. Evidence artefaktů

| Název | Platforma/arch | Commit | SHA-256 | Podpis | SBOM | Test | Rozhodnutí |
|---|---|---|---|---|---|---|---|
| | | | | | | | |

## G. Rozhodnutí

- [ ] Schváleno k vydání (všechny povinné brány a zveřejněný scope).
- [ ] Schválen pouze omezený preview release s vyznačenými omezeními.
- [ ] Nevydávat; otevřené body a vlastník nápravy zaznamenáni.

**Otevřené body:**  

**Schválil/a a datum:**  

Publikace na GitHubu, OBS nebo jiných službách je samostatný autorizovaný krok. Tento checklist ji sám neprovádí.

## Podklady

[Build portability](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/build-portability.md) · [Windows preview](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/windows-native-preview.md) · [License audit](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/vendor/LICENSES.md) · [Packaging guide](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/packaging/README.md).
