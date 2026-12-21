# DOC-66 — Dotazy do historie BitKeeperu

`bk changes` odpovídá na otázky o changesetech. `bk log` sleduje revize a metadata konkrétního souboru. Číslo revize souboru není číslo changesetu produktu. Před dotazem na nested kolekci zkontrolujte `bk root` a `bk root -S`; jejich výstup se může lišit.

## Začněte podle otázky

| Otázka | Příkaz nebo postup |
| --- | --- |
| Co se měnilo v tomto souboru? | `bk log ./example.c`; poslední delta je `bk log -r+ ./example.c`. Pro přejmenování sledujte historii, ne jen aktuální cestu. |
| Co se commitovalo od známého bodu? | `bk changes -r1.100..` s existujícím číslem changesetu. Pro vydání použijte příslušnou značku, nikoli odhad podle data. |
| Které changesety mají značku? | `bk changes -t`; `-tt` zahrnuje i změny s historickým stavem značky. |
| Jaké změny zasáhly konkrétní část stromu? | `bk changes -i 'src/*'`. Vzorek uvozujte, aby jej nerozbalil shell. U produktu nejprve ověřte, které komponenty dotaz zahrnuje. |
| Jak uložit identitu pro pozdější dohledání? | `bk changes -k` vypisuje klíče vyhovujících changesetů. Uložte i revizi zdroje, rozsah a verzi příkazu. |

## Zkontrolujte hranice a interpretaci

Nejprve dotaz spusťte na malém známém vzorku: dvě změny, jedna značka, jedna změna mimo vzorek a jeden soubor s odlišnou vlastní historií. U rozsahu ověřte obě hrany proti očekávání; nevycházejte z představy, že dvě tečky mají význam stejný jako v Gitu. Při kombinaci `-i` a `-x` počítejte s dokumentovanou prioritou include u changesetu, který odpovídá oběma podmínkám. Otestujte právě takový případ, pokud z přehledu odvozujete pokrytí vydání.

Dotazy proti vzdálenému zdroji nejsou totéž jako čtení lokální historie. Zaznamenejte cílovou adresu bez přihlašovacích údajů a zohledněte manuálem popsaný rozsah — například `bk changes -R` hledá unikátní vzdálené changesety, ale podle manuálu nehlásí značky ani prázdná sloučení. Lokální výstup z částečného klonu sám neprokazuje, že jiné komponenty nemají další změny.

## Kontinuita oproti 7.3.3

**Zachovaná idea v dokumentaci:** původní [changes](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-changes.1) a [log](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-log.1) stejně jako jejich dnešní verze rozlišují changesety od delt jednotlivých souborů a umožňují výběr rozsahu a formátu. Oba texty se mezi revizemi změnily. **Neověřeno za běhu:** shodný výsledek starého a nového klienta pro hranice rozsahu, přesunuté značky, vzorky v produktu a formát pro skripty. Před použitím v reportingu porovnejte sadu klíčů, ne vzhled lidského výpisu.

Aktuální manuály: [changes](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-changes.1), [log](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-log.1), [root](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-root.1).
