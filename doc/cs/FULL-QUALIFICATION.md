# Úplná kvalifikace BitKeeperu

Tento plán se vztahuje k integrovanému vývojovému kandidátovi, nikoli
automaticky ke stabilnímu masteru. [Původní postup testování](TESTING.md)
a historické výsledky zůstávají platné pouze pro uvedené commity.

## Matice existujícího CI

Inventář [workflow a variant](../../packaging/qualification/workflow-matrix.tsv)
obsahuje 22 definic workflow a 88 instancí jobů po rozbalení matic,
z toho 87 kandidátních a jednu historickou referenci. Nejde o počet úspěšných
testů ani o počet jobů spuštěných při obyčejném pushi/PR.

| Oblast | Workflow | Počet variant |
| --- | --- | ---: |
| Linux/FreeBSD nativní, balíčky, privátní závislosti | build-deps | 12 |
| FreeBSD cross-build a spuštění CLI/GUI | cross-freebsd | 3 |
| Linux ARM64 cross-build a spuštění | cross-linux | 3 |
| FreeBSD 15.2 nativní libcrypto | native-libcrypto-freebsd | 1 |
| Celá historická CLI sada, in-tree a oddělené objekty | regressions | 2 |
| Integrovaná nativní kvalifikace CLI, GUI a ASan/UBSan | integrated-qualification | 4 |
| Historická referenční verze, nikoli kandidát | regression-baseline | 1 |
| Reprodukovatelnost, oddělené objekty | reproducibility | 4 |
| Arch Linux | arch-package | 1 |
| Alpine, Gentoo vstupy a nativní zkouška | community-recipes | 4 |
| Alpine a Gentoo výchozí GUI | alpine-gui, gentoo-gui | 2 |
| Fedora, openSUSE, AlmaLinux | rpm-packages | 4 |
| Debian 13, Ubuntu 24.04 a 26.04 výchozí GUI | ubuntu-packages | 3 |
| Debian 13 a Ubuntu 24.04 a 26.04 pouze CLI | debian-nogui | 3 |
| Alpine, Arch a Gentoo pouze CLI | alpine-nogui, arch-nogui, gentoo-nogui | 3 |
| Fedora, openSUSE a AlmaLinux pouze CLI | rpm-nogui | 4 |
| Manifest vydání | release-manifest | 1 |
| Inventář Windows | windows-inventory | 1 |
| Windows CLI, GUI, balíčky, Tcl/Tk, architektury a podpisová zkouška | windows-toolchain | 32 |

Některá workflow mají filtry cest, větví nebo zvláštní ruční trigger;
přeskočený job není důkaz kvalifikace. Windows inventář má vlastní
opt-in větev `tests/bitkeeper-windows-inventory-*`; kontroluje skutečný
checkout/tree a přesný inventář sledovaných EXE/DLL (aktuálně čtyři
soubory, nikoli pevně zakódovaný počet). Plná Windows matice má oddělený
opt-in `tests/bitkeeper-windows-qualification-*`, který vybírá také
pět podmíněných předpokladů. Původní triggery zůstávají. Tyto nové
triggery byly zkontrolovány staticky, nebyly spuštěny. Při úplné kvalifikaci ověřit, že předepsaný kandidát, nikoli
náhodný jiný checkout, opravdu prošel všemi relevantními variantami.
Historická reference má vlastní SHA a nesmí se započítat jako kandidát.
Změny matic vyžadují aktualizaci inventáře. Kontrola zdrojového inventáře `sh scripts/test-workflow-inventory.sh`
porovnává přesný SHA-256 všech 22 YAML definic i tabulky variant
s revidovaným `workflow-source.tsv`; změněný, přidaný či chybějící
soubor vyžaduje novou kontrolu skutečných matic. Aktuální tabulka obsahuje
88 variant; kontrola inventáře ověřuje její otisk.
Kontrola otisků nevyhodnocuje události a neprokazuje, že joby proběhly.
Výchozí GUI balíčky vyžadují systémové Tcl a Tk (nikoli alternativní či
CLI-only závislost); vlastní runtime se nepřibaluje. Nativní zkouška
instaluje skutečný balíček, v Xvfb provede práci s lokálním repozitářem
přes Diff/Check In Tool a ověří odinstalaci. Výsledky tří distribucí se
vykazují samostatně.

Zdrojové vstupy Arch, RPM, Debian, Alpine a Gentoo používají společnou
kontrolu skutečné kopie archivu před přípravou balíčku. Ověřuje
neporušený gzip, úspěšný výpis tar, jediný výskyt obou záznamů
.bk-source-revision a .bk-source-epoch i jejich přesný obsah včetně
ukončení řádku. Původní porovnání v substituci příkazu tolerovalo
chybějící či nadbytečný koncový newline. Dva platné a jedenáct
odmítnutých lokálních případů i existující historický archiv prošly
očekávanou kontrolou; nejde o podpis nebo prokázání původu celého
obsahu a neprovedl se build BitKeeperu.

Debian binární builder ověřuje čerstvý výstup, skutečné pole Package,
Version (včetně epochy) a Architecture přes dpkg-deb a čitelnost
archivu. Vyžaduje odpovídající neprázdné .changes a .buildinfo;
jejich podpisy a vnitřní checksumy tím nejsou ověřeny.
Samostatný offline test používá skutečné malé testovací deb
balíčky bez BitKeeperu; jeho úspěch nenahrazuje reálný build.

### Výběr události pro danou kvalifikaci

| Workflow | Událost či ref k ověření před spuštěním |
| --- | --- |
| build-deps, cross-freebsd, cross-linux, regressions, reproducibility | existující PR, nebo build/deps pouze pokud odpovídá přesnému kandidátu |
| integrated-qualification | samostatná větev `tests/bitkeeper-integrated-qualification-*`, čtyři varianty nad přesným checkoutem |
| community-recipes, release-manifest | existující PR / ruční výběr kandidátního ref, ověřit skutečný checkout |
| arch-package, rpm-packages | PR s odpovídajícím filtrem cest, nebo dostupné ruční spuštění přesného kandidátního ref |
| ubuntu-packages | samostatná opt-in větev `tests/bitkeeper-debian-gui-*`; Debian 13 a Ubuntu 24.04/26.04, GUI profil |
| windows-inventory | samostatná výše uvedená opt-in větev |
| windows-toolchain | samostatná výše uvedená opt-in větev; ověřit prerequisites a rozsah před spuštěním |
| native-libcrypto-freebsd | již existující opt-in `tests/bitkeeper-libcrypto-freebsd-*`; nezačínat dříve blokovaný instalační/testovací krok |
| regression-baseline | historická reference, nikoli kandidátní evidence |

