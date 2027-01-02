# Ověření správy paměti před začleněním

Cílená větev `tests/bitkeeper-master-memory-fixes-20270101` je oddělená
od širokého vývoje. Na základě CI #7 (6f71f405) zůstaly v instrumentovaných
testech `t.smerge` tři přímo viditelné úniky (dvě databáze resolve a seznam
konfliktů); `t.merge` skončil chybou bez viditelné diagnostiky potomka.

Oprava `src/resolve.c` sjednocuje uvolňování databází, souborů logu
a dočasných seznamů při úspěchu a chybě. Uzavřené databáze a log
se vynulují, aby opakovaný úklid nebyl dvojím uvolněním. Regresní
test zkompiluje přímo části implementace a ověří 64 opakování
s počítaným vlastnictvím. Původní úklid selhal; běžná varianta a
UBSan nové verze prošly. Produkční soubor se sestavil na ELF64.
Lokální LeakSanitizer nemůže dokončit kontrolu kvůli omezení hostitele;
ASan/UBSan/LSan se proto vyžadují i nadále v CI.

Cílená kvalifikace vyžaduje všech sedm historických CLI testů a
běžný GUI smoke test. Instrumentovaná varianta zachovává samostatný
diagnostický soubor každého procesu i při přesměrování stderr.
Neprázdný sanitizer report znamená neúspěch a je uložen do artefaktu.
Nejde o náhradu plošného testování všech 382 historických testů ani
úplnou kvalifikaci pro stable.

## CI #8 (8fa9c150)

Všech sedm funkčních CLI testů prošlo, ale uložené per-process reporty
odhalily 16 procesů s úniky. Opakované záznamy odpovídají zejména třem
oblastem: vlastnictví popisu spojení a formátované adresy v
`remote_cmd`, databáze uniqdb při ukončení a opuštění interaktivního
řešení konfliktu přes `q`. Změna ukončení textového a binárního řešení
konfliktu uklidí jeho dočasné revize, objekt, seznam a databáze před
návratem. Zachová původní neúspěšný stav, ponechá RESYNC beze změny
a nespustí post-trigger. Reálný historický `t.merge` obsahuje kontrolu
ukončení přes `q`, zachování RESYNC a následného abortu.

Lokální cílené regresní testy s běžným kompilátorem a UBSan prošly;
čtyři produkční jednotky resolve, resolve_contents, resolve_binaries
a remote se sestavily na ELF64. Překlad info vyžaduje libtomcrypt,
jež lokálně chybí; proběhne v hostované cílené CI. Další kvalifikace
musí zachovat vlastní důkaz bez nálezů ve všech per-process reportech.

## CI #9 (4b11ab35)

Všech sedm CLI testů opět prošlo; zbývající per-process reporty klesly
ze 16 na 6. Všech šest ukazuje stejnou přímou ztrátu: alokovaný
výsledek `fmem_close` v `info_server_main` se po `sendto` neuvolní.
Oprava uvolní odpověď i při neúspěšném odeslání, bez změny obsahu
odpovědi, transportu či návratového stavu. Regresní test přímo ověřuje
produkční úsek, 64 úspěšných i 64 chybových odeslání bez skutečné
síťové komunikace. Původní kód selhal na vlastnictví odpovědi;
běžný test a UBSan s opravou prošly. Hostovaná CI zůstává podmínkou
prokázání čisté kvalifikace.

## Širší kvalifikace před masterem

Cílená CI #10 (d29d3fdd) skončila 3/3, včetně sedmi skutečných
CLI regresí pod ASan/UBSan/LeakSanitizerem bez reportu, a již
ověřeného běžného GUI smoke testu. Před začleněním do hlavní
linie ale ověřujeme také celý běžný historický inventář této
konkrétní větve (381 CLI skriptů, 29 GUI skriptů), nikoli širokou
paralelní větev s jinou kryptografickou implementací.

Explicitní commit marker `[master-full]` na stávající testovací
větvi spouští pouze tři širší běžné kontroly (in-tree, object,
GUI); běžná cílená CI nad novou produkční změnou zůstává stejná.
Širší běh používá privátní síťový namespace s jediným loopback
rozhraním, klíče a účty jsou pouze dočasné lokální fixture.
Identitu checkoutu, kopii vstupů a každý test ověřuje samostatný
checker. Chybějící či selhané testy nelze kvalifikovat; částečné,
přeskočené nebo bez pozitivních asercí jsou vykázány odděleně.
Nejde o vydání stable ani plnou kvalifikaci všech testů pod sanitizéry.

