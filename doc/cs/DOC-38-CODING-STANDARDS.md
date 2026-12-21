# DOC-38: Doporučený styl pro přenositelné změny

Tato pravidla jsou doporučení pro nové úpravy, nikoli tvrzení, že celý historický strom splňuje čisté ISO C17 nebo je bez platformních rozšíření. Nepřepisujte mechanicky existující kód kvůli stylu; držte funkční změny snadno kontrolovatelné.

| Jazyk | Co preferovat | Co ověřit |
| --- | --- | --- |
| C | U nového přenositelného kódu rozhraní dostupná i v C17, bez nových nepodmíněných rozšíření. Držte se konvencí sousedního souboru. | Rozsah hodnot včetně převodů délek, alokace a úplné uvolnění zdrojů; vyzkoušejte relevantní překladače a alespoň jednu chybovou větev. |
| Tcl/Tk | Předávejte argumenty jako seznam, ne jako skládaný řetězec shellu. Rozlišujte chybu spuštění od návratového kódu programu. | Spouštění s podporovanou řadou Tcl a pro GUI i odpovídajícím Tk. Ověřte mezery v cestách tam, kde je rozhraní dovoluje. |
| POSIX shell | Citujte expanze, předávejte původní argumenty a pokud má skript běžet přes `sh`, nepřidávejte bashovou syntaxi. | Chyby přípravy prostředí či podřízeného procesu nesmí vypadat jako úspěch. Ověřte skutečný cílový shell. |
| Make a generátory | Rozlišujte programy pro hostitele sestavení od binárek pro cílovou architekturu. Měňte zdroj generátoru, nikoli výsledek. | Opakovaný build a regeneraci po smazání generovaných výstupů; u křížového sestavení se nesmí spouštět cílový program. |

Pro přenositelnost nejdřív hledejte existující obal nebo konvenci v [`src/libc/system.h`](../../src/libc/system.h). Nové odchylky vymezte na malou platformně podmíněnou část. Nepotlačujte varování globálně kvůli jedinému souboru. V testu doložte výsledek a také to, že při odmítnutí operace zůstala data nebo existující výstup ve správném stavu.

## Kontinuita s 7.3.3

- **Zachováno:** [historický `src/Makefile`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/src/Makefile) i aktuální pravidla ponechávají společnou platformní vrstvu a generovanou registraci. Historické konvence zachovejte tam, kde jejich výměna nic neopravuje.
- **Změněno záměrně v nástrojích:** aktuální [POSIX konfigurace](../../configure) a [spouštění Tcl generátorů](../../scripts/run-generator.tcl) zřetelně oddělují své role; historickou registraci zajišťoval Perl. Doporučení pro C17 není vynucení nové normy pro staré moduly.
- **Neověřeno za běhu:** `src/libc/system.h` se mezi `7.3.3-source` a `a53249c9` liší, i aktuální hlavička má některá rozšíření. Tento návrh není ověření čistého C17 ani celé platformní matice.