Ruční spuštění nemůže nahradit chybějící definici workflow v hlavní
větvi. PR může checkoutovat syntetický merge commit; skutečné SHA a tree
musí odpovídat ověřovanému kandidátu, jinak je výsledek samostatná
kvalifikace. Žádné automatické hromadné spouštění; další běhy musí mít
předem prověřený rozsah a nesmějí opakovat dříve blokované operace.

## Požadované pokrytí a důkazy

| Skupina | Ověřit | Důkaz |
| --- | --- | --- |
| QA-01 Build | Přímý build, oddělené objekty, čisté zdroje, systémové/privátní závislosti, CLI bez GUI | skutečný linker, konfigurace, inventář knihoven |
| QA-02 Historické CLI | všech 382 aktuálních souborů t.* v obou layoutech; nezaměňovat počet skriptů za počet assertions | soubory OUT.t.*, případně BAD.t.*, regression-evidence.tsv |
| QA-03 GUI | 29 aktuálních g.*; stávající Linux CI přímo spouští g.wish, ostatní prověřit podle platformy a způsobu ovládání | konkrétní scénáře, výstup testu, ne pouze startup okna |
| QA-04 Kompatibilita | 7.3.3 a nové klony, změny, větve, merge, nested, BAM, čtení historie a běžné lokální přenosy | nezměněné klíče a revize, přesný obsah, bk check |
| QA-05 Instalace | systémová i přibalená knihovna, přesun dvakrát, CLI/GUI po instalaci, odinstalace | skutečný instalovaný binární soubor, kontrola dat, Tcl/Tk runtime |
| QA-06 Windows | AMD64/i686/ARM64, Setup a Portable, externí a přibalené Tcl/Tk | nativní spuštění, čistý desktop jako samostatný důkaz, ne hosted preview |
| QA-07 Platformy | Debian, Ubuntu, FreeBSD >=15.2-RELEASE, ARM64, RPM, Arch, Alpine, Gentoo; další BSD a macOS samostatně | skutečné OS/toolchain a běh na cíli; nepovažovat cross-link za native run |
| QA-08 Obranná kvalifikace | běžná regresní data pod ASan/UBSan, metadata hardeningu na příslušném OS, souborová oprávnění a inventář závislostí | zapnutý sanitizer + provedené běžné scénáře, skutečné artefakty; ne pouze build flag |
| QA-09 Transport | běžný lokální clone/pull/push, lokální testovací HTTP a SSH pouze v izolovaném prostředí | očekávaný výstup a shodný obsah; žádné externí cíle ani skutečné přihlašovací údaje |
| QA-10 Balíčky | manifest, kontrolní součty, licence, opakovaný build a instalace | původní artefakty, checksumy, skutečné instalační logy |

QA-03 mimo g.wish, úplná sanitizer kvalifikace, HTTP, čistý Windows desktop,
NetBSD/OpenBSD/macOS, kompatibilita všech historických operací a plný
native release na dalších platformách jsou **samostatné nepokryté či
neúplně ověřené oblasti**. Matice jejich průchod nedokazuje. Bezpečnostní
kontroly jsou obranná kvalifikace běžného provozu, nikoliv penetrační test.

## Kontrola skutečné vykonané CLI sady

Před existujícím izolovaným během založit jedinečný záznam kvalifikace
v prázdném výstupním adresáři (CI jej vytváří před spuštěním testů):

```sh
checkout=$(git rev-parse HEAD)
tree=$(git rev-parse 'HEAD^{tree}')
tclsh scripts/check-regression-evidence.tcl --begin src/t src/t/output \
  "$receipt" "$run" "$attempt" "$checkout" "$tree" in-tree
# Po úspěšném běhu existující sady:
tclsh scripts/check-regression-evidence.tcl --check src/t src/t/output \
  "$receipt" "$run" "$attempt" "$checkout" "$tree" in-tree > regression-evidence.tsv
```

U oddělených objektů se druhý argument vztahuje k reálnému output
adresáři objektového stromu a layout je object. Run a attempt jsou
identifikátory běhu/pokusu CI; checkout i tree pocházejí ze skutečného
checkoutu, nikoli pouze z metadat PR. Záznam musí být nový, výstupy
před během nesmějí existovat, po běhu se kontroluje jejich čas a přesný
marker .OK dle původního harnessu. Receipt i výsledky se archivují.
Skript musí najít přesně očekávané testy,
úspěšný koncový marker a nezaměnit chybějící, staré nebo neúplné logy
za PASS. Výsledky PARTIAL, SKIP a NO_ASSERTIONS se evidují odděleně;
vhodnost každé výjimky je třeba vyhodnotit pro platformu. FAIL/MISSING
vrací chybu. Samotný úspěch kontroly evidence neznamená nulové skipy.
Verze 2 záznamu ukládá už před během přesný inventář názvů t.* a
SHA-256 skutečných vstupů testů, společného harnessu a kopírovaných
fixture souborů (včetně vnořených). Po běhu se nesmí změnit obsah
ani seznam. U objektového layoutu se samostatně kontroluje shodná
kopie vedle skutečného output. Změnu stejné délky/mtime, odebraný
test, odlišnou kopii, přesměrovaný log či prázdnou sadu nelze
zaměnit za platný výsledek. Starý formát receipt vyžaduje nový běh.
Jde o kontrolu lokální evidence, nikoli podpis, nepřetržité
sledování vstupů ani doklad jejich skutečného vykonání.
Počet není pevně zakódován; aktuální statický inventář zachytil
382 názvů CLI testů a 490 skutečných kopírovaných vstupů.

## Kvalifikační evidence celé matice

Po ověření skutečných vzdálených logů lze sestavit TSV s následující
hlavičkou (oddělovač tabulátor):

```text
workflow	job	variant	status	checkout	run_id	job_id	evidence
```

Stav je PASS, FAIL, SKIP, CANCELLED nebo NOT_RUN. Pro provedené nebo
ukončené joby se zaznamená přesný checkout, jedinečná dvojice run/job
a konkrétní odkaz na log či artefakt. Nepřítomné řádky se počítají jako
NOT_RUN. Kontrola nepřijme duplicitu, jiný kandidátní commit ani variantu
mimo inventář:

```sh
tclsh scripts/check-workflow-evidence.tcl \
  packaging/qualification/workflow-matrix.tsv "$candidate_sha" evidence.tsv
```

