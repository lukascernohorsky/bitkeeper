# DOC-29: Přístup k vzdáleným repozitářům

Rozlišujte **operaci** (klonování, příjem či odeslání changesetů), **transport** (například SSH) a **cíl** (konkrétní repozitář nebo rodič). Stejný název operace neznamená stejné zabezpečení nebo shodné chování na všech historických transportech.

| Přístup | Co dokumentuje BitKeeper | Doporučení |
| --- | --- | --- |
| Místní cesta | Práci se zdrojem dostupným v souborovém systému. | Použijte jako referenční test historie bez závislosti na síti. |
| SSH | Adresu vzdáleného repozitáře a spuštění služby pro relaci. | Výchozí volba pro autentizovaný přístup. Ověřte účet, správnou cestu a dostupnost `bk` i bez interaktivního shellu. |
| BKD | Přímý přístup k naslouchající službě. | Pro nové použití zvažujte omezené interní čtení; neberte přímé spojení jako náhradu autorizace a šifrovaného transportu. |
| HTTP a rsh | Historicky popsané metody v [manuálu URL](../../man/man1/bk-url.1). | Nepovažujte záznam v manuálu za dnešní schválení, funkční HTTPS nebo automatickou kompatibilitu s proxy. Nepovolujte je jen kvůli průchodu testu. |

### Jak číst selhání

1. **Spojení:** ověřte, kam klient skutečně míří, a dostupnost schváleného transportu. Timeout neříká, zda cílový repozitář existuje.
2. **Identita a cesta:** ověřte uživatele a oprávnění. Připojení ke správnému hostu neznamená správnou cestu k repozitáři. `bk version URL` je dílčí kontrola spojení a běžícího klienta na druhé straně.
3. **Operace:** zkontrolujte `bk parent` a směr výměny. Výslovný rodič uvedený u pull/push mění cíl jen pro dané spuštění; nezaměňujte to za změnu uložené konfigurace. Náhled historie a samotný přenos posuzujte zvlášť.
4. **Kompatibilita:** pro změnu klienta nebo transportu použijte syntetický repozitář a páry starý klient / nový server i nový klient / starý server. Zaznamenejte klon, příjem a odeslání, případně komponenty a BAM jako samostatné výsledky. Porovnejte obsah a historii v novém klonu, nejen návratový kód.

Návod nepopisuje drátový formát jako stabilní veřejné API. U závady zaznamenejte verze, schéma adresy, směr, fázi a bezpečně zkrácený log bez údajů o interní síti či přihlašování.

## Kontinuita s 7.3.3

- **Zachováno:** [historický manuál URL](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-url.1), stránky pull/push i zdroj `src/bkd.c` mají proti `a53249c9` shodný obsah. Přenos changesetů a volba adresy zůstávají oddělené.
- **Změněno záměrně v doporučení:** historický seznam transportů je odlišen od rozumné volby pro nové nasazení.
- **Neověřeno za běhu:** `src/remote.c` se liší. Samotné srovnání manuálů a zdroje nedokládá shodu síťového formátu ani výsledky mezi konkrétními verzemi.
