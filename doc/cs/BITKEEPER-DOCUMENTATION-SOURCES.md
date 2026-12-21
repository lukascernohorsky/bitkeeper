# BitKeeper – registr historických zdrojů a požadovaných aktualizací

**Projekt:** [lukascernohorsky/bitkeeper](https://github.com/lukascernohorsky/bitkeeper)  
**Datum evidence:** 20. 12. 2026  
**Navazuje na:** [BITKEEPER-DOCUMENTATION-PLAN.md](BITKEEPER-DOCUMENTATION-PLAN.md), DOC-01 až DOC-80.  
**Účel:** Zachovat dohledatelné zdroje pro další zpracování dokumentace, identifikovat zastaralé informace, řídit ověření proti modernizované implementaci a zabránit opakovanému prohledávání celého webu.

Toto je pracovní registr, nikoli výsledek úplného auditu zdrojových souborů nebo potvrzení implementace všech uvedených funkcí. Odkazy směřují na původní dokumentaci; příkazy z ní nelze automaticky přebírat jako současné. Jde o historický záznam rešerše z 20. 12. 2026; pro současný stav a dokončené příručky použijte [rozcestník](README.md). Odkazy označené H/I/N nejsou potvrzením funkčnosti či dosažitelnosti dnešní služby.

## 1. Hierarchie důkazů

1. **Aktuální stabilní zdroj:** konkrétní commit v masteru našeho repozitáře, příslušné zdrojové soubory, manuály, konfigurační soubory a existující testy. Podklad dokumentační sady z 20. 12. 2026 byl [a53249c945e8eaef36de2e6226aea58e9b6fb6b5](https://github.com/lukascernohorsky/bitkeeper/tree/a53249c945e8eaef36de2e6226aea58e9b6fb6b5). Před každou novou příručkou znovu určit požadovaný commit.
2. **Historická implementace:** [větev 7.3.3-source](https://github.com/lukascernohorsky/bitkeeper/tree/7.3.3-source) pro porovnání původního rozhraní a formátu dat.
3. **Historická dokumentace:** bitkeeper.org, manuálové stránky, tipy, školení a vývojářské poznámky. Používat k nalezení témat, terminologie a původního záměru.
4. **Důkaz funkčnosti:** již dokončené CI nebo dokumentované lokální zkoušky na shodném commitu a platformě. Samotná existence manuálu nebo kódu nestačí k tvrzení, že funkce je spolehlivě podporovaná.

Stav zdroje:
- **H** – historický; stránka identifikována v předchozí rešerši (otevřena nebo nalezena vyhledáváním). Aktuálnost obsahu vůči forku není ověřena.
- **I** – identifikováno podle názvu v indexu; přesnou stránku, její obsah a cestu v repozitáři teprve ověřit.
- **N** – nepodařilo se přímo načíst; dohledat alternativní zdroj.
- **R** – podklad v našem repozitáři, známý z dřívějšího čtení; znovu ověřit proti zvolenému commitu.
- **C** – cílová příručka nebo test je kandidát, ještě není důkazem existující funkcionality.

Akce: **PŘEPSAT** (praktické zastaralé návody), **OVĚŘIT** (příkazy, volby, format, kompatibilita), **ARCHIVOVAT** (historické návrhy, marketing, odstraněné platformy), **DOPLNIT** (chybějící moderní souvislosti). Jeden zdroj může vyžadovat více akcí.

## 2. Rozcestníky oficiální historické dokumentace

| Zdroj | Stav | Co s ním |
|---|---|---|
| [H01 – hlavní web](https://www.bitkeeper.org/) | H | Historické vydání 7.3.3, původní projekt; odlišit od naší modernizace a aktuálního release. |
| [H02 – Documentation](https://www.bitkeeper.org/documentation.html) | H | Základní mapování příruček a manuálů, navrhnout aktuální rozcestník. |
| [H03 – man index](https://www.bitkeeper.org/man/) | H | Inventář příkazů a tematických manuálů, ověřit každý příkaz před použitím. |
| [H04 – Tips](https://www.bitkeeper.org/tips.html) | H | Přepsat relevantní praktické tipy na reprodukovatelné lokální scénáře; nevydávat historické chování za současné. |
| [H05 – Test Drive](https://www.bitkeeper.org/testdrive.html) | H | Nahradit historické vzdálené služby, staré URL a HTTP demo lokálním repozitářem a testovacími daty; DOC-79. |
| [H06 – Nested Repositories](https://www.bitkeeper.org/nested.html) | H | Ověřit komponenty, aliasy, částečnou práci a omezení odebrání komponent; DOC-19, 24, 72. |
| [H07 – Nested White Paper](https://www.bitkeeper.org/BK_Nested_White_Paper.pdf) | H | Historická architektura z roku 2015; oddělit koncepty a tehdejší marketingové či výkonnostní srovnání od aktuálně ověřených schopností. |
| [H08 – Why BitKeeper](https://www.bitkeeper.org/why.html) | H | Nepřebírat superlativy o bezpečnosti, rychlosti či škálování. Převést pouze na ověřitelné vlastnosti a měřitelné benchmarky. |
| [H09 – Source Notes](https://www.bitkeeper.org/src-notes/) | H | Základ technického inventáře. Obsahuje i historické experimenty, návrhy a TODO; ověřovat jednotlivé poznámky v kódu. |

### Kategorie manuálu

- [Overview](https://www.bitkeeper.org/man/Overview.html)
- [Common](https://www.bitkeeper.org/man/Common.html)
- [Admin](https://www.bitkeeper.org/man/Admin.html)
- [Compat](https://www.bitkeeper.org/man/Compat.html)
- [File](https://www.bitkeeper.org/man/File.html)
- [GUI-tools](https://www.bitkeeper.org/man/GUI-tools.html)
- [Nested](https://www.bitkeeper.org/man/Nested.html)
- [Repository](https://www.bitkeeper.org/man/Repository.html)
- [Utility](https://www.bitkeeper.org/man/Utility.html)

Úplný seznam příkazů a další tematické návody dohledávat přes H03. Stav H u kategorie neznamená individuální revizi všech položek.

## 3. Konkrétní manuálové stránky

| Ref | Zdroj | Stav | Cílové dokumenty | Aktualizační úkol |
|---|---|---|---|---|
| M01 | [bk](https://www.bitkeeper.org/man/bk.html) | H | 08, 37, 80 | Ověřit registr příkazů, help, volby a návratové kódy. |
| M02 | [Howto-BAM](https://www.bitkeeper.org/man/Howto-BAM.html) | H | 16, 25, 61, 71 | Aktualizovat příklady, nastavení úložiště, přesun a test dostupnosti obsahu. |
| M03 | [bam](https://www.bitkeeper.org/man/bam.html) | H | 61, 76 | Ověřit varianty příkazu a bezpečné diagnostické operace. |
| M04 | [filetypes](https://www.bitkeeper.org/man/filetypes.html) | H | 63, 68 | Typy souborů, zachování binárních dat a režimy práce. |
| M05 | [config-etc](https://www.bitkeeper.org/man/config-etc.html) | H | 13, 26, 62 | Ověřit platformní cesty, precedence, citlivé konfigurace a skutečné klíče. |
| M06 | [config-gui](https://www.bitkeeper.org/man/config-gui.html) | H | 12, 41, 64 | Moderní Tcl/Tk, fonty, instalátor, dostupné konfigurace; zkontrolovat GUI screenshoty. |
| M07 | [revtool](https://www.bitkeeper.org/man/revtool.html) | H | 64, 66 | Ověřit spuštění nástroje, historii, závislosti a odlišení jednotlivých OS. |
| M08 | [log](https://www.bitkeeper.org/man/log.html) | H | 22, 65, 66, 67 | Výstup historie, filtrování, formát revizí, strojové výstupy. |
| M09 | [tag](https://www.bitkeeper.org/man/tag.html) | H | 18, 22, 65, 66, 72 | Značení verzí, chování při klonování, případné nested tagy. |
| M10 | [status](https://www.bitkeeper.org/man/status.html) | H | 08, 63, 68, 80 | Význam stavů a dostupných voleb; příklady pro čistý i změněný pracovní strom. |
| M11 | [delta](https://www.bitkeeper.org/man/delta.html) | H | 22, 35, 65, 68 | Rozdíl mezi souborovou revizí a changesetem. |
| M12 | [undo](https://www.bitkeeper.org/man/undo.html) | H | 16, 69, 74 | Dostupný rozsah, účinek na historii, předpoklady a kontrola výsledku na izolovaném klonu. |
| M13 | [unpull](https://www.bitkeeper.org/man/unpull.html) | H | 69, 74 | Rozlišit odebrání přijatých změn od běžného návratu souboru; ověřit stav souvisejících komponent. |
| M14 | [makepatch](https://www.bitkeeper.org/man/makepatch.html) | H | 29, 70, 71 | Formát přenosu, kompatibilita, kontrola integrity a následná aplikace. |
| M15 | [repos](https://www.bitkeeper.org/man/repos.html) | H | 26, 30, 73 | Evidence repozitářů, platné funkce a formáty výstupu, oprávnění. |
| M16 | [lock](https://www.bitkeeper.org/man/lock.html) | H | 15, 74, 75 | Dokumentovat skutečné zámky, souběh, bezpečné pozorování; neodstraňovat naslepo lock soubory. |
| M17 | [cmdlog](https://www.bitkeeper.org/man/cmdlog.html) | H | 13, 31, 78 | Rozsah příkazových logů, retence a diagnostika; neprohlašovat je automaticky za tamper-proof audit. |
| M18 | H03: Basics-Overview, Howto, Howto-setup, Howto-developer | I | 05, 08, 17, 26, 79 | Vybrat stále použitelné scénáře, ověřit příkazy a modernizovat prostředí. |
| M19 | H03: Howto-bkd, initscripts, url | I | 26–29, 73 | Ověřit skutečnou serverovou službu, transport, autentizaci, dostupné spouštěcí mechanismy. |
| M20 | H03: backups, resolving | I | 16, 21, 33, 69, 74–76 | Zálohy a recovery procvičit na kopii, oddělit obecné řešení konfliktů od opravy poškozených dat. |
| M21 | H03: history, keywords, range, terms | I | 22, 35, 65–67, 80 | Pojmy, rozsahy a identifikátory podložit ověřenými příklady. |
| M22 | H03: merge-binaries | I | 21, 61, 68 | Ověřit podporu binárních souborů, konflikty, limity a pravidla zachování obsahu. |

## 4. Vývojářské poznámky a historické architektury

Názvy níže jsou identifikátory dokumentů v indexu H09 (tam, kde není přímý odkaz, nejdříve dohledat stránku podle názvu). Nejde o potvrzení existující stejnojmenné cesty v našem repozitáři.

| Ref | Poznámka / skupina | Stav | Cílové DOC | Co přesně revizi podrobit |
|---|---|---|---|---|
| N01 | SCCSWEAVE, BWEAVE, SCCSGRAPH, HEAPFILE | I | 34, 35 | Struktura historie, invarianty, čtení a zápis formátu; neplést návrh formátu s implementací. |
| N02 | FEATURES, FORMAT, REPOFMT, NEWFORMAT | I | 34, 42 | Feature bity, verze formátu, změny kompatibility, rozhodnutí při čtení/zápisu. |
| N03 | MERGE, MERGE_BOOKKEEPING, MDIFF, [SYMDIFF](https://www.bitkeeper.org/src-notes/SYMDIFF.html), DIFF | H/I | 21, 35 | Algoritmus a vazby na testy, textové/binární konflikty, rohy a rozdíly platforem. |
| N04 | [FASTSUM](https://www.bitkeeper.org/src-notes/FASTSUM.html) | H | 76, 34 | Účel kontrolních součtů, hranice jejich detekce; nerozšiřovat na kryptografickou integritu bez důkazu. |
| N05 | FSLAYER, SCANDIRS, TIMESTAMPS, STDIO | I | 11, 40, 42 | Abstrakce FS, Win32 vs POSIX, citlivost na velikost písmen, čas, Unicode/cesty a souběh. |
| N06 | KEY_SYNC (přímé načtení nebylo úspěšné), FASTPATCH, PATCH, INCOMING | N/I | 29, 70, 74 | Dohledat původní KEY_SYNC v indexu/repozitáři; ověřit protokol, přenos, kompatibilitu a chybové stavy. |
| N07 | UNIQUE, SORTKEYS, REVISIONS, SYMBOLS, TAGS, NESTED-TAGS | I | 22, 65, 66, 72 | Jedinečnost a stabilita klíčů, pořadí, značky a kolize, identita napříč klony. |
| N08 | [DSPEC-DOCS](https://www.bitkeeper.org/src-notes/DSPEC-DOCS.html) | H | 46, 47, 67 | Vymezit skutečný syntax, fieldy, formátování, escapování, kódování a kompatibilitu. |
| N09 | BAM, BIGFILES, BINPOOL, POLY-FILES, POLY | I | 25, 61, 76, 77 | Oddělit BAM od ostatních mechanismů binárních dat, přenos a správnost úložiště. |
| N10 | CONFIG, DOTBK, FLAGS, ATTRIBUTES | I | 13, 62, 63 | Skutečná precedence konfiguračních vrstev, podporované hodnoty, citlivé údaje a platformní cesty. |
| N11 | NESTED, ALIASES, MODULES, NestedUrlList, URLLIST, DELETE-COMP | I | 19, 24, 50, 72–74 | Produkt/komponenta, aliasy a zdroje; rozpor historického webu a DELETE-COMP řešit ověřením implementace, nikoli domněnkou. |
| N12 | [LOCKING-NESTED](https://www.bitkeeper.org/src-notes/LOCKING-NESTED.html), LOCKING, LOCKING_NFS, EVENT-STACK | H/I | 74, 75 | Zamykání produktu a komponent, pořadí získání zámků, bezpečné selhání, lokální FS vs síťové. |
| N13 | PARALLEL, [PERF-TUNING](https://www.bitkeeper.org/src-notes/PERF-TUNING.html), FASTLOG, PAGING | H/I | 25, 59, 77 | Reprodukovatelná metodika výkonu a profilování, ne historické výsledky bez kontextu. |
| N14 | HARDLINK, BACKUP, CLONEMOD, SMOOSH, PARTITION | I | 16, 25, 71, 77 | Hardlinky, sdílení dat, kopírování mezi FS, komprese, závislost obnovy na externích objektech. |
| N15 | COLLAPSE, CSET-IX, COMMIT-MODIFIED, MAGIC-PFILE, MONOTONIC, CHANGES, CHANGESET | I | 20, 22, 63, 69, 74 | Označit destruktivní změny historie i historicky navrhované funkce; ověřit současný rozsah. |
| N16 | RENAMES, WHO-DELETED, RSET, RANGE | I | 65, 66, 68 | Přejmenování a odstranění, dohledávání historie, zpětná kompatibilita. |
| N17 | BKD_README, DAEMON, FIREWALL, GATEKEEPER-3.1.x, REPOS, TRIGGERS | I | 23, 26–30, 73 | Historická topologie, síťové hranice, gatekeeper, spouštění služeb, autentizace; nepřebírat otevřený provoz po nezabezpečeném transportu. |
| N18 | BKWEB, INFO, LOG, TRACE | I | 31, 32, 78 | Ověřit dostupnost webového rozhraní, logování, citlivé údaje, přístup a retenci. |
| N19 | MSYS-FORK-BUG, MSYS, WINDOWS_INSTALL, WINDOWS_MANIFEST, Aqua | I | 06, 12, 40, 41, 43 | Historické workaroundy MSYS a starého GUI oddělit od nativního Windows a aktuálního Tcl/Tk. Validovat manifest, instalaci a portable. |
| N20 | RPM, RELEASE, MAN, CVS2BK, CONVERT | I | 03, 10, 18, 37, 49, 56, 80 | Distribuce, generování manuálů, import/export a release; ověřit současné skripty a testy. |
| N21 | INDEX_SERVER, LINENAME, LOD, BRANCH-NAMING, FOUNDATIONS, Differences, Ideas, Notes, TODO, VA | I | 11, 20, 43, 57 | Rozlišit realizované mechanismy od historických experimentů. INDEX_SERVER a LINENAME nepovažovat za existující funkce bez ověření. |

## 5. Matice požadovaných úprav pro DOC-61 až DOC-80

Položky mají stav otevřeno, pokud nejsou v doplnění revize v oddílu 11 označeny jako připravený návrh. Praktická kvalifikace zůstává otevřena. Čísla H/M/N odkazují na výše uvedené konkrétní URL nebo index historických podkladů. Repo cíle níže jsou oblasti hledání, nikoli tvrzení, že existují stejnojmenné soubory. Před uzavřením úkolu přidat přesné cesty a permalinky na řádky.

| ID | Zdroje | Akce a požadovaný obsah | Ověřovací krok / očekávaný výstup |
|---|---|---|---|
| 61 BAM | M02–04, M22, N09, H04 | PŘEPSAT: kde jsou binární objekty, konfigurace, přenos, offline chování, zálohování. | V dostupných příkazech a testech ověřit cyklus malého i většího binárního objektu, klon bez dostupného serveru, obnovu obsahu; zaznamenat doložené chování. |
| 62 konfigurace | M05, M06, N10 | OVĚŘIT: vrstvy konfigurace, dědění, proměnné a přístupová práva; doplnit Windows/FreeBSD. | Najít parser a manuál; pro každý klíč evidovat výchozí hodnotu, působnost, precedence a platformní rozdíly. |
| 63 checkout | H04, M04, M10–11, N10, N15 | OVĚŘIT: režimy checkout, volné/uzamčené soubory a důsledky pro stav pracovního stromu. | V testech oddělit režim výchozí a explicitní; zkontrolovat rozdíly v oprávněních souborů na Windows a POSIX. |
| 64 GUI | H03 GUI-tools, M06–07, N19 | PŘEPSAT: aktuální nástroje, Tcl/Tk, fonty, zobrazení historie, merge a konfiguraci. | Inventář skriptů/resource souborů a instalovaných příkazů; CLI/GUI smoke na podporovaných platformách, návrh openQA scénářů. |
| 65 identita | M08–11, M21, N07 | OVĚŘIT: revize, changesety, root/identifikační klíče, názvy, čas; odlišit místní číslo od identity. | Srovnat identitu stejné změny ve dvou klonech, po běžném přenosu a přejmenování; dokumentovat případné výjimky. |
| 66 historie | M07–09, M21, N07, N16 | PŘEPSAT: dotazy, rozsahy, filtrování, tags, kombinace změn souboru a repozitáře. | Malá známá historie s více revizemi, tagy, přejmenováním a konfliktem; ověřit očekávané výsledky. |
| 67 DSPEC | N08, M08, M21 | OVĚŘIT: syntax, dostupná pole, podmínky, oddělovače, quoting/escaping; příklady pro skripty i IDE. | Pro každé pole a příklad dohledat parser a test, zkusit mezery, tabulátory, zlom řádku, Unicode. Nevymýšlet JSON API. |
| 68 životní cyklus souboru | M04, M10–11, M22, N16 | PŘEPSAT: přidání, sledování změny, přesun, odebrání, obnova, binární data a symlinky v podporovaném rozsahu. | Dohledat příkazy a testy, ověřit historii po přejmenování a case-only změnách na různých FS. |
| 69 úpravy historie | M12–13, H04, N15 | OVĚŘIT: přesný dopad undo/unpull a dalších podporovaných operací, omezení publikované historie. | Pouze jednorázové testovací klony; před/po zaznamenat graf změn, stav stromu a komponent, zdokumentovat recovery. |
| 70 patch | M14, N06 | OVĚŘIT: verze formátu, vytvoření/přenos/aplikace, důvěryhodnost zdroje a odmítnutí chybných dat. | Identifikovat příkazy a existující testy; round-trip mezi lokálními klony, odmítnutí poškozeného vstupu a kontrola result tree. |
| 71 offline repozitáře | H04–05, M02–03, M14, N14 | PŘEPSAT: lokální klony a přenos bez dosažitelné sítě; co lze dělat bez BAM objektů, řešení rozporů. | Ověřit lokální scénáře s vypnutou sítí, pozdější synchronizaci a dostupnost externích dat. Nezaměnit s offline buildem DOC-54. |
| 72 produktové varianty | H06–07, N07, N11 | PŘEPSAT: aliasy, různé sestavy komponent, tagy, varianty MINIX; označit návrh konkrétní topologie jako návrh. | Testovací produkt s více komponentami a dvěma výběry; ověřit přidání, odebrání a změnu aliasu, hranice atomických změn. |
| 73 topologie | M15, M19, N11, N17, H04 | PŘEPSAT: zdroje klonů, gatekeeper, mirroring, centralizované i distribuované uspořádání. | Ověřit podporované transporty, autentizaci a repozitářové vztahy; lokální simulace místo starých veřejných služeb. |
| 74 transakce | H06–07, M12–13, M16, N06, N11–12, N15 | OVĚŘIT: hranice operací, atomické chování (kde doložené), RESYNC, rollback, nested. | Zdrojově dohledat stavy a invarianty; test přerušení operace a ověření konzistence na jednorázové kopii. |
| 75 souběh a zamykání | M16, N12, H04 | OVĚŘIT: lock na různých úrovních, souběh čtení/zápisu, stale lock postup; staré NFS předpoklady. | Zmapovat vlastníky a životní cyklus zámků, existující regresní testy, řízený souběh dvou procesů; opravu dokumentovat až po ověření. |
| 76 integrita | M03, M20, N01–04, N09, H08 | OVĚŘIT: co kontrolují jednotlivé mechanismy, chyby vs varování, přístup k externím BAM datům. | Najít konkrétní kontrolní příkazy a testy, porovnání zdravého a záměrně poškozeného testovacího klonu, ověření obnovy. Nepoužívat produkční data. |
| 77 úložiště | H04, N09, N13–14 | OVĚŘIT: hardlinky vs kopie, komprese, vlastnosti FS, disková spotřeba a čištění. | Porovnat údaje o disku a správnost historie na zvoleném FS; doložit, že úspora místa neoslabuje nezávislou zálohu. |
| 78 audit log | M17, N18 | DOPLNIT: rozsah zaznamenaných událostí, časy, rotace, oprávnění, redakce tajných údajů, export. | Najít skutečné cesty a formáty logů; zjistit, co je zapisováno při úspěchu/selhání a zda lze záznamy měnit. |
| 79 cvičení | H04–05, M18, M01, H06 | PŘEPSAT: instalace, lokální init/commit/clone/pull/push, konflikt, nested/BAM podle ověření. | Každé cvičení musí fungovat bez historických veřejných serverů; očekávaný výstup, úklid, platformní varianty. |
| 80 reference | H02–03, M01, M18–21, N20 | DOPLNIT: aktuální seznam příkazů, volby, kategorie, odkazy na podrobné příručky a stav podpory. | Porovnat manuál s registrací příkazů a help, označit odstraněné a historické volby, vyhnout se nepodloženým parametrům. |

## 6. Dopady na dřívější dokumentaci (DOC-01 až DOC-60)

| Oblast | DOC | Historické podklady | Aktualizace stávajícího obsahu / rozsah |
|---|---|---|---|
| Instalace, distribuce, závislosti | 01–07, 12, 40, 43, 51–55, 60 | H01–03, M06, N19–20 | Přepsat staré verze OS, staré instalátory/MSYS a předpoklady Tcl/Tk; popsat doloženou nativní Windows a portable variantu, aktuální dependency manifest, Debian 13+, FreeBSD, Arch. OBS až po dokončení receptur. |
| Uživatelská příručka a diagnostika | 08, 15, 20–22, 58 | H03–05, M01, M04, M07–13, M20–21, N07, N15–16 | Lokální příklady, terminologie a změny historie; odstranit nefunkční služby, odlišit Git zvyklosti od BitKeeperu. Odkazovat na DOC-63 až 70. |
| Migrace, bezpečnost, kompatibilita | 10, 13, 34, 35, 42 | H08–09, M05, M12–16, N01–07, N12, N19–20 | Ověřit kompatibilitu formátu, transport, podporované OS, kontrolu integrity a bezpečnou obnovu; odmítnout absolutní tvrzení o bezpečnosti. |
| Zálohování a velké projekty | 16, 25, 33, 59 | H04, H07–09, M02–03, M20, N04, N09, N13–14 | Rozlišit repozitář a externí BAM obsah, obnovu vs snapshot, optimalizaci a benchmark; dokumentovat důkazy. |
| Vnořené repozitáře a MINIX | 19, 24, 50 | H06–07, N07, N11–12 | Zkontrolovat odebrání komponent, aliasy, tagy a částečný checkout; příklady navrhnout pro uživatelův MINIX projekt. |
| Server | 09, 23, 26–32 | H04, M05, M15, M17, M19, N17–18 | Ověřit bkd, spouštěcí mechanismy, triggery, oprávnění, transport, přístup k webu; konkrétní moderní FreeBSD jail návod; neprovozovat staré demo služby. |
| Vývojářské příručky | 11, 17, 36–39, 41 | H09, M18, N01–08, N19–21 | Přesná mapa zdrojů, jazykové standardy C17/Tcl, FS abstrakce, registrace příkazu, generování manuálů a GUI. |
| Testy a integrace | 04, 14, 44–49 | H03, H05, N08, N19–20 | Existující testy versus návrhy openQA; DSPEC/IDE/API ověřit podle aktuálního rozhraní; import/export, CI a bezpečné chování agentů. |
| Release, historie, roadmap | 18, 56, 57 | H01, H08, N20–21 | Historická tvrzení porovnat s konkrétními commity a tagy; neslibovat neimplementované návrhy jako funkce. |

## 7. Interní moderní zdroje k porovnání

| Ref | Známý podklad | Stav | Úloha |
|---|---|---|---|
| R01 | [README.md](https://github.com/lukascernohorsky/bitkeeper/blob/master/README.md) | R | Použít stávající rozcestník, neduplikovat. Doplnit odkazy na schválené příručky až po autorizaci budoucí změny. |
| R02 | [doc/installation-guide.md](https://github.com/lukascernohorsky/bitkeeper/blob/master/doc/installation-guide.md) | R | Porovnat DOC-01, 06, 55. |
| R03 | [doc/development-guide.md](https://github.com/lukascernohorsky/bitkeeper/blob/master/doc/development-guide.md) | R | Porovnat DOC-02, 04, 17, 37–40. |
| R04 | [doc/documentation-status.md](https://github.com/lukascernohorsky/bitkeeper/blob/master/doc/documentation-status.md) | R | Udržet oddělené stavy GitHub dokumentace a plán DOC-01–80. |
| R05 | [vendor/LICENSES.md](https://github.com/lukascernohorsky/bitkeeper/blob/master/vendor/LICENSES.md) | R | Existující licenční inventář; DOC-51 nemá nahrazovat audit bez revize. |
| R06 | [packaging/README.md](https://github.com/lukascernohorsky/bitkeeper/blob/master/packaging/README.md) | R | Ověřit skutečné balíčkové receptury; Debian 13+, FreeBSD, Arch. |
| R07 | [doc/windows-native-preview.md](https://github.com/lukascernohorsky/bitkeeper/blob/master/doc/windows-native-preview.md) | R | Stav nativní Windows funkčnosti a preview; portable, Tcl/Tk, installer. |
| R08 | [doc/build-portability.md](https://github.com/lukascernohorsky/bitkeeper/blob/master/doc/build-portability.md) | R | Toolchain, systémové/privátní závislosti a portování. |
| R09 | [master](https://github.com/lukascernohorsky/bitkeeper/tree/master), [7.3.3-source](https://github.com/lukascernohorsky/bitkeeper/tree/7.3.3-source) | R | Dohledat skutečné manuály, zdroj k příkazu, historické design notes, build konfiguraci, testy a změny. |

Poznámka: odkazy v této tabulce používají známé cesty a pohyblivou větev master pro orientaci, nikoliv pro finální důkaz. Každý použitý zdroj před dokončením příručky fixovat na konkrétní commit/path/řádky. Historické poznámky mohou být součástí zdrojového stromu; skutečnou cestu zjišťovat v repozitáři místo odhadu.

Dříve připravené dokumenty: INSTALL.md, BUILD.md, PACKAGING.md, TESTING.md, user-guide.md, server-administration.md, nested-repositories.md, backup-recovery.md a [aktuální rozcestník](README.md). Nejdříve porovnat jejich aktuální verze, nepsat další duplicitní průvodce.

## 8. Prioritní fronta revize

| Priorita | Balík | Důvod |
|---|---|---|
| P0 | H06, M12–13, M16, N01–04, N11–12 → DOC-34, 42, 69, 74–76 | Nejprve ochrana historie, integrita a konzistence repozitáře. |
| P0 | M02–03, M20, N09, N14 → DOC-16, 61, 76 | Ověření dostupnosti a zálohování binárních objektů. |
| P0 | M05, M19, N17, N19–20, R01–08 → DOC-01–07, 13, 26–29, 42, 43, 55 | Aktualizace podporovaných platforem a bezpečného provozu. |
| P1 | H06–07, N07, N11 → DOC-19, 24, 50, 72–73 | Příprava architektury produktových variant a MINIX workflow. |
| P1 | M06–07, N08, N19 → DOC-64, 67, 46, 14 | GUI, IDE integrace, DSPEC a testovací pokrytí. |
| P1 | H04–05, H03, M18, M21 → DOC-79, 80 | Přístupná lokální cvičení a ověřená reference příkazů. |
| P2 | H07–08, N13–14 → DOC-25, 59, 77 | Benchmarky a optimalizace založené na měření. |

## 9. Pravidla převodu historického dokumentu

1. Zaznamenat název, URL, datum kontroly, stav H/I/N, a konkrétní část relevantní k DOC ID. Pokud stránka není dostupná, nejprve vyhledat odpovídající dokument v historickém zdrojovém stromu. Nepřepisovat neznámý obsah.
2. Najít odpovídající implementaci, manuál a existující regresní test ve zvolené revizi masteru; doložit konkrétní cesta:řádek nebo fixovaný GitHub permalink.
3. Porovnat původní tvrzení s implementací. Zapsat odchylku: zachováno, změněno, odstraněno, neověřeno, pouze návrh.
4. Prověřit závislosti, platformy a dřívější výsledky CI. Odlišit zdrojovou revizi od testované revize.
5. Přepsat příklad pro bezpečný lokální testovací repozitář. Příkaz, který nebyl ověřen, označit jako kandidát; destruktivní postupy nikdy nepoužívat na produkčních datech.
6. Vlastními slovy modernizovat text, zachovat odkaz na originál. Pokud má být převzat delší původní obsah, ověřit licenci konkrétního dokumentu a požadovanou atribuci; tento registr obsahuje odkazy a věcnou sumarizaci, nikoliv kopii webu.
7. Doplnit odkazy na související DOC, provést revizi v příslušném dokumentačním PR.

## 10. Šablona evidence jednotlivých zjištění

Pro další audit použít samostatný záznam na každý sporný údaj, volbu, změnu formátu nebo příklad:

| Pole | Hodnota při zahájení |
|---|---|
| Záznam | SRC-XXXX |
| DOC | DOC-XX |
| Historický zdroj | Ref H/M/N, konkrétní URL, nadpis/část |
| Původní tvrzení | Stručná parafráze, nikoli nekontrolovaná kopie |
| Stav zdroje | H / I / N / R |
| Repo podklad | Commit + cesta + řádky (doplnit po čtení) |
| Typ změny | PŘEPSAT / OVĚŘIT / ARCHIVOVAT / DOPLNIT |
| Aktuální zjištění | Otevřeno |
| Test / evidence | Neprovedeno; odkaz na existující test nebo návrh testu |
| Platnost | OS, architektura, verze, omezení |
| Stav revize | Otevřeno / analyzováno / ověřeno / zdokumentováno |
| Datum a rozhodnutí | Doplnit |

Zaznamenat i zamítnuté historické tvrzení, aby se znovu neobjevilo v jiných příručkách. Tento krok vychází z předchozí rešerše bitkeeper.org; žádné manuálové příkazy, buildy, nové testy ani CI se při ukládání registru nespouštěly. Samotná historická rešerše neměnila upstream web.

## 11. Druhá realizační sada – zdrojové ověření 20. 12. 2026

V této etapě byla na masteru potvrzena revize [a53249c945e8eaef36de2e6226aea58e9b6fb6b5](https://github.com/lukascernohorsky/bitkeeper/tree/a53249c945e8eaef36de2e6226aea58e9b6fb6b5). Ověřeno: in-tree manuály mají cestu `man/man1/bk-*.1`, historické vývojářské poznámky používají `src/Notes/*.adoc` (nikoli cesty bez přípony), regresní skripty `src/t/t.*`. Toto zjištění zpřesňuje starší kandidátní cesty.

| Záznam | DOC | Prověřené repo zdroje (na uvedeném SHA) | Závěr / další práce |
|---|---|---|---|
| SRC-0001 | 76 | [check.c#L315-L332](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/check.c#L315-L332), [configvars.def#L24](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/configvars.def#L24), bk-check.1, bk-repocheck.1, bk-checksum.1, t.check, FASTSUM.adoc | check podle konfigurace může opravovat metadata i bez -f a při úplné kontrole vytváří idcache. Návod vyžaduje práci na kopii. Není prokázána kryptografická integrita. |
| SRC-0002 | 75 | [lock.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/lock.c), [locking.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/locking.c), bk-lock.1, bk-unlock.1, LOCKING.adoc, LOCKING-NESTED.adoc, LOCKING_NFS.adoc, t.locking, t.locking-stale, t.nested-locking | Odlišen repo lock, stale stav a RESYNC. Staré NFS testy nejsou důkaz současné podpory. Pozor na odstranění aktivního zámku. |
| SRC-0003 | 74 | [pull.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/pull.c), [resolve.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/resolve.c), [abort.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/abort.c), bk-pull/push/resolve/abort.1, t.resync, t.nested-abort | Popsán mezistav a recovery; nikoliv garance distribuované ACID atomicity. Ověřit přerušení a konzistenci komponent. |
| SRC-0004 | 69 | [undo.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/undo.c), [unpull.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/unpull.c), bk-undo/unpull/undos.1, t.undo, t.unpull | Doložené ochrany gate/portal a rozdíl mezi dokončeným pull a abortem. undos je převod EOL, nikoliv úprava historie. |
| SRC-0005 | 61 | [bam.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/bam.c), bk-bam.1, bk-Howto-BAM.1, BAM.adoc, configvars.def, t.bam, t.bam-no-server, t.nested-bam | Doložen dispatcher a vybrané volby; remote check není kontrola integrity obsahu. Čištění neprovádět na serveru. Convert mění identitu repo. |

Všechny tyto položky: **zdokumentován návrh, čteny manuály a vybrané části zdrojů a testů; testovací běh neproveden**. Podrobné fixované permalinky jsou v příslušných DOC souborech. Testy uvedené pouze podle inventáře jsou v příručkách výslovně odlišeny od čtených testů. Případné pozdější začlenění dokumentu není výsledkem této historické rešerše.

## D82 – revize původních manuálů (21. 12. 2026)

Výchozí commit: [69a43352e8046356f8740fe4d48440852e405037](https://github.com/lukascernohorsky/bitkeeper/commit/69a43352e8046356f8740fe4d48440852e405037). Důkazní podklady a rozsah statické kontroly: [protokol D82](DOC-82-MANUAL-AUDIT.md). Zdrojové odkazy v protokolu směřují na aktuální soubory v repozitáři; pro reprodukci původního zjištění použijte uvedený SHA.

D82.2 – historie, slučování a přenos changesetů: výchozí commit [ca418793f1e8181b33708fa4899928357bfb3bae](https://github.com/lukascernohorsky/bitkeeper/commit/ca418793f1e8181b33708fa4899928357bfb3bae). Evidence jednotlivých příkazů a kandidát na opravu `stripdel -c` jsou v [protokolu D82](DOC-82-MANUAL-AUDIT.md). Jde o statickou revizi, nikoli výsledek běhu BitKeeperu.
