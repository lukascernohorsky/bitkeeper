# DOC-73 — Topologie repozitářů a role gate

BitKeeper umožňuje výměnu změn mezi klony. Centrální autorita může být organizační volba, nikoli povinnost ukládat veškerou práci pouze na server. U nested produktu však ne každý klon nese plnou sadu komponent a binárních dat.

| Topologie | Typické použití | Co musí být výslovně řečeno |
| --- | --- | --- |
| Hlavní integrační repozitář a pracovní klony | Jeden bod integrace a vydání, samostatné pracovní kopie. | Kdo má právo zápisu a odkud se vydává; jak se zachová dosud neodeslaná práce. |
| Partnerské klony | Návrhy mezi týmy, práce v oddělených laboratořích. | Odkud pochází potřebná komponenta, kam se může pushnout a která kopie je záloha. |
| Nested gate a částečné klony | Velká kolekce s týmy, které obvykle pracují jen s částí. | Trvalý zdroj potřebných komponent, odpovědnost za obnovu a rozdíl mezi integrací a samotnou rolí gate. |
| Read-only mirror | Distribuce stabilního stavu nebo samostatná dostupnost pro čtenáře. | Vlastník synchronizace, očekávané zpoždění, rozsah komponent a BAM; mirror není jediná záloha. |

## Závislost na gate je závazek

[Manuál `bk gate`](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-gate.1) popisuje gate jako instanci nested kolekce, na kterou se ostatní klony mohou spoléhat. Ověřte roli příkazem `bk gate` bez argumentů. Neoznačujte dočasnou větev nebo notebook jako gate jen proto, že má přijímat příspěvky. Trvalý zdroj musí být provozně chráněný, zálohovaný a obnovitelný.

Podle [aktuálního manuálu pull](../../man/man1/bk-pull.1) se při výměně s ne-gate zdrojem standardně chrání i jedinečná práce v komponentách, které příjemce dosud nemá. Při pull z gate je výchozí režim odlišný: příjemce nemusí převzít změny z nepopulovaných komponent. Dokumentovaný název tohoto režimu je „unsafe“; je to přijatelný návrh pouze tehdy, když gate zůstává spolehlivě dostupná. Nejde o přepínač pro obecné urychlení ani o bezpečnostní vlastnost transportu. Úspěšný pull přenáší changesety, nikoli všechny pracovní soubory, místní nastavení a zálohy; před odstraněním zdroje ověřte historii, BAM, nepřenesené komponenty a místní práci nezávisle.

## Rozhodnutí před přepnutím role

1. Sepište tři mapy: produkt a komponenty, povolené směry zápisu a umístění potřebných BAM dat. Role se nemusí překrývat na jednom stroji.
2. V oddělené laboratoři mějte plnější zdroj a dva klony: jeden s úplným profilem, druhý s podmnožinou. Přidejte známou změnu do nevybrané komponenty a ověřte, odkud ji lze později získat. Zjistěte, jak se liší výsledek pull s danou rolí zdroje.
3. Proveďte zkušební obnovu, ověřte nezávislý klon, výběr aliasů a dostupnost reprezentativních BAM objektů. Sledujte odpojení jednoho zdroje bez vypínání produkce. Neodstraňujte starý gate dřív, než je prokázána dosažitelnost jedinečných dat přes jeho náhradu.
4. Vydání ověřujte z nového klonu schváleného profilu; stav částečného klonu sám neprokazuje, že je celý produkt dostupný.

## Kontinuita oproti 7.3.3

**Zachovaná ideia v manuálech:** [původní gate](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-gate.1) a [pull](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-pull.1) měly shodný obsah s manuály na referenci `a53249c9`. Současný manuál gate zůstal shodný, manuál pull byl doplněn o hranice přenosu a požadavek nezávisle ověřit úplnost před vyřazením zdroje. Zůstává rozlišení výměny mezi běžnými klony a důvěry v trvalý zdroj dat pro nested kolekci. **Neověřeno za běhu:** [pull.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/pull.c) nemá shodný obsah s [7.3.3](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/src/pull.c); z kontinuity manuálu nelze vyvodit shodné chování. Nejdůležitější validační scénář je dostupnost změn nepopulované komponenty při ztrátě původního zdroje.
