# DOC-57: Plán modernizace BitKeeperu

Plán navazuje na zdrojový základ `a53249c9`. Tabulka uvádí kritéria, ne přislíbené termíny, stav libovolné rozpracované větve ani oprávnění k publikaci. Při aktualizaci doplňte přesný commit, rozsah testů a zbývající podmínky.

| Milník | Doložený základ | Co musí být splněno pro další krok |
| --- | --- | --- |
| Opakovatelný build a místní balíčky | [Konfigurované sestavení](../development-guide.md), [referenční balení](../../packaging/README.md) a [historická matice](../build-portability.md). | Zopakovat požadované kombinace na kandidátovi vydání. Přiložit identitu, zdroj, závislosti a instalační výsledek, ne jen log kompilace. |
| Nativní Windows | [Setup a Portable preview a podmínky prvního nasazení](../windows-native-preview.md). | Ověřit čisté cíle bez nástrojů vývojáře, instalaci, aktualizaci, odinstalaci a samostatný portable režim; potvrdit chování skutečných závislostí pro každou určenou architekturu. |
| Důvěryhodné zveřejnění | [Inventura licencí](../../vendor/LICENSES.md) uvádí doložené podklady a otevřené kroky. | Doložit obsah skutečně vydaných souborů, oznámení, licenční odpovědnost a postup ověření podpisu. Distribuci oddělit od vytvoření lokálního artefaktu. |
| Kompatibilita stávajících repozitářů | Nápověda popisuje changesety, klonování, komponenty a BAM. | Ověřit staré a nové klienty v obou směrech, čtení po zápisu, obnovu komponent a starých BAM objektů. Pokud se mění formát nebo požadovaná verze, zaznamenat přesnou hranici a návratovou cestu. |
| Dokumentace a provoz | [Mapa dokumentace](../documentation-status.md), existující manuálové stránky a historické texty. | Pro každou novou příručku ověřit odkazy a hranici mezi fungující funkcí, návrhem a archivním postupem. |

Nezaměňujte přidání balíčku do CI za certifikaci cílové distribuce. Nové distribuční služby napojujte až po schválení zdroje, balíčkové politiky a odpovědnosti za vydání; samotný plán nic nenapojuje. Před vyhlášením milníku uveďte i kroky, které se neprovedly.

## Kontinuita s 7.3.3

- **Zachováno:** [historické poznámky k 7.3.3](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/RELEASE-NOTES.md) už oddělují opravy přenositelnosti od oprav provozního chování. Tuto hranici plán zachovává; aktuální manuály `commit` a `clone` jsou shodné s výchozí verzí.
- **Změněno záměrně v doporučení:** historický proces vydání nahrazují doložitelné kontroly konkrétního balíčku a revize.
- **Neověřeno za běhu:** plán nepředstavuje nové testy, sloučení ani vydání. Rozdílný zdroj `src/commit.c` je důvod pro kompatibilitní ověření, nikoli důkaz regrese.
