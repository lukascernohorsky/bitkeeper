# DOC-75 – Zamykání, souběh a diagnostika BitKeeperu

**Revize:** 20. 12. 2026  
**Historický podklad (revize příručky):** [a53249c945e8eaef36de2e6226aea58e9b6fb6b5](https://github.com/lukascernohorsky/bitkeeper/tree/a53249c945e8eaef36de2e6226aea58e9b6fb6b5). Čtení implementace a manuálu; žádná nová zkouška souběhu nebyla spuštěna.

## 1. Model přístupu

BitKeeper chrání historii repozitáře zámky. Rozlišuje čtecí a výlučný zapisovací zámek; navíc pracuje se stavem nedokončené synchronizace. V nested kolekci je třeba koordinovat produkt a komponenty. Zamčení editovaného pracovního souboru není totožné s repozitářovým zámkem.

| Druh | Úloha |
|---|---|
| Reader | Umožňuje více kompatibilních čtecích operací; brání konfliktnímu zápisu. |
| Writer | Výlučný přístup pro zapisující operaci. |
| RESYNC | Stav zpracovávané změny; blokuje běžný zápis, nemusí blokovat čtení. |
| Nested | Koordinuje vlastnictví operace v produktu a jeho komponentách. |

Historický návrh `src/Notes/LOCKING-NESTED.adoc` používá princip identifikace vlastníka v produktu; implementace v `src/locking.c` kontroluje vlastnictví včetně nested lock ID. Nepoužívejte interní identifikátory ani proměnné prostředí k obcházení zámků.

## 2. Podporované uživatelské příkazy

| Příkaz | Chování podle in-tree manuálu |
|---|---|
| `bk lock -l` | Vypíše držitele zámků, návratový kód vyjadřuje existenci zámku. |
| `bk lock -q` | Tichá kontrola stavu příkazu lock. |
| `bk lock -r` | Získá nevýlučný čtecí zámek a proces čeká na přerušení. |
| `bk lock -w` | Získá výlučný zapisovací zámek a proces čeká na přerušení. |
| `bk lock -L`, `bk lock -U` | Čekání na zamčení/odemčení, zejména pro testy; mohou trvat neomezeně. |
| `bk lock -l CESTA` | Výpis pro repozitář s kořenem v zadané cestě. |
| `bk unlock -s` | Odstranění stale zámků; nikoliv běžná údržba. |
| `bk unlock -r`, `bk unlock -w` | Odstranění čtecích nebo zapisovacího zámku bez ohledu na jeho stáří. Nebezpečné pro běžící operace. |

Návratové kódy pro `bk lock` bez přepínačů nebo s `-l`: 0 = bez zámků, 1 = existují zámky, 2 = mimo repozitář (včetně chybných cest podle zdroje). Kód 1 u tohoto dotazu není sám o sobě selháním kontroly. U požadavku `-r` nebo `-w` znamená 1 neúspěch získání zámku. Pro detail `bk help lock` a `bk help unlock`.

### Ruční zámek a životnost

Proces `bk lock -r` nebo `-w` po získání zámku čeká. Následující příkazy proto nepouštějte sériově ve stejném terminálu v očekávání, že první příkaz okamžitě skončí. Ruční zapisovací zámek není obecná náhrada za automatické zamykání; i vaše jiná operace může být blokována.

Na izolovaném klonu lze pozorovat stav ve dvou terminálech. V A spusťte `bk lock -r`, v B `bk lock -l`, zaznamenejte výstup a kód. Ukončete původní proces obvyklým způsobem (Ctrl+C v A), potom v B zopakujte dotaz. Výsledek porovnejte s manuálem. Jde o návrh reprodukce, nikoli provedený test.

## 3. Když je repozitář zablokován

1. Zastavte zahajování nových operací; nedělejte paralelní push/commit, dokud neznáte stav.
2. Spusťte `bk lock -l`. Na serveru se přesvědčte, kdo drží zámek, na kterém hostu, zda operace ještě běží a zda nejde o vnořený update. Výpis nesdílejte bez redakce interních údajů.
3. Zkontrolujte existenci `RESYNC` a `PENDING`. Neodvozujte stav pouze z nepřítomnosti souboru writer lock. Viz DOC-74.
4. Pokud je držitel aktivní, vyčkejte nebo koordinovaně ukončete jeho operaci. Nerozbíjejte zámek jiného uživatele.
5. Pokud byl proces skutečně ukončen a zámek osiřel, preferujte standardní automatickou detekci. Manuál výslovně popisuje automatický úklid místních stale zámků; samotný výpis proto nemusí být bitově read-only.
6. Pro vzdálený zámek ověřte proces na původním hostu, síťové spojení a synchronizaci času; ztráta konektivity neznamená ukončený proces.
7. Teprve po záloze, klidovém stavu všech relevantních hostů a ověření rozsahu zvažte standardní stale-only úklid `bk unlock -s`. Nepoužívejte plošné `-r` nebo `-w` při běžné diagnostice.
8. Zůstává-li `RESYNC`, rozhodněte mezi pokračováním resolveru a koordinovaným abortem podle DOC-74. Samotné odstranění writer lock tento adresář neodstraní.
9. Před obnovením zápisů ověřte konzistenci pracovní kopie podle DOC-76 a relevantní komponenty.

Nikdy nemažte ručně soubory/dir zámků ani RESYNC jen proto, že nástroj hlásí obsazenost. Při nejistotě uchovejte stav a vyžádejte si revizi zdrojové implementace.

## 4. Implementační souvislosti

`src/locking.c` implementuje repo read/write lock, test stavu vlastníka a nested koordinaci. `src/lock.c` rozhoduje, zda pracovat s nested kontextem, a při čtecí operaci volá příslušnou nested funkci. Původní návrh popisuje adresář `BitKeeper/readers`, interní writer lock a RESYNC. Umístění interních souborů je diagnostický kontext, nikoliv podporované externí API.

Pozor na rozdíl mezi read lockem a filesystem snapshotem. Read lock nemusí zahrnovat externí BAM server, konfiguraci služeb a další datasety. Konzistentní záloha celé infrastruktury vyžaduje koordinaci.

## 5. Platformy a síťové FS

- FreeBSD/ZFS: doporučeno ověřit lokální operace na samostatném datasetu; mít koordinované snapshoty a zálohy.
- Linux: samostatně evidovat konkrétní FS, kernel, mount parametry a chování při pádu.
- Windows: lokální NTFS, nativní souběžné procesy; ověřovat i oprávnění, otevřené handle a antivirovou interferenci.
- NFS/SMB: nepředpokládat stejné chování jako na lokálním FS. Historické `LOCKING_NFS.adoc` vychází ze starých klientů a serverů a nedokládá podporu současných konfigurací. Preferovat serverové operace s repozitářem na lokálním FS místo přímého sdíleného zápisu z více stanic, dokud konfigurace neprojde testy.

## 6. Pokrytí a návrhy testů

| Scénář | Zdroj / očekávání |
|---|---|
| Dotaz mimo repo nebo chybná cesta | `src/t/t.locking` obsahuje test odmítnutí chybné cesty. |
| Lokální stale reader | `src/t/t.locking-stale` obsahuje scénáře falešného a ukončeného držitele. |
| Nested únik zámku | `src/t/t.nested-locking` kontroluje mimo jiné, že operace nezanechá osiřelý lock. |
| Souběžné čtení a zápis | Návrh: dva/ více lokálních procesů, ověřit vyloučení nekompatibilních zápisů a uvolnění. |
| Přerušení, síťový výpadek | Návrh: ukončení procesu na izolovaném fixture, zachování důkazů a bezpečná obnova. |
| Produkt a komponenta | Návrh: test různých pořadí locků, částečná populace, souběžná změna a abort. |
| NFS/SMB | Samostatná kvalifikace prostředí; žádné obecné tvrzení o podpoře. |

Existenci prvních tří skriptů a část jejich obsahu jsem ověřil. Výsledky jejich spuštění na dané revizi zatím nejsou v této příručce doloženy. Nespouštějte interní testovací helpery na reálných produkčních údajích.

## 7. Zdroje

- [bk-lock.1](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-lock.1), [bk-unlock.1](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-unlock.1).
- [lock.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/lock.c#L126-L205), [locking.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/locking.c#L356-L431), [nested_mine](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/locking.c#L1148-L1192).
- [LOCKING.adoc](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/Notes/LOCKING.adoc), [LOCKING-NESTED.adoc](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/Notes/LOCKING-NESTED.adoc), [LOCKING_NFS.adoc](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/Notes/LOCKING_NFS.adoc) – historické technické poznámky.
- Testy: [t.locking](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/t/t.locking), [t.locking-stale](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/t/t.locking-stale), [t.nested-locking](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/t/t.nested-locking).
- Historický web: [lock](https://www.bitkeeper.org/man/lock.html), [LOCKING-NESTED](https://www.bitkeeper.org/src-notes/LOCKING-NESTED.html).

**Navazuje:** DOC-13, DOC-16, DOC-26, DOC-74, DOC-76. Otevřené: platformní souběh, moderní NFS a SMB, vyčerpávající matice nested zámků.
