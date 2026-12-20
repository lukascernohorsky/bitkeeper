# DOC-25: Velké repozitáře

Nejdřív si ujasněte, co roste: historie, pracovní soubory, BAM objekty, počet naplněných komponent, nebo dočasná data při klonování. Jedna velikost výchozího adresáře ani čas jediného klonu problém nepopisují.

| Scénář | Zaznamenejte | Podmínka srovnání |
| --- | --- | --- |
| Místní klon | Čas, skutečně přidané bloky, volné místo před a po | Stejný commit a souborový systém; zaznamenejte, zda se použily hardlinky nebo kopie. |
| Vzdálený klon | Čas, přenesená data, špička místa v cíli | Stejná síť a revize; uveďte, které komponenty byly vybrané. |
| Načtení staré binární revize | Čas prvního a opakovaného čtení, objem potřebných BAM dat | Rozlište prázdnou a naplněnou místní cache. |
| Aktualizace a obnova ze zálohy | Čas do okamžiku, kdy lze přečíst vybrané starší revize | Zálohu obnovte do jiného umístění a ověřte dostupnost potřebných BAM objektů bez opírání se o původní běžící server. |

Pro každý test zapište verzi BitKeeperu, host, disk, typ spojení, výběr komponent, stav cache a typ měření. Udělejte několik pokusů, nepovažujte zrychlení z ohřáté cache za vlastnost prvního klonu. Zapisujte, zda měříte alokované bloky, nebo logickou velikost; součet velikostí obou adresářů může při hardlincích klamat. Hardlinky nepovažujte za nezávislou zálohu a kvůli měření nevypínejte ochranu hosta.

## Volba řešení

- **Oddělitelné části projektu:** v nested produktu porovnejte plný klon a klon omezený na výslovně potřebné komponenty. Seznam pro sestavení ověřte skutečným sestavením. Menší výběr není přepis historie ani filtr souborů uvnitř jedné komponenty.
- **Historie velkých binárních dat:** [BAM](../../man/man1/bk-bam.1) může oddělit dostupnost historie od okamžité přítomnosti dat. Než změníte stávající produkční úložiště, vyzkoušejte zamýšlený postup na kopii a ověřte i staré binární revize v novém klonu, online i bez sítě po přípravě místních dat.
- **Nedostatek místa při kopii:** plánujte rezervu i pro okamžik nejvyšší spotřeby. [`bk clone`](../../man/man1/bk-clone.1) může místo hardlinků použít kopie. Ověřte administrativní limity a odlišujte nedostatek místa od síťového či aplikačního selhání.

## Kontinuita s 7.3.3

- **Zachováno:** [historický manuál BAM](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-bam.1) a aktuální stránka jsou shodné. Získání velkých objektů až při potřebě je původní princip, ne záruka úplné kopie po každém klonování.
- **Zachováno:** manuál klonování i `src/clone.c` jsou na `7.3.3-source` a `a53249c9` shodné; možné použití kopií zůstává součástí plánování kapacity.
- **Neověřeno za běhu:** `src/bam.c` i [testy BAM](../../src/t/t.bam) se liší. Zde nejsou publikována žádná nová čísla výkonu ani tvrzení o obnově; ta vyžadují výše popsaný pokus na konkrétním nasazení.
