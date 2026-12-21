# DOC-43: Historické postupy a jejich náhrady

Historický postup v manuálu může zůstat důležitým popisem původního systému, aniž by byl vhodný pro dnešní artefakty. Při migraci nejdřív určete přesnou verzi, typ instalace a umístění repozitářů; nesmažte historický popis jen proto, že už není provozním návodem.

| Starý postup | Stav v porovnávaném forku | Dnešní krok |
| --- | --- | --- |
| Windows MSYS bootstrap a původní instalátor | Důchod v současném nativním balení; staré poznámky zůstávají archivními zdroji. | Vyberte odpovídající [nativní ZIP preview](../windows-native-preview.md). Zkoušku čistého instalátoru posuzujte zvlášť, ne podle toho, že se otevřel portable program. |
| Historický jazyk L a pomocné nástroje | Staré záznamy nejsou novými požadavky na instalaci L. | Použijte aktuální [postup sestavení](../development-guide.md), který popisuje nativní C/Tcl a generátory. |
| `bk upgrade` s historickou službou a obrazy | Příkaz má historický kód; původní distribuce a formát nejsou ověřený kanál tohoto forku. | Použijte správce odpovídajícího balíčku nebo ověřenou portable náhradu. Moderní DEB, PKG či ZIP nepodávejte historickému instalátoru. |
| Staré build hosty a původní web komunitní podpory | Archivní kontext, ne nutná závislost. | Zvolte aktuální zdroje, lokální nápovědu a doložené sestavení a testy z [mapy dokumentace](../documentation-status.md). |

Před výměnou instalace zálohujte testovací data, ověřte, který program se spouští z vyhledávací cesty, a nainstalujte nový klient stranou. Zkontrolujte čtení historie ze zkušebního klonu a odpovídající nápovědu. Před nasazením zápisu z nové verze ověřte nový zápis, následné čtení a kompatibilitu se zbývajícími klienty. Staré nastavení, přihlašovací údaje a soubory repozitářů neodstraňujte automaticky při výměně balíčku.

## Kontinuita s 7.3.3

- **Změněno záměrně v dokumentaci a balení:** [historická stránka upgrade](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-upgrade.1) popisuje původní distribuci. [Aktuální stránka](../../man/man1/bk-upgrade.1) výslovně vymezuje její použitelnost. Nativní Windows sada nahrazuje starou distribuční cestu, nikoli vývojový postup uvnitř klonů.
- **Zachováno:** změna způsobu instalace neznamená opuštění doložené práce s changesety; manuál klonování je proti `7.3.3-source` shodný. Zachovávají se archivní poznámky, aby původní účel funkce zůstal dohledatelný.
- **Neověřeno za běhu:** `src/upgrade.c` se v `a53249c9` liší, ale žádný historický server ani přechod mezi všemi verzemi nebyl pro tento text ověřen.
