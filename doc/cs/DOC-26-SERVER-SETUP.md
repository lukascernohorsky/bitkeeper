# DOC-26: Nastavení serveru BitKeeperu

Začněte v izolované síti se syntetickým repozitářem. Pro zápis zvolte autentizovaný přístup přes SSH. Pokud potřebujete pouze čtení, zvažte samostatnou kopii s omezeným účtem, oprávněními a dosahem sítě. Nevystavujte nechráněnou službu pro zápis do veřejné sítě.

## Server pro tým přes SSH

1. Nainstalujte BitKeeper na server i klienta. Na serveru ověřte, že `bk` najde také neinteraktivní relace používaná klientem. Zapište verzi obou stran a cílovou cestu.
2. Vytvořte samostatný účet nebo řízenou skupinu pro správu repozitářů. Přístup omezte na schválené účty, ověřte klíč serveru a oddělte soubory služby, zálohy i přihlašovací údaje. Nepoužívejte root pro každodenní provoz.
3. Připravte testovací repozitář, který neobsahuje skutečná data. Pro absolutní cestu má podle [manuálu URL](../../man/man1/bk-url.1) adresa tvar `ssh://uzivatel@host//absolutni/cesta`; relativní cíle posuzujte podle pravidel téže stránky. Mechanismus průchodu SSH není totožný s nasloucháním samostatného démona.
4. Z klienta ověřte `bk version URL`, pak klonování. Samotné zjištění verze neprokazuje, že uživatel má přístup ke správnému repozitáři. V testovacím klonu ověřte obsah a historii; z oprávněného účtu přeneste syntetický changeset a ověřte ho z nového klonu. Pro roli bez práva zápisu má stejná neškodná zkouška v testovacím repozitáři skončit odmítnutím.
5. Zálohujte repozitář, potřebná BAM data i nasazovací konfiguraci. Obnovu vyzkoušejte mimo původní službu. Klientský klon s přístupem k původnímu serveru není dostatečný důkaz obnovy.

## Když potřebujete běžící BKD

[`bk help bkd`](../../man/man1/bk-bkd.1) rozlišuje spuštění pro jednotlivou relaci a dlouhodobý proces. Pro zkušební službu nastavte konkrétní místní nebo privátní adresu a omezený kořen přístupných repozitářů, nikoli všechny dostupné adresáře. V konfiguraci pro čtení omezte povolené operace a zároveň použijte práva souborového systému. Ověřte naslouchající adresu, nepřístupnost nežádoucích repozitářů a odmítnutí zápisu. Jednotka správce služeb, cesty k logům a dostupnost Windows služby závisejí na nasazení; použijte nápovědu instalované verze. Logy omezte na potřebné provozní údaje.

## Kontinuita s 7.3.3

- **Zachováno:** [původní `bkd`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-bkd.1), aktuální manuály `bkd` a `url` i `src/bkd.c` mají pro `7.3.3-source` a `a53249c9` shodný obsah. Spuštění na vyžádání přes SSH zůstává odlišné od režimu samostatné služby.
- **Změněno záměrně v doporučení:** historický příklad anonymního čtení není výchozí instrukce pro veřejnou produkční síť. Návod neodstraňuje existující režim a netvrdí, že jeho přístupové hranice nahrazuje firewall nebo samotná jedna volba.
- **Neověřeno za běhu:** [test Windows služby](../../src/t/t.bkd-svc) se liší. Tento text neprokazuje správnou instalaci služby ani kompatibilitu starých a nových klientů; ověřte ji v konkrétním nasazení.
