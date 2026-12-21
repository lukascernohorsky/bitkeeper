# DOC-28: Autentizace a oprávnění

Ověření identity serveru, ověření klienta a právo číst nebo zapisovat do repozitáře jsou tři různé kontroly. Připojení přes SSH samo neurčuje, které repozitáře může přihlášený účet měnit.

| Vrstva | Co má správce ověřit |
| --- | --- |
| Identita serveru | Ověřte otisk hostitelského klíče z důvěryhodného zdroje dřív, než ho klient přijme. Pokud se klíč změní, ověřte změnu se správcem; neumlčujte kontrolu známého hostitele. |
| Identita klienta | Použijte oddělené klíče pro lidi a automatizaci, evidujte vlastníky a zrušte přístup při ztrátě klíče nebo ukončení role. Soukromý klíč nikdy nepatří do repozitáře, logu ani přílohy. |
| Oprávnění na serveru | Oddělte uživatele a účty služby podle potřeby. Přístup k repozitářům omezte právy souborů a konfigurací služby. Zvlášť posuzujte nepřímý přístup k BAM a soubory triggerů. |
| Volba transportu | Pro autentizovaný provoz použijte SSH. Samostatný BKD pro interní čtení není účtová autentizace; jeho omezení příkazů a dostupných cest není náhradou ověření identity. |

Formát adresy a rozdíl mezi relativní a absolutní cestou popisuje [BitKeeper URL](../../man/man1/bk-url.1). Pravidla pro ověření hostitele, volbu identity a používání agenta popisuje [manuál OpenSSH](https://man.openbsd.org/ssh). Nejprve ověřte SSH pro skutečný účet, poté verzi BitKeeperu a přístup k cílovému testovacímu repozitáři. Interaktivní přihlášení nemusí dokazovat, že neinteraktivní relace najde správné `bk`.

## Kontrola práv bez produkčních dat

Použijte testovací repozitář se stejnou politikou jako zamýšlený cíl. Ověřte, že správný účet může klonovat a případně přenést syntetický changeset, účet jen pro čtení klonuje, ale změnu nezapíše, a účet bez oprávnění data nezíská ani v novém čistém klonu. Zkontrolujte i odepření přístupu k jinému repozitáři a k odděleným binárním datům. Po změně práv zopakujte kladné i záporné případy a v logu identifikujte čas, účet, operaci a výsledek, ne citlivé argumenty.

## Kontinuita s 7.3.3

- **Zachováno:** [historický `bkd`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-bkd.1), současný manuál `bkd`, dokumentace URL a `src/bkd.c` mají shodný obsah. Oddělení zabezpečeného přístupu přes SSH a samostatného režimu zůstává zachováno.
- **Změněno záměrně v doporučení:** historická podpora jiných transportů není důvod je zapínat pro nové autentizované nasazení.
- **Neověřeno za běhu:** `src/remote.c` se mezi `7.3.3-source` a `a53249c9` liší. Přihlášení, omezení cest a výsledná práva ověřte pro skutečný účet i verzi klienta; text není bezpečnostní audit ani výsledek testu.
