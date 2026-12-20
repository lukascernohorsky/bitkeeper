# BitKeeper – plán kompletní dokumentace

**Projekt:** [lukascernohorsky/bitkeeper](https://github.com/lukascernohorsky/bitkeeper)  
**Datum návrhu:** 19. 12. 2026  
**Aktualizace:** 20. 12. 2026  
**Rozsah:** DOC-01 až DOC-80  
**Jazyk:** čeština; názvy souborů, příkazy a názvy technologií v původním znění.

## 1. Cíl a pravidla

Vytvořit ucelenou uživatelskou, administrátorskou a vývojářskou příručku modernizovaného BitKeeperu. Dokumentace má být použitelná i samostatně, bez závislosti na historii konverzací.

- Dokumenty připravovat jako samostatné soubory Markdown (`.md`) v ChatGPT.
- GitHub používat pouze ke čtení zdrojových kódů, dokumentace a výsledků již proběhlého CI.
- Nevytvářet commity, větve, pull requesty ani nové CI úlohy.
- Nezadávat samostatné úlohy Codexu. Nelze garantovat nulové čerpání sdíleného limitu ChatGPT.
- Větev `7.3.3-source` používat jako historický referenční bod; `master` jako výchozí podklad pro aktuální stabilní dokumentaci, po ověření konkrétního commitu.
- Neprezentovat nové návrhy jako existující implementaci. U každé funkce uvést rozsah ověření, architekturu a případná omezení.
- Pro Debian se zaměřit na verzi 13 a novější; Arch Linux a odnože vést samostatně podle ověřené balíčkové receptury; RPM zatím ponechat jako pozdější etapu. Integraci OBS dokončit až na konci.
- Zachovat požadavek na nativní Windows a plně portable variantu bez MSYS. Pro privátní Tcl/Tk preferovat projektovou připnutou verzi 9.1; skutečné verze ověřovat v manifestu příslušného commitu.
- U každého dokumentu evidovat zdrojové soubory, commit, datum kontroly a stav funkce.

### Legenda

- **P0** – nezbytné pro instalaci, bezpečný provoz, integritu dat nebo vydání.
- **P1** – důležité pro praktické používání a další vývoj.
- **P2** – rozšíření, specializované scénáře a budoucí integrace.
- **Návrh existuje** – první verze souboru byla připravena v předchozí konverzaci; není tím potvrzena její aktuálnost.
- **Související návrh existuje** – dříve vznikl dokument s odpovídajícím tématem, jeho rozsah a verzi je třeba porovnat.
- **Existující README – revize** – použít existující soubor, ne vytvářet duplicitní příručku.
- **Plán** – dokument je k vytvoření a ověření. Neznamená, že už je funkce implementovaná.

## 2. Základní dokumentace (DOC-01 až DOC-18)

| ID | Soubor | Obsah a výstup | Priorita | Stav |
|---|---|---|---|---|
| DOC-01 | INSTALL.md | Instalace na FreeBSD, Debian 13+, Arch Linux a Windows; další OS dle matice; CLI a GUI; kontrola instalace. | P0 | Návrh existuje |
| DOC-02 | BUILD.md | Kompilace, configure, systémové a privátní závislosti, oddělené objekty a cross-build. | P0 | Návrh existuje |
| DOC-03 | PACKAGING.md | Debian, FreeBSD a Arch balíčky, staging, lokální artefakty; OBS až po dokončení receptur. | P0 | Návrh existuje |
| DOC-04 | TESTING.md | Lokální testy, regresní sada, výsledky CI a podmínky vydání. | P0 | Návrh existuje |
| DOC-05 | README.md | Přehled projektu, stav modernizace, rychlý start, licence a odkazy na příručky. | P0 | Existující README – revize |
| DOC-06 | WINDOWS.md | Nativní kompilace, instalace, portable ZIP, Tcl/Tk a redistributable. | P0 | Návrh existuje |
| DOC-07 | DEPENDENCIES.md | Inventář externích knihoven, verze, účel, konfigurace a licenční odkazy. | P0 | Návrh existuje |
| DOC-08 | USER-GUIDE.md | Založení repozitáře, změny, commit, clone, pull, push, historie a běžné pracovní postupy. | P1 | Související návrh existuje |
| DOC-09 | ADMINISTRATION.md | Správa uživatelů, repozitářů, oprávnění a serverového provozu. | P1 | Související návrh existuje |
| DOC-10 | MIGRATION.md | Přechod mezi historickou a modernizovanou verzí, export/import a validační postup. | P0 | Plán |
| DOC-11 | ARCHITECTURE.md | Komponenty systému, jejich role a hranice; vztah CLI, GUI, protokolu a úložiště. | P1 | Plán |
| DOC-12 | TCL-TK.md | Kompatibilita 8.6 a 9.x, privátní runtime, grafické nástroje a nastavení. | P1 | Návrh existuje |
| DOC-13 | SECURITY.md | Bezpečnostní model, aktualizace, konfigurace, hlášení zranitelností a rizika. | P0 | Plán |
| DOC-14 | OPENQA.md | Návrh scénářů pro openQA, integrace artefaktů a kontrola pokrytí testů. | P2 | Plán |
| DOC-15 | TROUBLESHOOTING.md | Diagnostika problémů sestavení, běhu, sítě, GUI a repozitářů. | P1 | Plán |
| DOC-16 | BACKUP-RECOVERY.md | Zálohování repozitářů, obnovovací zkouška a ověřování integrity. | P0 | Související návrh existuje |
| DOC-17 | CONTRIBUTING.md | Vývojový proces, pravidla příspěvků, testování a revize změn. | P1 | Plán |
| DOC-18 | RELEASE.md | Stabilní verze, tagy, artefakty, publikace a postup návratu na starší verzi. | P0 | Návrh existuje |

## 3. Pokročilé používání (DOC-19 až DOC-25)

| ID | Soubor | Obsah a výstup | Priorita | Stav |
|---|---|---|---|---|
| DOC-19 | NESTED-REPOSITORIES.md | Komponenty, produktové repozitáře, jejich vazby, vývoj a verzování celku. | P1 | Související návrh existuje |
| DOC-20 | BRANCHING.md | Organizace vývoje, stabilních verzí a větví; vysvětlení rozdílů proti Git. | P1 | Plán |
| DOC-21 | MERGING.md | Slučování změn, konflikty, kontrola výsledků a bezpečné pracovní postupy. | P1 | Plán |
| DOC-22 | CHANGESETS.md | Changesety, jejich identifikace, historie, závislosti a zobrazení změn. | P1 | Plán |
| DOC-23 | HOOKS-TRIGGERS.md | Dostupné triggery, jejich životní cyklus, konfigurace, návratové kódy a příklady. | P1 | Plán |
| DOC-24 | PARTIAL-CHECKOUT.md | Ověřené možnosti práce s podmnožinou komponent a omezení oproti jiným VCS. | P2 | Plán |
| DOC-25 | LARGE-REPOSITORIES.md | Rozsáhlé projekty, binární soubory, spotřeba úložiště a výkon; měřitelné postupy. | P2 | Plán |

DOC-19, DOC-20 a DOC-22 jsou důležité zejména pro plánovanou správu komponent MINIXu pomocí BitKeeperu.

## 4. Serverová infrastruktura (DOC-26 až DOC-33)

| ID | Soubor | Obsah a výstup | Priorita | Stav |
|---|---|---|---|---|
| DOC-26 | SERVER-SETUP.md | Nastavení dostupného serverového režimu, služby, adresáře, ověření spojení. | P0 | Plán |
| DOC-27 | FREEBSD-JAIL.md | Provoz na FreeBSD v jailu, ZFS, síťová konfigurace, oddělení oprávnění a zálohy. | P1 | Plán |
| DOC-28 | AUTHENTICATION.md | SSH klíče, autentizace, oprávnění, konfigurace a omezení jednotlivých transportů. | P0 | Plán |
| DOC-29 | NETWORK-PROTOCOL.md | Vzdálené operace, komunikační protokoly, kompatibilita a konfigurace transportu. | P1 | Plán |
| DOC-30 | MIRRORING.md | Zrcadlení, pravidelná synchronizace, kontrola konzistence a řešení rozporů. | P1 | Plán |
| DOC-31 | MONITORING.md | Sledování procesů, logů, dostupnosti, disku a chyb; doporučené kontroly. | P2 | Plán |
| DOC-32 | WEB-INTERFACE.md | Rozsah existujícího webového rozhraní, jeho nasazení a přístupové hranice. | P1 | Plán |
| DOC-33 | DISASTER-RECOVERY.md | Obnova serveru a celé infrastruktury po havárii, včetně ověření obnovy dat. | P0 | Plán |

## 5. Technická dokumentace (DOC-34 až DOC-43)

| ID | Soubor | Obsah a výstup | Priorita | Stav |
|---|---|---|---|---|
| DOC-34 | REPOSITORY-FORMAT.md | Vnitřní formát repozitáře, struktura metadata, invarianty a zpětná kompatibilita. | P0 | Plán |
| DOC-35 | SCCS-FORMAT.md | Ukládání historie SCCS, BitKeeper rozšíření, formát revizí a příklady. | P1 | Plán |
| DOC-36 | LIBBK.md | Interní knihovny, jejich skutečné názvy, rozhraní a pravidla použití. | P1 | Plán |
| DOC-37 | COMMAND-DEVELOPMENT.md | Přidání příkazu, registrace, implementace, manuál a regresní test. | P1 | Plán |
| DOC-38 | CODING-STANDARDS.md | Doporučené standardy pro C17, Tcl/Tk, POSIX shell, přenositelnost a kontrolu chyb. | P1 | Plán |
| DOC-39 | SOURCE-TREE.md | Přehled adresářů a klíčových souborů, generované výstupy a vazby mezi částmi. | P1 | Plán |
| DOC-40 | PORTING.md | Přidání platformy a architektury, toolchain, ABI, podmíněná kompilace a testování. | P1 | Plán |
| DOC-41 | GUI-DEVELOPMENT.md | Skripty Tcl/Tk, dialogy, generování GUI, vzhled a testování. | P1 | Plán |
| DOC-42 | COMPATIBILITY.md | Kompatibilita formátů, klientů a serverů, testovací matice, postup upgradu. | P0 | Plán |
| DOC-43 | DEPRECATED-FEATURES.md | Odstraněné či nahrazené komponenty, L, MSYS, staré instalátory a migrační doporučení. | P1 | Plán |

U popisu interního formátu je nezbytné oddělit doloženou specifikaci od pozorovaného chování konkrétní implementace. Neprovádět změny repozitářů ruční úpravou interních souborů.

## 6. Integrace s ostatními nástroji (DOC-44 až DOC-50)

| ID | Soubor | Obsah a výstup | Priorita | Stav |
|---|---|---|---|---|
| DOC-44 | CI-INTEGRATION.md | Návrh integrace buildů, testů a artefaktů do CI/CD bez vymyšlených funkcí. | P1 | Plán |
| DOC-45 | SELF-HOSTED-CI.md | Samostatná infrastruktura na FreeBSD, izolace úloh, zdroje, logy a artefakty. | P1 | Plán |
| DOC-46 | IDE-INTEGRATION.md | Integrace příkazů a stavů BitKeeperu do externích IDE. | P2 | Plán |
| DOC-47 | SCRIPTING.md | Automatizace a integrace pomocí Tcl, POSIX shellu a dostupných rozhraní. | P1 | Plán |
| DOC-48 | AI-INTEGRATION.md | Návrh bezpečné integrace lokálních a vzdálených AI agentů, pravidla přístupu. | P2 | Plán |
| DOC-49 | GIT-INTEROPERABILITY.md | Ověřené možnosti importu/exportu a omezení převodu celé historie. | P1 | Plán |
| DOC-50 | MINIX-WORKFLOW.md | Doporučené členění MINIXu na komponenty, produktové repozitáře a release workflow. | P1 | Plán |

## 7. Distribuce a dlouhodobá údržba (DOC-51 až DOC-60)

| ID | Soubor | Obsah a výstup | Priorita | Stav |
|---|---|---|---|---|
| DOC-51 | LICENSES.md | Licenční inventář projektu a třetích stran, rozdíly source/runtime, notice soubory a podklady DEP-5. | P0 | Návrh existuje |
| DOC-52 | SBOM.md | Metodika evidence komponent, jejich verzí, původu, hashů a licencí. | P1 | Návrh existuje |
| DOC-53 | REPRODUCIBLE-BUILDS.md | Deterministické sestavení a porovnání artefaktů, podmínky reprodukovatelnosti. | P1 | Návrh existuje |
| DOC-54 | OFFLINE-BUILDS.md | Příprava a kontrola archivů, offline kompilace, staging a evidence závislostí. | P1 | Návrh existuje |
| DOC-55 | SUPPORT-MATRIX.md | Stav podpory OS, architektur, toolchainů, Tcl/Tk a rozsah testů. | P0 | Návrh existuje |
| DOC-56 | CHANGELOG.md | Historie modernizace od 7.3.3, doložené změny a nekompatibility. | P1 | Plán |
| DOC-57 | ROADMAP.md | Plán modernizace, dokončené a plánované milníky a jejich závislosti. | P1 | Plán |
| DOC-58 | FAQ.md | Časté otázky k instalaci, licencím, kompatibilitě, práci s repozitářem a migraci. | P2 | Plán |
| DOC-59 | BENCHMARKS.md | Metodika měření času, paměti, úložiště a síťového provozu, bez fiktivních výsledků. | P2 | Plán |
| DOC-60 | RELEASE-CHECKLIST.md | Vydávací checklist včetně testů, první instalace, příslušných licencí, kontrolních součtů, upgradu a rollbacku. | P0 | Návrh existuje |

## 8. Rozšíření podle historické dokumentace bitkeeper.org (DOC-61 až DOC-80)

Následující témata doplňují původní rozsah. Historické manuály a vývojářské poznámky jsou referenční zdroje, nikoli důkaz aktuální funkčnosti. Podrobný registr zdrojů, URL, změn a ověřovacích kroků je v samostatném souboru [BITKEEPER-DOCUMENTATION-SOURCES.md](BITKEEPER-DOCUMENTATION-SOURCES.md).

| ID | Soubor | Obsah a výstup | Priorita | Stav |
|---|---|---|---|---|
| DOC-61 | BAM.md | Binary Asset Management, životní cyklus velkých souborů, úložiště, přenos, zálohování a ztracené objekty. | P0 | Návrh existuje |
| DOC-62 | REPOSITORY-CONFIG.md | Konfigurace repozitáře, uživatele a systému, precedence, dědění a bezpečné výchozí hodnoty. | P1 | Plán |
| DOC-63 | CHECKOUT-MODES.md | Režimy checkout, pracovní soubory, zámky, typy souborů a interakce s nástroji. | P1 | Plán |
| DOC-64 | GUI-USER-GUIDE.md | Grafické nástroje, procházení historie a změn, řešení konfliktů a ověřené platformy Tcl/Tk. | P1 | Plán |
| DOC-65 | REVISION-IDENTITY.md | Revize, identifikátory a klíče, názvy, čas a identita napříč klony. | P1 | Plán |
| DOC-66 | HISTORY-QUERY.md | Historie, rozsahy revizí, značky, filtrování změn a praktické dotazy. | P1 | Plán |
| DOC-67 | DSPEC-REPORTING.md | DSPEC formátování, strojově zpracovatelný výstup, escapování a integrace IDE. | P1 | Plán |
| DOC-68 | FILE-LIFECYCLE.md | Přidávání, změny, přejmenování, přesun, odebrání, obnova a binární soubory. | P1 | Plán |
| DOC-69 | HISTORY-EDITING.md | Rozlišení undo, unpull a případných dalších změn historie; bezpečné postupy na kopii. | P0 | Návrh existuje |
| DOC-70 | PATCH-WORKFLOW.md | Vytvoření, přenos, kontrola a aplikace změn mimo přímé spojení repozitářů. | P1 | Plán |
| DOC-71 | OFFLINE-REPOSITORIES.md | Práce bez sítě, lokální klony a pozdější synchronizace včetně BAM. | P1 | Plán |
| DOC-72 | PRODUCT-LINES.md | Produktové varianty, aliasy, volitelné komponenty a scénáře MINIX. | P1 | Plán |
| DOC-73 | REPOSITORY-TOPOLOGY.md | Centrální, distribuované a gatekeeper uspořádání, mapování repozitářů a zdrojů. | P1 | Plán |
| DOC-74 | REPOSITORY-TRANSACTIONS.md | Hranice transakcí, přenos změn, RESYNC, konzistence komponent a zotavení. | P0 | Návrh existuje |
| DOC-75 | LOCKING-CONCURRENCY.md | Zamykání, souběžné operace, síťové souborové systémy a bezpečná diagnostika. | P0 | Návrh existuje |
| DOC-76 | INTEGRITY-CHECKS.md | Kontroly konzistence, kontrolní součty, rozpoznání poškození a ověření obnovy. | P0 | Návrh existuje |
| DOC-77 | STORAGE-OPTIMIZATION.md | Hardlinky, komprese, diskový prostor, binární objekty a metodika měření. | P1 | Plán |
| DOC-78 | AUDIT-LOGGING.md | Provozní a příkazové logy, retence, důvěryhodnost, audit a ochrana citlivých údajů. | P1 | Plán |
| DOC-79 | TUTORIALS.md | Reprodukovatelná cvičení v lokálních testovacích repozitářích; náhrada historického Test Drive. | P1 | Plán |
| DOC-80 | COMMAND-REFERENCE.md | Přehled ověřených příkazů a voleb, kategorie, odkazy na manuály a kompatibilita. | P1 | Plán |

Příručky mají navazovat na existující manuál, nikoli bez rozmyslu kopírovat veškeré jeho stránky. DOC-61 doplňuje DOC-25 a DOC-16; DOC-64 doplňuje DOC-12 a DOC-41; DOC-72–74 rozšiřují DOC-19, DOC-24, DOC-29 a DOC-50; DOC-75–76 navazují na DOC-13, DOC-16 a DOC-34; DOC-80 slouží jako rozcestník k podrobným příručkám.

## 9. Navržené pořadí realizace

Pořadí zohledňuje současnou modernizaci BitKeeperu, instalátor pro Windows, FreeBSD, Debian 13+ a Arch Linux. Vyšší číslo dokumentu neznamená nižší prioritu.

| Etapa | Dokumenty | Cíl |
|---|---|---|
| A – ověření základů | DOC-01–04, 05, 06, 07, 55 | Aktualizace již vytvořených dokumentů, instalační cesty, závislosti a skutečný rozsah podpory. |
| B – integrita a vydání | DOC-10, 13, 16, 18, 34, 42, 51, 60, 61, 69, 74–76 | Důvěryhodné vydání, kompatibilita a ochrana uživatelských dat. |
| C – praktická příručka | DOC-08, 12, 15, 19–25, 62–68, 70–72, 79–80 | Používání BitKeeperu včetně vnořených repozitářů a řešení konfliktů. |
| D – serverový provoz | DOC-09, 26–33, 73, 78 | Server, autentizace, FreeBSD jail, zrcadlení a obnova. |
| E – modernizace zdrojů | DOC-11, 17, 35–41, 43 | Architektura, standardy, portování a vývoj nových funkcí. |
| F – infrastruktura a integrace | DOC-14, 44–50 | CI, openQA, IDE, automatizace, Git a MINIX. |
| G – údržba a konsolidace | DOC-52–54, 56–59, 77 | SBOM, reprodukovatelnost, offline buildy, historie, roadmap, FAQ a benchmarky. |

### Doporučená nejbližší sada po již připravených návrzích

1. **Ochrana dat:** DOC-76, DOC-75, DOC-74, DOC-69 a DOC-61 – zpracovány jako zdrojově podložené pracovní příručky, runtime kvalifikace otevřena. Navázat DOC-10, DOC-13, DOC-34, DOC-42 a porovnat existující návrh DOC-16.
2. **MINIX a větší projekty:** DOC-19, DOC-24, DOC-50, DOC-72, DOC-73 a DOC-71; porovnat existující návrh nested-repositories.
3. **GUI a integrace:** DOC-64, DOC-67, DOC-66, DOC-46 a DOC-14; použít ověřené příkazy a testovací scénáře.
4. **Praktická reference:** DOC-79 a DOC-80; historická cvičení přepsat pro lokální prostředí a zdokumentované verze.

## 10. Struktura budoucího dokumentačního stromu

Jde o návrh výsledného členění, nikoli požadavek na přesun nebo zápis souborů do GitHubu.

```text
README.md
CHANGELOG.md
ROADMAP.md
FAQ.md
docs/
├── getting-started/
├── installation/
├── user-guide/
├── administration/
├── architecture/
├── development/
├── integration/
├── testing/
├── packaging/
├── security/
├── reference/
└── migration/
```

Stávající strukturu historické dokumentace, manuálových stránek a generovaného helpu nejdříve analyzovat. Nová struktura ji nesmí bez prověření narušit. Duplicitní témata řešit křížovými odkazy (například zálohování jednotlivého repozitáře oproti obnově celého serveru).

## 11. Standard každého dokumentu

Každý budoucí soubor bude obsahovat:

1. Účel, cílovou skupinu a předpoklady.
2. Stav podpory: implementováno, experimentální, plánováno nebo historické.
3. Konkrétní ověřené příkazy a příklady; označení návrhových příkladů.
4. Význam voleb a očekávaný výsledek.
5. Omezení pro jednotlivé OS a architektury.
6. Postup kontroly a řešení nejčastějších chyb.
7. Bezpečnostní a kompatibilitní upozornění tam, kde jsou relevantní.
8. Odkazy na související dokumenty.
9. Podklady ze zdrojového kódu a CI, ideálně fixované na konkrétní commit.
10. Datum poslední kontroly a seznam otevřených otázek.

### Akceptační kritéria

- [ ] Příkazy odpovídají skutečně dostupnému rozhraní dané verze.
- [ ] Matice podpory neodvozuje úspěch neotestovaných konfigurací.
- [ ] Preview, experimentální funkce a návrhy jsou jednoznačně označeny.
- [ ] Výsledky staršího CI uvádějí testovaný commit, nikoli automaticky aktuální stav.
- [ ] Příklady nevyžadují destruktivní zásahy do produkčních dat.
- [ ] Ukázky zachovávají bezpečná oprávnění a neobsahují soukromé údaje.
- [ ] Text nemá vnitřní rozpory s ostatní dokumentací.
- [ ] Markdown je čitelný a samostatně použitelný.
- [ ] Dokument je odevzdán zde, bez změn v GitHubu.

## 12. Referenční podklady pro další tvorbu

- [Hlavní README v master](https://github.com/lukascernohorsky/bitkeeper/blob/master/README.md)
- [Distribuční balíčky](https://github.com/lukascernohorsky/bitkeeper/blob/master/packaging/README.md)
- [Nativní Windows preview](https://github.com/lukascernohorsky/bitkeeper/blob/master/doc/windows-native-preview.md)
- [Přenositelnost a cross-kompilace](https://github.com/lukascernohorsky/bitkeeper/blob/master/doc/build-portability.md)
- [Oficiální historická dokumentace](https://www.bitkeeper.org/documentation.html)
- [Manuálové stránky](https://www.bitkeeper.org/man/)
- [Historické vývojářské poznámky](https://www.bitkeeper.org/src-notes/)
- [Registr podkladů a požadovaných úprav](BITKEEPER-DOCUMENTATION-SOURCES.md)
- [Historický referenční zdroj](https://github.com/lukascernohorsky/bitkeeper/tree/7.3.3-source)

V další etapě kontrolovat také configure, Makefile, manifest závislostí, CI workflow, platformní skripty, zdrojové hlavičky, manuály a regresní testy vztahující se k jednotlivým tématům.

## 13. Současný stav tohoto plánu

- Celkem **80 dokumentačních témat**; 20 nových (DOC-61–80) vychází z historických materiálů BitKeeperu.
- 19 položek má připravený návrh (DOC-01–04, deset dokumentů v první sadě z 20. 12. 2026 a DOC-61, 69, 74–76 v druhé sadě). Čtyři další mají související dřívější příručku (DOC-08, 09, 16, 19), kterou je třeba obsahově porovnat. DOC-05 navazuje na existující README v repo. Tyto stavy nejsou potvrzením funkčnosti nebo schválením dokumentů.
- 56 témat je označeno jako plán; jde o plán práce, ne o hotové dokumenty. Číslování navazuje na vlastní dokumentační plán, nikoli na ID GitHub PR.
- Poslední známý podklad sady z 20. 12. 2026: master, commit `a53249c945e8eaef36de2e6226aea58e9b6fb6b5`. Nejde o nové ověření hlavy větve.
- Historické zdroje byly zahrnuty do registru podkladů; aktuální rozhraní, implementace a testy musí být ověřeny v příslušném commitu před publikováním příruček.
- Během této aktualizace nebyl proveden commit, změna GitHubu, vytvoření PR ani spuštění CI.

### Druhá realizační sada – 20. 12. 2026

Na masteru byla čtením GitHub API potvrzena revize `a53249c945e8eaef36de2e6226aea58e9b6fb6b5`. Nové návrhy byly uloženy do ChatGPT:

| DOC | Soubor | Stav |
|---|---|---|
| 61 | DOC-61-BAM.md | Zdrojově doložená pracovní příručka |
| 69 | DOC-69-HISTORY-EDITING.md | Zdrojově doložená pracovní příručka |
| 74 | DOC-74-REPOSITORY-TRANSACTIONS.md | Zdrojově doložená pracovní příručka |
| 75 | DOC-75-LOCKING-CONCURRENCY.md | Zdrojově doložená pracovní příručka |
| 76 | DOC-76-INTEGRITY-CHECKS.md | Zdrojově doložená pracovní příručka |

U každé zůstává otevřeno praktické ověření scénářů na konkrétních platformách. Dále doporučeno: DOC-10 (migrace), DOC-42 (kompatibilita), DOC-34 (formát), DOC-13 (bezpečnost). Související již vytvořený návrh DOC-16 nejprve porovnat a doplnit. GitHub pouze čten, bez CI, commitu či PR.
