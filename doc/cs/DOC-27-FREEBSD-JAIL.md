# DOC-27: BitKeeper ve FreeBSD jailu

**Doporučené uspořádání, nikoli výsledek integračního testu.** Oddělte službu, repozitáře a zálohu. Jail omezuje prostředí procesu, nenahrazuje ověřování klienta ani oprávnění k repozitáři.

1. Na hostiteli připravte spravovaný jail a samostatný dataset pro data. Do jailu zpřístupněte pouze potřebnou cestu k repozitářům, ne systémové datasety, zálohovací cíle nebo klíče hostitele. Přidejte oddělený dataset či cestu i pro BAM, pokud jej spravujete samostatně.
2. Určete, zda vystačíte se sdíleným síťovým stackem a konkrétní adresou, nebo potřebujete VNET s vlastním síťovým prostředím. Nastavte přístup jen ze sítě, odkud klienti opravdu přicházejí. Správu jailu provádějte z hostitele; služba uvnitř má mít vlastní neprivilegovaný účet.
3. Nainstalujte nativní balíček pro odpovídající verzi a architekturu jailu podle [instalační příručky](../installation-guide.md). Odlišujte lokálně vyrobený balíček od balíčku distribuovaného FreeBSD. Ověřte `command -v bk` a `bk version` pod skutečným účtem služby.
4. Pro týmový zápis ověřte neinteraktivní SSH a práva k jednomu zkušebnímu repozitáři. Z klienta ověřte verzi, klon a načtení historie; u role bez zápisu ověřte odmítnutí zápisu do téhož zkušebního repozitáře. U samostatného BKD pro interní čtení ověřte adresu, omezení příkazů a práva souborů nezávisle.
5. Zaznamenejte verze, síťové hranice, datasety, čísla UID/GID a postup obnovení. Správu adres, jailu a datasetů dělejte podle [FreeBSD Handbook](https://docs.freebsd.org/en/books/handbook/jails/).

## ZFS a zkouška obnovy

Snapshot je místní bod obnovy, ne samostatná záloha po ztrátě hostitele. Naplánujte konzistentní zachycení repozitářů, BAM a konfigurace. Pokud je více částí v různých datasetech, předem určete, jak zajistíte společný bod (například pozastavení zápisů pro dobu snímkování). Informace o rekurzi a vlastnostech snapshotů uvádí [manuál OpenZFS](https://openzfs.github.io/openzfs-docs/man/master/8/zfs-snapshot.8.html); nespoléhejte na to, že zachytí externí data mimo zvolenou hierarchii.

Udržujte kopii mimo původní host. Obnovte ji do jiného datasetu a nového testovacího jailu. Ověřte přihlášení, klonování, čtení staré revize a potřeby BAM bez kontaktu s původním serverem. Samostatně zkontrolujte účty, oprávnění a obnovu konfigurace. Dokud to neproběhlo, máte uložený snapshot, ne prokázaný postup obnovy.

## Kontinuita s 7.3.3

- **Zachováno:** [původní `bkd`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-bkd.1), jeho aktuální stránka a `src/bkd.c` mají shodný obsah. Spuštění na vyžádání přes SSH zůstává jiné než provoz samostatného démona. Manuál BAM také stále odděluje metadata a dostupnost objektů.
- **Změněno záměrně v doporučení:** izolace přes jail a ZFS je návrh nasazení na FreeBSD, ne změna formátu ani nahrazení autentizace.
- **Neověřeno za běhu:** dokument vychází z manuálů a zdroje při porovnání s `a53249c9`. Žádný nový jail ani obnova nebyly pro tento text provedeny.
