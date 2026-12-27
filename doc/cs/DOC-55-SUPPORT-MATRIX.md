# DOC-55 — Matice platformní podpory

**Podklad:** master `a53249c945e8eaef36de2e6226aea58e9b6fb6b5`; kontrola 20. 12. 2026.  
**Význam:** historická doložená validace převzatá z build portability auditů, nikoliv nový CI report nebo garance každé kombinace. Stabilní revizi produkčního artefaktu vždy ověřit zvlášť.

## Ověřený checkpoint 21. 12. 2026

[PR #207](https://github.com/lukascernohorsky/bitkeeper/pull/207), commit [`57904f16f162a0f6e83ceea7ae18d4e1fe6c76e1`](https://github.com/lukascernohorsky/bitkeeper/commit/57904f16f162a0f6e83ceea7ae18d4e1fe6c76e1): ověřeny údaje GitHub Actions, všech **11 workflow / 64 úloh** má závěr success. Níže uvedená starší matice zůstává historickým záznamem z 20. 12.; následující tabulka ji pro tento konkrétní checkpoint doplňuje.

| Běh | Počet úloh | Ověřený rozsah / hranice |
| --- | ---: | --- |
| [Build and package](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893954) | 10 | Debian trixie amd64/arm64; nativní FreeBSD, PKG s Tcl/Tk 8.6 a 9.1; system/auto/bundled a objektový build. |
| [Reproducible native build](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893980) | 4 | Nezávislé buildy, objektový build a opakovatelnost DEB/PKG. |
| [Linux cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816894459) | 3 | ARM64 Linux, system/bundled/private-runtime. |
| [FreeBSD cross](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893951) | 3 | Cílový FreeBSD 15.0 CLI a 15.1 GUI. |
| [Full legacy regressions](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816894043) | 2 | Debian in-tree a object-tree. |
| [Windows toolchain](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893974) | 30 | AMD64, i686 na x64, ARM64; CLI, GUI, repozitářové a consumer testy; prověřena existence Setup, Portable a desktop validační sady pro všechny tři architektury; externí Tcl 8.6.18 a 9.0.4; test osslsigncode ARM64. Nejde o důkaz produkčního podpisu nebo čisté první instalace. |
| [Arch Linux](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816894101) | 1 | Arch x86_64, instalace, CLI/GUI a odstranění; odnože samostatně. |
| [Ubuntu LTS](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816894153) | 2 | 24.04 a 26.04 amd64, build ze zdrojového DEB, nainstalovaný CLI/GUI a odstranění. |
| [RPM packages](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893964) | 4 | Fedora 44, AlmaLinux 10, Leap 16.0, Tumbleweed x86_64, instalované CLI/GUI. |
| [Alpine a Gentoo](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893961) | 4 | Alpine 3.23 x86_64 a Gentoo amd64 OpenRC; vstupy i nativní CLI/Tcl/repozitář a odstranění. GUI neověřeno; Alpine test APK není standardní podepsaný distribuční balíček. |
| [Snapshot manifest](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893984) | 1 | Identita revize a deterministický manifest; není publikací nebo podpisem. |

FreeBSD 15.2-STABLE, macOS, Arch odnože, nepokryté architektury a čisté klientské Windows vyžadují vlastní ověření. Publikace do OBS ani distribucí se z výsledků neodvozuje. Příslušné [recepty](../../packaging/README.md) uvádějí podrobné instalační kroky.

## Historická matice 20. 12. 2026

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

Aktuální politika testů od 25. 12. 2026: cílem nových FreeBSD běhů je
15.2-RELEASE nebo novější RELEASE (patchlevel povolen). Cross sysroot
je 15.2-RELEASE s oficiálním SHA-256. Nové ověření v CI čeká;
tabulky výše popisují pouze historicky doložené běhy.
