# DOC-57: Plán modernizace BitKeeperu

Plán navazuje na zdrojový základ `a53249c9`. Tabulka uvádí kritéria, ne přislíbené termíny, stav libovolné rozpracované větve ani oprávnění k publikaci. Při aktualizaci doplňte přesný commit, rozsah testů a zbývající podmínky.

| Milník | Doložený základ | Co musí být splněno pro další krok |
| --- | --- | --- |
| Opakovatelný build a místní balíčky | [Konfigurované sestavení](../development-guide.md), [referenční balení](../../packaging/README.md) a [historická matice](../build-portability.md). | Zopakovat požadované kombinace na kandidátovi vydání. Přiložit identitu, zdroj, závislosti a instalační výsledek, ne jen log kompilace. |
| Nativní Windows | [Setup a Portable preview a podmínky prvního nasazení](../windows-native-preview.md). | Ověřit čisté cíle bez nástrojů vývojáře, instalaci, aktualizaci, odinstalaci a samostatný portable režim; potvrdit chování skutečných závislostí pro každou určenou architekturu. |
| Důvěryhodné zveřejnění | [Inventura licencí](../../vendor/LICENSES.md) uvádí doložené podklady a otevřené kroky. | Doložit obsah skutečně vydaných souborů, oznámení, licenční odpovědnost a postup ověření podpisu. Distribuci oddělit od vytvoření lokálního artefaktu. |
| Kompatibilita stávajících repozitářů | Nápověda popisuje changesety, klonování, komponenty a BAM. | Ověřit staré a nové klienty v obou směrech, čtení po zápisu, obnovu komponent a starých BAM objektů. Pokud se mění formát nebo požadovaná verze, zaznamenat přesnou hranici a návratovou cestu. |
| Nativní kryptografické a matematické závislosti | Stabilní revize `31a94a6108ddc2aa95f56c71899ccbfd50a50d92`; inventura volání v `src/newroot.c`, `src/crypto.c`, `src/bam.c`, `src/fast-import.c`, `src/slib.c`, `src/http.c` a `src/randseed.c`. | Odstranit vlastní závislost BK na LibTomMath, postupně kvalifikovat nativní backendy místo LibTomCrypt, zachovat stávající identifikátory a datové kódování; aktualizovat sestavení, balení a inventuru závislostí až po ověření. |
| Dokumentace a provoz | [Mapa dokumentace](../documentation-status.md), existující manuálové stránky a historické texty. | Pro každou novou příručku ověřit odkazy a hranici mezi fungující funkcí, návrhem a archivním postupem. |

Nezaměňujte přidání balíčku do CI za certifikaci cílové distribuce. Nové distribuční služby napojujte až po schválení zdroje, balíčkové politiky a odpovědnosti za vydání; samotný plán nic nenapojuje. Před vyhlášením milníku uveďte i kroky, které se neprovedly.

## Plán náhrady LibTomMath a LibTomCrypt

Cíl: využít systémové knihovny nebo API tam, kde jsou dostupné,
a omezit samostatně spravované komponenty samotného BitKeeperu.
Tato etapa není změnou algoritmů nebo formátu existujícího repozitáře.

1. **Inventura a kompatibilitní reference (BK-C01):** zachytit dosavadní
   výsledky běžných operací a příslušné regresní testy (`src/t/t.crypto`,
   `src/t/t.base64`, `src/t/t.newroot`, testy nested, BAM a Git import/export).
2. **TomMath (BK-C02):** vlastní BK používá LibTomMath v `src/newroot.c`
   pro výpočet identifikátoru kořene při připojení komponenty; implementovat
   úzce zaměřenou přenosnou C funkci, která zachová výsledky pro historické
   délky klíčů a kódování. Nepoužít zjednodušení na pevnou šířku bez důkazu.
3. **TomCrypt – společné rozhraní (BK-C03):** oddělit existující hash a
   Base64 operace od knihovny, zachovat délky, přesné kódování a kompatibilitu
   s existujícími klíči, Git SHA-1, BAM a uloženými identifikátory.
   Změna MD5/SHA-1 formátu je jiný budoucí návrh, nikoli součást migrace.
