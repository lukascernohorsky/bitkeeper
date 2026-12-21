# DOC-68: Životní cyklus souboru

Přejmenování evidovaného souboru a zapsání nového souboru se stejným obsahem mají jiný důsledek. Používejte příkazy, které zaznamenávají operaci do historie, a před commitem si prohlédněte čekající změny.

| Potřeba | Postup v testovacím klonu | Kontrola |
| --- | --- | --- |
| Přidat nový soubor | [`bk new SOUBOR`](../../man/man1/bk-new.1); pro binární obsah zvažte zdokumentované `-b`. | Očekávaná první revize a správné zachování obsahu bez expanze klíčových slov u binárních dat. |
| Upravit obsah | `bk edit SOUBOR`, úprava, náhled, `bk delta SOUBOR`. | Změna je nejprve delta souboru; pro zavedení do společné historie ověřte zamýšlený changeset. |
| Přejmenovat nebo přesunout uvnitř repozitáře | [`bk mv STARY NOVY`](../../man/man1/bk-mv.1). | Historie nového jména navazuje na staré; druhý klon po přenosu vidí stejný přesun a obsah. |
| Odstranit z aktuálního stavu | [`bk rm SOUBOR`](../../man/man1/bk-rm.1) po kontrole místní editace. | Příkaz není záměnou za smazání přes souborový systém; manuál popisuje zachování přesunuté historie. |
| Získat starší obsah | Pracujte na záloze či klonu známého staršího changesetu; pro čtení použijte `bk get -p -r REV SOUBOR` pod jménem dostupným v daném kontextu. | Rozlište získání obsahu od obnovení původní historie v aktuálním klonu. Historii nepřepisujte přes ruční zásah do `BitKeeper/deleted/`. |

Vždy ověřte, kam přesouváte: přesun mezi dvěma repozitáři není obyčejné přejmenování ve stejném stromu. Smazání upravovaného souboru může být odmítnuto; nejprve rozhodněte, jak uchovat uživatelovu práci. U staré binární revize porovnejte skutečně čtená data, ne jen záznam v historii, a ověřte dostupnost BAM.

## Kontinuita s 7.3.3

- **Zachováno:** [historický `bk mv`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-mv.1), dnešní manuály `mv` a `rm` a oba zdrojové soubory mají na `7.3.3-source` a `a53249c9` shodný obsah. Přejmenování zůstává propagovanou revizní událostí; odstranění pracovního jména není záměna za likvidaci dějin.
- **Neověřeno za běhu:** nebyl spuštěn nový scénář pro konflikt při přejmenování, obnovu ani BAM. Před produkční migrací zkontrolujte všechny potřebné případy na kopii.