## Výsledky širšího CI #11 a navazující opravy

GUI kvalifikace prošla, oba běhy CLI nalezly čtyři různé problémy.
Přenášíme již existující opravu sestavení příkazu shellu a jeho vlastnictví
(6a27210e, ad5d8350), kompatibilitu testu tagů s Ruby a výhradně lokální
HTTP fixture pro upgrade (d94db300). Nepoužíváme veřejný index ani proxy.
Historický test `t.nfiles` odmítal správný počet; nyní prokazuje přesnou
hodnotu, případně výslovně zaznamená známou zastaralou cache a ověří
správný počet po obnovení. Jakákoli jiná hodnota je skutečné selhání.
Zastaralá cache zůstává samostatnou známou chybou, nikoli nově opravenou funkcí.
Nový produkční kód vyžaduje opakovanou cílenou CI včetně `t.shell`
a následnou širší kvalifikaci; master zatím zůstává bez změny.

CI #12: běžný běh a vlastnické kontroly prošly; rozšířený instrumentovaný
`t.shell` odhalil tři procesové reporty. Přenesli jsme přesné existující
opravné kroky pro dočasný příkaz BAM (102 B) a cestu komponenty (77 B).
Třetí report z delta (10 791 B v 18 alokacích) zůstává otevřený, zejména
proto, že předchozí clone mohl selhat kvůli úniku. Test nyní ukončí běh
přímo při selhání clone/get/delta/commit; další CI musí potvrdit, zda
report zůstává. Skutečné chyby nejsou přeskočeny ani potlačeny.

CI #40: 222 PASS, 119 FAIL, 20 částečných, 16 přeskočených a 5 bez
asercí z celkových 382. Počet reportů LeakSanitizeru není počet různých
úniků. CI #41 skončilo ve všech čtyřech instrumentovaných částech před
spuštěním vybraných testů kvůli neúplnému lokálnímu modelu spouštěče Wish;
nejde tedy o nové výsledky měření úniků. Model byl opraven a přísné C17
s UBSan prošlo; skutečné regresní testy rozsahu zůstaly zachovány.
CI #40 v `t.mv2` zaznamenalo únik 34 B z `name2sccs` v `sccs_mv` při
odmítnutí existujícího cíle. Ukazatel `destfile` je nyní inicializován
a uvolněn stávající chybovou větví. Skutečný běžný přesun a kolize
cíle prošly v běžném sestavení i s UBSan v upravené jednotce. Plné
ověření LeakSanitizeru musí následovat v CI, kontroly se nevypínají.
Skutečný historický objektový test `t.mv2` po opravě prošel celý:
regresní kontrola explicitně zpřístupňuje pracovní soubory i při
konfiguraci checkout:none, bez změny ověřování kolize nebo obsahu.

CI #42 zaznamenalo únik seznamu adresátů v `mail_main` bez nastaveného
mail proxy (64 B přímo a 4 B nepřímo v jednom reportu procesu). Kontrola
proxy nyní předchází kopírování seznamu, diagnostika a návratový kód jsou
zachovány. Skutečná funkce prošla 64 cykly kontrol dostupnosti proxy a
návratových hodnot v izolovaném modelu, bez odeslání pošty. Původní pořadí
alokace neprošlo vlastnickou asercí, opravená verze prošla i UBSan.

CI #42 dokončilo 382 instrumentovaných testů: 225 PASS, 116 FAIL,
20 částečných, 16 přeskočených a 5 bez asercí. Běžné CLI v obou
sestaveních mělo 321 úspěchů, žádné selhání ani chybějící test.
Další oprava uvolňuje stav voleb `rset` a `partition` před stávající
nápovědou při chybném použití; u `rset` také kopie seznamů argumentů a
aliasů. Skutečné fragmenty před přístupem k repozitáři prošly 512
kontrolami vlastnictví v běžném režimu i s UBSan. Plná instrumentovaná
kvalifikace zůstává podmínkou.

