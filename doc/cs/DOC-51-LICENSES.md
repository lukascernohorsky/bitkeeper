# DOC-51 — Licence a kontrola před distribucí

**Podklad:** master `a53249c945e8eaef36de2e6226aea58e9b6fb6b5`; 20. 12. 2026.  
**Stav:** provozní dokument odvozený z existujícího licenčního auditu `vendor/LICENSES.md`, zejména Stable snapshot review (DOC-04). Není právním posouzením, úplným souborem DEP-5 ani schválením redistribuce.

## 1. Základní pravidlo

Projektové LICENSE (Apache-2.0) a NOTICE zachovat; tyto dokumenty neznamenají, že každý tracked soubor a každá přibalená knihovna má stejnou licenci. Evidovat skutečně distribuovaný obsah, ne pouze používané závislosti.

## 2. Primární licence připnutých externích komponent

| Komponenta | Verze | Oznámená hlavní licence podle existujícího auditu |
|---|---|---|
| LibTomMath | 1.3.0 | Unlicense |
| LibTomCrypt | 1.18.2 | Public-domain dedication nebo WTFPL-2.0 (dle upstream textu) |
| PCRE2 | 10.49 | BSD-3-Clause WITH PCRE2-exception; JIT/SLJIT odlišné podmínky |
| LZ4 | 1.11.1 | BSD-2-Clause pro lib/; mimo lib/ GPL-2.0-or-later, není-li uvedeno jinak |
| zlib | 1.4 | Zlib |
| Tcl | 9.1.0 | Tcl license terms, další výjimky a nested komponenty |
| Tk | 9.1.0 | Tcl license terms, další výjimky a nested komponenty |

Původní audit odlišuje licence všech sedmi upstream primárních komponent a pojmenované nested notice soubory. Při distribuci přiložit originální texty z přesných archivů. Nevyrobit z této souhrnné tabulky univerzální license file. Audit zahrnuje mimo jiné Tcl utf8proc, Unicode texty, bundled zlib/LibTomMath a Tk SheenBidi; seznam je v vendor/LICENSES.md.

## 3. Vztah k formě distribuce

| Formát | Co zkontrolovat |
|---|---|
| core source tar.gz | Celý commitnutý strom včetně historických GNU utilit, tracked binárek a patchů |
| full source tar.gz | Core + všech sedm přesných archivů a jejich vnořený obsah |
| Systémový .deb/.pkg | Skutečný staging, runtime závislosti, původní projektové a další povinné notice soubory |
| Windows CLI ZIP | Staticky linkované vstupy a dodané notices, runtime importy, toolchain provenance |
| Windows Setup/Portable | CLI + privátní Tcl/Tk a jejich DLL, nested licence, ledger a audit PE importů |
| Instalační balíček | Vše předešlé + installer engine, signing tooling a přibalené součásti |

System mode snižuje duplicitu privátních knihoven, neodstraňuje povinnost prověřit distribuované soubory projektu. Aktuální Windows preview nevyžaduje samostatný Microsoft Visual C++ Redistributable. Kontrolujte vložené licenční texty, skutečné importy a původ staticky linkovaných runtime knihoven proti [Windows příručce](../windows-native-preview.md), nikoli staré požadavky na redistributable.

## 4. Neuzavřené historické komponenty

Starší audit popisoval 61 MSYS EXE/DLL. Nejnovější část auditu pro stable commit 74f05bd83ff89b6ccce2108f8ba225bad934917a uvádí, že tracked MSYS runtime již ve stromu není. Toto je důležité odlišit od historických popisů v témže dokumentu. Zůstávají následující tracked soubory z extension-based inventáře tohoto snapshotu:

| Soubor | Otevřený bod |
|---|---|
| src/win32/dll/scc/lib/bkscc.dll | Původ, zdroj, licence, skutečné doručení |
| src/win32/dll/shellx/lib/BkShellX.dll | Totéž |
| src/win32/dll/shellx/lib/BkShellX64.dll | Totéž |
| src/win32/dll/shellx/src/zip.exe | Verze, původ, zdroj, licenční podmínky |

