# DOC-77: Úspory diskového prostoru v BitKeeperu

Měřte odděleně pracovní kopii, verzovanou historii, lokální BAM pool, centrální BAM server a záložní snapshoty. Menší klon není úspora celé infrastruktury, pokud se stejná data přesunou na server. Při měření zaznamenejte verzi BitKeeperu, použitou revizi, režim checkoutu, souborový systém a to, zda byl klon čerstvý nebo měl už naplněnou cache.

| Mechanismus | Co lze ušetřit | Co ověřit |
|---|---|---|
| Hardlinky při lokálním klonu | Diskové bloky sdílených souborů na stejném souborovém systému. | Reálné sdílení podle inode a počtu odkazů, úsporu měřenou na celém objemu. Pro kontrolní vzorek použijte `bk clone --no-hardlinks` s jinak stejnými podmínkami. |
| Komprese historie a souborového systému | Fyzicky obsazené místo; ne nutně logickou velikost ani dobu přenosu. | Měřte stejné revize a samostatně přidejte kompresi souborového systému. Na ZFS evidujte snapshoty zvlášť. |
| BAM | Objem běžného klonu tím, že nemusí mít všechny binární revize místně. | Vedle úspory ověřte dostupnost a čtení staré revize i bez serveru tam, kde je to požadované. |

Test opakujte ve dvou jednorázových klonech ve stejném checkout režimu. Před a po jednom reprezentativním pullu a načtení starší binární revize zaznamenejte logickou velikost, skutečný přírůstek obsazeného prostoru a čas. Výsledek `du` pro dva hardlinkované klony se nesčítá jako spotřeba dvou nezávislých kopií; způsob započítávání zaznamenejte.

Podle manuálu lze historii potřebnou pro práci bez sítě doplnit pomocí `bk bam pull`. Po naplnění proveďte `bk bam check` a pro vybrané dřívější binární revize samostatný test bez sítě. Kontrola se může obrátit na server, ale neověří integritu vzdálených dat. Příkaz `bk bam clean -n` je náhled; `bk bam clean` nikdy nespouštějte na BAM serveru, protože soubory mohou potřebovat jiné klony. Hardlink ani cache nenahrazuje nezávislou zálohu.

## Kontinuita se 7.3.3

**Zachováno:** lokální hardlinky s možností nezávislého klonu a možnost držet BAM data mimo běžný klon. Manuály `bk-clone.1` a `bk-bam.1` i zdroj `src/clone.c` jsou mezi `7.3.3-source@0524ffb` a `master@a53249c` shodné.

**Neověřeno za běhu:** `src/bam.c` se změnil. Před přijetím tvrzení o stejné spotřebě či dostupnosti změřte obě revize, zopakujte doplnění poolu, přečtěte staré revize bez serveru a otestujte obnovu z nezávislé kopie. Návod neuvádí žádná naměřená čísla.
