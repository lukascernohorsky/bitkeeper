# DOC-34 — Formát repozitáře BitKeeperu

**Rozsah:** orientace pro správce, autory záloh a vývojáře. Dokument popisuje model a důležité invarianty podle [zdrojové revize a53249c9](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/remap.c), nikoli stabilní specifikaci bajtového formátu pro vlastní implementaci.

## Co tvoří repozitář

| Vrstva | Úloha | Co nepředpokládat |
| --- | --- | --- |
| Pracovní soubory | Kopie revizí používané pro čtení a editaci. Mohou obsahovat dosud nezaevidované změny. | Stejný obsah pracovních souborů neznamená stejnou historii. |
| Historie jednotlivých souborů | Souborová historie obsahuje delty a metadata potřebná k rekonstrukci revizí. | Není bezpečné odvozovat identitu souboru z jeho dnešní cesty nebo čísla revize. |
| `ChangeSet` | Zaznamenává skupiny souborových delt jako changesety. Kontrola ověřuje, že odkazy mezi changesety a souborovými historiemi dávají smysl. | Pending delta už patří do historie souboru, ale ještě není součástí changesetu přenosného do jiného klonu. |
| `BitKeeper/` | Konfigurace, triggery, provozní metadata a další repozitářové záznamy. | Nejde o adresář, který lze bezpečně zrekonstruovat z pouhého exportu souborů. Složky uvnitř nemají všechny stejnou míru nahraditelnosti. |
| `RESYNC` | Pracovní prostor synchronizace a řešení příchozích změn, pokud jej daná operace používá. | Jeho výskyt sám o sobě neprokazuje poškození. Ruční smazání může zahodit stav rozpracované operace. |
| BAM | Samostatně uložená binární data, která mohou být obstarávána i z jiné služby. | Historie s referencemi sama o sobě neobsahuje všechny potřebné bajty. |

## Dvě podoby uložení historie

V tradičním rozložení může být historie souboru `dir/file` uložena jako `dir/SCCS/s.file`. Současný kód umí také přemapování do stromu `.bk`: příklad v [remap.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/remap.c) popisuje převod `dir/SCCS/X.file` na `.bk/dir/SCCS/file,X`. Tento příklad vysvětluje, proč prosté vyhledání adresářů `SCCS` v pracovním stromu nemusí vrátit úplný obraz. Nejde o návod na ruční konverzi.

Pro výpis používejte [bk gfiles](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-gfiles.1), pro historii [bk changes](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-changes.1) a pro určení kořene [bk root](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-root.1). Zálohovací nástroj nesmí opomenout skrytý strom nebo používat filtr postavený jen na jednom z těchto rozložení. Při forenzním kopírování zachovejte i stav, který BitKeeper běžně nesynchronizuje.

## Samostatný repozitář, produkt a komponenta

`bk repotype` rozlišuje samostatný tradiční repozitář, produkt a komponentu. U vnořené kolekce `bk root` vrátí kořen produktu; `bk root -S` určí lokální kořen komponenty. Každá z dostupných komponent má vlastní historii; skutečný výběr kontrolujte podle zamýšlené konfigurace klonu, ne jen podle přítomnosti kořene produktu. Záloha jednoho adresáře neprokazuje dostupnost všech požadovaných komponent ani vzdálených BAM objektů.

## Invarianty při čtení a obnově

1. **Odkazy musí sedět v obou směrech.** Pro každou referenci z `ChangeSet` musí existovat odpovídající souborová delta. Nestačí porovnat počet nebo jména pracovních souborů. Ověření souvislostí je úloha [bk check](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-check.1), nikoli textového editoru.
2. **Pending a commitnutá data nejsou totéž.** `bk pending` ukazuje už zaevidované delty, které ještě nepatří do changesetu. Nezachycuje všechny obyčejné úpravy pracovního stromu. Klon neberte jako náhradu za zálohu rozpracovaného stavu.
3. **Zkontrolujte data, nejen index.** Z ověřené kopie otevřete aspoň jednu starší důležitou revizi i současný tip; u BAM použijte reprezentativní reálný objekt. Kontrolní součet není podpis ani důkaz původu.
4. **Formát má vlastní příznaky.** [features.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/features.c) používá `BitKeeper/log/features`. Příznaky čtěte přes [bk features](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-features.1). Neupravujte je ručně, abyste vynutili otevření starým klientem; změna příznaku sama nepřevede uložená data.

`bk repocheck` je nástroj nad `bk check`. Uložte nezávislou výchozí kopii ještě před jeho spuštěním: podle zvoleného režimu a konfigurace může kontrola měnit interní metadata. Neexperimentujte s ručními opravami historie nebo rozložením na jediném originálu.

**Další zdroje:** [README.nested](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/README.nested), [check.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/check.c), [resolve.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/resolve.c), [bk pending](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-pending.1), [bk repocheck](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-repocheck.1), [bk bam](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-bam.1).
