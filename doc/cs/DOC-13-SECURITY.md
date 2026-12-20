# DOC-13 — Bezpečný provoz BitKeeperu

**Rozsah:** doporučené nastavení pro provozovatele repozitáře, příjem příspěvků, aktualizace a reakce na incident. Podklad tvoří manuály na [revizi a53249c9](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/README.md); nejde o bezpečnostní audit ani ověření konkrétního nasazení.

## 1. Oddělte identitu od oprávnění

- **Soukromý přístup:** používejte SSH s ověřením identity hostitele. Přístup k účtu a repozitáři omezte na skutečně potřebné uživatele a oddělte uživatele s právem zápisu. Autentizovaný SSH přístup sám o sobě neudělí ani neodebere právo měnit konkrétní soubory.
- **Anonymní přístup:** dokumentace [bkd](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-bkd.1) popisuje read-only režim samostatného démona a omezení adresáře, ne plnohodnotnou autentizaci. Používejte jej pouze pro vědomě veřejný, omezený a samostatný mirror. Nenasazujte samostatný démon s právem zápisu na veřejné síti.
- **Práva procesu:** používejte vyhrazený neprivilegovaný účet. Čtenáři nemají přístup k zálohám, neveřejným komponentám, administrátorské konfiguraci ani klíčům. Ověřte filesystem a síťové hranice, nejen nastavení v BitKeeperu.

Pro kontrolu vytvořte čtyři samostatné scénáře: oprávněné čtení, oprávněný zápis, zakázaný zápis a zakázané čtení jiného soukromého repozitáře. Testujte z oddělených účtů na neprodukčních datech a zahrňte i případný BAM endpoint.

## 2. Kontrolujte, co se skutečně spouští

[Triggery](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-triggers.1) jsou spustitelné programy, ne izolované deklarace politiky. Hlídají-li pravidla repozitáře, jejich soubory i nadřazené adresáře musí být pod kontrolou správce a služba má mít jen nezbytná oprávnění. Přezkoumávejte změny triggerů stejně jako změny nasazovacího skriptu.

Manuál rozlišuje právě přijatý trigger a trigger, který byl v repozitáři už dříve. Zvlášť upozorňuje na výjimku pro `post-incoming`. Neodvozujte proto bezpečnost jen z předpokladu, že „příchozí triggery se nespouštějí“. Ověřte skutečnou konfiguraci a účty v testovacím prostředí. Cizí repozitář, na němž chcete spustit příkazy, otevřete bez připojených tajných údajů, bez zapisovatelného produkčního stromu a pod omezeným účtem.

## 3. Aktualizace a důvěra v artefakty

Pro instalaci použijte důvěryhodný distribuční kanál a zaznamenejte konkrétní verzi nebo revizi. Chcete-li ověřit identitu vydavatele, nestačí lokální výpočet kontrolního součtu; porovnejte jej s hodnotou z důvěryhodného kanálu nebo ověřte dostupný podpis podle své politiky. Stav podpisů ověřujte pro konkrétní balíček, ne podle toho, že proběhlo CI.

Podle [manuálu upgrade](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-upgrade.1) je `bk upgrade` historická cesta pro původní instalátor. Distribuční balíček aktualizujte jeho správcem; ruční instalaci nahraďte ověřeným sestavením. Zachovejte předchozí artefakt i obnovitelnou kopii repozitáře. U smíšených verzí otestujte výměnu změn oběma používanými směry.

## 4. Incident nebo podezření na zranitelnost

1. Omezte další zápisy a izolujte dotčené služby. Zachovejte konzistentní snímek a relevantní časové údaje/logy, než změníte konfiguraci nebo spustíte opravu.
2. Pokud se mohly zpřístupnit přihlašovací údaje, zneplatněte a nahraďte je obvyklým správcovským postupem. Zvažte zvlášť účet služby, přístup klientů, BAM a vydávací infrastrukturu.
3. Pro důvěrné hlášení použijte ověřený soukromý kanál správce daného forku, pokud je k dispozici. Nevkládejte podrobnosti neopravené zranitelnosti do veřejného issue. Netvrďte, že historický příkaz [bk support](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-support.1) směřuje k dnešnímu správci.
4. Předejte verzi, revizi, rozsah dopadu a redigovaný popis. Neposílejte privátní klíče, tokeny ani neveřejnou historii. Konzistenci a obnovu ověřujte na nové kopii, ne na jediném zachovaném originálu.

Před zpřístupněním služby proveďte zkoušku obnovy, evidujte oprávnění a odpovědnost za aktualizace. Úspěšný technický test není náhradou za přezkum hranic přístupu.
