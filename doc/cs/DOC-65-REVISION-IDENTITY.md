# DOC-65: Identita revizí napříč klony

Číslo revize, symbolická značka a interní klíč slouží různým účelům. Když předáváte přesnou referenci jinému člověku nebo systému, uveďte i druh objektu a kontext repozitáře.

| Označení | Jak jej používat |
| --- | --- |
| Číslo revize souboru | Pro místní práci v historii jmenovaného souboru. Totéž číslo u jiného souboru není stejný objekt. |
| Číslo changesetu | Pro čtení historie v konkrétním klonu. Původní manuál upozorňuje, že viditelná čísla se mohou při vývoji historie měnit. |
| Značka | Lidsky čitelné jméno vybraného stavu; u kontrolovaného vydání evidujte i skutečný changeset. Manuál popisuje změnu cíle značky, takže sama není neměnnou evidencí. |
| Klíč delty nebo changesetu | Pro přesné dohledání dokumentovaným rozhraním. Klíč changesetu patří changesetu, ne libovolnému souboru. Git SHA zdrojového checkoutu forku není tento klíč. |
| Datum či komentář | Pomocný filtr pro hledání, nikoli jedinečná identita. Zaznamenejte také kontext časového výpisu. |

Z místního klonu uveďte v hlášení problém, klientskou verzi, očekávaný changeset a datum porovnání. [`bk changes`](../../man/man1/bk-changes.1) dokumentuje výběr podle revize a výpis klíčů; formát pro skript zvolte z lokální nápovědy. V druhém klonu ověřte, že reference označuje zamýšlený changeset, a porovnejte i obsah. Není-li změna přenesena, správné označení ji v cíli nevytvoří. U nested kolekce uvádějte, zda je předmětem produkt, nebo komponenta.

## Kontinuita s 7.3.3

- **Zachováno:** [historické pojmy](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-terms.1), manuál pojmů a manuál značek byly obsahově shodné na referenci `a53249c9`. Současný [manuál pojmů](../../man/man1/bk-terms.1) mění kontaktní odkaz na správce projektu, nikoli význam popsaných identifikátorů; manuál značek zůstal shodný. Dokument odlišuje neměnnou referenci určenou manuálem od místního čísla a pojmenovaného stavu.
- **Neověřeno za běhu:** `src/range.c` a `src/changes.c` se v `a53249c9` liší, proto je u automatizace nutné ověřit konkrétní výběr a výstup na porovnávaných verzích. Hlášení přesné reference samo není zkouška kompatibility.
