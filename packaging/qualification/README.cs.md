# Přehled ověření nativních linuxových balíčků

[English](README.md)

Stav ověřený 29. 12. 2026. Odkazy vedou na dokončené nativní úlohy
nad **různými vývojovými snapshoty**, nikoli na úplnou kvalifikaci jednoho
aktuálního kandidáta. U každé položky je zkrácený identifikátor skutečně
testovaného commitu; úplné SHA jsou níže. Master a stable zůstávají na
`31a94a6108ddc2aa95f56c71899ccbfd50a50d92`; posledním vývojovým návrhem
je [#330](https://github.com/lukascernohorsky/bitkeeper/pull/330).
Tento historický přehled neopravňuje k vydání.

| Platforma | CLI bez Tk | Výchozí GUI |
|---|---|---|
| Debian 13 | [52589800936/162728047632](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52589800936/job/162728047632) `67d802dc50aa` | [52525671676/162506042062](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52525671676/job/162506042062) `7174d0d41e53` |
| Ubuntu 24.04 | [52589800936/162728046943](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52589800936/job/162728046943) `67d802dc50aa` | [52525671676/162506041875](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52525671676/job/162506041875) `7174d0d41e53` |
| Ubuntu 26.04 | [52589800936/162728047544](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52589800936/job/162728047544) `67d802dc50aa` | [52525671676/162506041466](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52525671676/job/162506041466) `7174d0d41e53` |
| Fedora 44 | [52402091150/162092835451](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52402091150/job/162092835451) `a4e0a7a31850` | [52534120406/162534849416](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52534120406/job/162534849416) `ea100b44d904` |
| AlmaLinux 10 | [52435421860/162205170989](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52435421860/job/162205170989) `bdc1484b00b4` | [52534120406/162534849633](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52534120406/job/162534849633) `ea100b44d904` |
| openSUSE Leap 16.0 | [52427145051/162177357958](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52427145051/job/162177357958) `a777ce70b348` | [52534120406/162534849759](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52534120406/job/162534849759) `ea100b44d904` |
| openSUSE Tumbleweed | [52443598791/162232394422](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52443598791/job/162232394422) `8b9ca61a19a7` | [52534120406/162534849793](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52534120406/job/162534849793) `ea100b44d904` |
| Arch Linux | [52451438744/162258256996](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52451438744/job/162258256996) `da30ef207c0a` | [52544353745/162570063006](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52544353745/job/162570063006) `61c99fbe29b0` |
| Gentoo | [52410502292/162121086583](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52410502292/job/162121086583) `cc6bb1d26b02` | [52556858259/162613483285](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52556858259/job/162613483285) `2e4f479ae36d` |

Devět nativních variant CLI a devět variant GUI prošlo. Testují tvorbu
balíčku ze zdrojů, staged a instalovaný systémový runtime, místní
repozitář a odinstalaci. GUI navíc ověřuje Diff a Check In se skutečným
Tk v izolovaném testovacím displeji. Jde o testovací artefakty, nikoli
podpis a vydání distribučních balíčků. CLI Tumbleweed prošel se
snapshotem VERSION_ID=20261227; neprokazuje libovolný budoucí snapshot.
Totéž platí pro konkrétní použité prostředí Arch a Gentoo.

Debian 13, Ubuntu 24.04 a Ubuntu 26.04 prošly společně v běhu 52589800936 (3/3), na checkoutu `67d802dc50aa171c4fd680af1d98ee8fade4e6d5` se shodným stromem `41006d1255b4ff4cc7694e9517241b365b892e39` jako #330 (`13186fc2043b3041cb3d5ca00975186eef57f67f`). Logy potvrzují nativní vydání a systémové Tcl postupně 8.6.16, 8.6.14 a 8.6.17; všechny tři testy skutečného CLI balíčku bez Tk, místního repozitáře a odinstalace uspěly. Nejde o nový běh GUI ani úplné CI.

## Zbývající mezery

- Alpine 3.23 CLI: [běh 52418770570](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52418770570) zastavil limit registru obrazů před nativním sestavením. GUI recept i lokální kontroly jsou připravené v #328, ale nativní běh nebyl proveden. Žádná varianta Alpine zatím není kvalifikována.
- FreeBSD vyžaduje nejméně 15.2-RELEASE; lokální kontrola metadat není jeho nativní test.
- Instalace přes pkgsrc na MINIX čeká na skutečné požadavky bootstrapu a toolchainu.
- Windows, macOS, podpisy, publikace a úplné historické regresní testy nejsou součástí tohoto přehledu linuxových balíčků.

Pro vydání platí přesný aktuální checkout, schválená [matice workflow](workflow-matrix.tsv)
a [kontrolní součty workflow](workflow-source.tsv). Starší úspěšný výsledek
se nepovažuje za důkaz novějšího commitu ani za kompletní kvalifikaci.

## Přesné ověřené revize

| Běh CI | Úplný checkout SHA |
|---|---|
| [52589800936](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52589800936) | `67d802dc50aa171c4fd680af1d98ee8fade4e6d5` |
| [52513640532](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52513640532) | `2cea8a35989fbf836f1c0a52690d8a449a23d208` |
| [52402091150](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52402091150) | `a4e0a7a318503949b4a129d57cd460b3d4a6e3e8` |
| [52410502292](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52410502292) | `cc6bb1d26b024523a717e746386e4ae8ea3ba103` |
| [52427145051](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52427145051) | `a777ce70b348a288d1a5433d15b5478176967a1e` |
| [52435421860](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52435421860) | `bdc1484b00b44084ba6e0e5da3f01ff9ee248f1c` |
| [52443598791](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52443598791) | `8b9ca61a19a7ed3f30415d5891ca957c13dde305` |
| [52451438744](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52451438744) | `da30ef207c0a33bf86d3cb5da94b28fffb1f099b` |
| [52525671676](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52525671676) | `7174d0d41e531b65e579263894d5206a543e8c18` |
| [52534120406](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52534120406) | `ea100b44d9041a5bedf4e46f59122a3e569781a8` |
| [52544353745](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52544353745) | `61c99fbe29b0a9935a06b54e63d62ade28fc7473` |
| [52556858259](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52556858259) | `2e4f479ae36d070481570aaa13c8c40c15f14432` |


## Aktuální doplnění Debian CLI (30. 12. 2026)

[Běh 52696441759](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52696441759)
testoval checkout `d575747d0d88e26eb1283c09544a6aaa28f6c3c2`,
strom `ca552d62e923c6f1fba105d8eac27436e23b2032`, shodný s #337.
Debian 13 [úloha 163085283102](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52696441759/job/163085283102)
prošla skutečným sestavením CLI balíčku, instalací, operací místního
repozitáře a odinstalací. Ubuntu 24.04 a 26.04 skončily již při inicializaci
kontejneru kvůli datovému limitu registru; jejich nativní sestavení
neproběhlo. Neznamená to okamžitý opakovaný tah obrazů. Nová ověřovaná
matice eviduje samostatnou povinnou úlohu nativního hostitele Ubuntu
24.04 (`ubuntu24-host`, default).
Její kvalifikace CLI balíčku se liší od přísného prostředí kontejneru
bez Tk; požadavky kontejnerových úloh Debian 13 a Ubuntu 26.04 zůstávají.
Historické záznamy PASS nepřenášejte do evidence nového kandidáta.

[Běh 52704070181](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52704070181),
[úloha 163110158616](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52704070181/job/163110158616),
pak úspěšně ověřil nativního hostitele Ubuntu 24.04 (1/1 spuštěných
úloh; kontejnerová úloha byla přeskočena). Checkout
`95fa489e4bb33b5163c357a08cc2ef4ca692db66` a strom
`7cc16b62dad98edc99140c6057c0fe305b5a13f8` odpovídají kódu #338
(`1993f33c82753562c0cf66bdd03580e578d85e37` před touto dokumentační změnou).
Byly sestaveny skutečné .deb, ladicí .ddeb, .changes a .buildinfo;
předpublikační kontrola CLI balíčku, instalace dpkg, Tcl a operace místního
repozitáře i odinstalace uspěly. Balíček neměl povinnou ani doporučenou
závislost na Tk, soukromé GUI soubory ani přímou ELF závislost na Tk.
Neznamená to, že samotný hostitel neměl Tk.
[Uložený artefakt](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52704070181/artifacts/18221756831)
(4 612 813 bajtů; GitHubem hlášený SHA-256 archivu
`bad58d29b3929ed1c4bd43b0c22265da27be8736d36067f3f804693d32104691`).
Kontrolní součet archivu uvádí GitHub, nebyl zde nezávisle přepočten.
Pro Ubuntu 26.04 nadále chybí nativní výsledek nových balíčkovacích změn;
historický výsledek #330 je odlišný. Nejde o kompletní kvalifikaci vydání
ani povýšení stable.

## Integrovaná regresní a obranná kvalifikace (30. 12. 2026)

Všech 101 otevřených headů PR bylo ověřeno jako předci kontrolovaného
checkoutu #338 `1a6bd47bc327a16e5d979f9df833bc44cab0a5ea`; není nutné
opakované sloučení ani uzavírání PR. Nové opt-in workflow
`integrated-qualification.yml` spouštěné větví
`tests/bitkeeper-integrated-qualification-*` má čtyři samostatné nativní
varianty Ubuntu 24.04: úplná CLI sada přímo i s oddělenými objekty,
přesný inventář GUI skriptů v jednotlivých Xvfb a úplná CLI sada se
skutečnou instrumentací ASan/UBSan, ELF hardeningem a kontrolou závislostí.
Testovací síťový prostor obsahuje jen loopback a nemá výchozí trasu;
SSH používá pouze dočasného uživatele a klíče. Selhání izolace zastaví
úlohu, nepřepne ji na síť hostitele. Chybějící staré reference 6.0/7.1
se v offline režimu evidují jako přeskočené, nestahují se. Kladné
aserce, chyby, chybějící, částečné či přeskočené případy jsou oddělené.
Nejde o úplnou kvalifikaci všech platforem, penetrační test ani pokyn
k povýšení stable.

První [integrovaný běh](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52711650711)
vytvořil izolovaný loopback, ale před spuštěním regresí bylo odmítnuto
ověření dočasného SSH klíče. Další kandidát výslovně nastavuje dočasný
účet a přísné ověřování pouze veřejným klíčem, kontroluje skutečnou
politiku sshd a ukládá diagnostiku. Čeká jen na připravený listener,
poté provede jediné ověření. Heslové a root přihlášení zůstává zakázané;
nejde o skutečné uživatelské přihlašovací údaje.

Integrovaný běh 13: běžné CLI v obou uspořádáních a GUI prošly.
Instrumentované části: 74 úplných úspěchů, 3 částečné, 16 přeskočených,
5 bez asercí, 282 selhání, 2 chybějící z 382 testů. Další kandidát
uvolňuje vlastněné cesty logu repozitáře, názvy dočasných souborů aliasů,
seznam značek commitu a evidenci undo v existujících úklidových větvích.
Cache zobrazovaného jména a lokálního účtu má nezávislé vlastnictví;
reset uvolní obě jména bez změny jejich výběru a normalizace.
Test cache ověřuje 64 běžných opakování s deterministickou lokální
náhradou účtu a počítáním alokací. Všechny instrumentované části jsou
nadále povinné; úplná kvalifikace ještě neprošla.

Dokončené instrumentované části CI #14 prošly novým testem vlastnictví
cache jmen, ale nadále hlásily běžné úniky. Další kandidát uvolňuje
evidenci přejmenování, argumenty rset, pomocná pole změnových sad,
seznamy kontrol klonu ve stávajících chybových větvích a formátovací
řetězec průběhu Git exportu. Návratové hodnoty, obnova repozitáře,
zámky, výstup a protokol zůstávají beze změny. Regresní test skutečné
pomocné funkce ověřuje přesný výstup, tichý režim a uvolnění alokací.
Úplná kvalifikace stále vyžaduje všechny vybrané části.

V části 0 CI #15 vzrostl počet úplných úspěchů z 18 na 26; běžné CLI
ani GUI neselhaly. Zbývající hlášení zahrnují alokace rodičovských revizí
a seznamů vnořených repozitářů. Dvě vlastněné rodičovské revize se po
porovnání uvolní odděleně od vypůjčených ukazatelů, při nahrazení HERE
se uvolní celý seznam a evidence počtu souborů se uklidí i při chybě.
Izolovaný test skutečné funkce ověřuje běžné i slučovací rodiče,
selhání porovnání, chybějící revizi a vypůjčené revize. Další
instrumentované výsledky jsou nadále nutné pro úplnou kvalifikaci.
