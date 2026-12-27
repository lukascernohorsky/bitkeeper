# DOC-72 — Produktové varianty a aliasy komponent

Tento návod je určen pro více sestavitelných variant jednoho nested produktu. Alias je výběr komponent, ne automatická konfigurace sestavení, distribuce práv ani náhrada identifikace vydání.

## Navrhněte malý počet srozumitelných profilů

Udržujte pod každým názvem jasný účel a doklad, že jde profil sestavit. Například u MINIXu může `CORE` vybírat jádro a nezbytné služby pro vývoj, `DEVELOPER` doplnit toolchain a testovací pomůcky a `INSTALLER` vybírat vše nutné pro výrobu instalačního média. To jsou nové návrhy názvů, ne příznaky existujících build skriptů. Komponenta potřebná i pro obyčejný boot nesmí být volitelná jen proto, že má vlastní repozitář.

| Rozhodnutí | Pravidlo |
| --- | --- |
| Co patří do produktu | Orchestrace sestavení a evidence závislostí. Opětovně použitelný zdrojový kód ponechte v komponentách. |
| Co patří do aliasu | Pouze potřebné komponenty či již existující aliasy. Cesty rozlišujte od názvů aliasů. |
| Co patří do záznamu o vydání | Produktová revize, zvolený alias, skutečná sada komponent s revizemi, nástroje a výsledek testu z dobře definovaného profilu. |

## Změňte výběr nejdřív v izolovaném produktu

Na kořeni testovacího produktu s již připojenými a commitnutými komponentami ověřte, že relativní cesty odpovídají inventuře. Následující příklad mění alias v pracovním produktu:

```sh
bk alias new -C CORE ./kernel ./services
bk alias new -C INSTALLER CORE ./boot-release ./userland
bk alias INSTALLER
```

[Manuál alias](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-alias.1) popisuje připojené a commitnuté komponenty, odkazy na další aliasy i možnost dotazu k určité revizi (`bk alias -r REV NAME`). Volba `-C` potlačuje automatický commit změny aliasu; bez ní se každá změna standardně rovnou zapíše do changesetu. Před výslovným commitem produktu (`bk commit`) proto porovnejte výběr s předchozím vydáním. Když změna aliasu odebírá komponentu, zkontrolujte nejen konfiguraci buildu, ale také případné uživatelské varianty a závislé týmy. Rezervované aliasy neupravujte.

Pak z nové ověřované revize vytvořte čerstvý klon s explicitním `bk clone -s INSTALLER`, prohlédněte `bk here -v` a `bk comps -h` a sestavte variantu bez lokálního vývojářského cache. Zaznamenejte i selhání, kdy alias vybral požadovanou komponentu, ale zdroj nebyl dostupný. Vyzkoušejte obnovu výběru pro předchozí vydání; nepředpokládejte, že stejný název aliasu dnes a tehdy znamená identický obsah.

## Kontinuita oproti 7.3.3

**Zachovaná ideia v manuálech:** [původní alias](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-alias.1) a [dnešní alias](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-alias.1) mají shodný obsah; stejně `here`. [README.nested](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/README.nested) dál doporučuje lehký produkt a samostatné komponenty, pouze ho zasazuje do historického kontextu. **Neověřeno za běhu:** `src/alias.c` se od [7.3.3](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/src/alias.c) do [dneška](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/alias.c) změnil. Shodný manuál není důkaz stejné implementace. Před nasazením proto otestujte založení, rozbalení a výběr aliasu ke starší produktové revizi i současnému tipu.

Další zdroje: [clone](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-clone.1), [here](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-here.1).