Návratový kód nula potvrzuje pouze úplnost zaznamenaných kandidátních
stavů PASS. Není nezávislým důkazem pravdivosti ručně vyplněného TSV;
logy, artefakty a skutečné verze OS se musí ověřit zvlášť. Historická
reference se do kandidátního součtu nezapočítává.

## Přímé systémové knihovny: výchozí a libcrypto

Po sestavení obou Linux variant se metadata ELF porovnávají samostatně,
bez spuštění programu a bez instalace:

```sh
sh scripts/check-provider-needed.sh readelf "$default_bk" "$libcrypto_bk" > provider-needed.tsv
```

Referenční sestavení pochází z revize před migrací. Nové sestavení musí
přidat pouze systémovou libcrypto. Ze seznamu přímých závislostí mohou
zmizet jen LibTomCrypt a LibTomMath. Kandidát nesmí přímo vyžadovat ani
jednu z těchto knihoven ani libssl. Kompatibilitu historie a předávání
RANDSEED ověřují samostatné testy.

## Samostatné ověření manifestu vydání

Manifest vydání lze ověřit i mimo zdrojový checkout pomocí
`sh scripts/verify-release-manifest.sh release.tsv EXPECTED_FULL_SHA FILE ...`.
Kontrolují se všechny explicitně předané soubory, jejich velikosti, SHA-256
a shodná očekávaná revize; žádný balíček se nerozbaluje ani nespouští.
Chybějící či další artefakt nebo neodpovídající obsah je neúspěch.
Manifest musí pocházet z důvěryhodného zdroje, není sám o sobě podpisem.

## Pořadí a rozhodnutí o stabilitě

1. Připravit přesný integrovaný commit a tree; porovnat s aktuálním masterem.
2. Lokální, čistě metadatové a běžné nezávislé testy bez externí komunikace.
3. Postupně ověřit odpovídající workflow, bez opakování zelených jobů a bez
   zahlcení fronty. Bezpečnostní / HTTP testy jen na izolovaném lokálním
   testovacím prostředí. Neopakovat dříve blokované operace.
4. Pro každý job uložit identifikátor run/job, checkout, verzi OS včetně
   FreeBSD kernel/userland, konfiguraci, počty skutečných assertions, důvody
   výjimek a odkazy/otisky artefaktů. Cancelled, missing a skipped nejsou PASS.
5. Úplný úspěch povinných oblastí a aktuálního tree je podmínka pro stable
   větev a synchronizaci masteru bez force-push. Neúplný běh zůstává kandidát.

Stav tohoto dokumentu: příprava a lokální ověření mechanismu evidence;
není záznamem provedení celé matice.

### Kontrola hosta FreeBSD před testem

Přímé vstupy `test-build`, `test-regression` (oba typy stromu) a
nativní FreeBSD balení kontrolují host před sestavením nebo spuštěním
testu. FreeBSD VM kroky vyžadují skutečný FreeBSD host; nestačí text
verze získaný z neúspěšného příkazu. Offline `test-freebsd-release.sh`
obsahuje i model odmítnutí selhávajících příkazů a nepodporované verze
v inertních stromech Make bez spuštění BitKeeperu. Tento model neověřuje
nativní FreeBSD 15.2-RELEASE ani skutečný průchod balení/regrese.

### Integrovaná kvalifikace přesného kandidáta (30. 12. 2026)

Kandidát #338 `1a6bd47bc327a16e5d979f9df833bc44cab0a5ea` obsahoval
v historii všech 101 právě otevřených PR. Pro každý byl ověřen přesný
head; starší část historie ověřena vzdáleným porovnáním commitů.
Nejde o důkaz úspěšných testů ani automatické uzavření PR.

Nová nativní úloha Ubuntu 24.04 vybírá přesný checkout ve čtyřech
variantách: CLI in-tree, CLI s oddělenými objekty, všechna skutečná
`g.*` v samostatných Xvfb a úplná CLI sada s ASan/UBSan. Poslední
vyžaduje skutečné importy obou sanitizerů, libcrypto, PIE, NX, plné RELRO
a referenci ochrany zásobníku. Kontrola GUI eviduje každý skutečný
skript, jeho návratový kód, kladné aserce, přeskočení a koncový marker.
Stavy PARTIAL, SKIP či NO_ASSERTIONS se nesmí vydávat za splněnou variantu.

Testovací procesy běží pod novým nevýsadním uživatelem v samostatném
síťovém prostoru s pouze loopback rozhraním a bez výchozí trasy; lokální
SSH používá jen dočasný testovací klíč. Pokud izolace nevznikne, úloha
nesmí pokračovat na hostitelské síti. Staré verze 6.0 a 7.1 se při
`BK_NONET=YES` bez již přítomného referenčního programu nestahují; tato
omezení se evidují jako nepokryté případy. Žádné skutečné přihlašovací
údaje, externí testovací servery či publikace balíčků. Kvalifikace ostatních
OS a všech variant vydání zůstává samostatná; tento běh není automatický
souhlas s přesunem masteru.

Navazující opravy: CRC32C načítá bloky přes kopii pevné šířky bez změny
polynomu ani pořadí bajtů. Nativní zkouška ověřuje 12 384 běžných kombinací
posunů, délek a počátečních hodnot včetně dělených aktualizací a UBSan.
Regresní pomocník popen/system ověřuje i platnou dlouhou privátní cestu k shellu.
Test archivace tagů využívá `File.exist?`, kvalifikační běh zahrnuje Ruby a
uchovává výstup neúspěšného testu. Výsledek nové CI kvalifikace zatím není znám.