4. **Nativní backendy (BK-C04):** Linux a BSD podle cíle systémové
   `libcrypto` (OpenSSL, případně kompatibilní LibreSSL; kvalifikovat API a
   konkrétní verzi), Windows systémové CNG, macOS systémová kryptografická
   API. Systémová knihovna na Linuxu může vyžadovat distribuční vývojový
   a runtime balíček; cílem není vynucovat samostatnou distribuci OpenSSL
   na Windows. Zachovat stávající backend až do úspěšnosti paralelních
   kompatibilitních testů, bez tichého obcházení politiky systémového
   poskytovatele.
5. **Nativní náhodné zdroje (BK-C05):** posoudit a ověřit odděleně
   od hashování, včetně kompatibility procesů staré a nové verze.
6. **Kvalifikace a odebrání závislostí (BK-C06):** skutečné buildy a
   testy na deklarovaných cílech v obou směrech kompatibility 7.3.3
   a modernizovaného BitKeeperu, kontrola artefaktů, importů/DLL, balíčků,
   `vendor/sources.lock`, dokumentace a licenčních oznámení.
   Teprve poté vypnout původní BK backend a následně odstranit jeho
   vlastní nepoužívané komponenty.

**Hranice:** Tcl má vlastní použití LibTomMath pro velká celá čísla
a Tcl/Tk 9.1 může vyžadovat jeho runtime v konkrétním sestavení.
Tuto závislost posuzovat podle ABI a politiky Tcl, neodstraňovat ji
automaticky s BK. Tcl/Tk nevyžaduje LibTomCrypt jako vlastní jádrovou
závislost. Podepisování vydání je samostatný proces; žádná tato etapa
nepublikuje ani nepodepisuje balíček. OpenSSL je možný systémový backend,
ne povinná přibalená knihovna pro všechny OS.

Reference API: [OpenSSL EVP](https://docs.openssl.org/3.5/man3/EVP_DigestInit/),
[Windows CNG](https://learn.microsoft.com/en-us/windows/win32/seccng/creating-a-hash-with-cng).
Původně zde byla inventura a plán; ani následující vývojové výsledky nepředstavují vydanou náhradu.

### Vývojový stav 25. 12. 2026

- BK-C01–C02: referenční výpočty a přenosná aritmetika běžných kořenových identifikátorů jsou připraveny; historický fallback pro neprokázané formáty zůstává.
- BK-C03–C04: volitelný systémový backend libcrypto pro ověřené běžné legacy hash operace a nativní zpracování vybraných formátů Base64. Formáty repozitáře a historické identifikátory se nemění. Výchozí backend a kompatibilní fallback zůstávají.
- [FreeBSD CI #14](https://github.com/lukascernohorsky/bitkeeper/actions/runs/51755352230) (1/1) kvalifikoval kandidát [#253](https://github.com/lukascernohorsky/bitkeeper/pull/253), včetně běžné BAM historie a izolované sestavy bez přímého TomMath; nejde o úplné odebrání knihoven z běžného sestavení. [#254](https://github.com/lukascernohorsky/bitkeeper/pull/254) má lokální ověření 1 568 Base64 případů a tří sestav. Plná multiplatformní kvalifikace teprve následuje.
- BK-C05 a úplné BK-C06, Windows/macOS nativní backendy a případné odstranění vlastních knihoven z produkčního sestavení nejsou kvalifikovány. Tcl/Tk ABI zůstává samostatnou závislostí. Stabilní master zůstává `31a94a6108ddc2aa95f56c71899ccbfd50a50d92`.

## Kontinuita s 7.3.3

- **Zachováno:** [historické poznámky k 7.3.3](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/RELEASE-NOTES.md) už oddělují opravy přenositelnosti od oprav provozního chování. Tuto hranici plán zachovává; aktuální manuály `commit` a `clone` jsou shodné s výchozí verzí.
- **Změněno záměrně v doporučení:** historický proces vydání nahrazují doložitelné kontroly konkrétního balíčku a revize.
- **Neověřeno za běhu:** plán nepředstavuje nové testy, sloučení ani vydání. Rozdílný zdroj `src/commit.c` je důvod pro kompatibilitní ověření, nikoli důkaz regrese.
