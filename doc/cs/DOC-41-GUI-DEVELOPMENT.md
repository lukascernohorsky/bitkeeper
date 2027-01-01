# DOC-41: Vývoj grafických nástrojů

Nástroje jako citool a difftool mají zdrojové skripty v [`src/gui/`](../../src/gui/Makefile). Úprava dialogu patří do zdroje, nikoli do už vygenerovaného programu v balíčku. [`scripts/stage-gui.tcl`](../../scripts/stage-gui.tcl) popisuje skládání skriptů a obrazových dat; zkontrolujte ho, pokud měníte soubor sdílený více nástroji nebo přidáváte obrazový zdroj.

| Změna | Minimální zkouška |
| --- | --- |
| Rozložení, písmo nebo barvy | Otevření dotčeného dialogu, ovládání klávesnicí, čitelnost na cíli; u textů zkuste delší jméno a diakritiku. |
| Náhled rozdílů | Skutečný rozdíl mezi dvěma testovacími verzemi, prázdný rozdíl a stav po chybě načtení. |
| Commit nebo jiný zápis | Nejprve zrušení beze změny historie, potom potvrzení s ověřením očekávaného changesetu přes CLI. Dialog s hlášením o úspěchu nestačí. |
| Umístění běhových dat | Reálný start z nainstalovaného/staged balíčku mimo pracovní strom; pro portable také po přesunutí podporované sady. |
| Výběr Tcl/Tk | Sestavení s deklarovanou dvojicí, skutečný start Wish a záznam, jaký runtime použil nainstalovaný nástroj. |

Při úpravách závislostí nezaměňujte Tcl hostitele, který tvoří výstupy, za Tcl/Tk cílového programu. Zachovejte oddělené systémové a privátní konfigurace podle [vývojové příručky](../development-guide.md). Na X11 lze podle ní použít Xvfb pro instalovaný smoke test; nenahrazuje nativní chování Windows. Výsledek bez grafického prostředí nebo se zakázaným GUI nedokládá funkčnost dialogu.

## Kontinuita s 7.3.3

- **Zachováno:** [historický manuál citoolu](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-citool.1) i dnešní stránka shodně odlišují zobrazení změn od potvrzení jejich zápisu. Tuto hranici mají chránit regresní scénáře.
- **Změněno záměrně v sestavení:** nová pravidla skládají běhové skripty Tcl a drží generované výstupy odděleně od zdrojů. Tím se samotná sémantika uložené historie nemění.
- **Neověřeno za běhu:** difftool, Makefile i GUI harness se oproti `7.3.3-source` v `a53249c9` liší. Samotné srovnání neprokazuje vizuální ani funkční shodu na všech platformách.

### Odezev prázdného Diff Tool

Při spuštění bez parametrů se mohou zobrazit dva prázdné textové panely
během hledání změn. Callback posuvníku má měnit jen příslušnou osu a
nesmí znovu posouvat widget, který již je ve stejné pozici. Jinak mohou
vznikat nadbytečné navazující Tk callbacky. Zpracování Configure nesmí
rekurzivně volat `update`; počet řádků se měří při skutečné změně
textového widgetu a před zobrazením se zachovává výchozí hodnota.
Křížek okna používá stejnou cestu ukončení jako Quit, při EOF se
callback vstupu odregistruje. Ovládání závislé na souboru zůstává
neaktivní do výběru souboru.

Původní master neprojde headless regresí nadbytečného posunu, oprava
ano. Nativní GUI test musí dále potvrdit skutečné prázdné panely,
změnu velikosti, odezvu, čistý repozitář a zavření okna. Výsledek
na fyzickém FreeBSD/Tk zatím není ověřen.