[CI #6](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52733161760)
prošlo v obou CLI variantách (321 PASS, 40 PARTIAL, 16 SKIP, 5 NO_ASSERTIONS,
bez FAIL/MISSING) i v GUI (28 PASS, jedno platformní přeskočení).
Instrumentovaná CLI varianta prošla přes CRC32C, ale UBSan odhalil
nedefinovaný posun znaménkového celého čísla při růstu struktury DATA.
Kapacitní hranice 2 GiB a 3 GiB používají neznaménkové literály, původní
pravidla růstu jsou zachována. Nativní zkouška ověřuje 21 kapacit bez
alokace gigabajtů, opakovaný resize a skutečné běžné připojení dat přes
hranici růstu. Běží normálně i s UBSan, bez vypínání instrumentace.
Instrumentovaná sada i částečné či nepokryté případy stále čekají na
skutečné ověření.

[CI #7](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52743119707)
prošlo ve třech běžných variantách. Instrumentovaná varianta odhalila
kopírování prázdných dat a zbytečnou dočasnou alokaci při nastavení BK_TMP.
Prázdné připojení stále zajistí koncovou nulu; nastavení prostředí nyní
používá přímo existující správu kopií safe_putenv. Ověření nové kvalifikace
zatím čeká; sanitizer zůstává zapnutý.

[CI #8](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52751970283)
opět prošlo oběma běžnými variantami CLI a GUI. Instrumentovaný běh
upozornil na kopii prázdné interní vyrovnávací paměti při prvním fread
při běžném vytvoření repozitáře. Čtecí smyčka přeskakuje kopii nulové
délky a zachovává sémantiku čtení i neúplných položek při EOF. Hostitelská
zkouška skutečného fread s deterministickým doplňováním dat ověřuje
první čtení, navazující čtení a částečný EOF normálně i s UBSan.
Byly opraveny i úniky alokací testovacích funkcí shell-split a pipeline,
seznamu PID, cesty a výsledku scat, argumentů grep a kopírované cesty
rozšíření. Další úniky včetně životního cyklu fast-import zůstávají
předmětem kvalifikace; instrumentace ani hlášení úniků nejsou vypnuty.

Volba shellu nyní vrací vlastněnou kopii cesty jednotně pro konfiguraci,
vyhledání v PATH i výchozí cestu. Běžné příkazy cestu uvolňují po existující
operaci potomka nebo při odmítnutí počtu argumentů. Obranná hostitelská
zkouška skutečné volby kontroluje nezávislé kopie, prioritu a výchozí cestu
pomocí inertních testovacích dat, bez spouštění shellu.

[CI #9](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52763120788)
prošlo v obou běžných variantách CLI a GUI. Instrumentace odhalila čtení
32bitových hodnot haldy na nezarovnaných bajtových pozicích, znaménkový
posun exponentu v hlavičce pole a neuvolněný seznam řádků souboru s porty.
Čtení na x86 používá kopii pevné délky, hlavička pole neznaménkovou
aritmetiku a seznam se uvolní po dosavadním použití. Formát, síťová politika
ani nastavení sanitizeru se nemění. Hostitelské zkoušky používají skutečné
operace haldy a pole, včetně všech reprezentovatelných exponentů bez
velkých alokací. Další zaznamenané úniky včetně fast-import zbývá ověřit.

Instrumentovaný běh 10 prošel kontrolami nativního sestavení a odstranil dříve pozorované chyby UBSan. LeakSanitizer stále hlásil neuvolněné prostředky z běžného založení repozitáře, commitu a ukončení služby. Následující kandidát uvolňuje uložené argumenty při nenested commitu, dočasnou konfigurační databázi a cesty služby; úplný instrumentovaný běh zůstává povinný.

Integrovaný běh 11 dokončil instrumentované sestavení a kontroly ELF, ale
regresní úloha dosáhla limitu 120 minut a výsledky nebyly vyexportovány.
Další kvalifikace dělí úplný seznam CLI testů do čtyř nezávislých,
nepřekrývajících se částí. Každá ověřuje stejný kontrolní součet vstupů a
vlastní výběr; všechny čtyři jsou povinné. CLI regrese mají samostatný
90minutový limit, aby zbyl čas na kontrolu a export i neúplných výsledků.
Průběžné počty souborů nejsou důkazem úspěchu. Požadavky na sanitizéry,
izolaci a pokrytí testů zůstávají beze změny.

Dokončené instrumentované části CI #12 odhalily další neuvolněné běžné
objekty při kontrole repozitáře bez změny idcache, průchodu seznamu
změněných komponent, práci s dočasným názvem SCCS, uloženým pracovním
adresářem a evidencí prostředí triggerů. Uvolnění probíhá po posledním
použití; běžný zápis cache, stávající chybové větve ani chování triggerů
se nemění. Test skutečných pomocných funkcí evidence používá lokální
kopírující adaptér prostředí a běžné hodnoty bez spuštění triggerů.
Běžné testy a UBSan prošly v sh, dash a bash; lokální LeakSanitizer
nemohl běžet kvůli omezení hostitele. Hostované CI výslovně zachovává
ASan, UBSan a detekci úniků. Zbývající paměťové chyby a neúplný běh
s časovým limitem nejsou úspěšnou kvalifikací.

Dokončené instrumentované části CI #16 stále hlásily úniky alokací. Pomocná
funkce komprese symetrického rozdílu neuvolňovala vlastní dočasný seznam
seriálů po jeho zkopírování. Oprava ho uvolní, ale zachovává seznam duplicit
vlastněný volajícím a výsledek grafu. Další uvolnění se týká dočasných
vektorů revizí, nepřebraných symbolů, evidence gone, deskriptorů logu,
názvu PID souboru, který je převzat z argumentů, cesty komponenty po
formátování a dočasného příkazového řetězce BAM po vytvoření roury.
Chování příkazů, protokol, zamykání a nastavení sanitizérů se nemění.
Regresní zkouška skutečné funkce ověřuje i opakované komprese, shodný
výstup a zachování seznamu volajícího. Úplná instrumentovaná kvalifikace
stále zůstává povinná.

V dokončené části 0 CI #17 se snížil počet opakovaných hlášení alokací přes
`_growArray_int` z 49 na 15 a zkouška komprese grafu prošla i pod ASan/UBSan.
Další kandidát uvolňuje mapu autorů a nahrazené hodnoty voleb exportu,
nepotřebnou opakující se hlavičku konsolidovaného logu a dočasné řetězce
či záznamy repozitáře po jejich posledním použití. Zkouška skutečné funkce
ověřuje hranici 80/81 B, opakované hlavičky, zachování komentářů a nulové
nevyřízené alokace při 64 opakováních. Jde o izolovaná běžná data bez síťové
komunikace. Protokol, směrování spojení ani pravidla sanitizeru se nemění.
Plná kvalifikace stále zůstává povinná.

V dokončených částech CI #18 zůstala hlášení pro vlastnictví URL a
seznamu klíčů BAM a názvů dočasných souborů při rclone, cset a port/pull.
Oprava uvolní vlastněné URL a seznam při stávajících návratech po
přidělení; dočasné názvy se uvolní po původním unlink. Nemění se
přístupová pravidla, zámky, protokol, příkazy ani návratové kódy.
Samostatný test skutečné funkce s neaktivními adaptéry ověří osm
běžných výsledků po 16 opakováních (128 případů), bez spouštění
síťových či repozitářových operací. Původní verze neprojde kontrolou
vlastnictví; opravu musí znovu potvrdit plná instrumentovaná sada.

Dokončené instrumentované části CI #19 stále hlásí neuvolněné řetězce
revizí při běžné práci se syntetickým pfile, seznamy konfliktních souborů
a seznamy komentářů. Vlastněné revize se uvolní před existující cestou
s pomocným pfile, při selhání dočasného názvu a při opuštění smyčky delta.
Seznamy se uvolní po posledním použití při zachování původního chování.
Test skutečných funkcí čištění a uvolnění pfile používá neaktivní
adaptéry a ověří 224 běžných případů včetně režimu pouze kontroly.
Kontrola alokací původního zdroje selže; běžné běhy a UBSan projdou.
Plná instrumentovaná kvalifikace zůstává povinná.

Dokončené části CI #20 stále hlásí běžné neuvolněné alokace při
slučování a rozložení databáze. Volby merge mají životnost jediného
volání; u hash merge se uvolní všechny tři vstupní hashe i při selhání
otevření následujícího vstupu. V dbexplode se ve společném úklidu
zavře načtená databáze a uvolní vytvořený název výstupního adresáře;
předaný název zůstává nevlastněný. Po posledním vykreslení diff merge
se uvolní seznamy názvů algoritmů a dynamicky rozdělené regiony, nikoli
úvodní region na zásobníku ani nevlastněné názvy algoritmů.
Test skutečné zdrojové logiky s neaktivními adaptéry pokrývá 224
běžných případů a kontroluje původní výsledky a životnost struktur.
Původní dbexplode neprojde kontrolou vlastnictví; normální a UBSan
běhy po opravě projdou. Plná instrumentovaná sada zůstává povinná.

Dokončené části CI #21 stále hlásí neuvolněné vektory argumentů zpráv,
mapy revizí, seznamy sloučených changesetů a pole bisect. Uvolnění proběhne
po stávajícím posledním použití, včetně společného úklidu bisect; nevlastněné
argumenty zprávy se neuvolňují. Nemění se příkazy, výstup, operace nad
repozitářem, zámky ani návratové kódy. Test skutečné logiky zpráv a map
s neaktivními adaptéry pokrývá 160 běžných případů bez síťových či
repozitářových operací; běžný režim a UBSan prošly. Plná instrumentovaná
kvalifikace zůstává povinná.

CI #22 stále hlásí běžné neuvolněné volby exportu, řetězce revizí
a rozsahů grep a hash deduplikace statistik heapu. Struktura voleb
exportu náleží jedinému volání; patch i běžný export sdílejí úklid
vektorů a nevlastněné aliasy zůstávají zachovány. Grep uvolní nahrazené
řetězce i zbývající volby na stávajících výsledkových cestách.
Statistiky uvolní lokální hash po posledním použití. Příkazy, filtrování,
výstup, zamykání ani návratové kódy se nemění. Test skutečné funkce grep
pokrývá 224 běžných případů s neaktivními adaptéry; původní kontrola
vlastnictví selže, běžné a UBSan běhy po opravě projdou. Plná
instrumentovaná kvalifikace zůstává povinná.

CI #23 hlásí běžnou neuvolněnou 128bajtovou pomocnou alokaci shellSplit
při sestavování pipeline pro undo. Při zvětšení bufferu se nyní uvolní
nahrazený buffer až po zkopírování obsahu a obnovení pozice zápisu.
Výsledné tokeny ani chování příkazů se nemění. Test skutečné funkce
ověřuje 480 běžných případů dlouhých a uvozených ASCII tokenů bez
spouštění procesů; původní kontrola vlastnictví selže, běžné a UBSan
běhy po opravě projdou. Produkční překladová jednotka se sestaví.
Plná instrumentovaná kvalifikace zůstává povinná.

CI #24 hlásí neuvolněnou sedmibajtovou alokaci při běžném `get -Gsubdir`
(`t.get`, `get_main`). Původní argument `-G` vlastní argv a pro adresář
výstupu se nyní pouze vypůjčí, nezávisle na opakovaně používaném bufferu
jména souboru. Poslední volba, výběr adresáře, výstup a návratové kódy
zůstávají zachovány. Kontrola skutečných úseků kódu pokrývá 256 běžných
případů; původní kontrola vlastnictví selže, běžné a UBSan běhy po opravě
projdou a produkční `get.c` se přeloží. Původní nativní případy `t.get`
zůstávají, doplněna je oddělená a opakovaná volba `-G`. Plná kvalifikace
zůstává povinná; úplný lokální build nemohl proběhnout bez hlaviček LZ4.


CI #25: běžné CLI/GUI úlohy prošly 3/3, instrumentované části zatím
126 PASS, 9 PARTIAL, 16 SKIP, 5 NO_ASSERTIONS, 224 FAIL a 2 MISSING.
Opakovaná hlášení ASan ukazují na společnou rutinu práce s cestou
pracovního souboru SCCS. Ověření hranic komponenty musí předcházet práci
s ukazateli, pevnou dočasnou kopii cesty nahrazuje kopie pouze při
skutečném převodu. Stejná pravidla platí pro sousední převody názvů SCCS.
Nativní izolované zkoušky běžných cest, vnořených adresářů a fyzického i
odvozeného pfile prošly běžně i s UBSan; úplné ASan/LSan i CI zůstávají
povinné.

CI #26 (e3a40559) dokončila běžné CLI/GUI 3/3. Čtyři instrumentované
části z 382 vybraných testů vykázaly 190 PASS, 14 PARTIAL, 16 SKIP,
4 NO_ASSERTIONS, 156 FAIL a 2 MISSING, tedy o 64 plných úspěchů více
než CI #25. Zkouška SCCS cest prošla s ASan/UBSan ve všech čtyřech
částech. Zbývající hlášení ASan se týká čtení před začátkem prázdného
názvu; tři běžné kontroly datumu hlásí přetečení při rozpoznávání revize.
Celková kvalifikace zatím neprošla.

Při hledání basename se nyní mez ověřuje před čtením předchozího
znaku; běžné cesty i koncové lomítko zachovávají význam. Rozpoznávání
revize kontroluje desetinné komponenty před zveřejněním výsledku, takže
platný dlouhý číselný datum nepřeteče a může ho zpracovat datový parser.
Neplatná revize se nepovažuje za přesnou shodu; přidání koncovky větve
je omezené velikostí bufferu. Izolovaná zkouška původních skutečných
funkcí reprodukuje původní UBSan chybu a po opravě prochází. Úklid resolve
nuluje uzavřené vlastněné záznamy, pokrývá chybové návraty a tag-only
případ; uvolňuje se i původní vlastněný pracovní adresář a spojovaný
řetězec revizí. Běžné a UBSan zkoušky skutečného kódu pro sh, dash a bash
prošly, pět produkčních překladových jednotek ELF64 se přeložilo se
stejnými počty varování jako původně. Úplný ASan/UBSan/LSan běh zůstává
povinný, žádná kontrola ani test nejsou vypnuty.

CI #27 (ef0a6a6c) znovu dokončila všechny tři běžné CLI/GUI úlohy. První
tři dokončené instrumentované části potvrdily 153 úplných úspěchů z 287
vybraných zkoušek; v ověřených archivech se již neobjevily předchozí chyby
prázdného názvu a přetečení při rozpoznávání data. Na čtvrtou část se čeká.
Další potvrzené výpisy alokací vedly k opravám vlastnictví argumentů `here`,
cest v `cp`, výsledku mapování klíče na cestu v `r2c`, seznamů klíčů uložených
jako hodnoty hash tabulky, seznamů tokenů po úklidu vnořených patchů
a dočasného výchozího PCRE2 vzoru v `diff_mem`.
Uvolňují se výhradně vlastní alokace, vypůjčené hodnoty i význam příkazů
zůstávají zachovány. Původní běžný scénář `here` selže, nová skutečná
hostitelská fixture prochází 64 cykly v běžném i UBSan režimu pod sh,
dash a bash. Šest produkčních ELF64 objektů se sestavilo se stejnými počty
varování. ASan/UBSan/LeakSanitizer v CI zůstávají povinné; neprohlašujeme
úplnou kvalifikaci ani změnu masteru.

Stejná regrese vlastnictví nyní ověřuje několik úspěšných transformací
souborů repozitáře i kontrolovanou chybu uprostřed posloupnosti.
`fixFiles` po dokončení uvolní každý SCCS soubor, původní chybová větev
uvolňuje právě aktuální soubor a DB/seznam. Dále ověřuje obě varianty
progress souhrnu takepatch, jehož formátovaný počet konfliktů se uvolní
hned po výstupu.
Lokální krok `bk names` v hostitelské regresi zastupuje neprovádějící
stub s přesnou kontrolou příkazu; kontrola návratových hodnot v
hostitelském kompilátoru s Fortify zůstává zapnutá.

### Navazující instrumentované CI 29 (2027-01-01)

Ověřené výsledky všech čtyř sad pro 96ffa3c: 219 z 382 testů prošlo
zcela (+18 proti CI 27), 20 částečně, 16 přeskočeno, pět bez kontrolních
tvrzení, 122 selhalo a žádný nechybí. Běžné CLI/GUI prošlo. Zbývající
alokace zahrnují identifikátory zámků v příkazu lock, databáze resolve
při dvou přímých nelokálních návratech a výstup počtu merge změn při
portu. Nyní je vlastnící kód uvolňuje až po posledním použití, i při
běžné chybě; čekání, identita a chování zámků se nemění. Testy skutečných
fragmentů ověřují normální i chybové cesty s inertními operacemi;
hostované ASan/UBSan a kontrola úniků zůstávají povinné. Kandidát zatím
nesplnil úplnou kvalifikaci.

### Navazující opravy po integrovaném CI 30 (1. ledna 2027)

Čtyři skutečné výstupy CI pro 9d0eae0 uvádějí 238 z 382 plně úspěšných
testů (o 19 více), 23 částečných, 16 přeskočených, pět bez kontrolních
bodů a 100 neúspěšných, žádný chybějící. Běžné CLI/GUI prošlo.
Metadata načtených stránkovaných oblastí se uvolňují mimo obsluhu
výpadku stránky. Uvolňují se také seznamy triggerů a revizí, text rozsahu
changesetů, paměťová databáze uniqdb a řetězce adresářů. Nemění se
stránkovaná data, provádění triggerů, síťové chování ani trvalý zápis
databáze. Regresní test používá skutečné úseky produkčního kódu ve
64 opakováních s neaktivními závislostmi; sanitizéry zůstávají povinné.
Úplná kvalifikace dosud neproběhla.

### Navazující oprava vlastnictví argumentů commitu

Při stávajících chybách validace příkazové řádky se uvolní uložené
argumenty a aliasy. Diagnostika i návratové hodnoty zůstávají stejné.
Dvě předčasná ukončení uzavřou také paměťový proud seznamu souborů.
Regresní test skutečných úseků kódu prochází 13 běžných cest ve 32
opakováních, včetně delegování na neaktivní náhradu komponenty.
Původní kód testem neprojde; nový prošel běžně i pod UBSan.
Integrované kontroly sanitizéry a kontrola úniků zůstávají povinné.

### Další běžná uvolnění po CI 31

První dva dokončené instrumentované bloky uvádějí 66/96 a 69/96 plně
úspěšných testů a 16 a 20 neúspěšných, další jsou částečné či přeskočené.
Zbývající dva bloky zde dosud nejsou započtené. V obou dokončených
blocích prošel předchozí test vlastnictví map a ukončení pod ASan/UBSan
včetně kontroly úniků. Navazující opravy uvolní dočasná pole cest při
chybě kontroly repozitáře, seznam vypůjčených argumentů partition,
řetězce polymap, zděděné a nahrazené indikátory postupu a seznamy undo
při stávajícím ukončení. Přerušený delta příkaz uvolní objekt SCCS.
Návratové hodnoty, rollback a výstupní chování se nemění. Test skutečných
úseků kódu prochází 64 opakováními normálně i pod UBSan; původní
partition a delta testy prokážou neuklizené alokace. Úplná kvalifikace čeká.

## Plošná instrumentace CI #33 – zachycení skrytých reportů

První dvě ze čtyř částí CI #33 s novým zachycením reportů podle testu a
PID prokázaly úniky alokací v běžných ukončovacích cestách. Samotné
`launch_wish` neuvolňovalo cestu interpretu při chybějícím displeji či
překročení počtu argumentů; `sort` při chybě argumentu, otevření souboru
nebo další pracovní alokace nedokončilo úklid. Opravujeme pouze vlastnictví
a zachováváme existující návratové stavy a běžné řazení. Nová lokální
regrese skutečných produkčních úseků používá pouze inertní lokální
fixture, bez displeje či skutečně spouštěného podprocesu. Původní kód
selhal (134), opravený prošel běžně i pod UBSan. Celá CI #33 ještě musí
prokázat výsledky všech čtyř částí; žádné reporty nejsou potlačeny.

Všechny čtyři části CI #33: celkem 382 testů, 211 plně úspěšných,
134 neúspěšných, 16 částečných, 16 přeskočených a 5 bez asercí.
Běžná kvalifikace CLI a GUI prošla ve všech třech úlohách. Přísnější
zachycení na úrovni jednotlivých testů není přímo srovnatelné se staršími
výsledky založenými pouze na stderr. Další oprava resolveru uvolní vlastněné
seznamy a databáze při stávajících předčasných návratech a skocích na úklid.
Stav vlastnictví zůstane platný i po skoku, chování a podmínky triggerů se
nemění. Test skutečných produkčních úseků prošel 256 scénáři běžně i pod
UBSan; původní kód selže. Plná instrumentace a kontrola úniků zůstávají
povinné.

## Srovnatelné výsledky CI #34

Archivy všech čtyř částí CI #33 a #34 byly ověřeny proti SHA-256 z GitHubu.
Klasifikace všech 382 testů je stejná (211 PASS, 134 FAIL, 16 PARTIAL,
16 SKIP, 5 NO_ASSERTIONS, nula MISSING); všechny tři běžné CLI/GUI úlohy
prošly. Počet reportů sanitizéru jednotlivých procesů klesl z 2 466 na
1 829 (25,8 %) a součet přímo uniklých objektů z 5 101 na 4 182 (18,0 %).
Jde o počty reportů a objektů, nikoli odlišných chyb. Skupiny alokací
sort a Wish vymizely; alokace s resolve_main v zásobníku klesly ze 419
na 170. Další opravy vlastnictví v pass4 a inicializaci check ověří
256 scénářů rollbacku a 416 scénářů check_main, všechny prošly normálně
i pod UBSan; testy původního kódu prokázaly selhání. Dřívější regresní
testy zůstaly úspěšné. Velkou zbývající skupinu check_main nelze bez
dalšího důkazu připsat stejným předčasným návratům. Úplná instrumentace
ASan/UBSan včetně kontroly úniků zůstává povinná.

## Srovnatelné výsledky CI #35

Archivy všech čtyř částí CI #34 a #35 byly ověřeny proti SHA-256 z GitHubu.
Ze 382 testů prošlo 214 (PASS), 129 FAIL, 18 PARTIAL, 16 SKIP a
5 NO_ASSERTIONS; žádný nechybí. Tři testy přešly z FAIL na PASS (cleanup,
partial_check, commit) a dva z FAIL na PARTIAL (heapfile, resolve-pass4).
Žádná klasifikace se nezhoršila. Všechny tři běžné CLI/GUI úlohy prošly.
Počet reportů procesů klesl z 1 829 na 1 806, přímo uniklé objekty
z 4 182 na 4 163; počet přímo uniklých bajtů se prakticky nezměnil
(1 272 233 na 1 272 398). Nejde o počty odlišných chyb. Přímo uniklé
objekty v pass4_apply zmizely (15 na nulu); resolve_main klesl ze 170
na 155. Velká skupina check_main zůstává, přesná výjimečná cesta ukončení
není prokázána.

Navazující běžné opravy resolveru drží vlastnictví options mimo rámec
stávajícího skoku na úklid, čímž odstraní další alokaci při předčasném
ukončení, a jednou uvolní vlastněný výpis adresáře pass2 a aktivní záznam
resolveru při návratu stávající úklidovou cestou. Návratové stavy, triggery,
rollback a zámky se nemění. Izolované kontroly skutečných produkčních úseků
prošly běžně i pod UBSan (320 scénářů resolve_main, 256 scénářů pass2 a
předchozí kontroly). Úplná instrumentovaná kvalifikace těchto dvou změn
čeká. Kontroly sanitizérů nejsou oslabeny.

## Srovnatelné výsledky CI #36 a izolovaná oprava ukončení resolveru

Archivy všech čtyř částí CI #35 a #36 odpovídají publikovaným SHA-256.
Všech 382 klasifikací, 2 020 asercí, 20 jednotlivých přeskočení a
16 známých neúspěchů zůstalo stejných: 214 PASS, 129 FAIL, 18 PARTIAL,
16 SKIP, 5 NO_ASSERTIONS a žádný chybějící test. Běžné CLI/GUI 3/3.
Reporty procesů klesly z 1 806 na 1 799, avšak přímo uniklé objekty
vzrostly ze 4 163 na 4 401 a nepřímo uniklé ze 14 263 na 14 948.
Jde o možnou regresi, nikoli důkaz odstranění všech úniků. Zmizelo 13
přímých alokací options před skokem. Párové alokace pass2 klesly z 59
na 58, přibyly ale reporty databází a navigace. Počty nejsou počty
odlišných chyb.

Běžná interaktivní volba ukončení resolveru obnoví checkout a ukončí
proces přímo mimo jeho stávající úklidový skok. Pouze u aktivního
vlastníka pass2 nyní uvolní vlastněné objekty po obnově a před původním
odemknutím a exit(1). Ostatní cesty ukončení ani obecný exit nebo obsluha
signálů se nemění. Izolovaná regrese skutečných produkčních úseků prošla
64 scénáři aktivního i jiného ukončení běžně i pod UBSan, včetně zachování
předchozích 320 resolve_main, 256 pass4, 256 pass2 a starších kontrol.
Původní kód selhal na kontrole vlastnictví. Další CI izoluje právě tuto
opravu; ostatní připravené změny čekají na srovnatelné výsledky.

### CI 37: řádné ukončení resolveru a následná oprava dotazů

Izolovaná oprava ukončení resolveru prošla v CI 37 (běh 53165047379).
Všechny tři běžné CLI/GUI úlohy uspěly, čtyři přísné stále neprošly.
Nezávisle byly ověřeny SHA-256 všech osmi porovnávaných ZIP artefaktů
CI 36 a 37. Z 382 testů prošlo 218 PASS, 125 FAIL, 18 PARTIAL,
16 SKIP a 5 NO_ASSERTIONS. Počet kontrol 2052, přeskočeno 20 a
známých selhání 16. Testy t.names, t.nested-break-me, t.nested-send
a t.resolve2 přešly z FAIL na PASS; zbývající řádky se nezměnily.

Výsledky sanitizéru obsahují 1773 PID souborů oproti 1799. Přímých
objektů je 4080 / 1262892 B, nepřímých 12983 / 8939883 B, oproti
4401 / 1294909 B a 14948 / 9891576 B. Skupina 57 případů vlastnictví
v resolveru/MDBM/navigaci se již neobjevuje; pass2 přímé objekty
182 na 41, nepřímé 1897 na 432. Jde o hlášené alokace, nikoli
počet jednotlivých chyb či zranitelností. Sanitizéry zůstávají zapnuté.

Navazující izolovaná oprava běžných dotazů log/prs a changes uvolňuje
jen parametry a dočasná data ve vlastnictví původního volajícího.
Přesné nekolidující změny byly přeneseny na opravenou větev resolveru.
Lokálně prošly skutečné hostitelské běžné i UBSan regresní kontroly
416 volání log/prs, 448 volání changes a dosavadní testy grep.
Nejde o potvrzení celé přísné sady či vydání; celek ověří další CI.

### CI 38: čištění běžných dotazů a lokální volby abort

Přesné integrované CI 38 (53178299102) splnilo všechny tři běžné
CLI/GUI úlohy, čtyři přísné stále neprošly. Ověřeno SHA-256 všech
osmi ZIP artefaktů CI 37/38. Z 382 testů prošlo 220 PASS (+2),
122 FAIL (-3), 19 PARTIAL (+1), 16 SKIP a 5 NO_ASSERTIONS.
Zaznamenané kontroly 2052 → 2421, 20 přeskočení a 18 známých selhání.
t.att a t.prs přešly FAIL → PASS, t.changes2 FAIL → PARTIAL;
ostatní řádky se nezměnily. Počet PID hlášení sanitizéru 1773 → 1686,
přímé objekty 4080 → 3997 a nepřímé 12983 → 12847. U log_main
přímé/nepřímé objekty 63/26 → 6/4, u changes_main 39/120 → 5/3.
Jde o hlášené alokace, nikoli počet jednotlivých chyb.

Zbývající alokace běžného příkazu abort byla 23krát hlášena
u alokace jeho tří příznaků. Skutečná kontrola kořene balíčku
bk_nested2root může skončit před běžným uvolněním příkazu.
Příznaky jsou nově automatické a nulově inicializované, synchronní
operace dostává jejich vypůjčenou adresu. Zámky, stav příkazu
ani skutečné lokální či vzdálené operace se nemění. Izolovaný
test skutečného vstupu a kontroly kořene nepoužívá mazání souborů
ani síť: 128 běžných volání pokrývá chybějící kořen, tichý
chybějící RESYNC, odmítnutí a inertní předání parametrů. Původní
kód selhal na kontrole vlastnictví, oprava uspěla normálně i pod
UBSan. Stále je nutné úplné CI, nejde o připravené vydání.

### Navazující oprava: vlastnictví cesty komponenty v changes

Hlášení CI 38 obsahuje čtyři přímé objekty alokované funkcí
`key2path` při běžné kontrole výluky komponenty v `cset()`.
Parser vrací vlastněnou cestu a `match_globs` vypůjčený vzor;
původní výraz cestu ztrácel bez ohledu na výsledek shody. Cesta
se nyní uvolní ihned po nezměněné kontrole výluky, před pokračováním
nebo rekurzí. Výsledek filtru, pravidla rekurze ani životnost
databáze se nemění.

Izolovaný hostitelský test používá skutečný filtr komponenty,
`isKey`, `key2path` a běžný glob matcher. Ověřuje 256 volání
bez filtru, s jednou shodou, bez shody a se dvěma shodami,
obnovení původních klíčů a vlastnictví alokací. Nepřistupuje k
repozitáři ani síti. Původní kód selhal na kontrole vlastnictví;
normální i UBSan běh opravy prošel s dosavadními testy grep,
log/prs, changes a abort. Úplná nativní CLI a CI kvalifikace
je stále nutná; nejde o připravené vydání.

### CI 39 a koordinované opravy GUI

Přesné CI 39 (53186555035) splnilo všechny tři běžné CLI/GUI úlohy,
čtyři přísné stále neprošly. Ověření SHA-256 osmi artefaktů
CI38/39: 221 PASS (+1), 121 FAIL (-1), 19 PARTIAL, 16 SKIP a
5 NO_ASSERTIONS, celkem 382 řádků. t.abort přešel FAIL → PASS se
třemi novými kontrolami. PID hlášení 1686 → 1662, přímé objekty
3997 → 3970 a nepřímé 12847 → 12836. U abort_main přímé objekty
25 → 2; 23 původních hlášení se již nevyskytuje. Nejde o počet
jednotlivých chyb.

Dříve připravená běžná oprava vlastnictví cesty key2path zůstala
samostatná. Opravy GUI z masteru byly přeneseny bez nahrazení
integrované opravy ikon Citool a izolovaného testovacího domova.
Oba headless modely Diff Tool a životního cyklu GUI na společném
stromu prošly. GUI větev CI navíc vyžaduje skutečné Tk kontroly
prázdných panelů, změny rozměru i životního cyklu. Žádné původní
testy nejsou nahrazeny ani vypnuty.

### Integrovaná CI #40 (přenos ověřených GUI změn)

Zůstává 382 instrumentovaných řádků. Proti CI #39: 222 PASS (+1),
119 FAIL (-2), 20 PARTIAL (+1), 16 SKIP a 5 NO_ASSERTIONS; 2479 asercí
(+55), 20 přeskočení a 19 známých selhání. `t.nested-changes` nyní prošel,
`t.nested-changes-inc-exc` má 11 asercí a jedno známé selhání. Ostatní
řádky jsou shodné. Všech osm porovnávaných archivů má ověřený SHA-256.
Procesové reporty 1662→1661, přímé objekty 3970→3970, bajty
1255333→1257047; nepřímé objekty 12836→12847, bajty 8924866→8938520.
Přímé objekty se zásobníkem `key2path` klesly z 10 na 6 (čtyři cílené
objekty odstraněny); počty nejsou počty samostatných chyb a nejde o
celkové snížení. Běžné GUI a object testy prošly. In-tree skončil už při
`test-build`, před historickou regresí. Starý izolovaný test GUI smoke
neznal nové odpovědi čistého repozitáře ani marker uzavření Diff Toolu.
Původní fixture na přesném integrovaném skriptu lokálně selže, nová
ověřuje požadované běžné prostředí příkazů i úklid při úspěchu a chybě;
vlastnické kontroly privátních locků a databáze zůstávají. Další ověřené
GUI testy z masteru je třeba po kvalifikaci přenést a fixture doplnit.
Úplná instrumentovaná ani běžná kvalifikace zatím neprošla; integrovaná
větev se nepovyšuje do master/stable.
