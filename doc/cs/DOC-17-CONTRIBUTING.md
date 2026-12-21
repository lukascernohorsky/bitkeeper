# DOC-17: Jak přispět do BitKeeperu

Tento postup se týká vývoje zdrojů tohoto forku na GitHubu, nikoli výměny changesetů uvnitř BitKeeperu. Před změnou si ověřte cílovou větev s vlastníkem projektu. Nezakládejte opravu na starém testovacím commitu jen proto, že na něm historicky prošla CI.

1. **Popište problém a základ.** Přiložte krátký postup, očekávání a skutečné chování. Zaznamenejte Git SHA a u běžícího programu i výstup `bk version`. Pro chování existujícího příkazu najděte příslušnou manuálovou stránku a test; rozdíl vůči 7.3.3 popište, nepředpokládejte.
2. **Omezte změnu.** Oddělte funkční změnu od formátování a změny závislostí. Úprava chování má obsahovat odpovídající dokumentaci a regresní scénář. Dokumentační PR má stát sám o sobě a neslibovat funkce z neintegrované větve.
3. **Ověřte v relevantním prostředí.** Použijte běžného uživatele a oddělené pracovní adresáře. [Vývojová příručka](../development-guide.md) popisuje konfiguraci, poskytovatele knihoven a potřebné předpoklady testů. Při opravě nejdřív zachyťte původní selhání, pak úspěch cíleného testu a podle rozsahu spusťte širší sadu.
4. **Dejte revizi důkazy.** Rozlište co jste spustili vy, co spustila CI a co ověřeno nebylo. Odkazujte na běh pro přesný SHA; výsledek odlišného commitu je jen kontext. Odstraňte z příloh interní adresy a tajné hodnoty.

| Změna | Co má revize dostat |
| --- | --- |
| Manuál nebo návod | Ověřené názvy, volby a relativní odkazy; příklad označený podle toho, zda byl spuštěn. |
| C příkaz nebo práce s historií | Cílená regrese v `src/t`, rozdíl starého a nového chování, širší regrese podle zásahu. |
| Konfigurace či balení | `make config-summary`, `make test-build` podle příručky a kontrolu obsahu i běhu z instalace, nejen z pracovního stromu. |
| Grafický nástroj | Ověřený Tcl/Tk pár a skutečný GUI test; kontrola, že výsledný repozitář nebo soubor odpovídá očekávání. |

Pro širší sadu uvádí příručka `make test-regression REGRESSION_JOBS=2` po konfiguraci; na FreeBSD použijte `gmake`. U návodu nebo parseru lze reprodukovatelné vstupy otestovat bez cizích dat. Širší výsledek není zelený, pokud test nebyl spuštěn nebo skončil kvůli nastavení hosta.

## Kontinuita s 7.3.3

- **Zachováno:** [historické README](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/README.md) doporučuje sadu `src/t` a paralelní běh. [Současný Makefile testů](../../src/t/Makefile) stále odděluje výslovně sériové testy; paralelizace není licence je spouštět současně.
- **Změněno záměrně v dokumentaci:** dnešní podněty patří do aktuálního repozitáře, ne na původní komunitní web. Konfigurovaný frontend doplňuje původní harness a nemění požadavek na regresní pokrytí.
- **Neověřeno za běhu:** srovnány README, Makefily a příručka na `a53249c9`. Tento dokument není novým výsledkem regresní sady.
