# Testování a vydávání BitKeeperu

Podklad: master, 19. 12. 2026. Žádné CI ani testy nebyly při tvorbě dokumentu spuštěny.

## Lokální testy

Spouštějte pod běžným uživatelem s funkčním rozlišením plného hostname a připraveným lokálním SSH a síťovými předpoklady.

```sh
make test-build
make test-regression REGRESSION_JOBS=2
```

Pro objektový strom:

```sh
make -C /tmp/bk-objects test-regression REGRESSION_JOBS=2
```

Příprava objektového stromu nově vytváří přesnou pracovní kopii aktuálních
testů a fixture souborů v soukromém adresáři. Odstraněné či přejmenované
vstupy se nepřenášejí do dalšího běhu. Předchozí označený strom zůstane
uchován v `src/.bk-test-history/run.*/t`, včetně případných místních
výstupů. Starší neoznačený `src/t` se nepřepisuje; zachovejte jej a použijte
čistý objektový adresář. Nespouštějte souběžné regrese v jednom objektovém
stromu (zámek chrání pouze přípravu). Historii odstraňte výslovně až po
uchování potřebných důkazů. Offline test `scripts/test-prepare-object-tests.sh`
ověřuje tuto přípravu na inertních datech, nikoli spuštění BitKeeperu.
Kontrola implicitního rozsahu CLI v objektové větvi CI probíhá až po
přípravě úplného runtime obrazu a souboru `src/.bk-data-path` v rámci
historické regrese. Samotné sestavení objektů ještě neobsahuje například
datový soubor `dspec-changes`. Výsledek kontroly rozsahu je samostatně
zaznamenán a jeho selhání znamená selhání celé úlohy.

Na FreeBSD použijte gmake. Běžící jádro i instalovaný userland musí mít
15.2-RELEASE nebo novější RELEASE. Obě varianty `test-regression`,
`test-build` a nativní balení kontrolují skutečný host před sestavením
nebo spuštěním testu. Selhání příkazu freebsd-version se odmítne i v případě,
že vypíše zdánlivě správnou verzi. Při přímém spuštění historické sady
v src/t nejprve použijte `sh scripts/check-freebsd-test-release.sh --if-freebsd`.
Uchovávejte logy a BAD.t.* artefakty; neignorujte selhání.

## Ověřený checkpoint 21. 12. 2026