CI #43 zachovalo 225 úplně úspěšných a 116 neúspěšných instrumentovaných
skriptů; počet procesových reportů LeakSanitizeru klesl z 1651 na 1581.
Dřívější alokační zásobníky `mail` a `partition` se v archivech již
neobjevují. Zůstává mj. hash adresářů v běžném výpisu `rset`; nyní se
uvolní ve stávající závěrečné větvi. Mapa delt `check` má společnou
opakovatelnou vlastnickou úklidovou funkci pro normální i ukončený průchod.
Nejde o tvrzení, že jsou všechny reporty `check` vyřešeny. Skutečné
fragmenty prošly 64 cykly kontrol včetně prázdného a opakovaného úklidu,
v běžném režimu i UBSan, původní úklid `rset` testem neprošel.

CI #44 prošly všechny tři běžné úlohy. Čtyři instrumentované části měly
226 úplných úspěchů, 115 neúspěchů, 20 částečných výsledků, 16 přeskočení
a pět bez kontrol, žádný chybějící skript. Čtyři archivy obsahují 1577
procesových reportů LeakSanitizeru (dříve 1581), nikoli 1577 různých úniků.
Další ucelená oprava běžných příkazů pouze pro čtení uvolňuje výpis adresáře
v `getdir`, zavírá všechny otevřené databáze v `key2path` i po neúspěšném
vyhledání a v `cmdlog` používá stav voleb na zásobníku a společný úklid
vyhledávacího vzoru, kompilovaného vyhledávání, stavu komponenty, již
otevřených logů a jejich seznamu. Výstup, návratové hodnoty a kontroly
kořene zůstávají stejné. Skutečná těla příkazů prošla 64 cykly běžných
lokálních modelů vlastnictví včetně prázdných výpisů, vyhledání a jeho
neúspěchu, volitelné cache, samostatných i komponentových logů, prázdných
logů a selhání otevření druhého logu. Původní cesty neprošly odpovídající
kontrolou. Běžný test, UBSan a offline sestavovací test prošly. Produkční
konfigurace lokálně nenalezla kompatibilní systémové vývojové soubory
Tcl/Tk a LeakSanitizer nelze v tomto prostředí spustit kvůli ptrace;
plná nativní kvalifikace proto zůstává na CI. Kontroly se nevypínají.

V CI #45 prošly všechny tři běžné úlohy, čtyři instrumentované části měly
227 úplných úspěchů, 114 neúspěchů, 20 částečných výsledků, 16 přeskočení
a pět bez kontrol, žádný chybějící skript. Čtyři archivy obsahovaly 1542
procesových souborů LeakSanitizeru oproti 1577; předchozí zásobníky
`getdir_main`, `key2path_main` a `cmdlog_main` již neobsahovaly. Další oprava
se týká běžných příprav a výpisů: `helptopics` a `helpsearch` alokují mapy
indexu až po otevření souboru nápovědy; `comps` před vlastním hlášením o
použití uvolní svá pole argumentů a výpis Citoolu uvolní název aktuální
komponenty, i když ji samotný výpis neobsahuje. Příprava `merge` z historie
uvolní název po inicializaci SCCS, otevřenou historii před stávající
diagnostikou nepřítomnosti druhé větve a dočasné seznamy při určení základu.
Kontroly, návratový stav, metody slučování ani výstup se nemění. Skutečná
těla funkcí prošla 64 cykly běžných lokálních modelů vlastnictví včetně
úspěšných výpisů, chyb otevření, obyčejné historie s jedinou větví a všech
tří variant přípravy sloučení. Každá z původních zdrojových variant selhala
na odpovídající kontrole vlastnictví. Běžný test i UBSan prošly; celková
instrumentovaná kvalifikace teprve čeká na CI, žádnou kontrolu nevypínáme.

V CI #46 prošly úlohy object a GUI, avšak in-tree a všechny čtyři
instrumentované části skončily před vybranými CLI testy: kontrola
`-Werror=unused-result` odhalila ignorovaný návrat volání `freopen` ve
skutečném těle `merge_main`. Nebyl spuštěn žádný instrumentovaný skript,
proto nelze porovnávat počty úniků. Varianta `merge` se čtyřmi soubory nyní
ověří otevření požadovaného samostatného výstupu, na stderr oznámí cestu a
chybu a bez spuštění slučování vrátí již dokumentovaný chybový stav 2.
Varianta z historie na stdout i úspěšné přesměrování zůstávají beze změny.
Lokální test ve všech třech variantách otevřel skutečné samostatné místní
výstupy, ověřil přesný obsah, původní návratový stav a při chybějícím
nadřazeném adresáři stav 2 bez spuštění slučování. Původní zdroj lokálně
reprodukoval přesně chybu překladu; opravený přísný optimalizovaný překlad
s `_FORTIFY_SOURCE=2` i UBSan prošel. Žádné varování ani kontrola
sanitizéru nejsou potlačeny.

