# DOC-61 – Binary Asset Management (BAM)

**Revize:** 20. 12. 2026  
**Historický podklad (revize příručky):** [a53249c945e8eaef36de2e6226aea58e9b6fb6b5](https://github.com/lukascernohorsky/bitkeeper/tree/a53249c945e8eaef36de2e6226aea58e9b6fb6b5)

**Stav:** příručka založena na in-tree manuálech, implementaci a vybraných regresních scénářích; nové runtime testy neprovedeny.

## 1. K čemu BAM slouží

BAM umožňuje verzovat objemná binární data bez nutnosti replikovat jejich celý obsah do každého klonu. Historie revizí obsahuje informace pro identifikaci a získání binárního obsahu; samostatný BAM pool uchovává objektová data. Klient může mít jen část objektů, pokud využívá BAM server a získává chybějící obsah podle potřeby.

Typické objektové soubory: toolchainy, firmware, knihovny, testovací image, větší multimédia a rozsáhlá testovací data, která skutečně potřebují verzování. Není žádoucí používat BAM jako anonymní úložiště všech generovaných buildů; pro dočasné artefakty může být vhodnější samostatné release/artifact úložiště s evidencí hashů.

## 2. Struktura a životní cyklus

`src/bam.c` popisuje binární delty jako soubory podle hashů, oddělené od historie. Interní pool pod `BitKeeper/BAM` obsahuje adresáře odvozené od identity repozitáře, objektové soubory a databázový index. Manuál popisuje i textový index BAM.index a možnost znovu vytvořit binární index.

```text
changeset / historie souboru
        |
        +-- reference na BAM data
                 |
                 +-- lokální BAM pool (úplný nebo řídký)
                 |
                 +-- konfigurovaný BAM server / zdroj
```

Interní struktura není veřejné API pro ruční přidávání, přesuny či mazání souborů. Integrace s externím nástrojem má používat ověřené příkazy BitKeeperu. Identifikátor objektu není digitální podpis; dostupnost souboru není potvrzením jeho původu či důvěryhodnosti.

## 3. Konfigurace

Manuál `bk help Howto-BAM` popisuje nastavení `BAM: on` v konfiguraci projektu (BitKeeper/etc/config). Aktuální `src/configvars.def` registruje klíče BAM, BAM_checkout a BAM_hardlinks; skutečné účinné hodnoty vždy zjistit v konkrétním repo.

| Klíč / volba | Účel |
|---|---|
| BAM | Aktivace pro nové soubory splňující klasifikaci a velikostní pravidla. Historické poznámky zmiňují práh; přesnou účinnost všech hodnot kvalifikovat. |
| BAM_checkout | Samostatný checkout režim BAM; není-li nastavena, manuál popisuje použití obecného checkout režimu. Hodnota last je historicky doporučena pro odložený fetch. |
| BAM_hardlinks | Existující konfigurační klíč, výchozí deklarace off; před změnou prověřit souborový systém a způsob zálohování. |
| BAM server | Umístění zdroje, role a identita serveru; nastavuje se příkazem `bk bam server`. |

Nastavení pro nové soubory neprovádí automatickou konverzi již verzované historie. Role BAM serveru se dědí podle modelu klonování; před přesunem nebo přejmenováním serveru ověřte všechny klienty.

### Zjištění aktuálního nastavení

```sh
bk version
bk bam server
bk bam server -l
bk help bam
```

`server -l` je vhodné pro skripty: ze zdroje `bam_server_main()` vyplývá, že vypisuje nakonfigurované URL, případně `none`. Hodnota `.` značí roli serveru v současném repozitáři. Výpis neobsahuje automatické potvrzení, že každý objekt ze serveru lze načíst. Před odesíláním logu redigovat interní URL a případné citlivé údaje.

## 4. Příkazová reference

| Příkaz | Účel a riziko |
|---|---|
| `bk bam check` | Kontrola BAM indexu, přítomnosti a integrity lokálních dat; chybějící data hledá také na serveru. Na vzdáleném serveru neověřuje jejich neporušenost. |
| `bk bam check -F` | Rychlá kontrola bez kontroly poškození obsahu; nelze považovat za úplnou integritní kontrolu. |
| `bk bam pull [URL]` | Doplnění chybějících dat ze zdroje; hranice závisí na konfiguraci repo a serveru. |
| `bk bam pull -a [URL]` | Požadavek na všechna BAM data bez spoléhání na lokální server podle manuálu; kandidát pro offline přípravu. |
| `bk bam push [URL]` | Přenese nezásobené lokální BAM objekty na server. |
| `bk bam server [URL]` | Vypíše nebo nastaví BAM server. Zadání URL je změnová operace. |
| `bk bam clean -n` | Náhled plánovaného čištění. Nepoužívat na autoritativním BAM serveru jako návod k reálnému čištění. |
| `bk bam clean` | Odstraní podle lokální historie nereferencované BAM objekty; na serveru mohou být tyto objekty potřebné pro jiné klienty. |
| `bk bam clean -a` | Také odstraňuje lokální kopie serverových objektů; rizikové pro offline provoz. |
| `bk bam repair [-@ URL]` | Pokus o opravu poškozených dat z jiných dostupných zdrojů; vyžaduje záchranu původního stavu. |
| `bk bam reload` | Rekonstrukce binárního indexu, pokud je možné využít textovou evidenci; nezajišťuje obnovu ztraceného obsahu. |
| `bk bam reattach -` | Připojení odpovídajících známých dat ze seznamu souborů na stdin; vyžaduje přesný postup podle manuálu a test na kopii. |
| `bk bam convert [size]` | Převod dříve verzovaných binárních revizí; mění identitu repozitáře. |

V tabulce značí hranaté závorky volitelný argument, nikoliv doslovnou součást příkazu. Příkazový dispatcher v bam.c potvrzuje existenci check, clean, convert, pull, push, reattach, repair, reload a server. Nepoužívejte neveřejné zkratky z testovacího harnessu.

## 5. Použití pro nové binární soubory

Praktický návrh testu na lokálním jednorázovém repo bez externí sítě:

1. Vyberte malý (méně než zamýšlený práh) a větší skutečně binární testovací soubor s deterministickým obsahem. Zaznamenejte jejich nezávislé SHA-256.
2. Nastavte BAM v konfiguraci testovacího repo. Ověřte `bk config` (účinné nastavení, nikoli jen existenci textu v souboru).
3. Založte historii souborů s `bk new`, commitněte změny a identifikujte uložení binárního obsahu ve zvolené revizi. Existující `t.bam` používá DSPEC pole ENC pro zjištění kódování; metodu lze použít k praktické inspekci a obecný formát výstupu popisuje [DOC-67](DOC-67-DSPEC-REPORTING.md).
4. Vytvořte lokální klon, načtěte binární revize zpět a ověřte jejich hash i dostupnost.
5. Spusťte `bk bam check` na testovacím repo.
6. Zopakujte se změněnou binární revizí a následně s klonem používajícím samostatný lokální BAM zdroj. Simulace výpadku pouze v testovacím prostředí.

Neodvozujte, že každý soubor větší než konkrétní počet bytů skončí v BAM; roli má i klasifikace souboru a způsob vytvoření historie. Test t.bam má různé velikostní a kódovací případy.

## 6. Offline práce

Sparse BAM klient není kompletní offline replika. `bk bam pull -a` je zdokumentovaný způsob vyžádání všech BAM dat. Před odpojením:

1. Ujistěte se, že jsou přítomné všechny potřebné komponenty produktu.
2. Požádejte o doplnění potřebných dat, případně celé množiny, a plánujte volné diskové místo.
3. Proveďte `bk bam check` a nezávislý checkout požadovaných revizí na lokálním testovacím klonu.
4. Oddělte síť a ověřte načtení starší i aktuální binární revize. Závislosti na vzdáleném serveru zaznamenejte.
5. Při návratu k síti zkontrolujte aktualizaci a přenos nově vytvořených dat.

Samotný kód 0 z BAM kontroly bez sítě nemusí garantovat kompletní offline kopii všech komponent. Je-li offline provoz potřeba pro build MINIXu, evidujte BOM vstupních souborů i jejich konkrétní revize; offline build (DOC-54) je odlišné téma.

## 7. Migrace starších repozitářů na BAM

Manuál convert uvádí výchozí práh 64K, hodnocení první revize binárního souboru a možnost opakované konverze s nižším prahem. Howto zdůrazňuje změnu identity repo; konvertované a nekonvertované klony se poté nemají považovat za interoperabilní.

Bezpečný plán:
- inventář a záloha původní historie, všech binárních souborů, klonů a uživatelů;
- výběr prahu a důvod (změřit velikost a četnost přístupu);
- konverze výlučně v odděleném testovacím klonu podle nápovědy `bk help bam`;
- porovnání historie, checkoutů, nezávislých hashů, přenosu a úplnosti BAM;
- test synchronizace pouze mezi kvalifikovanými konvertovanými klony;
- dohoda o přechodu všech účastníků na nový identitní model; původní variantu zachovat jako nezávislý recovery bod;
- návrat neprovádět improvizovaným přepisováním rootkey.

Změna serveru: dokumentovaný `bk bam server URL` může zjišťovat dostupnost nového serveru a převádět data, která chybí proti původnímu zdroji. Není to žádost o spuštění služby samotné. Potlačení synchronizace volbou `-s`, nebo nucení pomocí `-f` může ponechat neúplná data; nepoužívat jako běžnou migrační zkratku.

## 8. Záloha, čištění a oprava

Zálohovat historii repozitáře, metadata poolu, skutečné objekty a konfiguraci serveru včetně spojení na relevantní komponenty. Lokální klon a pool vzdáleného serveru mohou být na různých ZFS datasetech nebo hostech. Koordinovat quiesce před snapshotem, zachovat nezávislou zálohu a prověřit recovery obnovou starší binární revize. Nikdy nepředpokládat, že historie obsahuje všechny byty BAM souborů.

**BAM clean nespouštějte na autoritativním serveru.** Jeho lokální množina referencí nemusí zahrnovat reference všech klientů. To platí i tehdy, když se pro klientský projekt některé objekty zdají nadbytečné. Zdrojová TO DO poznámka v bam.c zmiňuje potřebu dalších ochranných opatření; nespoléhejte na automatický zákaz v každé situaci.

Při chybě:
1. Uchovat kopii indexu a objektového poolu.
2. Ověřit konektivitu a konfiguraci autoritativního zdroje.
3. Rozlišit poškozený index, ztracený objekt a nedostupný server.
4. Na oddělené pracovní kopii využít diagnostiku; reload/repair/reattach pouze podle konkrétní příčiny a ověřeného manuálu.
5. Zkontrolovat data i integritu historie pomocí DOC-76; archivovat recovery log.

## 9. Regresní pokrytí a podpora

| Zdroj | Doložený obsah / další práce |
|---|---|
| [t.bam](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/t/t.bam) | Čtená část vytváří binární soubory, kontroluje existenci BAM poolu a encoding. |
| [t.bam-no-server](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/t/t.bam-no-server) | Čtená část kontroluje replikaci BAM dat při klonu bez serveru a variantu clone podle revize. |
| [t.nested-bam](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/t/t.nested-bam) | Čtená část pokrývá roli BAM serveru, komponentu s daty a clone. |
| `t.bam-clean`, `t.bam-convert`, `t.bam-pull`, `t.bam-checkout`, `t.bam-errs`, `t.bam-shared-server` | Identifikované podle názvů v testovém adresáři; rozsah a výsledek teprve prověřit. |

Doporučená nová kvalifikace: úplná offline replika, nedostupný server, změna serveru bez ztráty objektů, obnovení ze zálohy, poškozený index/objekt, nested komponenty, disk full, přerušení přenosu. Opakovat v relevantních prostředích FreeBSD, Linux a Windows; označit konkrétní build a FS. Pozdější vývojové kandidáty zahrnují [lokální kompatibilitní scénář](../../scripts/test-rootid-provider-compat.sh) a [porovnání různých poskytovatelů](../../scripts/test-provider-repository-roundtrip.sh): připojení/odpojení komponenty, dvě binární BAM revize a přesné porovnání jejich dat a identifikátorů. Takto omezené testy neprokazují úplné pokrytí dalších scénářů.

## 10. Podklady

- [bk-bam.1](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-bam.1), [bk-Howto-BAM.1](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-Howto-BAM.1).
- [bam.c – architektura](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/bam.c#L25-L53), [bam_check_main](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/bam.c#L1634-L1697), [bam_server_main](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/bam.c#L2615-L2662), [dispatcher](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/bam.c#L2892-L2909).
- [configvars.def](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/configvars.def#L26-L28), [BAM.adoc](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/Notes/BAM.adoc) (historické poznámky, některé předpoklady mohou být zastaralé).
- Historický web: [Howto-BAM](https://www.bitkeeper.org/man/Howto-BAM.html), [bam](https://www.bitkeeper.org/man/bam.html). Nepřebírat bez ověření původní marketingová tvrzení o výkonu ani historické veřejné serverové URL.

**Navazuje:** DOC-16, DOC-25, DOC-54, DOC-71, DOC-72, DOC-76 a DOC-77. Otevřené: kvalifikace prahů a kódování, transport a autentizace BAM, crash recovery a offline nested workflow.
