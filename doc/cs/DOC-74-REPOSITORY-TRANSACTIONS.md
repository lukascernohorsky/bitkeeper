# DOC-74 – Transakce repozitáře, RESYNC a zotavení po přerušené synchronizaci

**Revize:** 20. 12. 2026  
**Zdroj:** [master a53249c945e8eaef36de2e6226aea58e9b6fb6b5](https://github.com/lukascernohorsky/bitkeeper/tree/a53249c945e8eaef36de2e6226aea58e9b6fb6b5). Manuály a vybrané implementace čteny; runtime kvalifikace neprovedena.

## 1. Co zde znamená transakce

Changeset spojuje revize souborů do změny celku. Přenos changesetů mezi repozitáři a jejich aplikace zahrnují více interních fází. BitKeeper používá mezistav synchronizace, zamykání a nástroje k dokončení nebo opuštění neúspěšné operace.

Tyto mechanismy nelze bez dalšího zaměnit za obecné ACID vlastnosti databází, neomezenou distribuovanou atomicitu nebo garantované přežití každého hardwarového výpadku. Zejména produktové operace zahrnují více repozitářů a potenciálně vzdálené BAM úložiště.

## 2. Pojmy a zjednodušený průběh

| Pojem | Význam |
|---|---|
| Changeset | Identifikovatelná skupina delt souborů. |
| PENDING | Dočasné uložení příchozích dat při přenosu. Nezaměňovat s `bk pending` (nezahrnuté delty). |
| RESYNC | Pracovní prostor revizních dat k synchronizaci a slučování; současně blokuje běžné konfliktní zápisy. |
| resolve | Sloučí a aplikuje příchozí změny, případně poskytne uživateli interaktivní řešení konfliktů. |
| abort | Uklidí nedokončenou aktualizaci; může zahodit dosavadní ruční řešení konfliktů. |
| unpull | Odstraní changesety posledního již dokončeného pullu (DOC-69). |
| Gate | Trvalý zdroj komponent; důležitý pro bezpečnost nested přenosů. |

Zjednodušený životní cyklus vycházející z manuálů pull/resolve/abort a volání v `src/resolve.c`:

```text
příprava a kontrola přístupu
   -> výměna a příjem changesetů
   -> mezistav PENDING / RESYNC
   -> kontrola přejmenování a konfliktů
   -> sloučení změn
   -> aplikace výsledku do repozitáře
   -> kontrola a uvolnění prostředků

pokud operace nedoběhne:
   -> zachovat důkaz a zjistit skutečný stav
   -> dokončit resolve NEBO koordinovaně abort
```

RESYNC nemusí být přítomen při každé fázi a není spolehlivým samostatným důkazem o tom, zda všechny dílčí změny produktu byly aplikovány. Zjišťujte stav produktu i komponent.

## 3. Uživatelské rozhraní

| Příkaz | Účel |
|---|---|
| `bk changes -aR` | Náhled changesetů, které by pull přijal. |
| `bk changes -aL` | Náhled změn určených k push. |
| `bk pull` | Načte změny a standardně spustí resolver. |
| `bk pull -R` | Přijme změny bez spuštění resolveru; vyžaduje pozdější dokončení. |
| `bk pull --batch` | Automatické slučování bez interaktivního řešení konfliktů; zbývající konflikty řešit později. |
| `bk pull -i` | Nepoužívá běžnou automatickou slučovací volbu; práce s konflikty interaktivně. |
| `bk resolve` | Dokončí dosud nedokončené slučování/aplikaci. |
| `bk resolve -T` | Textový režim pro konečný commit místo citool, užitečný na headless serveru. |
| `bk abort` | Zrušení nedokončené aktualizace s potvrzením. |
| `bk push` | Odešle lokální změny, pokud cílový repo nemá neintegrované další changesety. |
| `bk lock -l` | Diagnostika zamykání; DOC-75. |
| `bk repocheck` | Kontrola konzistence, ideálně na pracovní kopii; DOC-76. |

Před použitím ověřte `bk help pull`, `bk help push`, `bk help resolve`, `bk help abort`. Příkazy podmiňujte stavem lokálního repozitáře. `bk pull -R` je záměrný mezistav, ne doporučený default pro automatický mirroring.

### Rozdělení práce resolveru

Kód `src/resolve.c` rozlišuje čtyři průchody: dvě fáze rename/namespace, zpracování konfliktů a aplikaci. Manuál popisuje více druhů konfliktů, např. jména souborů, módy a příznaky, obsah a symboly. Názvy interních funkcí nejsou veřejné API; nevyvolávejte interní jednotlivé průchody na produkčním stavu.

## 4. Doporučený provozní průběh

1. Zkontrolovat konfiguraci parentů, pracovní stav, pending změny a oprávnění; nezahajovat další update při existujícím RESYNC.
2. Zobrazit `bk changes -aR` (nebo pro push `bk changes -aL`).
3. Zaznamenat předchozí stav a zálohu; u velkých či nested projektů verifikovat dostupnost všech dotčených komponent a BAM objektů.
4. Pro pull spustit příslušnou variantu. Je-li konflikt, neoznačit synchronizaci jako hotovou a nepouštět paralelní zápis.
5. Ručně zkontrolovat obsah po merge, vyřešit konflikty a dokončit.
6. Prověřit výsledek, build nebo relevantní test a konzistenci repozitáře; zaznamenat konečný changeset.
7. Push teprve po integraci změn z parentu a kontrole. Při blokaci zámkem řešit DOC-75; při konfliktu nepřepisovat historii cíle.

Pro automatizaci lze zvážit zdokumentovanou volbu `-c n` pro omezení pokusů o remote lock (manuály pull/push). Neznamená celkový časový limit celé síťové operace; wrapper musí mít samostatný časový rozpočet, protokol a bezpečné chování po přerušení.

## 5. Reakce na neúspěch

| Stav | Postup |
|---|---|
| Příjem přerušen, RESYNC existuje | Uchovat stav, ověřit držitele zámků a případné ruční sloučení. |
| Automatický merge nevyřešil konflikty | Dokončit podporovaným `bk resolve`; zkontrolovat výsledné soubory. |
| Nedokončené resolve, ruční úpravy cenné | Před abortem uchovat nezávislou zálohu mezistavu i výsledek ruční práce. |
| Update neaplikován, bez ručního řešení | Po záloze a klidovém stavu zvažte `bk abort`, poté kontrolu a nový pokus. |
| Pull byl dokončen, uživatel chce vzít zpět changesety | DOC-69; nejde o úlohu abortu. |
| Selhání při aplikaci komponent | Zachovat všechny komponenty a produkt; diagnostiku rozsahu provést na izolované kopii. |
| Nedostupný BAM server | Ověřit, zda nechybí binární objekty; DOC-61. |

`bk abort` je změnová a potenciálně destruktivní operace, ne pouhé odemčení. Manuál výslovně uvádí riziko ztráty ručního resolve. Nepoužívejte `-f` (bez potvrzení) v běžném recovery a nemažte ručně PENDING ani RESYNC. Existuje-li podezření na poškození při výpadku napájení, nejdříve uložit stav FS a obnovovat na oddělené kopii.

## 6. Nested transakce a MINIX

V nested repozitáři vyžaduje bezpečný přenos znalost identity komponenty, populace na obou stranách a trvalých gate repozitářů. Zdroj pull.c skutečně vyhodnocuje safe režim podle explicitní volby a příznaku vzdáleného gate.

- `bk pull --safe` a `--unsafe` vyjadřují pravidla rozsahu přenosu unikátní práce, nikoliv kryptografické ověřování přenosu.
- Podle manuálu safe režim při pullu z non-gate chrání unikátní komponenty, které nejsou dostupné v gate; z gate se standardně přenášejí jen relevantní populované komponenty.
- `--auto-populate` umožňuje doplnit chybějící komponenty pro safe pull. Je nutné plánovat potřebné zdroje, disk a čas.
- I při úspěšném safe pullu nesmí administrátor mazat zdroj, dokud nezávisle neověří rozsah přenesené práce, BAM, ruční úpravy a zálohy.
- `bk abort -S` omezuje rozsah na aktuální komponentu; využívat jen tehdy, když je odpovídající component-only operace zcela pochopena. Není obecným kolektivním rollbackem.

Pro plánovanou správu MINIXu: modelový produkt s komponentami kernel, drivers a userland (návrhové názvy). Pro testovací operaci commitnout koordinovanou změnu, přijmout ji do dvou variant s rozdílně populovanými komponentami, vyvolat merge konflikt, ověřit kompletní závislosti a případný abort. Nezobecňovat výsledky na jiné kombinace komponent bez měření.

## 7. Regresní scénáře

- `src/t/t.resync`: založení repo, testovací data, pending; část skriptu čtena.
- `src/t/t.nested-abort`: test přerušení nested aktualizace s komponentami, `pull -R`, částečným resolve a abortem; část čtena.
- `src/t/t.nested-pull-safe`, `t.nested-resolve`, `t.pull-push`: kandidáti nalezení v adresáři testů; podrobné požadavky ještě prověřit.

Další kvalifikační scénáře: update bez konfliktu; konflikt obsahu i přejmenování; přerušení v definované fázi; kontrola ručního merge; abort při neaplikovaném update; nested s chybějící komponentou; BAM mimo síť; ověření návratu na známý stav a nulového úniku locků. Testovat na jednorázových klonech a zdokumentovat platformu, kódy, výsledek a chování při selhání. Žádné takové testy zde nebyly spuštěny.

## 8. Zdrojové reference

- [bk-pull.1](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-pull.1), [bk-push.1](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-push.1), [bk-resolve.1](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-resolve.1), [bk-abort.1](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-abort.1).
- [pull.c – safe režim](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/pull.c#L895-L964), [resolve.c – fáze](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/resolve.c#L50-L53), [abort.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/abort.c#L33-L100).
- [t.resync](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/t/t.resync), [t.nested-abort](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/t/t.nested-abort).
- Historický web: [Nested Repositories](https://www.bitkeeper.org/nested.html), [LOCKING-NESTED](https://www.bitkeeper.org/src-notes/LOCKING-NESTED.html). Použito jako architektonický kontext, nikoli důkaz plné atomicity.

**Navazuje:** DOC-19, DOC-21, DOC-22, DOC-61, DOC-69, DOC-72, DOC-75, DOC-76. Otevřeno: důkazy kvalifikace výpadků, transakční invarianty v každé fázi a schopnost obnovy produktu při selhání storage.