## CI #47 – vlastnictví argumentů a hledání v nápovědě

Přesný běh 53268743976 pro `cc5088e0e5dadc0fe2939c8e640c6aeb5ebd902b`
prošel všemi třemi běžnými CLI/GUI úlohami, avšak čtyři instrumentované
části zůstávají neověřené: 227 PASS, 114 FAIL, 20 PARTIAL, 16 SKIP,
pět NO_ASSERTIONS a žádný chybějící skript. Čtyři ověřené archivy obsahují
1477 procesových hlášení LeakSanitizeru, tedy o 65 méně než CI #45 (1542).
CI #46 testy nespustilo a nelze je porovnávat. Pět dalších hlášení není
součástí počtu úniků; čtyři souvisejí s běžnými dotazy na nápovědu.
Počty představují hlášení procesů, nikoliv různé samostatné závady.

Opravené hledání v nápovědě zachovává běžná pravidla celých slov a
správnou klasifikaci znaků. Kompatibilní příkazy `deledit`, `delget` a
`val` zachovávají všechny předávané parametry, argumenty volajícího a
návratové stavy, ale uvolňují dočasný vektor jak při běžném návratu,
tak při ukončení delegovaného příkazu již existujícím `bk_exit` v rámci
úklidu hlavního procesu. `debugargs` po výpisu uvolňuje dočasný řetězec
argumentu; výstup a chování se nemění. V přesných artefaktech CI #47 je
24 procesových úniků pro každý ze tří SCCS příkazů a 25 pro `debugargs`;
jejich odstranění musí potvrdit navazující CI.

Lokální test skutečných těl funkcí ověřil 3456 běžných předání argumentů
(včetně modelu existujícího ukončení a neúspěšné alokace), 128 místních
výpisů a 64 opakování úspěšného běžného vyhledávání v nápovědě. Běžné testy
a UBSan prošly. LeakSanitizer se zde nemůže dokončit kvůli omezení ptrace;
v CI zůstávají explicitně vyžadovány ASan, UBSan i LeakSanitizer bez
vypnutí kterékoliv kontroly. Bez síťových, poškozených repozitářových či
exploitových scénářů. Stable ani master tímto výsledkem neoznačujeme za
plně kvalifikované.

## CI #48 – běžné vlastnictví argumentů a seznamu rodičů

Integrovaný základ `8d2ea5dd80fcd51f58c215028d559a2389696ece` prošel
všemi třemi běžnými CLI/GUI úlohami. Čtyři instrumentované části
zaznamenaly 227 PASS, 114 FAIL, 20 PARTIAL, 16 SKIP a pět NO_ASSERTIONS
(celkem 382 testů). Archivy obsahují 1381 procesových hlášení
LeakSanitizeru proti 1477 v CI #47, žádná neúniková hlášení ASan a jedno
selhání infrastruktury LeakSanitizeru (ptrace). Nejde o počet jednotlivých
závad. Velkou skupinu přímých alokací check_main zatím nelze připsat
běžným návratovým cestám.

Při běžném ukončení démonu nebo neúspěšném založení volitelného
ukončovacího socketu se uvolní pouze vytvořené kopie argumentů, nikoli
dva vypůjčené úvodní řetězce. Nemění se signály, přenos, spuštění ani
výběr argumentů. Úspěšně vytvořený seznam rodičů příkazu check a jeho
řetězce uvolňuje jediná funkce při předčasném i běžném návratu; podmínky
oprav ani kontrol integrity se nemění.

Lokální test skutečných těl funkcí s inertními hodnotami ověřil 544
průchodů inicializací check a hranicí běžného pokračování (samotná
operace s repozitářem je modelovaná) a 384 předání argumentů se
skutečným parserem a oběma místy úklidu. Testy nespouštějí procesy,
nepoužívají repozitáře ani síťová spojení. Běžný běh i UBSan prošly,
stejně jako stávající kontrolní scénáře. Plná instrumentovaná CI je
nadále nutná; asynchronní ukončení a velkou skupinu alokací z testu
integrity nelze zatím připsat těmto změnám. Žádné kontroly sanitizérů
nejsou oslabeny.

