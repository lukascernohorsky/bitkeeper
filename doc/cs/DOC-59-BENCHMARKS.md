# DOC-59: Měření výkonu BitKeeperu

Tento dokument stanoví metodiku, nikoli referenční čísla. Předem určete měřenou operaci, očekávaný výsledek a změnu, kterou porovnáváte. Porovnávejte referenční a kandidátní binárku na stejném hostu a stejných datech; změnu OS či kompilátoru označte jako samostatnou sérii.

| Zkouška | Jednotky a podmínky |
| --- | --- |
| Místní klon | Čas v sekundách, bajty nebo bloky navíc, volné místo na začátku a minimum v průběhu. Rozlište kopie a případy se sdílenými bloky či hardlinky. |
| Vzdálený klon nebo příjem | Čas, skutečně přenesené bajty a konfigurace transportu. Používejte vyhrazený testovací zdroj a stejný výběr komponent. |
| Čtení historie a BAM | Doba první operace i opakování, aktuální nebo historická revize, lokální nebo vzdálený BAM a stav cache. |
| Proces a prostředky | Wall time, CPU time a maximální RSS; uveďte měřicí nástroj, jednotky i to, zda měří proces nebo potomky. |

1. Zachyťte revizi a konfiguraci programu, host a cíl, CPU, paměť, typ úložiště, síť a počet paralelních úloh. Popište datovou sadu: velikost, počet changesetů, komponent a binární objekty.
2. Pro každý pokus vytvořte stejně připravený cíl. Studené a teplé běhy oddělte; nevynucujte globální čistění cache na sdíleném hostu. Pro porovnání verzí střídejte jejich pořadí a proveďte více opakování.
3. Po měření ověřte, že práce opravdu proběhla: porovnejte očekávanou revizi i reprezentativní obsah. Nedokončený klon, výpadek sítě nebo prázdný výsledek označte jako neúspěšný pokus, ne jako velmi rychlý běh.
4. Uveďte počet úspěšných i neúspěšných běhů, medián a rozpětí, spolu se surovými výsledky. Nevydávejte rozdíl v rámci běžného rozptylu za zrychlení. Oddělte naměřenou rychlost od funkční nebo bezpečnostní přijatelnosti.

## Kontinuita s 7.3.3

- **Zachováno:** [historický regresní Makefile](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/src/t/Makefile) i aktuální pravidla zaznamenávají uplynulý čas testu. Takový čas je diagnostika, nikoli standardizovaný benchmark.
- **Zachováno:** [`bk clone`](../../man/man1/bk-clone.1) i `src/clone.c` mají shodný obsah mezi `7.3.3-source` a `a53249c9`. Výsledek přesto závisí na skutečném souborovém systému, režimu a zdroji.
- **Neověřeno za běhu:** pro tento text nevznikla žádná časová měření. [Audit přenositelnosti](../build-portability.md) popisuje jiné zkoušky, např. reprodukovatelnost sestavení, ne výchozí hodnoty výkonu.
