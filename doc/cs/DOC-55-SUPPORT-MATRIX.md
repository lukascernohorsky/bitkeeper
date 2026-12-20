# DOC-55 — Matice platformní podpory

**Podklad:** master `a53249c945e8eaef36de2e6226aea58e9b6fb6b5`; kontrola 20. 12. 2026.  
**Význam:** historická doložená validace převzatá z build portability auditů, nikoliv nový CI report nebo garance každé kombinace. Stabilní revizi produkčního artefaktu vždy ověřit zvlášť.

## Úrovně podpory

- **Doloženo** — dříve prošla konkrétní matice nebo konkrétní smoke/regresní test.
- **Preview** — funkční vývojový artefakt v testovaných cestách; klientská certifikace nebo installer může chybět.
- **Experimentální** — existuje dokumentovaný postup, nikoliv ekvivalentní CI důkaz.
- **Plán** — zamýšlený cíl bez doložené implementace/testu ve vybraném podkladu.
- **Historické** — zmíněno původním projektem, bez aktuálního potvrzení.

## Operační systémy

| Platforma | Architektura | Stav | Poznámka |
|---|---|---|---|
| Debian 13, Linux GNU | AMD64 / ARM64 | Doloženo | Native CLI/GUI, závislosti a build/package v dřívější CI; publikační cíl 13+ |
| FreeBSD 15.0 | AMD64 | Doloženo pro CLI | Nativní build a CLI smoke; dřívější Xvfb problém brání potvrzení GUI v 15.0 |
| FreeBSD 15.1 | AMD64 | Doloženo pro vybrané GUI/CLI cesty | Cross artefakt s ABI 15.0 prošel GUI smoke a repozitářové operace |
| FreeBSD 15.2-STABLE | AMD64 | Neověřeno v této matici | Vyžaduje samostatnou validaci; nepředpokládat shodu se 15.1 |
| Windows x64 | AMD64 | Preview | Native CLI, GUI, repo operace; klientská první instalace samostatně |
| Windows x64 (WOW64) | i686 | Preview | 32bit program na x64, nikoli důkaz nativního 32bit OS |
| Windows ARM64 | ARM64 | Preview | Native GUI/CLI na ARM64 runneru |
| Windows nativní x86 / emulace x64 na ARM64 | různé | Neověřeno | Výslovně mimo doloženou consumer matici |
| Fedora a Ubuntu | podle cíle | Experimentální | Kandidátní system build dle instalační příručky |
| Arch Linux a odnože | podle cíle | Plán / neověřeno | Prověřit nativní build, závislosti, PKGBUILD a testy; nepublikovat před validací |
| macOS | podpora dle budoucího CI | Experimentální | Homebrew postup je výchozí bod, nikoliv certifikace |
| Gentoo, Alpine, openSUSE, NetBSD, OpenBSD, Solaris a další | podle cíle | Plán nebo historické | Vyžadují nezávislé ověření toolchainu a runtime; Alpine musl je samostatný portovací cíl |

## Build konfigurace

| Konfigurace | Doložené hranice |
|---|---|
| Tcl/Tk 8.6 | Vybrané Unix system konfigurace; GUI smoke zvlášť |
| Tcl/Tk 9.1.0 | Připnutý privátní runtime, vybrané Unix a Windows testy |
| Novější Tcl/Tk | Přijatelnost podle probe neznamená podporu všech funkcí |
| Linux AMD64 → ARM64 | Historicky ověřené system/private C a privátní Tcl/Tk varianty, výkon/kompatibilita na targetu zvlášť |
| Linux → FreeBSD | x86_64-unknown-freebsd15.0, Clang/LLD, konkrétní sysroot, privátní C knihovny a system Tcl/Tk |
| Object build | Unix system/bundled, read-only source a oddělené pracovní stromy ve dřívějším CI |
| Windows object build | Mimo doložený Unix object frontend |
| Debian .deb, FreeBSD .pkg | Lokální unsigned referenční balíčky, ne schválené distribuční balíčky |
| RPM, Arch balení | Další etapa; neoznačovat za hotová vydání |
| Windows installer a podpis | Samostatná práce mimo toto potvrzení preview |

## Historické důkazy

Z auditního dokumentu: pro commit c31c009ebfef5b488dd232c6d4f4152d5ef24d0c prošlo 22 jobů pěti workflow:

- [Build/package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49086167710)
- [Reproducibility](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49086167836)
- [Linux cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49086167719)
- [FreeBSD cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49086167702)
- [Legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/49086167765)

Pozdější Windows důkaz v auditním dokumentu: [run 50135302659](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50135302659), commit aa2972a5a34d6a487f33a269e3d63f45f60cfe79, všech 23 Windows jobů včetně consumer matic; audit zároveň uvádí jeden neúspěšný legacy in-tree trigger test v samostatném workflow. Nepoužívat samotný zelený Windows běh jako certifikaci celého projektu. Vše jsou údaje z již existujícího auditu, nikoli dnešní živé načtení všech běhů.

## Test pro přidání nové kombinace

1. Identifikovat OS, verzi, architekturu, libc, kompilátor, GNU make, Tcl/Tk a poskytovatele knihoven.
2. Provést čistý build, staging a CLI smoke; pokud poskytujeme GUI, také skutečný GUI test.
3. Na cílovém systému provést regresní operace repozitáře a sadu kompatibility. Cross-build link sám nestačí.
4. Pro packaging: kontrola závislostí, čisté instalace, upgrade, odinstalace a datového backupu.
5. Zaznamenat commit, CI/job nebo lokální protokol, výsledky a výjimky. Teprve pak upravit matici.

### Šablona evidence

| Commit | OS / arch | Toolchain | Tcl/Tk | Provider | Build | CLI | GUI | Regressions | Package/installer | Evidence |
|---|---|---|---|---|---|---|---|---|---|---|
| _doplnit_ | | | | | | | | | | |

## Podklady

[Build portability](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/build-portability.md) · [Instalační příručka](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/installation-guide.md) · [Windows preview](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/windows-native-preview.md).

Matice zvlášť uvádí zamýšlené platformy a dřívější testy; pro aktuální stav vývojových větví je nezbytné nové čtení GitHub CI.