## CI #49 – běžné uvolnění zdrojů při čtení revizí

Všechny čtyři archivy běhu 53290885399, commit
`f317b2161343a7da7f5a60875d7d5cb03597fde7`, mají ověřené SHA-256.
Tři běžné CLI/GUI úlohy prošly. Přísná klasifikace: 236 PASS (+9),
103 FAIL (-11), 22 PARTIAL (+2), 16 SKIP, 5 NO_ASSERTIONS, žádný chybějící
(celkem 382). Skutečná hlášení LeakSanitizeru klesla z 1 381 na 1 311,
jedno další hlášení infrastruktury není únikem, samostatné hlášení ASan
není. Jde o procesová hlášení, nikoli počty rozdílných chyb. Šest hlášení
obsahuje `get_main`; velká skupina testu integrity není připsána této opravě.

Při běžné fatální I/O chybě nebo nedostupnosti dat BAM se nyní uvolní
aktuální SCCS objekt, iterátor, volitelná cache názvů, referencovaný projekt,
fronty klíčů/souborů a indikátor postupu. Původní návratový kód a hláška
zůstávají, nevzniká automatický opakovaný fetch ani rekurzivní čtení po
chybě. Úspěšné výsledky a dřívější chyby jsou zachovány. Kontroly,
autorizace a integrita se nemění. Skutečné části produkčního kódu jsou
ověřeny 1 024 lokálními běžnými scénáři s modelovaným fetch/iterátorem,
384 přesnými hláškami chyby, normálně i s UBSan. Dosavadní testy výstupu
get zůstávají, ASan/UBSan/LeakSanitizer v CI je nadále povinný. Úplná
kvalifikace stále není uzavřena.

Místní CLI se sestavilo a slinkovalo s ověřeným LZ4 1.11.1
(chyběly systémové hlavičky). Skutečné `bk setup/new/commit/get -p`
v izolovaných lokálních repozitářích s vypnutou sítí ověřilo shodné
bajty textu i řádné 128KiB lokální BAM revize. Kompletní `make test-build`
prošel. Místní povinný běh ASan/UBSan+LSan byl blokován omezením ptrace
hostitele (chyba infrastruktury LSan), žádná kontrola se nevypnula.
Skutečný pokles úniků musí doložit instrumentovaná CI.

## CI #50 – běžné vlastnictví příjemce hlášení chyby/podpory