Nebylo znovu enumerováno celé aktuální Git tree. Záznam není tvrzením, že tyto soubory jsou součástí výsledného Windows ZIPu. Protože `dist-core` exportuje celý sledovaný strom, vyřešení jen runtime artefaktu je nedostatečné pro source release.

Dále podle existujícího auditu: GNU diffutils/patch a WinCtl mají doložené GPL-2.0-or-later části, Blat má vlastní podmínky a poděkování. Zkontrolovat souborové výjimky, odpovídající zdrojový kód, původ a případné odlišné licence. Nelze předpokládat MPL, GPL či Apache licenci v jiném souboru bez evidence.

## 5. Vytvoření úplného inventáře

1. Zafixovat přesnou revizi a způsob source/binary release.
2. Vypsat sledované soubory a skutečný obsah build artefaktů.
3. Každému záznamu přiřadit původ, držitele a roky z originálních textů, licenci, cestu k důkazu a způsob dodání.
4. Oddělit vlastní kód, upstream archivy, patche, generované výstupy a systémové závislosti. U přibalených binárek doložit odpovídající zdroj a redistribuční podmínky před schválením.
5. Prověřit povinné licence, copyright notices a nested podmínky. Porovnat distribuovaný soubor s originálem.
6. Připravit reálný Debian DEP-5 a schválené release metadata; nepublikovat provizorní lokální fallback jako úplný inventář.
7. Dodržet případné povinnosti dostupnosti zdrojových kódů a notice souborů; neuzavřený případ před distribucí zkontrolovat příslušným odborným review.

Šablona inventáře:

| Path / archive member | Component | Origin/revision | Copyright | License expression | Evidence path | Source / linked / staged | Status |
|---|---|---|---|---|---|---|---|
| _doplnit po kontrole_ | | | | | | | open |

## 6. Release gate

- [ ] Kompletní inventář exact source archivu včetně binárních souborů a souborových výjimek.
- [ ] Audit všech patchů a odpovídajících upstream zdrojů.
- [ ] Povinné originální licence v přesných výsledných artefaktech.
- [ ] Shoda notice ledgeru, architektur a inventáře Windows runtime.
- [ ] Přezkum statických/dynamických knihoven a licence compiler runtime.
- [ ] Samostatný přezkum licenčních metadat každého zdrojového a binárního balíčku v RPM, Arch, Alpine, Gentoo a FreeBSD.
- [ ] Debian DEP-5, skutečných maintainer údajů, changelog a policy checks.
- [ ] Případné oprávnění pro podpis, installer a redistribuci všech součástí.
- [ ] Schválený release konkrétních artefaktů; žádné publikování při otevřené licenční bráně.

Přítomnost SHA-256, pozitivní build test a shoda notice ledgeru neposuzují právní kompatibilitu všech souborů. Jsou pouze důkazy integrity a propagace známých notice souborů.

Konkrétní otevřený bod: současné recepty RPM, Arch, Alpine a Gentoo a místní/referenční metadata FreeBSD uvádějí pouze primární licenci projektu Apache-2.0. Zdrojový core archiv přitom obsahuje sledované zdroje GNU diffutils, GNU patch a WinCtl s GPL-2.0-or-later (`src/gnu/diffutils/diff.c`, `src/gnu/patch/patch.c`, `src/win32/pub/winctl/LICENSE`). Full archiv navíc obsahuje třetí strany a jejich vnořené podmínky. Zachování GNU COPYING při instalaci samo o sobě neprokazuje, že je GNU kód zlinkován do nativní binárky. Před publikováním je nutné odděleně prověřit skutečné obsahové inventáře zdrojových archivů, SRPM, binárních balíčků, instalátorů a linkovaných závislostí a podle výsledku upravit metadata; neměníme tím primární licenci projektu a netvrdíme, že je právní inventář kompletní. Viz [balíčkování](../../packaging/README.md).

## Podklady

[LICENSE](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/LICENSE) · [NOTICE](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/NOTICE) · [Existující detailní licenční audit](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/vendor/LICENSES.md#stable-snapshot-review-doc-04) · [Vendor manifest](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/vendor/sources.lock) · [Formát Debian copyright 1.0](https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/).

Tento praktický návod nenahrazuje existující chronologický audit. Při tvorbě nebyly nové upstream archivy získávány ani proveden nový právní audit.
