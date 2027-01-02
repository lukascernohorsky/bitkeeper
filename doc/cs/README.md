# Dokumentace BitKeeperu (DOC-01 až DOC-80)

Tento rozcestník propojuje 80 tematických kapitol s existujícími soubory v repozitáři. DOC-05, DOC-08, DOC-09, DOC-16 a DOC-19 odkazují na existující anglické příručky místo vytváření duplicit. Stav testů: [PR #207](https://github.com/lukascernohorsky/bitkeeper/pull/207), commit [`57904f16f162a0f6e83ceea7ae18d4e1fe6c76e1`](https://github.com/lukascernohorsky/bitkeeper/commit/57904f16f162a0f6e83ceea7ae18d4e1fe6c76e1); 11 úspěšných workflow, 64 úloh. Podrobné hranice jsou v [matici platformní podpory](DOC-55-SUPPORT-MATRIX.md). U starších příruček zůstává uveden jejich původní podklad; nové CI neověřuje automaticky každý příklad.

- [Aktuální mapa dokumentace](../documentation-status.md)
- [Plán údržby dokumentace](BITKEEPER-DOCUMENTATION-PLAN.md)
- [D82 – audit manuálů a automatické kontroly](DOC-82-MANUAL-AUDIT.md)
- [D83 – adaptivní nativní vzhled grafických nástrojů](DOC-83-NATIVE-GUI.md)
- [Registr historických zdrojů](BITKEEPER-DOCUMENTATION-SOURCES.md)
- [Validace Linuxových testovacích balíčků](../bitkeeper-linux-ci-package-validation.md)

## Základy, instalace a používání

| ID | Příručka | Téma |
| --- | --- | --- |
| DOC-01 | [INSTALL.md](INSTALL.md) | Instalace na FreeBSD, Debian 13+, Arch Linux a Windows; další OS dle matice; CLI a GUI; kontrola instalace. |
| DOC-02 | [BUILD.md](BUILD.md) | Kompilace, configure, systémové a privátní závislosti, oddělené objekty a cross-build. |
| DOC-03 | [PACKAGING.md](PACKAGING.md) | Debian, FreeBSD a Arch balíčky, staging, lokální artefakty; OBS až po dokončení receptur. |
| DOC-04 | [TESTING.md](TESTING.md) | Lokální testy, regresní sada, výsledky CI a podmínky vydání. |
| DOC-05 | [README.md](../../README.md) | Přehled projektu, stav modernizace, rychlý start, licence a odkazy na příručky. |
| DOC-06 | [DOC-06-WINDOWS.md](DOC-06-WINDOWS.md) | Nativní kompilace, instalace, portable ZIP, Tcl/Tk a redistributable. |
| DOC-07 | [DOC-07-DEPENDENCIES.md](DOC-07-DEPENDENCIES.md) | Inventář externích knihoven, verze, účel, konfigurace a licenční odkazy. |
| DOC-08 | [user-guide.md](../user-guide.md) | Založení repozitáře, změny, commit, clone, pull, push, historie a běžné pracovní postupy. |
| DOC-09 | [server-administration.md](../server-administration.md) | Správa uživatelů, repozitářů, oprávnění a serverového provozu. |
| DOC-10 | [DOC-10-MIGRATION.md](DOC-10-MIGRATION.md) | Přechod mezi historickou a modernizovanou verzí, export/import a validační postup. |
| DOC-11 | [DOC-11-ARCHITECTURE.md](DOC-11-ARCHITECTURE.md) | Komponenty systému, jejich role a hranice; vztah CLI, GUI, protokolu a úložiště. |
| DOC-12 | [DOC-12-TCL-TK.md](DOC-12-TCL-TK.md) | Kompatibilita 8.6 a 9.x, privátní runtime, grafické nástroje a nastavení. |
| DOC-13 | [DOC-13-SECURITY.md](DOC-13-SECURITY.md) | Bezpečnostní model, aktualizace, konfigurace, hlášení zranitelností a rizika. |
| DOC-14 | [DOC-14-OPENQA.md](DOC-14-OPENQA.md) | Návrh scénářů pro openQA, integrace artefaktů a kontrola pokrytí testů. |
| DOC-15 | [DOC-15-TROUBLESHOOTING.md](DOC-15-TROUBLESHOOTING.md) | Diagnostika problémů sestavení, běhu, sítě, GUI a repozitářů. |
| DOC-16 | [backup-recovery.md](../backup-recovery.md) | Zálohování repozitářů, obnovovací zkouška a ověřování integrity. |
| DOC-17 | [DOC-17-CONTRIBUTING.md](DOC-17-CONTRIBUTING.md) | Vývojový proces, pravidla příspěvků, testování a revize změn. |
| DOC-18 | [DOC-18-RELEASE.md](DOC-18-RELEASE.md) | Stabilní verze, tagy, artefakty, publikace a postup návratu na starší verzi. |
| DOC-19 | [nested-repositories.md](../nested-repositories.md) | Komponenty, produktové repozitáře, jejich vazby, vývoj a verzování celku. |

## Práce s historií a serverový provoz

| ID | Příručka | Téma |
| --- | --- | --- |
| DOC-20 | [DOC-20-BRANCHING.md](DOC-20-BRANCHING.md) | Organizace vývoje, stabilních verzí a větví; vysvětlení rozdílů proti Git. |
| DOC-21 | [DOC-21-MERGING.md](DOC-21-MERGING.md) | Slučování změn, konflikty, kontrola výsledků a bezpečné pracovní postupy. |
| DOC-22 | [DOC-22-CHANGESETS.md](DOC-22-CHANGESETS.md) | Changesety, jejich identifikace, historie, závislosti a zobrazení změn. |
| DOC-23 | [DOC-23-HOOKS-TRIGGERS.md](DOC-23-HOOKS-TRIGGERS.md) | Dostupné triggery, jejich životní cyklus, konfigurace, návratové kódy a příklady. |
| DOC-24 | [DOC-24-PARTIAL-CHECKOUT.md](DOC-24-PARTIAL-CHECKOUT.md) | Ověřené možnosti práce s podmnožinou komponent a omezení oproti jiným VCS. |
| DOC-25 | [DOC-25-LARGE-REPOSITORIES.md](DOC-25-LARGE-REPOSITORIES.md) | Rozsáhlé projekty, binární soubory, spotřeba úložiště a výkon; měřitelné postupy. |
| DOC-26 | [DOC-26-SERVER-SETUP.md](DOC-26-SERVER-SETUP.md) | Nastavení dostupného serverového režimu, služby, adresáře, ověření spojení. |
| DOC-27 | [DOC-27-FREEBSD-JAIL.md](DOC-27-FREEBSD-JAIL.md) | Provoz na FreeBSD v jailu, ZFS, síťová konfigurace, oddělení oprávnění a zálohy. |
| DOC-28 | [DOC-28-AUTHENTICATION.md](DOC-28-AUTHENTICATION.md) | SSH klíče, autentizace, oprávnění, konfigurace a omezení jednotlivých transportů. |
| DOC-29 | [DOC-29-NETWORK-PROTOCOL.md](DOC-29-NETWORK-PROTOCOL.md) | Vzdálené operace, komunikační protokoly, kompatibilita a konfigurace transportu. |
| DOC-30 | [DOC-30-MIRRORING.md](DOC-30-MIRRORING.md) | Zrcadlení, pravidelná synchronizace, kontrola konzistence a řešení rozporů. |
| DOC-31 | [DOC-31-MONITORING.md](DOC-31-MONITORING.md) | Sledování procesů, logů, dostupnosti, disku a chyb; doporučené kontroly. |
| DOC-32 | [DOC-32-WEB-INTERFACE.md](DOC-32-WEB-INTERFACE.md) | Rozsah existujícího webového rozhraní, jeho nasazení a přístupové hranice. |
| DOC-33 | [DOC-33-DISASTER-RECOVERY.md](DOC-33-DISASTER-RECOVERY.md) | Obnova serveru a celé infrastruktury po havárii, včetně ověření obnovy dat. |

## Architektura, vývoj a integrace

| ID | Příručka | Téma |
| --- | --- | --- |
| DOC-34 | [DOC-34-REPOSITORY-FORMAT.md](DOC-34-REPOSITORY-FORMAT.md) | Vnitřní formát repozitáře, struktura metadata, invarianty a zpětná kompatibilita. |
| DOC-35 | [DOC-35-SCCS-FORMAT.md](DOC-35-SCCS-FORMAT.md) | Ukládání historie SCCS, BitKeeper rozšíření, formát revizí a příklady. |
| DOC-36 | [DOC-36-LIBBK.md](DOC-36-LIBBK.md) | Interní knihovny, jejich skutečné názvy, rozhraní a pravidla použití. |
| DOC-37 | [DOC-37-COMMAND-DEVELOPMENT.md](DOC-37-COMMAND-DEVELOPMENT.md) | Přidání příkazu, registrace, implementace, manuál a regresní test. |
| DOC-38 | [DOC-38-CODING-STANDARDS.md](DOC-38-CODING-STANDARDS.md) | Doporučené standardy pro C17, Tcl/Tk, POSIX shell, přenositelnost a kontrolu chyb. |
| DOC-39 | [DOC-39-SOURCE-TREE.md](DOC-39-SOURCE-TREE.md) | Přehled adresářů a klíčových souborů, generované výstupy a vazby mezi částmi. |
| DOC-40 | [DOC-40-PORTING.md](DOC-40-PORTING.md) | Přidání platformy a architektury, toolchain, ABI, podmíněná kompilace a testování. |
| DOC-41 | [DOC-41-GUI-DEVELOPMENT.md](DOC-41-GUI-DEVELOPMENT.md) | Skripty Tcl/Tk, dialogy, generování GUI, vzhled a testování. |
| DOC-42 | [DOC-42-COMPATIBILITY.md](DOC-42-COMPATIBILITY.md) | Kompatibilita formátů, klientů a serverů, testovací matice, postup upgradu. |
| DOC-43 | [DOC-43-DEPRECATED-FEATURES.md](DOC-43-DEPRECATED-FEATURES.md) | Odstraněné či nahrazené komponenty, L, MSYS, staré instalátory a migrační doporučení. |
| DOC-44 | [DOC-44-CI-INTEGRATION.md](DOC-44-CI-INTEGRATION.md) | Návrh integrace buildů, testů a artefaktů do CI/CD bez vymyšlených funkcí. |
| DOC-45 | [DOC-45-SELF-HOSTED-CI.md](DOC-45-SELF-HOSTED-CI.md) | Samostatná infrastruktura na FreeBSD, izolace úloh, zdroje, logy a artefakty. |
| DOC-46 | [DOC-46-IDE-INTEGRATION.md](DOC-46-IDE-INTEGRATION.md) | Integrace příkazů a stavů BitKeeperu do externích IDE. |
| DOC-47 | [DOC-47-SCRIPTING.md](DOC-47-SCRIPTING.md) | Automatizace a integrace pomocí Tcl, POSIX shellu a dostupných rozhraní. |
| DOC-48 | [DOC-48-AI-INTEGRATION.md](DOC-48-AI-INTEGRATION.md) | Návrh bezpečné integrace lokálních a vzdálených AI agentů, pravidla přístupu. |
| DOC-49 | [DOC-49-GIT-INTEROPERABILITY.md](DOC-49-GIT-INTEROPERABILITY.md) | Ověřené možnosti importu/exportu a omezení převodu celé historie. |
| DOC-50 | [DOC-50-MINIX-WORKFLOW.md](DOC-50-MINIX-WORKFLOW.md) | Doporučené členění MINIXu na komponenty, produktové repozitáře a release workflow. |

## Vydávání, podpora a údržba

| ID | Příručka | Téma |
| --- | --- | --- |
| DOC-51 | [DOC-51-LICENSES.md](DOC-51-LICENSES.md) | Licenční inventář projektu a třetích stran, rozdíly source/runtime, notice soubory a podklady DEP-5. |
| DOC-52 | [DOC-52-SBOM.md](DOC-52-SBOM.md) | Metodika evidence komponent, jejich verzí, původu, hashů a licencí. |
| DOC-53 | [DOC-53-REPRODUCIBLE-BUILDS.md](DOC-53-REPRODUCIBLE-BUILDS.md) | Deterministické sestavení a porovnání artefaktů, podmínky reprodukovatelnosti. |
| DOC-54 | [DOC-54-OFFLINE-BUILDS.md](DOC-54-OFFLINE-BUILDS.md) | Příprava a kontrola archivů, offline kompilace, staging a evidence závislostí. |
| DOC-55 | [DOC-55-SUPPORT-MATRIX.md](DOC-55-SUPPORT-MATRIX.md) | Stav podpory OS, architektur, toolchainů, Tcl/Tk a rozsah testů. |
| DOC-56 | [DOC-56-CHANGELOG.md](DOC-56-CHANGELOG.md) | Historie modernizace od 7.3.3, doložené změny a nekompatibility. |
| DOC-57 | [DOC-57-ROADMAP.md](DOC-57-ROADMAP.md) | Plán modernizace, dokončené a plánované milníky a jejich závislosti. |
| DOC-58 | [DOC-58-FAQ.md](DOC-58-FAQ.md) | Časté otázky k instalaci, licencím, kompatibilitě, práci s repozitářem a migraci. |
| DOC-59 | [DOC-59-BENCHMARKS.md](DOC-59-BENCHMARKS.md) | Metodika měření času, paměti, úložiště a síťového provozu, bez fiktivních výsledků. |
| DOC-60 | [DOC-60-RELEASE-CHECKLIST.md](DOC-60-RELEASE-CHECKLIST.md) | Vydávací checklist včetně testů, první instalace, příslušných licencí, kontrolních součtů, upgradu a rollbacku. |

## Pokročilá reference a praktické postupy

| ID | Příručka | Téma |
| --- | --- | --- |
| DOC-61 | [DOC-61-BAM.md](DOC-61-BAM.md) | Binary Asset Management, životní cyklus velkých souborů, úložiště, přenos, zálohování a ztracené objekty. |
| DOC-62 | [DOC-62-REPOSITORY-CONFIG.md](DOC-62-REPOSITORY-CONFIG.md) | Konfigurace repozitáře, uživatele a systému, precedence, dědění a bezpečné výchozí hodnoty. |
| DOC-63 | [DOC-63-CHECKOUT-MODES.md](DOC-63-CHECKOUT-MODES.md) | Režimy checkout, pracovní soubory, zámky, typy souborů a interakce s nástroji. |
| DOC-64 | [DOC-64-GUI-USER-GUIDE.md](DOC-64-GUI-USER-GUIDE.md) | Grafické nástroje, procházení historie a změn, řešení konfliktů a ověřené platformy Tcl/Tk. |
| DOC-65 | [DOC-65-REVISION-IDENTITY.md](DOC-65-REVISION-IDENTITY.md) | Revize, identifikátory a klíče, názvy, čas a identita napříč klony. |
| DOC-66 | [DOC-66-HISTORY-QUERY.md](DOC-66-HISTORY-QUERY.md) | Historie, rozsahy revizí, značky, filtrování změn a praktické dotazy. |
| DOC-67 | [DOC-67-DSPEC-REPORTING.md](DOC-67-DSPEC-REPORTING.md) | DSPEC formátování, strojově zpracovatelný výstup, escapování a integrace IDE. |
| DOC-68 | [DOC-68-FILE-LIFECYCLE.md](DOC-68-FILE-LIFECYCLE.md) | Přidávání, změny, přejmenování, přesun, odebrání, obnova a binární soubory. |
| DOC-69 | [DOC-69-HISTORY-EDITING.md](DOC-69-HISTORY-EDITING.md) | Rozlišení undo, unpull a případných dalších změn historie; bezpečné postupy na kopii. |
| DOC-70 | [DOC-70-PATCH-WORKFLOW.md](DOC-70-PATCH-WORKFLOW.md) | Vytvoření, přenos, kontrola a aplikace změn mimo přímé spojení repozitářů. |
| DOC-71 | [DOC-71-OFFLINE-REPOSITORIES.md](DOC-71-OFFLINE-REPOSITORIES.md) | Práce bez sítě, lokální klony a pozdější synchronizace včetně BAM. |
| DOC-72 | [DOC-72-PRODUCT-LINES.md](DOC-72-PRODUCT-LINES.md) | Produktové varianty, aliasy, volitelné komponenty a scénáře MINIX. |
| DOC-73 | [DOC-73-REPOSITORY-TOPOLOGY.md](DOC-73-REPOSITORY-TOPOLOGY.md) | Centrální, distribuované a gatekeeper uspořádání, mapování repozitářů a zdrojů. |
| DOC-74 | [DOC-74-REPOSITORY-TRANSACTIONS.md](DOC-74-REPOSITORY-TRANSACTIONS.md) | Hranice transakcí, přenos změn, RESYNC, konzistence komponent a zotavení. |
| DOC-75 | [DOC-75-LOCKING-CONCURRENCY.md](DOC-75-LOCKING-CONCURRENCY.md) | Zamykání, souběžné operace, síťové souborové systémy a bezpečná diagnostika. |
| DOC-76 | [DOC-76-INTEGRITY-CHECKS.md](DOC-76-INTEGRITY-CHECKS.md) | Kontroly konzistence, kontrolní součty, rozpoznání poškození a ověření obnovy. |
| DOC-77 | [DOC-77-STORAGE-OPTIMIZATION.md](DOC-77-STORAGE-OPTIMIZATION.md) | Hardlinky, komprese, diskový prostor, binární objekty a metodika měření. |
| DOC-78 | [DOC-78-AUDIT-LOGGING.md](DOC-78-AUDIT-LOGGING.md) | Provozní a příkazové logy, retence, důvěryhodnost, audit a ochrana citlivých údajů. |
| DOC-79 | [DOC-79-TUTORIALS.md](DOC-79-TUTORIALS.md) | Reprodukovatelná cvičení v lokálních testovacích repozitářích; náhrada historického Test Drive. |
| DOC-80 | [DOC-80-COMMAND-REFERENCE.md](DOC-80-COMMAND-REFERENCE.md) | Přehled ověřených příkazů a voleb, kategorie, odkazy na manuály a kompatibilita. |