Integrovaný kandidát `ad5c34564d1e79e68e46be15180b833b046d3dce`
splnil všechny tři běžné úlohy. Čtyři přísné části mají nadále 236 PASS,
103 FAIL, 22 PARTIAL, 16 SKIP a 5 NO_ASSERTIONS (382, žádný chybějící).
Skutečných hlášení úniků LeakSanitizeru je 1 304 (CI #49: 1 311), jedno
samostatné hlášení infrastruktury a žádné další ASan. Šest původních
hlášení `get_main` chybí. Jde o počty procesových reportů, ne jednotlivých
chyb. Třicet dva hlášení obsahuje alokaci seznamu příjemce hlášení chyby.

Seznam se nyní alokuje až po existující výslovné volbě odeslání. Při
otevření/ukončení GUI, běžném zrušení textového režimu, EOF a úpravě bez
odeslání se zbytečný seznam nevytváří. Volba odeslání, příjemce, transport,
práce s konceptem a návratové kódy jsou zachovány. Skutečný produkční
vstup ověřuje 896 běžných scénářů normálně i s UBSan; editor, GUI a
pošta jsou pouze lokální inertní modely bez kontaktování příjemce či sítě.
Úplné instrumentované ASan/UBSan a LeakSanitizer testy jsou stále povinné.

Místní sloučené CLI se skutečně sestavilo s ověřeným LZ4 1.11.1
(chyběly systémové hlavičky), s libcrypto a bez Tcl/Tk/X11 závislostí
v CLI. `bk sendbug -T` a `bk support -T` vracely stav 0 a hlášku
`No message sent.` po výslovném zrušení i EOF, v privátním dočasném
prostředí s inertním editorem a vypnutou sítí. Žádná zpráva se neodeslala.
Sloučený `make test-build` prošel. Povinný ASan/UBSan+LSan je místně
blokován omezením ptrace hostitele, žádná kontrola se nevypnula. Skutečné
sloučení zachovává kvalifikovaný master
`85a5235cccc4d22e175e1dbb9a2e96f386a49e05` (nativní barevné role)
bez změny integrovaného runneru, workflow nebo nativní kryptografie.

## CI #51 – běžné vlastnictví lokálních dotazů pouze pro čtení

Integrovaný běh `77c7de7386b3fd17f398050592afadee18602029` má tři běžné
úlohy úspěšné. Čtyři přísné části: 236 PASS, 103 FAIL, 22 PARTIAL,
16 SKIP a 5 NO_ASSERTIONS (382, žádný chybějící). Čtyři ověřené archivy
obsahují 1 271 skutečných hlášení LeakSanitizeru proti 1 304 v CI #50,
jedno samostatné hlášení infrastruktury a žádné další ASan. Dřívější
skupina alokace příjemce hlášení chyby/podpory se již nevyskytuje. Jde o
počty procesových reportů, ne jednotlivých chyb. Čtyři hlášení obsahují
`what_main` a další čtyři `key2rev_main`.

Stávající návrat `what` pro prázdný či ne-soubor nyní uvolní vlastněný
objekt mapování nulové velikosti, původní hláška i stav zůstávají. Při
běžném selhání otevření `key2rev` se uvolní cesta; nenalezení revize
uvolní SCCS objekt před nezměněným ukončením. Výpis, kontroly a stavy
čtení se nemění. Skutečné mapovací procedury se testují na běžných
lokálních souborech, prázdném souboru, adresáři a nedostupném souboru;
skutečný vstup `key2rev` používá počítaný lokální model grafu pro hit,
miss a selhání otevření. Dosavadní regresní test čtení zůstává povinný a
přidává 448 scénářů normálně i s UBSan, včetně přesných výpisů a stavů.
ASan/UBSan a LeakSanitizer v CI zůstávají povinné. Nepoužívají se
poškozené repozitáře, síť ani reprodukce zneužití.

Místní integrovaná CLI se sestavila s nativním libcrypto a ověřeným
LZ4 1.11.1. V platném privátním repozitáři s vypnutou sítí skutečný
`bk what` vrátil přesný běžný identifikační řetězec a zachoval stav 1
pro prázdný soubor; `bk key2rev` vrátil `1.1` pro skutečný klíč souboru
a stav 1 pro platný klíč jiného commitnutého souboru. Prázdný vstup
s nedostupným názvem zachoval dosavadní úspěch bez výpisu; samotné
selhání otevření se ověřuje počítaným fixture. Kompletní `make test-build`
prošel. Povinný ASan/UBSan+LSan byl místně blokován omezením ptrace
hostitele, kontrola se nevypnula. Úplná hostovaná instrumentovaná
kvalifikace je nadále nutná.

## CI #52 – běžné vlastnictví lokálního porovnání revizí

Všechny čtyři archivy běhu 53314388607, commit
`20863c395e98c4038f3d184230e237a2bbdba908`, mají ověřené SHA-256.
Tři běžné úlohy prošly. Přísná klasifikace se nemění: 236 PASS,
103 FAIL, 22 PARTIAL, 16 SKIP a 5 NO_ASSERTIONS (382, žádný chybějící).
Skutečných hlášení LeakSanitizeru je 1 265 proti 1 271 v CI #51,
jedno samostatné hlášení infrastruktury a žádné další ASan. Původní skupiny
`what_main` a `key2rev_main` se nevyskytují. Jde o procesová hlášení,
nikoli počty rozdílných chyb. Jedenáct souborů obsahuje generovanou alokaci
`range_urlArg`, pět počet konfigurovaných rodičů v `repogca` (překrývající
se reporty) a dva alokaci komentáře diffu.

Generovaná výchozí revize má nyní výslovného vlastníka v diff, range,
log/prs a sccslog. Zůstává platná při výběru rozsahu a uvolní se na
stávajících návratech i při selhání určení rozsahu. Vlastněný seznam
konfigurovaných rodičů se uvolní po spočtení, explicitně předané URL
zůstávají půjčené a výběr rodiče se nemění. Běžný callback komentářů diffu
předá vlastněný buffer do dosavadního seznamu nebo jej uvolní při filtrování.
Výběr revizí, autorizace, spojení, formát a stavy výstupu se nemění.

Skutečné části produkčního kódu ověřují 1 472 běžných scénářů vlastnictví
revize/rodičů, 128 rozsahů komentářů a 512 scénářů vstupu log/prs, včetně
úspěchu a obou chybových cest. Normální i UBSan běh prošly. Skutečné nativní
CLI s libcrypto a ověřeným LZ4 1.11.1 se sestavilo. Dva platné privátní
repozitáře propojené lokálním clone, s vypnutou sítí, ověřily výstup příkazů
`bk diffs -L`, `bk diffs -H`, `bk range -L`, `bk prs -L`, `bk log -L`
a `bk sccslog -L`: očekávaná revize, přidaný řádek a komentář zůstaly.
Nepoužívají se poškozené repozitáře, zneužití ani externí kontakt.
ASan/UBSan a LeakSanitizer v CI zůstávají povinné.

Druhé skutečné ověření porovnalo bajt po bajtu výstup implicitního
konfigurovaného a explicitního lokálního rodiče `bk diffs -L` a provedlo
porovnání, range, prs, log i sccslog celého repozitáře bez argumentu
souboru. Očekávaný přidaný řádek, revize a komentář byly zachovány.
Kompletní `make test-build` prošel. ELF závislosti CLI zůstávají pcre2,
zlib, libcrypto a libc, bez GUI či staré kryptografie. Místní povinný běh
ASan/UBSan+LSan skončil omezením ptrace hostitele, žádná kontrola se
nevypnula. Hostovaná přísná kvalifikace stále není uzavřena.

## CI #53 – životnost voleb běžných příkazů

Všechny čtyři přísné archivy běhu 53323406152 přesného integrovaného
commitu `76f0544660110ff4500aba3d4c5a6cc1dc459ddb` a stromu
`50190a5e92d73cd74a73497fd76592810234906c` odpovídají publikovaným
SHA-256. Běžná kvalifikace 3/3 prošla. Přísná zůstává otevřená: 240 PASS,
98 FAIL, 23 PARTIAL, 16 SKIP, pět NO_ASSERTIONS (382, žádný chybějící),
proti 236/103/22/16/5 v CI #52. Je 1 252 skutečných procesových hlášení
LeakSanitizeru (dříve 1 265), jedno infrastrukturní hlášení a žádný další
ASan report. Dříve opravené alokace revize, rodičů a komentářů se už
nevyskytují. Jde o procesová hlášení, nikoliv počty samostatných chyb.

Čtyři zbývající hlášení obsahují dočasný vlastněný argument příkazu grep,
devět vlastní alokaci objektu voleb příkazu names. Grep uvolní vlastněná
revizi a rozsah před existujícími předběžnými ukončeními, při zachování
všech diagnostik a návratových kódů. Synchronní names používá nulovaný
lokální objekt voleb, jehož adresa neopouští volání; vlastněné podřízené
zdroje mají stávající úklid a rollback. Výběr, přejmenování, autorizace
ani pravidla výstupu se nemění.

Skutečné nativní CLI s libcrypto se před úpravou i po ní sestavilo
s ověřeným LZ4 1.11.1. Deset běžných lokálních scénářů (šest grep včetně
revize, opakované revize/rozsahu, anotace, stavu bez shody, čtyři names
s list/verbose/quiet) zachovalo bajt po bajtu 30 záznamů výstupu,
diagnostiky a návratových kódů; oba pracovní soubory zůstaly nezměněny.
Oba upravené produkční objekty byly sestaveny i s UBSan, propojeny se
skutečným CLI a ověřeny odkazy na obsluhu UBSan; stejné scénáře a výstupy
prošly. Existující produkční fixture vlastnictví argumentů prošla normálně
i s UBSan; `make test-build` prošel (210 PASS záznamů). Nové běžné CLI
aserty jsou v `t.grep` a `t.names`; úplná hostovaná kvalifikace je stále
nutná. Přísné kontroly ASan/UBSan a LeakSanitizer zůstávají beze změny.
Není použita externí komunikace ani poškozený repozitář.
