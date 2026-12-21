# DOC-20: Vývojové linie v BitKeeperu

Pro běžnou práci v BitKeeperu používejte samostatné pojmenované klony pro vývoj, integraci a údržbu. Nevysvětlujte je jako přepínání pojmenovaných větví jedné pracovní kopie v Gitu: klon má vlastní pracovní strom a nastavení rodičů. Pro práci na zdrojích tohoto forku na GitHubu naopak platí Git větve a pull requesty.

| Potřeba | Doporučený model |
| --- | --- |
| Izolovat experiment | Vytvořit pracovní klon; jeho adresář pojmenovat podle úlohy. |
| Převzít novou práci | Zkontrolovat rodiče pomocí `bk parent`; příchozí changesety prohlédnout před `bk pull`. |
| Publikovat otestovaný výsledek | Porovnat odchozí historii s cílem; nepoužívat sdílený klon jako místo k řešení konfliktu. |
| Zaznamenat vydání | Použít značku na kontrolovaném changesetu. Značka sama není pokračující vývojová linie ani záloha. |
| Udržovat starou verzi | Založit oddělený klon k vybrané revizi; zřetelně oddělit jeho integrační cíle od dalšího vývoje. |

## Příklad izolace vydané verze

Na dvou **místních testovacích** repozitářích ověřte, že klon vytvořený z označené revize neobsahuje pozdější změny zdroje. Před označením ověřte `bk status` a `bk changes`; značka patří již ověřenému changesetu, ne jen souborům rozpracovaným na disku. V integračním klonu použijte `bk tag Release-demo`, pokud má značka mířit na nejnovější changeset, případně určete ověřenou revizi pomocí `-r`. Mimo zdrojový klon potom použijte `bk clone -r Release-demo /cesta/ke/zdroji udrzba-demo`. V potomkovi ověřte `bk tags`, historii, obsah vybraných souborů a `bk parent`. Pokud jde o nested produkt nebo BAM, prověřte dostupnost potřebných komponent a binárních dat samostatně.

`bk changes -aR` a `bk changes -aL` slouží k náhledu příchozí a odchozí práce vzhledem k rodičům. Jejich adresy mohou být různé pro příjem a odesílání; před zápisem vždy ověřte směr i konkrétní cíl. Integraci jedné opravy do dlouhodobé údržby nevydávejte za automatický ekvivalent gitového cherry-picku; v odděleném testovacím klonu zkontrolujte skutečný rozsah přenesené práce.

## Kontinuita s 7.3.3

- **Zachováno:** [historický manuál klonování](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-clone.1), [aktuální manuál](../../man/man1/bk-clone.1) i `src/clone.c` mají shodný obsah. Stejně jsou shodné [`bk parent`](../../man/man1/bk-parent.1) a jeho zdroj. Zachovává se model samostatného klonu s vlastními směry synchronizace.
- **Zachováno:** [`bk tag`](../../man/man1/bk-tag.1) na obou revizích popisuje značku jako symbolické pojmenování stavu; není zaměněna za odkaz, který se automaticky posouvá s dalšími commity.
- **Neověřeno za běhu:** kontrola porovnala `7.3.3-source` a `a53249c9`. Příklad s údržbovým klonem nebyl spuštěn; pro staré a nové klienty je vhodné odděleně ověřit čtení značky a oba směry přenosu.
