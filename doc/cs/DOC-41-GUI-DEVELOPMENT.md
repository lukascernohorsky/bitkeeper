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

Adresář `images` je kompletní generovaný výstup, nikoli místo pro vlastní
uživatelské soubory. Při opakovaném sestavení se nejprve sestaví nová
sada obrázků v odděleném dočasném adresáři a vymění se až po jejich
úspěšném zkopírování. Odstraněné či přejmenované zdroje tak nezůstanou
ve výsledném instalačním obrazu; samostatný cíl `images` nezasahuje do
`lib`. Při chybě vstupu zůstává dříve vyrobená sada. Pro stejný výstup
nespouštějte více souběžných publikujících procesů. Nová zkouška
[`test-stage-gui-images.tcl`](../../scripts/test-stage-gui-images.tcl)
používá inertní textové náhrady obrázků; neotevírá žádný dialog,
nespouští BitKeeper a nedokládá funkčnost nativní grafiky.

## Kontinuita s 7.3.3

- **Zachováno:** [historický manuál citoolu](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-citool.1) i dnešní stránka shodně odlišují zobrazení změn od potvrzení jejich zápisu. Tuto hranici mají chránit regresní scénáře.
- **Změněno záměrně v sestavení:** nová pravidla skládají běhové skripty Tcl a drží generované výstupy odděleně od zdrojů. Tím se samotná sémantika uložené historie nemění.
- **Neověřeno za běhu:** difftool, Makefile i GUI harness se oproti `7.3.3-source` v `a53249c9` liší. Samotné srovnání neprokazuje vizuální ani funkční shodu na všech platformách.
