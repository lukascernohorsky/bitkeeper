# DOC-44: Integrace BitKeeperu do CI

Toto je návrh, jak stavět na existujících kontrolách, ne nové nastavení GitHub Actions. Před přidáním workflow zkontrolujte [vývojovou příručku](../development-guide.md), [doložený rozsah CI](../build-portability.md) a definici pro konkrétní platformu, například [Windows toolchain](../../.github/workflows/windows-toolchain.yml). Starý výsledek má platnost pro svůj SHA, konfiguraci a hostitele.

| Fáze | Co má prokázat | Co uchovat |
| --- | --- | --- |
| Konfigurace a generátory | Rozpoznaný cíl a skutečně vybraní poskytovatelé; u cross buildu běží jen hostitelské generátory. | SHA, OS, architektura, překladač, volby konfigurace. |
| Cílené a úplné regrese | Dotčené příkazy projdou izolovanými testy; plná sada se eviduje odděleně. | Návratový stav, výstup testu a diagnostické `BAD.t.*`, pokud existují. |
| Balení a instalace | Artefakt má deklarovanou architekturu a běží z instalované cesty na cílovém systému. | Název a původ artefaktu, kontrolní součet, průběh instalace a smoke testu. |
| Grafický a spotřebitelský test | Ověří skutečný dialog/operaci v daném prostředí, nikoli jen build. | Verzi runtime, prostředí a pozorovanou změnu, například očekávaný changeset. |
| Publikace | Samostatná fáze s explicitním rozhodnutím a schválením. | Záznam schválení, přesnou vstupní verzi, stav ověření. |

Při změně v C spusťte cílený test a podle dopadu širší sadu; podle příručky je po konfiguraci dostupný `make test-regression` (FreeBSD: `gmake`) a filtr `TESTS`. `make test-build` nenahrazuje produktové regrese. Nedostupný runner nebo přeskočený krok zaznamenejte zvlášť. Neodstraňujte tvrzení testu jen proto, aby workflow zezelenalo.

Úlohy pro cizí PR držte bez produkčních tajemství, s omezenými oprávněními a izolovaným pracovním prostředím. Výsledky a artefakty spojte s přesnou revizí, nikoli s proměnlivým názvem větve. Diagnostiku před publikováním zbavte citlivých údajů. Produkční podpis nebo distribuce nesmí být následkem neověřeného artefaktu; obecná pravidla platformy viz [bezpečné použití GitHub Actions](https://docs.github.com/en/actions/reference/security/secure-use).

## Kontinuita s 7.3.3

- **Zachováno:** [historický `src/t/Makefile`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/src/t/Makefile) i [aktuální pravidla](../../src/t/Makefile) udržují sériové výjimky vedle paralelní sady. Při rozdělení CI tyto hranice nepřepisujte bez ověření.
- **Změněno záměrně v nástrojích:** konfigurované cíle a workflow v `a53249c9` přidávají balíčkové a cílové zkoušky; nepředefinovávají význam výsledku regresí.
- **Neověřeno za běhu:** dokument nevytvořil ani nespustil žádnou novou pipeline. Při úpravě ověřte, že neúspěch testu skutečně zastaví navazující fázi, aniž se ztratí diagnostika.
