# DOC-30: Zrcadlení repozitáře

Zrcadlo slouží k pravidelnému převzetí dokončených changesetů z jmenovaného zdroje. Nedovolujte do něj běžné vývojové zápisy. Je-li cílem obnova, udržujte i nezávislou zálohu: pravidelná synchronizace sama neuchovává starší stav infrastruktury ani nepotvrzuje dostupnost všech BAM dat.

## První klon a pravidelný běh

1. Domluvte jeden autoritativní zdroj, privátní účet pro čtení a jasné umístění cíle. Zapište, které komponenty a BAM data má zrcadlo skutečně zpřístupnit. Na bezpečném místě založte klon přes [`bk clone`](../../man/man1/bk-clone.1).
2. V klonu zkontrolujte `bk parent`. Pravidelnou úlohu spouštějte ze známého adresáře, pod účtem zrcadla a s výslovně schváleným zdrojem. Nedovolte souběh aktualizací téhož klonu. Náhled `bk changes -aR` používejte jen s ověřeným rodičem.
3. Proveďte `bk pull` a zaznamenejte návratový kód, čas, revizi klienta, očekávaný zdroj a výsledný stav. Úspěch potvrďte srovnáním příchozí **i** odchozí historie proti stejnému zdroji. Pokud zdroj během porovnání dál roste, přisuzujte výsledek jen konkrétnímu porovnávanému bodu, ne trvalé shodě.
4. V pravidelném ověřovacím klonu načtěte vybraný changeset a staré reprezentativní soubory. U nested produktu ověřte jednotlivé potřebné komponenty a u BAM ověřte čitelnost objektu nezávisle na dostupnosti původního zdroje. Pouhá přítomnost revize v historii neprokazuje, že objekt zrcadlo skutečně obslouží.

## Odchylka není signál k přepsání

Při neočekávané místní historii, konfliktu nebo přerušeném pullu zastavte automatickou aktualizaci a uchovejte diagnostiku i obsah odchylky. Zkontrolujte původ, směry rodičů a stav rozpracovaného řešení. Je-li nejbezpečnější začít čistě, sestavte nové ověřené zrcadlo vedle původního; na nový cíl přepněte až po kontrole historie, přístupových práv a dostupnosti dat. Staré zrcadlo nemažte v rámci automatické opravy.

## Kontinuita s 7.3.3

- **Zachováno:** [historický `bk clone`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-clone.1), aktuální klonovací manuál a `src/clone.c` mají shodný obsah. Klon přebírá dokončené changesety; není kopií rozpracované práce. Shodný manuál BAM dál popisuje samostatnou dostupnost objektů.
- **Změněno záměrně v doporučení:** jednosměrné zrcadlo je provozní role běžného klonu. Neomezuje možnosti obousměrné spolupráce v samotném BitKeeperu a nepřidává nový režim.
- **Neověřeno za běhu:** `src/pull.c` a `src/bam.c` se mezi `7.3.3-source` a `a53249c9` liší. Žádné nové měření zpoždění, odolnosti nebo funkční obnovy nebylo provedeno.
