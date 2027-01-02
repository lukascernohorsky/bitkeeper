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

### Navazující kontrola GUI smyček

Předchozí celková master CI 16 zahrnovala 28 úspěšných GUI testů,
jedno úmyslné přeskočení pouze pro macOS a žádné selhání. Následně
byly zkontrolovány aktivní instalační seznamy nástrojů Diff, Rename,
ChangeSet, Revtool, Merge, Citool/editor, Help, Message, Output,
Setup/Install a formuláře Bug/Support.

Rename Tool měl vlastní rekurzivní `update` v callbacku Configure.
Nově měří skutečnou výšku textu bez rekurze a před zobrazením
ponechá platnou výchozí hodnotu. Společný indikátor velikosti textu
dříve přepisoval Configure handler nástroje při prvním zobrazení;
nyní jej připojí jen jednou a při zničení widgetu zruší svůj
časovač. Obnova geometrie zpracuje pouze idle úlohy. Průvodce
Setup/Install slučuje požadavky na zalomení textu a neaktualizuje
stejnou hodnotu ani zničený widget. Editor Citool čte výstup
neblokujícím způsobem a odregistruje callback při EOF, totéž
ukončení čtečky platí pro Output Tool.

Původní Rename Tool selhal v omezené headless regresi Configure;
opravený model i regresní test Diff Tool prošly. Skutečné Tk
a celkové GUI testy musí potvrdit CI před začleněním. Neznamená
to, že všechny tyto nástroje již vykazovaly stejný problém na
fyzickém FreeBSD; opraveny jsou konkrétní zjištěné mechanismy.

Stejný příznak byl nahlášen také u Citool. Jeho FocusIn handler
přijímal události potomků a přesměrovával fokus i z tlačítka Quit
nebo seznamu souborů. Nově jej přiřadí editovatelným komentářům
pouze při příchodu fokusu do samotného hlavního okna. Opakovaná
prázdná volba již po inicializaci neresetuje editor ani fokus.
Čistý repozitář je běžný informační výsledek s rodičem Citool,
na Unixu příkaz normálně skončí namísto chybového dialogu nad
skrytým kořenem. Hostovaný test instalovaného nástroje ověřuje
skutečný čistý Citool bez parametrů i X11 fokus Quit a seznamu
souborů; headless model ověřuje také opakovanou prázdnou volbu.
Na fyzickém prostředí uživatele musí opravu ještě potvrdit provoz.


### Citool spuštěný mimo repozitář

Čistý inicializovaný repozitář není totéž co adresář bez BitKeeperu.
Původní chybová cesta volala `bk_dieError` a otevírala modální dialog
ještě před vytvořením `.citool`, přičemž kořen Tk byl již skrytý.
Nově se jednou vyhodnotí hledání kořene a běžné spuštění z unixového
terminálu skončí s kódem 1 a srozumitelnou zprávou na stderr. Skutečné
GUI spuštění dostane samostatné viditelné chybové okno s funkčním OK,
Escape a zavřením správcem oken. Výslovný adresář repozitáře se hledá
od tohoto adresáře, nikoli od nesouvisejícího pracovního adresáře.

Headless test ověřuje skutečné procedury; původní verze v něm selže.
Instalovaná kvalifikace spouští skutečný `bk citool` bez parametrů a bez
regresního režimu v adresáři prokazatelně mimo repozitář, kontroluje
návratový kód, hlášení i viditelné chybové okno a jeho uzavření. Fyzické
ověření FreeBSD/Tk a hostované GUI jsou samostatné důkazy. Chybová cesta
nesmí žádný repozitář inicializovat.


### Společná revize chyb při startu

Inventář GUI odhalil časné chyby při hledání repozitáře či souboru také
u Revtoolu a samostatného režimu ChangeSet a Diff Tool. Nyní odmítnou
chybějící kořen před repozitářovou operací a používají s Citool společnou
chybovou cestu: nenulový kód z terminálu, samostatné viditelné okno u
skutečného GUI spuštění. Stejnou cestu používají FMtool a FM3tool při
chybě startu. Platné porovnání dvou běžných souborů mimo repozitář zůstává
zachováno.

Rename Tool dříve synchronně četl stdin ještě před plně responzivním
oknem. Nově zpracovává omezené dávky celých řádků neblokujícím callbackem,
při EOF ho odregistruje a umožní Quit a zavření okna ještě před dokončením
producenta. Částečný vstup neaktivuje ovládání měnící soubory. Headless
test kontroluje běžný rozdělený vstup a EOF. Instalovaná kvalifikace má
ověřit skutečně otevřený vstup, chyby hledání kořene v obou režimech,
chybějící vstup merge a normální porovnání souborů. Setup/Install/Help,
Message/Output a Bug/Support byly v inventáři zkontrolovány; stejná chyba
hledání repozitáře při startu v nich nebyla nalezena. Fyzické platformy
je třeba ověřit samostatně.


### Regresní kontrola skrytého rodiče dialogu

Historický i instalovaný GUI driver nyní sleduje skutečná volání Tk
modálního dialogu, message boxu a nativních dialogů souboru, adresáře a
barvy. Rodič musí existovat a jeho skutečné hlavní okno musí být viditelné;
zobrazené přidružené okno také nesmí mít skrytého rodiče. Negativní
kontrola zastaví volání ještě před otevřením modálního dialogu, pozitivní
kontrola používá reálné viditelné okno. Selhání testu se nepotlačuje.
Opraven byl také společný popup: při skrytém kořeni nesmí zjišťovat
geometrii neexistujícího `.citool`, u viditelného Citool se použije jeho
skutečné okno, nikoli skrytý kořen.

Instalovaná sada ověřuje start všech 14 balených GUI nástrojů v běžných
izolovaných scénářích. Repozitářové nástroje mají prokazatelně externí
adresář i běžný repozitář, merge chybějící vstup, Diff Tool dva lokální
soubory a Rename Tool uzavření při stále otevřeném stdin. Help, Setup,
Install, Message, Output, Bug a Support mají pouze kontrolu viditelnosti
okna při startu; neprovádí se instalace, setup, odeslání hlášení ani jiná
externí komunikace. GUI chybová okna se zavírají skutečným handlerem.
Nejde o důkaz všech možných interakcí ani fyzického FreeBSD/Tk: živá
kontrola musí projít nativní CI.
