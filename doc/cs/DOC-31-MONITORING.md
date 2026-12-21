# DOC-31: Provozní dohled

Sledujte rozdíl mezi odpovědí služby, přístupem k repozitáři a čitelností požadovaných dat. Živý proces ještě neznamená funkční klonování. U SSH spouštěného na vyžádání nemusí trvale běžet žádný proces BKD; sledujte SSH a skutečný výsledek aplikačního dotazu.

| Co měřit | Jak ověřit | Co z toho nelze vyvodit |
| --- | --- | --- |
| Dosah služby | Z klientské sítě spusťte `bk version URL` přes schválený transport. | Odpověď nedokládá práva k cílovému repozitáři ani BAM. |
| Funkce čtení | Ve vyhrazeném malém repozitáři ověřte klon, historii a obsah známého souboru. | Není to doklad zápisu, obnovy ani dostupnosti jiné komponenty. |
| Kapacita | Sledujte volné místo na datovém, pracovním a zálohovacím úložišti; na souborových systémech s limity i kvóty. | Volné místo jinde nepomůže, pokud je plný konkrétní dataset nebo pracovní svazek. |
| Zrcadlo | Zaznamenejte poslední úspěšný přenos a příchozí zpoždění proti jmenovanému zdroji. | Nedávno spuštěná úloha nemusí znamenat aktuální zrcadlo. |
| BAM | V oddělené periodické zkoušce přečtěte známou starou binární revizi z určeného zdroje, bez pomoci teplé cache. | Funkční výpis changesetů dostupnost binárních dat nepotvrzuje. |

Pro každý signál zvolte interval, prahovou hodnotu a odpovědnou osobu podle dopadu na provoz. Rozlišujte výpadek sítě, odmítnutí přístupu, chybnou cestu, selhání operace a plný disk. Ovládání služby ani automatickou opravu repozitářů nedávejte do čtecí kontroly. Lidský výstup `bk status` není stabilní rozhraní pro monitoring.

## Logy při incidentu

Před úpravou nastavení odeberte čas, verze, schéma připojení, anonymizovaný cíl a návratový kód. Manuál [BKD](../../man/man1/bk-bkd.1) popisuje přístupové logování; záznamy SSH a správce služeb jsou samostatné. Zvolte omezený přístup a retenci. Do společného reportu nevkládejte tokeny, soukromé cesty nebo celé prostředí. Pokud selhává jen BAM nebo jedna komponenta, ověřte jejich konfiguraci samostatně místo restartu všech vrstev.

## Kontinuita s 7.3.3

- **Zachováno:** [historický `bkd`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-bkd.1), dnešní manuál i `src/bkd.c` mají shodný obsah. `bk version` a manuál BAM stále dokumentují dva odlišné signály: odpověď služby a dostupnost objektů.
- **Změněno záměrně v doporučení:** provozní metriky doplňují původní logy, nejsou nové rozhraní produktu.
- **Neověřeno za běhu:** `src/remote.c` se proti `a53249c9` v historické verzi liší; návratové kódy a prahy je potřeba prověřit v nasazení.
