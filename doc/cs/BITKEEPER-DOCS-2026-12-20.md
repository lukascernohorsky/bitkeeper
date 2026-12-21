# Přehled dokumentace BitKeeperu — 20. 12. 2026

Tento přehled zachycuje první realizační sadu k 20. 12. 2026, nikoli aktuální stav všech příruček. České soubory tehdy vznikly jako samostatné pracovní návrhy nad [revizí `a53249c9`](https://github.com/lukascernohorsky/bitkeeper/tree/a53249c945e8eaef36de2e6226aea58e9b6fb6b5) (začlenění DOC-04, #103). Ověření této sady vycházelo ze zdrojů a dokumentace; uvedené příkazy se tehdy nespouštěly ani kvůli nim neběželo nové CI.

Aktuální čtenáře odkazujeme na [stav dokumentace](../documentation-status.md), [instalaci](../installation-guide.md) a [sestavení](../development-guide.md).

## Nově připravené soubory

| ID | Soubor | Obsah | Stav |
|---|---|---|---|
| DOC-06 | [DOC-06-WINDOWS.md](DOC-06-WINDOWS.md) | Native CLI/GUI, portable ZIP, Tcl/Tk, VC runtime, ověření instalace | Pracovní příručka |
| DOC-07 | [DOC-07-DEPENDENCIES.md](DOC-07-DEPENDENCIES.md) | Verze, configure providers, build/runtime, manifest, aktualizace | Pracovní příručka |
| DOC-12 | [DOC-12-TCL-TK.md](DOC-12-TCL-TK.md) | Tcl/Tk 8.6 a 9.1, nativní/cross konfigurace, smoke a GUI | Pracovní příručka |
| DOC-18 | [DOC-18-RELEASE.md](DOC-18-RELEASE.md) | Sestavení, kvalifikace, vydávání a rollback | Příručka + návrh procesu |
| DOC-51 | [DOC-51-LICENSES.md](DOC-51-LICENSES.md) | Praktické použití existujícího licenčního auditu a distribuční hranice | Příručka, nikoliv uzavřený právní audit |
| DOC-52 | [DOC-52-SBOM.md](DOC-52-SBOM.md) | Metodika SBOM, artifact/source/build evidence | Návrh metodiky |
| DOC-53 | [DOC-53-REPRODUCIBLE-BUILDS.md](DOC-53-REPRODUCIBLE-BUILDS.md) | Reprodukovatelnost, opakovatelnost zdrojů a balíčků, diagnostika rozdílů | Pracovní příručka |
| DOC-54 | [DOC-54-OFFLINE-BUILDS.md](DOC-54-OFFLINE-BUILDS.md) | Offline vstupy, full archiv, cache, build a staging | Pracovní příručka |
| DOC-55 | [DOC-55-SUPPORT-MATRIX.md](DOC-55-SUPPORT-MATRIX.md) | Doložená, experimentální, preview a plánovaná podpora | Matice z historických důkazů |
| DOC-60 | [DOC-60-RELEASE-CHECKLIST.md](DOC-60-RELEASE-CHECKLIST.md) | Kontrolní seznam pro jednotlivé release a artefakty | Nevyplněná šablona |

## Nad rámec této sady

Předchozí DOC-01 až DOC-04 byly řešeny i v dokumentačních PR. Názvy a obsah těchto PR se částečně liší od rozšířeného plánu 60 souborů; označení v tomto přehledu není přepis GitHub tasků. Výchozí revize obsahovala README, doc/installation-guide.md, doc/development-guide.md, doc/documentation-status.md a vendor/LICENSES.md s již existujícím licenčním auditem. Proto není v této sadě vytvářena další náhrada kořenového README ani duplicitní kopie starých základních dokumentů.

## Tehdy plánované etapy

1. DOC-10 migrace a upgrade, DOC-42 kompatibilita, DOC-34 formát repozitáře a DOC-13 bezpečnost (vyžadují detailní manuálovou a zdrojovou revizi).
2. DOC-15 diagnostika a DOC-43 odstraněné funkce; zohlednit konkrétní build/Windows změny, staré příkazy nepropagovat jako aktuální.
3. Pokročilá práce a serverová infrastruktura: před novou tvorbou porovnat s již připraveným user-guide, server-administration, nested-repositories a backup-recovery, aby nevznikaly duplicitní nebo protichůdné návody.
4. Vývojářská architektura, porting, GUI, automatizace, Git interop a MINIX.
5. Údržba a konsolidace, changelog, FAQ a benchmarky.

Příručky procházejí samostatnou revizí. Samotné dokumentační změny neschvalují vydání balíčků ani neslouží jako důkaz nově spuštěných testů.
