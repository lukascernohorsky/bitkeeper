# DOC-46 — Integrace BitKeeperu do IDE

Tento dokument navrhuje adaptér nad rozhraním CLI. Nepopisuje hotový plugin ani slib stabilního API veřejných knihoven. IDE má používat stejnou instalaci `bk` jako uživatel a nepřepisovat přímo historii, interní metadata ani pracovní stav transakce.

## První vertikální řez: otevřít, zjistit stav, zobrazit historii

| Potřeba IDE | Rozhraní | Hranice |
| --- | --- | --- |
| Najít instalaci a kořen | `bk version`, `bk root`, `bk root -S` | Uchovávejte odděleně cestu k nástroji, kořen produktu a případnou komponentu. |
| Vypsat změněné a nesledované soubory | Dva samostatné dotazy `bk gfiles -0 -c` a `bk gfiles -0 -x` | `-0` odděluje názvy nulovým bajtem. `-c` má význam uvedený v manuálu (zamčené a změněné soubory), není to úplný obrázek všech druhů stavů. |
| Zjistit zaevidované změny mimo changeset | `bk pending` | Zobrazte zvlášť od upravených pracovních souborů. Nespoléhejte na volný lidský formát pro automatický parser. |
| Zobrazit historii | `bk changes -k` pro klíče changesetů, `bk log` pro soubor, případně omezený DSPEC | Nezaměňujte klíč changesetu za číslo revize souboru. Lidský výpis [`bk status`](../../man/man1/bk-status.1) není vhodný jako strojové rozhraní: dotazuje se nakonfigurovaných rodičů, případně po síti, a některé jejich chyby pouze vypíše. |
| Otevřít nativní dialog | `bk difftool`, později výslovně zvolené `bk citool` | Pro spuštění GUI použijte platnou grafickou relaci. Commit je zápis, ne dotaz pro automatické obnovování panelu. |

## Provádění příkazů

Spouštějte proces přímo s argumenty, ne přes složený příkaz v shellu. Známou cestu k souboru předávejte jako příslušný argument podle manuálu konkrétního příkazu; testujte cesty s mezerami, unicode a počáteční pomlčkou. Zachovejte explicitní pracovní adresář a oddělené `stdout`, `stderr` i návratový kód. Chybný nebo prázdný výsledek odlište od čistého repozitáře. U názvů dělených nulou udržte data nezměněná až k parseru.

Pozadí panelu má vybírat jen lokální dotazy podle potřeby uživatele (např. dokumentované filtry `gfiles`, nikoli `status`). Nepouštějte automaticky vzdálené operace, triggery, opravy, commit ani synchronizaci. Pro zápis zobrazte konkrétní repozitář a očekávaný účinek. Zápisy k jednomu produktu nesmějí běžet souběžně; po chybě stav znovu načtěte. Nesdílejte soukromé cesty, přístupové údaje ani obsah repozitáře v telemetrii.

## Akceptační scénáře

Připravte dočasný samostatný repozitář a nested produkt s lokálně přítomnou komponentou. Ověřte čistý stav, editovaný soubor, pending deltu, nový nesledovaný soubor, přechod mezi kořeny a neplatnou cestu k `bk`. Zvlášť pokryjte konzoli Windows i Unix, vypnutou síť, chybějící GUI a zrušení dlouhého dotazu. Při poruše se panel nesmí tvářit, že repo je čisté.

## Kontinuita oproti 7.3.3

**Zachovaná idea v rozhraní:** [původní gfiles](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-gfiles.1), [root](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-root.1) a [status](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-status.1) měly shodné manuály na referenci `a53249c9`. Současný `status` se od této reference liší výslovným popisem dotazu na rodiče a návratového kódu. Původní rozlišení výpisu souborů pro skripty a přehledu pro člověka zůstává. IDE adaptér je nový návrh, nikoli náhrada CLI nebo důkaz zachování přesného výstupu. **Neověřeno za běhu:** soulad výsledků pro unicode cesty a dělení nulou na jednotlivých platformách.

Zdroje původní reference: [gfiles](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-gfiles.1), [changes](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-changes.1), [status](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-status.1).
