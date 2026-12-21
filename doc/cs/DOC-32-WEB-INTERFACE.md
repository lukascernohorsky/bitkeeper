# DOC-32: Webové rozhraní BK/Web

Historický BK/Web je prohlížečové rozhraní poskytované procesem BKD. [Manuál `bkd`](../../man/man1/bk-bkd.1) jej popisuje na kořeni HTTP adresy naslouchající služby. Není to GitHub rozhraní pro správu forku ani tvrzení, že současný balíček obsahuje plnohodnotnou správu uživatelů, moderní přihlašování nebo vestavěné HTTPS.

## Ověření před zpřístupněním

1. Vyberte samostatný syntetický repozitář a balíček odpovídající cílové platformě. Zaznamenejte verzi a ověřte, že instalace obsahuje webová data v umístění očekávaném nainstalovaným runtime. [Příručka sestavení](../build-portability.md) popisuje vazbu těchto dat na balení.
2. V odděleném prostředí spusťte BKD omezený na místní adresu, pod neprivilegovaným účtem, jehož práva pokrývají jen zkušební data. Pro volby adresy, pracovního adresáře a logu použijte nápovědu dané verze.
3. Z prohlížeče ověřte, co úvodní stránka skutečně nabízí. Vyzkoušejte procházení požadované historie, odkazy a načtení statických souborů. Pokud odpovídá služba, ale stránka je neúplná, ověřte cestu k webovým datům a log ještě před změnami sítě.
4. Potvrďte, že neschválený klient službu nezíská a publikovaný prostor neukazuje jiné repozitáře. U privátních dat ověřte odděleně autentizaci, autorizaci a rozsah viditelného obsahu. Samotné HTTPS na případné reverzní proxy omezení přístupu ani oprávnění k mutacím neřeší.

Přístup v prohlížeči a operace BitKeeperu přes HTTP nejsou tatáž kontrola. Pozitivní výsledek načtení stránky nepotvrzuje podporu klonování, zápisu ani konkrétní proxy konfigurace. Pokud je potřeba pouze procházení zdrojů, provozujte tuto roli odděleně od zapisovatelné služby.

## Kontinuita s 7.3.3

- **Zachováno:** [historický manuál](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-bkd.1), dnešní stránka i `src/bkd.c` mají shodný obsah. Dokument zachovává odlišení prohlížečové vrstvy BK/Web a přístupu klienta.
- **Změněno záměrně v doporučení:** historický HTTP příklad se používá jen jako popis rozhraní, nikoli výchozí instrukce pro veřejnou síť.
- **Neověřeno za běhu:** `src/http.c` se mezi `7.3.3-source` a `a53249c9` liší a současné balení používá oddělená data. Text nepotvrzuje úplnost webu v konkrétním artefaktu; vyžaduje kontrolu po instalaci.
