# DOC-39: Mapa zdrojového stromu

Před změnou si ujasněte, zda upravujete trvalý zdroj, vstup generátoru, nebo výsledek sestavení. V běžném nezávislém objektovém buildu mají generované soubory zůstat mimo čtený zdrojový strom.

| Hledám | Začnu zde | Na co změna navazuje |
| --- | --- | --- |
| Konfiguraci nebo rozcestník buildů | [`configure`](../../configure), [`Makefile`](../../Makefile) | Nastavení poskytovatelů závislostí, volbu cíle, sestavení, staging a testy. |
| Implementaci a registraci příkazu | [`src/bk.c`](../../src/bk.c), [`src/cmd.tcl`](../../src/cmd.tcl), [`src/Makefile`](../../src/Makefile) | Generované `cmd.c` a `cmd.h`, spustitelný program a manuál příkazu. |
| Přenositelné podpůrné funkce | [`src/libc`](../../src/libc/Makefile) | Interní archiv a použití v C částech. |
| Difftool, citool a další GUI | [`src/gui`](../../src/gui/Makefile) | Tcl/Tk zdroje, generované skripty a obrazy, grafická zkouška z instalace. |
| Regrese | [`src/t`](../../src/t/Makefile) | Cílené testy a jejich izolace; běh z hostitele není náhrada testu pro jiný cílový systém. |
| Manuál a zabudovanou nápovědu | [`man/man1/`](../../man/man1), [`man/man2help/`](../../man/man2help/Makefile) | Manuál jako zdroj, z něj odvozená nápověda pro instalaci. |
| Archivy a balení | [`vendor/`](../../vendor/README.md), [`packaging/`](../../packaging/README.md), `scripts/` | Evidované upstream vstupy, staging, balíčková metadata a kontroly. |

Při změně nápovědy ověřte manuál i výsledek `bk help`. Při změně GUI ověřte, že instalace obsahuje data a otevře skutečný dialog. Při změně sestavení porovnejte běh v pracovním stromu s odděleným objektovým stromem a se stagingem; `DESTDIR` není živá instalace. Příklady příkazů a známé výsledky jsou ve [vývojové příručce](../development-guide.md).

## Kontinuita s 7.3.3

- **Zachováno:** [historický `src/Makefile`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/src/Makefile) i aktuální pravidla zachovávají jádro v `src/`, testy v `src/t/` a generování nápovědy. Generované soubory nejsou autoritativní dokumentace.
- **Změněno záměrně v sestavení:** kořenová konfigurace a oddělený objektový strom mění, kde se výstupy vytvářejí. [Původní `README.nested`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/README.nested) popisuje historický repozitář spravovaný přes BitKeeper; příklad není mapou dnešního Git checkoutu.
- **Neověřeno za běhu:** mapování vychází z pravidel a příruček v `a53249c9`. Nebyla ověřována kompletnost výstupů na nové platformě.
