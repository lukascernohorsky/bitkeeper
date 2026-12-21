# DOC-64 — Grafické nástroje BitKeeperu

Grafický nástroj je jiné rozhraní nad týmž repozitářem. Před jeho spuštěním ověřte konkrétní instalaci (`bk version`) a kořen pracovního repozitáře (`bk root`). Příklady ověřujte nejprve na dočasné kopii bez produkčních triggerů.

| Úloha | Nástroj | Co si ověřit |
| --- | --- | --- |
| Projít rozdíly v pracovním stromu | `bk difftool` | Správný adresář a obě porovnávané verze. Neztotožňujte jejich zobrazení s uložením změny. |
| Prohlédnout historii konkrétního souboru | `bk revtool FILE` | Zda prohlížíte historii souboru, nebo changeset produktu. |
| Vybrat související soubory k uložení | `bk citool` | Výběr nových, změněných a pending souborů; popis changesetu. Jde o zápisovou operaci. |
| Vyřešit konflikt po synchronizaci | `bk resolve` podle manuálu konkrétní verze | V jakém stavu je příchozí synchronizace a zda konkrétní konflikt nástroj řeší interaktivně. Neobcházejte jej smazáním rozpracovaného stavu. |

## Základní kontrola po instalaci

1. Spusťte `bk difftool` z dočasného repozitáře s jednou dobře známou změnou. Ověřte, že zobrazuje očekávaný výchozí a pracovní obsah.
2. V `bk revtool FILE` vyberte dvě známé revize. Porovnejte výsledek s historií stejného souboru v `bk log FILE`. Rozdíly při výběru revize diagnostikujte před další editací.
3. V `bk citool` zkontrolujte jednotlivé soubory, než potvrzením vytvoříte změnu. Poté znovu zkontrolujte `bk pending` a `bk changes`. Pokud kliknutí vynechalo soubor, nejdřív ověřte, zda nespadal mimo vybranou komponentu nebo výběr nástroje.

Na Unixu grafický test potřebuje grafickou relaci; pro sledovanou automatizaci lze použít Xvfb podle [vývojářského průvodce](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/development-guide.md). Na Windows používejte celé příslušné portable balení, ne samotný přenesený EXE; [poznámky k Windows preview](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/windows-native-preview.md) popisují runtime požadavky této vývojové revize. Úspěšný start help okna není náhrada testu prohlížení rozdílu, commitu či konfliktu.

## Kontinuita oproti 7.3.3

**Zachováno v manuálech:** [citool](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-citool.1), [difftool](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-difftool.1), [revtool](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-revtool.1) a resolve mají shodné soubory manuálu v obou revizích. Důležitá idea je oddělit prohlížení od výběru a zápisu a přitom pracovat nad stejným stavem jako CLI. **Změněno v balení:** dnešní Windows preview popisuje nativní distribuci a vlastní Tcl/Tk runtime; nejde o tvrzení, že se změnila historie nebo formát. **Neověřeno zde:** úplný běh všech dialogů na každém systému a první instalace na čistém klientském Windows.

Aktuální manuály: [citool](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-citool.1), [difftool](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-difftool.1), [revtool](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-revtool.1), [resolve](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-resolve.1).