[PR #207](https://github.com/lukascernohorsky/bitkeeper/pull/207), commit [`57904f16f162a0f6e83ceea7ae18d4e1fe6c76e1`](https://github.com/lukascernohorsky/bitkeeper/commit/57904f16f162a0f6e83ceea7ae18d4e1fe6c76e1): všech 11 workflow a 64 úloh úspěšných. Rozsah a odkazy na jednotlivé běhy jsou v [matici platformní podpory](DOC-55-SUPPORT-MATRIX.md). Výsledky platí pro tento SHA, nikoli automaticky pro pozdější změny dokumentace nebo kódu.

## Izolovaná kvalifikace migrace na libcrypto (26. 12. 2026)

- Kandidát [PR #280, commit `4bf2bb6`](https://github.com/lukascernohorsky/bitkeeper/commit/4bf2bb6ecbf076120201d6287755cc0a19d934d3):
  [Linux, 2/2 úlohy](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52013251806)
  a [FreeBSD 15.2-RELEASE, 1/1 úloha](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52017784593).
  Nativní sestavení, oddělené objekty a přemístěná instalace; 576 historických
  tvarů kořenových identifikátorů proti referenční aritmetice, devět
  zmrazených příkladů, obousměrná kompatibilita RANDSEED a repozitářů,
  šest vybraných regresí na obou variantách. Přímé dynamické závislosti
  nepřidávají libssl ani vyřazené LibTomCrypt/LibTomMath.
- [PR #281](https://github.com/lukascernohorsky/bitkeeper/pull/281),
  [izolované Linux CI](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52020046394):
  t.bam2 (52), t.bam3 (13), t.nested-urllist (35), celkem 100 úspěšných
  kontrolních řádků. Nové lokální případy nahrazují původní veřejné servery;
  podmíněné kontroly vyžadující jiné než loopback rozhraní nejsou tímto
  během kvalifikovány.
- [PR #282](https://github.com/lukascernohorsky/bitkeeper/pull/282),
  [izolované Linux CI](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52020463104):
  Tcltest 9/9 a t.upgrade 6 kontrolních řádků, z toho pět povinných
  HTTP případů. Ověřen je lokální INDEX, nová a již aktuální verze,
  stažení a porovnání inertního souboru, skutečná absolutní forma požadavku
  přes lokální proxy-fixture a ukončení serveru. Proxy nic nepřeposílá;
  stažený soubor se nespouští. Podmíněný historický trial a starý instalační
  strom nejsou tímto během kvalifikovány.

- [PR #284](https://github.com/lukascernohorsky/bitkeeper/pull/284),
  [izolované Linux CI](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52026257666):
  Tcltest 6/6 a t.proxy 11/11 úspěšných kontrol. Skutečné HTTP stažení,
  obě podoby nastavení proxy, návrat k přímému spojení při chybné
  konfiguraci, rclone, clone, pull, push a changes -L/-R nad lokálním
  repozitářem. Testovací relay přijímá pouze GET/POST pro pevný
  loopbackový bkd endpoint, nic neposílá na externí adresy a pro každou
  operaci ověřuje nový záznam požadavku. Není obecným proxy serverem.

Pro účely těchto běhů měl proces BitKeeperu k dispozici výhradně loopback;
Linux používal vlastní síťový namespace a FreeBSD vlastní VNET jail.
Kontrola izolace proběhla před i po testech. #281, #282 a #284 jsou samostatné
vývojové návrhy, nikoli automaticky součást kandidáta #280 nebo masteru.
Výsledky nejsou náhradou kompletní CI matice. Další historické testy mají
vstupy vázané na staré vzdálené služby, včetně t.proxy-win32,
t.compat-6.0 a t.compat-7.1. Nezapočítávejte je jako splněné bez doloženého
lokálního fixture nebo dostupného ověřeného referenčního materiálu.
Plná Windows, GUI, balíčková a úplná regresní kvalifikace stále čeká.

### Sjednocené izolované regresní testy (27. 12. 2026)

PR #285 nahradil historický externí server `work` vlastním lokálním
zdrojovým a cílovým repozitářem. Sedm kontrol ověřilo původní negativní
scénáře, chybový návratový kód, nezměněný tip, nepřítomnost zámků
a následný správný pull ([CI](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52033481719)).

Integrovaný PR #286, commit `24665c04ff3cb67457080213c854437d703ddb21`,
strom `e39359c28d91c9fa11ce127617549aa324993d62`, ověřil všech šest regresí ve společném
izolovaném běhu ([CI 52034452602](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52034452602)):
`t.bam2` 52, `t.bam3` 13, `t.nested-urllist` 35, `t.upgrade` 6,
`t.proxy` 11 a `t.pull_push_err` 7, celkem 124/124 kontrol CLI.
Oba lokální Tcl fixture prošly 9/9 a 6/6. Před i po testech byl
ověřen izolovaný síťový namespace s jediným rozhraním loopback a bez
externí trasy. Toto není kvalifikace všech 382 CLI testů ani celé
matice balíčků.

Návrhové PR mají podmínku na úrovni jobu, která zabraňuje spouštění
obecných workflow při otevření či aktualizaci draftu. Přechod do
ready-for-review je znovu vyhodnocen. Skutečné workflow draftu #286
byly přeskočeny; explicitní izolovaná kvalifikace proběhla samostatně.
Úspěch izolovaného testu neopravňuje k povýšení stable/master.

## Nativní opravy sestavení a testovacího prostředí (#287)

Kandidát `f7c8c458201247669ff40161c1dc5e9e2b68af27`, strom
`3aa7f2092d55955293778726121e7d3bccd3a49b`, řeší čtyři skutečně
pozorované příčiny selhání: odstraněnou volbu Tcl 9.1 `-encoding binary`
při tvorbě metadat (nahrazena binárním přenosem), chybný export
testovacího přepsání prostředí ve FreeBSD sh, soukromý adresář
a kontrolu výsledku GUI předběžného testu a přesně omezené ověření
identity vlastního Git checkoutu při jiném vlastnictví v kontejneru.
Test produkčního Make pravidla navíc nevnáší zděděné příznaky jobserveru.

[Izolovaný nativní běh 52040814865](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52040814865)
ověřil skutečný kernel i userland FreeBSD 15.2-RELEASE, Tcl 8.6.18
a 9.1.0, 48/48 kontrol metadat a Make pravidla **na každém**
interpretu (96 celkem), kontroly soukromé Tcl knihovny, CLI layoutu
a odmítnutí šesti chybných GUI layoutů pro oba interprety, čtyři
případy GUI preflightu a přesnou identitu Git checkoutu. VNET izolace
byla potvrzena před i po testech. Jde o skutečné nativní ověření
zdrojových/testovacích fixture, nikoli plný běh spustitelného BitKeeperu,
nativní GUI nebo kompletní balíček.

Předchozí pokus o izolovaný test skončil při přípravě neúplného
userlandu před spuštěním fixture. Byl opraven použitím ověřeného
oficiálního archivu base.txz. Dva starší Debian joby nepřešly ani
k sestavení: veřejný registr ECR vrátil `Data limit exceeded`.
Toto nejsou doložené chyby samotného BitKeeperu. Plná matice a release
zůstávají nekvalifikované.

## Nativní systémové GUI a relokace (#288–289)

Izolovaný systémový build na Ubuntu 24.04 s Tcl/Tk 8.6.14 skutečně
ověřil instalovaný repozitář a pět GUI testů:
`g.wish`, `g.tkextensions`, `g._guitest`, `g.helptool` a
`g.gui-prompt` (12/12 kontrol). První pokus selhal až při kontrole
odlišného závěrečného hlášení GUI; druhý při následné relokaci
odhalil konflikt kompatibilního zámku uniqdb. Nešlo o selhání
těchto dvanácti testů. Stávající `_BK_UNIQ_DIR` separuje novou
databázi, starší kompatibilní zámek však používá `BK_DOTBK`.
#289 přidává vlastní `BK_DOTBK` a `BK_TMP` ke každému GUI fixture;
žádné změny algoritmu zámku ani mazání cizích dat.

#288 opravuje test `t.version`: očekává úspěch původního příkazu
před transformací a neprázdný výstup. Čtyři dřívější falešné
úspěchy jsou reprodukovány pomocí inertního fixture, které
prošlo 20/20 kontrolami lokálně (sh/dash/bash a skutečné Perl).
DNS test používá rezervovanou doménu `.invalid`; skutečný nativní
běh [CI 52052882798](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52052882798)
prošel všemi 3/3 kontrolami `t.version` včetně běžného a `-U` bkd,
chybového hlášení a negativní resoluce. Privátní síťový a mount
namespace měl jen loopback, vlastní hosts/nsswitch/resolv.conf a
lokální DNS bez upstreamu: pozitivní `.test` vrátil 127.0.0.1 a
rezervovaná `.invalid` skutečný NXDOMAIN. Počet místních NXDOMAIN
odpovědí se při běhu samotného BitKeeperu zvýšil; izolace zůstala
ověřena po testech. První pokus selhal před sestavením při přípravě
resolveru, druhý ověřil přímý DNS dotaz i systémový resolver.

Přesný kandidát #289 `eeaa8ac239a8bf46284f13192268b7d3053f30bf`,
strom `271a91ffc078b047d01fd073985705137b790003`, prošel
[izolovaným CI 52046242354](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52046242354).
Skutečný systémový build, GUI smoke s operacemi v repozitáři,
všech 12 vybraných kontrol i dvě fyzické relokace instalace
(public/direct executable) proběhly úspěšně, včetně ověření
obou revizí, původního kořenového klíče a kontroly repozitáře.
Nových 5 kontrol verzovacího fixture a oba případy izolace
GUI zámku prošly rovněž v `make test-build`. Síťový namespace
před i po běhu měl pouze loopback a žádnou vnější trasu.
Plná historická CLI/GUI matice a release dosud nejsou kvalifikovány.


## Regrese clone a negativní resoluce (#290)

Přesný kandidát `3feadc1c7132a9045ecfed7d2338d5d573bef641`, strom
`416bb737591016ae16ce8da5745357b27c08c09f`, prošel
[izolovaným CI 52058094218](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52058094218):
všech 40/40 kontrol skutečného `t.clone`. Historický neplatný
vzdálený endpoint byl nahrazen ověřeným uzavřeným loopback portem;
chybový návratový kód i hlášení zůstaly zachovány. Negativní DNS
scénář dosáhl výhradně lokálního NXDOMAIN resolveru bez upstreamu.
Kontroly pending samostatně vyžadují správný stav příkazů, výstup
i počet. Deset inertních kontrol na každém z sh/dash/bash prošlo
(30 celkem); třikrát na každém shellu je reprodukována stará
chyba maskující stav příkazu pouhým počtem řádků.
První skutečný pokus selhal před clone scénáři kvůli neexportované
cestě helperu; druhý používá zdrojový `BK_ROOT` testovacího harnessu.
Izolace byla ověřena před i po běhu. Výsledek nepokrývá kompletní
historickou regresní sadu ani plnou CI matici.

## Regrese parent metadat (#291)

Přesný kandidát `af444b098fb308c922d37db83a2f8d12212d1578`, strom
`b0430dc86034465d9ebce7c4925e0c13b02a6673`, prošel
[izolovaným CI 52064658233](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52064658233):
39/39 skutečných kontrol `t.parent` na Linuxu, bez platformně
specifické kontroly Windows. Zachovány jsou druhy URL a pořadí
položek, staré hosty nahradily rezervované adresy `.invalid`.
Ve 46 zachyceních výstupu se nyní ověřuje stav příkazu a neprázdný
výstup, včetně tří případů bez rodiče (očekávaný stav 1).
Opravena jsou také jména souborů `pull-parent` a `push-parent` a
porovnání, které při nesouladu pouze vypsalo chybu. Starý nesoulad
byl lokálně reprodukován s návratovým stavem 0; nové inertní fixture
prošly 12/12 kontrolami v každém sh/dash/bash (36 celkem).
Skutečný běh potvrdil privátní síť pouze s loopbackem před i po testu,
pozitivní lokální DNS a negativní NXDOMAIN, **žádný DNS dotaz na
adresy rodičů**. Nejde o kompletní historickou regresi ani kvalifikaci
Windows či celého release.

## Lokální pull/push regrese (#292)

Přesný kandidát `d1328e3bf7fd9d998ff943fcc3ff5b20290f8ae2`, strom
`7f3dff3d21e4ba5733befae50774e68f76ff7caa`, prošel
[izolovaným CI 52071066767](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52071066767):
30/30 skutečných lokálních kontrol `t.pull-push`, včetně pull/push,
konfliktu a jeho řešení, uzamčeného repozitáře, chyb DNS a obou
inertních scénářů `BK_RSH`. Pět volitelných scénářů skutečného SSH
bylo explicitně přeskočeno; externí sada TESTDATA nebyla přítomna.
Historické adresy byly nahrazeny rezervovanými `.invalid` názvy;
původní nekomunikující příkaz `bk _usleep 1000` zůstal zachován a
ověřuje se jeho skutečný výběr. Lokální DNS potvrdilo NXDOMAIN pro
negativní testy, na adresu inertního shellu neproběhl DNS dotaz.
Privátní síť s pouze loopbackem byla ověřena před i po testech.

Kontroly pending a počtů revizí vyžadují skutečné návratové stavy,
ne jen počet řádků; porovnání klíčů odmítá prázdný výstup. Přesný
návratový stav push chyby připojení (4) a read-lock konfliktu (2)
se kontroluje spolu s očekávaným hlášením. Inertní testy přímo
prošly 22/22 v každém sh/dash/bash (66 celkem). Dřívější chybný
příkaz mohl vrátit očekávaný počet řádků i nenulový stav a test
prošel. Nejde o kompletní historickou matici, SSH ani release.

## Regrese diff a diffstat (#293)

Přesný kandidát `7be9762f752500b3d2d84e1385343ced01b6611a`, strom
`8dfaf2f2ece559e5e5232333d13be4f4e3b02aca`, prošel
[izolovaným CI 52077602985](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52077602985):
34 povinných kontrol skutečného `t.diffs` a 2 kontroly `t.diffstat`.
Dřívější pipeline mohla při nenulovém stavu příkazu přijmout správně
vypadající výstup. Nyní se samostatně ověřují stav producentu, filtry,
seznam vstupních souborů i počty výstupních řádků a očekávaná cesta.
17 inertních kontrol skutečných testovacích bloků a 2 reprodukce
historických falešných úspěchů prošly v každém sh/dash/bash (57 celkem).
Skutečný Linux běh proběhl v privátní síti pouze s loopbackem, bez
vnější trasy a bez upstream resolveru.

Historický scénář `diffs -r+` s nesprávným read-only gfile stále
hlásí `failed (bug 2002-02-08-004)`; je veden jako nepovinná historická
kontrola, nikoli jako PASS. Zelený izolovaný běh tuto chybu neopravuje.
Kompletní historická regresní sada, plná meziplatformní matice a release
zůstávají nekvalifikované.

## Oprava explicitního porovnání read-only souboru (#294)

Přesný kandidát `da23315b6824f1a208b7f828c1f673912438a092`, strom
`ab18162b9e5f48b5aa0dba3bde34a92808ae8ed8`, prošel
[izolovaným CI 52083319299](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52083319299):
38/38 povinných skutečných kontrol `t.diffs` a 2/2 kontrol
`t.diffstat`. Předchozí historický scénář 2002-02-08-004 nyní
rozlišuje výchozí a výslovně vynucené porovnání. Výchozí
`bk diffs -r+ soubor` u read-only kopie zachovává porovnání
uloženého vrcholu historie se sebou samým. Pokud má být porovnán
skutečný obsah této kopie, použijte `bk diffs -f -r+ soubor`.
Dříve se `-f` ignorovalo při jedné zadané revizi; nyní stejný
příznak platí i pro konkrétní revizi, např. `-f -r1.8`.
Při chybějícím pracovním souboru a při dvou výslovných revizích
zůstává chování nezměněno. Nový test využívá skutečnou funkci
výběru revizí `mapRev` s inertními metadaty: původní verze
selhala ve dvou případech, oprava prošla 11/11 v sh/dash/bash
(33 kontrol); předchozích 57 testů zachycení výstupu rovněž prošlo.
Nativní izolovaný Linux běh ověřil skutečné nové i dosavadní
porovnání repozitáře bez vnější sítě. Historické chování starších
verzí je doloženo výše; plná meziplatformní kvalifikace čeká.

## Historicky doložená matice

Dokument build-portability.md uvádí 22 úspěšných jobů pro commit c31c009ebfef5b488dd232c6d4f4152d5ef24d0c: Linux AMD64/ARM64, FreeBSD 15.0 CLI a 15.1 GUI, systémové a privátní závislosti, oddělené objekty, cross-buildy a reprodukovatelné balíčky. Nejde o kontrolu posledního CI ani důkaz funkčnosti všech pozdějších commitů.

## Windows

Testujte Setup a Portable odděleně, včetně přemístění aplikace i `.data`. Ověřte CLI, GUI, repozitářové operace a nepřítomnost MSYS/Cygwin. Pro čistou první instalaci použijte odpovídající validační sadu z téhož CI, na jednorázovém čistém klientu bez cílového sdíleného VC runtime. Runtime musí zůstat nepřítomný; redistributable neinstalujte. Viz [Windows preview](../windows-native-preview.md#clean-desktop-test-with-the-two-release-packages). `strict=0` z hosted CI není clean-desktop důkaz.

Přímý generátor Setup/Portable sestavuje oba výstupy do soukromého
adresáře a před publikací ověřuje portable inventář i skutečný rozbalený
ZIP. Chybějící portable.exe, obsazený výstup nebo výstup uvnitř
zdrojového stage se odmítnou. Offline test
`scripts/test-windows-package-metadata.ps1` používá inertní soubory,
nikoli spouštění sestavených programů. Je připraven pro stávající
Windows workflow; na jiném hostu není nativně ověřen.

## Navržená release brána

- Zaznamenat přesný commit a konfiguraci sestavení.
- Úspěšné regresní testy a smoke test instalovaných balíčků.
- Ověřit portable ZIP a čistou instalaci Windows odděleně.
- Porovnat reprodukovatelné buildy se shodnými nástroji.
- Zkontrolovat licence, metadata a kontrolní součty artefaktů.
- Publikovat pouze po schválení správce projektu.

## Podklady

- https://github.com/lukascernohorsky/bitkeeper/blob/master/doc/build-portability.md
- https://github.com/lukascernohorsky/bitkeeper/blob/master/doc/windows-native-preview.md
- https://github.com/lukascernohorsky/bitkeeper/blob/master/README.md

Od 25. 12. 2026 je minimum pro nové testy FreeBSD 15.2-RELEASE nebo
novější RELEASE, včetně patchlevelu. Kontroluje se běžící jádro i
instalovaný userland. Historické výsledky pro 15.0/15.1 nejsou ověřením
15.2; izolovaná nativní migrace výše již prošla, kompletní nativní a cross matice čeká.

Podrobnosti kompletní kvalifikační matice: [FULL-QUALIFICATION](FULL-QUALIFICATION.md).
