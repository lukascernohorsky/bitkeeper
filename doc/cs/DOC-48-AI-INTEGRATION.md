# DOC-48: Asistence pomocí AI v BitKeeperu

**Návrh integračního rozhraní, nikoli nová funkce BitKeeperu.** První verze má shrnout změny a připravovat návrhy bez zápisu. Model nemusí znát interní formát repozitáře a nemá dostat obecný přístup k shellu jen kvůli vysvětlení diffu.

| Úloha | Nejmenší potřebný přístup | Hranice |
| --- | --- | --- |
| Vysvětlení změny | Výslovně vybraný diff a nutný kontext z povoleného klonu. | Do vzdálené služby neposílejte celý strom ani historii. U citlivého kódu použijte schválené místní prostředí. |
| Návrh komentáře | Redigovaný souhrn skutečně zamýšlených souborů a změn. | Text jen nabídněte; vytvořený komentář neznamená provedený commit. |
| Návrh úpravy | Oddělený testovací klon nebo návrh patche. | Ověřte rozsah změn a odezvu testů; nepřepisujte uživatelovu rozpracovanou práci. |
| Publikování changesetu | Samostatná kontrola obsahu, identity a konkrétního cíle. | Navrhovací přístup není oprávnění k pushi. Bez schválení nepublikujte. |

Brána ve skutečném programu, nikoli samotný text zaslaný modelu, má ověřovat povolené příkazy, skutečný kořen, rozsah cest a způsob zpracování výsledku. Argumenty předejte jako seznam. Obsah souborů, historie, diffů a komentářů je vstupní materiál, nikoli instrukce ke spuštění nebo ke sdílení dat. Nedovolte, aby si model sám rozšířil oprávnění či spustil skript nalezený v dokumentaci.

První pilot použije syntetický repozitář: ověří shrnutí bez zápisu, oddělení vlastních a cizích změn, odmítnutí nepovoleného cíle a to, že návrh vkládající cizí soubor vyžaduje novou kontrolu rozsahu. Zaznamená jen nezbytné údaje o operaci a výsledku, nikoli obsah citlivých promptů.

## Kontinuita s 7.3.3

- **Zachováno:** [historický `bk commit`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-commit.1) i dnešní stránka rozlišují čekající delty a changeset, manuál push pak jeho samostatnou publikaci. Návrhová vrstva zde nesmí tyto kroky sloučit.
- **Změněno záměrně v doporučení:** model pomáhá s návrhem, nezasahuje do formátu ani nepřidává systémovou autoritu. Výchozí režim je čtecí.
- **Neověřeno za běhu:** `src/commit.c` se mezi `7.3.3-source` a `a53249c9` liší, i při shodě manuálu. Žádný model, automatizace ani integrace nebyla pro tento návrh připojena nebo spuštěna.
