# DOC-21: Slučování mezi klony BitKeeperu

Slučujte v pracovním nebo integračním klonu, ne přímo v repozitáři, který slouží ostatním jako sdílený cíl. Následující postup používá BitKeeper, nikoli `git merge` ve zdrojovém checkoutu forku.

## Před příjmem změn

1. Zjistěte kořen, místní změny a rodiče pomocí `bk root`, `bk status` a `bk parent`. Zvažte, zda rozpracovanou práci bezpečně zaznamenat do changesetu, nebo přenést zkoušku do čistého klonu. Klon neuchová nezaznamenaný obsah pracovních souborů.
2. Prohlédněte příchozí changesety přes `bk changes -aR`. U více rodičů ověřte, vůči komu je náhled proveden. U nested produktu ověřte, že klon obsahuje potřebné komponenty.
3. Proveďte `bk pull` až po výběru správného zdroje. Rutinní pull spouští resolver automaticky; ruční `bk resolve` je na místě, pokud rozpracované řešení ještě neskončilo.

## Konflikt není jen rozdíl textu

Manuál rozlišuje kolize vytvoření a přejmenování, režimu souboru, příznaků, obsahu i symbolických značek. Pro každý konflikt zjistěte, jaký záměr má každá strana, a ověřte konečný stav. Například při přejmenování a současné změně obsahu nestačí, že soubor je pod novým jménem: zkontrolujte i to, že se změna obsahu neztratila. U kolize značky porovnejte changesety, k nimž měla značka patřit; nerozhodujte jen podle stejného jména.

Spusťte `bk help resolving` z používané instalace. Pokud resolver přerušíte, repozitář může zůstat zamčený. Pokračujte podle manuálu; nemažte ručně pracovní stav `RESYNC` ani nespouštějte další pull v domnění, že předchozí nic neudělal. Než změny zveřejníte, prohlédněte historii a výsledný obsah a spusťte cílené testy. Ve zkušebním klonu ověřte také konzistenci; `bk check` může podle konfigurace opravovat.

Pokud push hlásí změny v rodiči, nejprve je převezměte a vyřešte místně, zopakujte kontroly a až potom přenos. Přenesení nevyřešeného konfliktu na sdílený rodič není běžný postup.

## Kontinuita s 7.3.3

- **Zachováno:** [historický `bk resolve`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-resolve.1), [aktuální manuál](../../man/man1/bk-resolve.1) i `src/resolve.c` jsou na `7.3.3-source` a `a53249c9` shodné. Po vyřešení konfliktů se merge změny seskupí do changesetu; dočasný stav není totéž co hotová integrace.
- **Zachováno v manuálech:** [`bk push`](../../man/man1/bk-push.1) nechává řešení divergence běžně na místním klonu. Příručka zachovává rozdíl mezi automatickým použitím čistého přenosu a ručním dořešením konfliktu.
- **Neověřeno za běhu:** `src/pull.c` i testy [`t.resolve`](../../src/t/t.resolve) a [`t.merge`](../../src/t/t.merge) se liší. Pro posouzení kompatibility je potřeba spustit případy nekolizní změny, kolize obsahu, přejmenování a přerušeného řešení; tato příručka žádný takový nový běh nedokládá.

### Poznámka k nízkoúrovňovému merge (revize D82)

U [bk merge](../../man/man1/bk-merge.1) je cílový soubor ve čtyřargumentové formě samostatný výstup, nikoli jeden ze vstupů. Volba `-s` podle [merge.c](../../src/merge.c) porovnává tři množiny (local, ancestor, remote), ne pouze sjednocení dvou stran: novou položku přidá, pokud je alespoň na jedné straně, ale položku, kterou obsahoval společný předek, ponechá jen pokud je na obou stranách. Konfliktní značky v tomto režimu nevznikají. To není náhrada kontroly správnosti výsledku.

