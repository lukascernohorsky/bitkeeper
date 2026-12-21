# DOC-62: Konfigurace repozitáře

`bk config -v` ukáže klíče, jejich zdroje a přebité hodnoty. Začněte tímto výpisem ve správném repozitáři pod skutečným účtem. Nevycházejte z představy, že poslední soubor nebo proměnná prostředí automaticky vyhrává.

## Pořadí podle manuálu

1. Verzovaný `BitKeeper/etc/config` aktuálního repozitáře, poté odpovídající verzovaný soubor produktu, pokud připadá v úvahu.
2. Osobní `config` z adresáře vráceného příkazem `bk dotbk`, potom systémový `/etc/BitKeeper/etc/config` a instalační `config` z umístění `bk bin`.
3. Neverzovaný `BitKeeper/log/config` aktuálního repozitáře, poté odpovídající soubor produktu.
4. Proměnná `BK_CONFIG`, ve které jsou položky oddělené středníkem.

Podle [`bk help config`](../../man/man1/bk-config.1) vyhrává první nalezená hodnota. Pozdější položka může předchozí hodnotu přebít vykřičníkem na konci **hodnoty**; mezi takto označenými položkami rozhoduje poslední. Neverzovaný soubor je pro místní nastavení. Verzované změny naopak procházejí revizí repozitáře, takže tam nepatří klíče, citlivé údaje ani osobní cesty.

## Izolovaná zkouška

V testovacím klonu vyberte jednoduchý zdokumentovaný klíč, například `checkout`. Zapište původ a účinnou hodnotu. Spusťte pod stejným účtem `bk config -v` postupně s dočasnou hodnotou `BK_CONFIG='checkout:get'` a `BK_CONFIG='checkout:get!'`. Porovnejte, který zdroj vyhrál; hodnotu nepřenášejte do běžného profilu jen kvůli zkoušce. Pro produkt a komponentu vyhodnoťte samostatné pracovní adresáře.

Šablona při vytvoření není totéž co zdroj živé konfigurace. Manuály `config` a [`setup`](../../man/man1/bk-setup.1) uvádějí rozdílné texty pro některé cesty k šabloně. Chcete-li reprodukovatelný vstup, použijte v izolovaném labu výslovný soubor `bk setup -c SOUBOR ADRESAR` a ověřte, co se skutečně zapsalo.

## Kontinuita s 7.3.3

- **Zachováno:** [historická stránka config](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-config.1), dnešní manuál i `src/config.c` mají shodný obsah. Rozdíl mezi verzovanými zásadami a místním nastavením tak není přepsán.
- **Neověřeno za běhu:** `src/proj.c` se v `a53249c9` liší; cesty šablon a dědění v konkrétní sestavě je třeba ověřit, nikoli odvodit z jediné strany manuálu.
