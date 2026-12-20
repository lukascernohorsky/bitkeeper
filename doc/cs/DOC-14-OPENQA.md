# DOC-14: Scénáře openQA pro BitKeeper

**Stav: návrh.** Tato příručka nezavádí openQA do projektu. openQA má doplnit sestavení, nativní regresní sadu a balíčkové kontroly tam, kde záleží na chování celého systému: v čistém hostu, po aktualizaci a při skutečné práci s grafickým nástrojem.

## Od artefaktu k výsledku

1. **Vstup z CI:** přesný SHA zdroje, odkaz na sestavení, platforma a architektura, název a kontrolní součet artefaktu. Zapisujte i revizi testů a obraz hosta; výsledek má jít přiřadit ke konkrétnímu balíčku, ne jen k názvu větve.
2. **Příprava hosta:** pro scénáře s instalátorem obnovte čistý obraz pro každý test. Samostatný scénář aktualizace začíná obrazem s předchozí verzí a testovacím repozitářem. Před instalací ověřte, že nepoužíváte balíček pro jinou architekturu.
3. **Zadání úlohy:** spravujte testy a obrazové vzory (needles) mimo výsledky běhů; server openQA vybírá úlohy a worker je provádí. První běh naplánujte ručně na privátní instanci. Teprve po opakovatelném výsledku přidejte předávání artefaktu a ID úlohy z důvěryhodné větve CI. Návod vychází z [dokumentace openQA](https://open.qa/docs/).
4. **Vyhodnocení:** oddělte selhání produktu, infrastruktury a nespouštěné scénáře. Úloha bez dostupného obrazu, chybějící worker ani přeskočený krok nejsou úspěchem. Výsledek připojte ke stejnému SHA s ID úlohy, logem a důvodem případného neprovedení.

## Pilotní sada

| Scénář | Co musí být vidět | Nezávislá kontrola v hostu |
| --- | --- | --- |
| Čistá instalace Windows x64 | Průchod instalátorem a start z nabídky Start | Spouštěná verze patří instalovanému balíčku; skutečná sada předinstalovaných závislostí je zaznamenaná. |
| Windows portable | Spuštění po přesunutí do jiné cesty včetně mezer a diakritiky | Otevření stejného zkušebního repozitáře, shoda očekávané historie a obsahu, bez závislosti na původní cestě. |
| Aktualizace a odinstalace | Předchozí instalaci lze aktualizovat a odinstalovat | Uživatelský repozitář a jeho historie zůstaly; položky vytvořené instalátorem nezůstaly aktivní. |
| GUI diff a commit | Rozdíl je viditelný; potvrzení zavře správný dialog | V testovacím klonu vznikl právě jeden očekávaný changeset, se správným obsahem. |
| Linux/FreeBSD nativní balíček | Po instalaci lze v grafické relaci spustit příslušný nástroj | Ověření verze, inicializace repozitáře a lokální změny. Každý podporovaný cíl je samostatný výsledek. |

První pilot: Windows x64 v čisté VM a Windows portable. ARM64, další obrazy a grafické prostředí přidávejte až s dostupným odpovídajícím workerem. Průchod na x64 nebo ve VM nedokládá ARM64 ani chování na fyzickém stroji. Obrazový vzor má vyhledat ovládací prvek; správnost historie potvrzuje výsledek příkazu, ne obrázek dialogu. Používejte syntetická data. Omezte přístup k obrazům, logům a snímkům a nastavte dobu jejich uchování; přihlašovací údaje nepatří do proměnných publikovaných spolu s úlohou.

## Kontinuita s 7.3.3

- **Zachováno:** [původní regresní Makefile](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/src/t/Makefile) a [současná verze](../../src/t/Makefile) oddělují vybrané sériové testy od paralelních. Test na úrovni VM je nenahrazuje ani nemění jejich izolaci.
- **Změněno záměrně v doporučení:** nový pilot testuje i chování instalovaného balíčku mimo pracovní strom. [Přehled současné CI](../build-portability.md) je výchozí podklad pro mapování pokrytí, ne doklad o integraci openQA.
- **Neověřeno za běhu:** openQA nebylo pro tento návrh nasazeno ani spuštěno. Srovnání je založené na testovacím Makefile a dokumentaci, nikoli novém výsledku CI.
