# DOC-36: Interní knihovny BitKeeperu

„LibBK“ zde označuje téma interních knihoven, ne doložený veřejný SDK. Hlavní [Makefile](../../src/Makefile) vytváří program `bk` ze zdrojových objektů a interního archivu `src/libc/libc.a`. Tento archiv není systémová libc; nepřidávejte ho do obecných cest linkeru a nepovažujte jeho hlavičky za stabilní rozhraní pro externí aplikace.

| Umístění | Odpovědnost |
| --- | --- |
| [`src/libc`](../../src/libc/Makefile) | Součásti pro přenositelnost a sdílené funkce, např. souborová vrstva, řetězce, mapy včetně rozhraní k MDBM a síťové pomocné funkce. |
| [`src/libc/system.h`](../../src/libc/system.h) | Společné deklarace a závislosti interního C kódu. Změnu zde posuzujte pro všechny podporované cíle. |
| [`src/slib.c`](../../src/slib.c) a [`src/sccs.h`](../../src/sccs.h) | Obsluha souborové historie a interní datové struktury. Tyto části jsou součástí programu, ne nezávislý veřejný formát. |
| [`doc/development-guide.md`](../development-guide.md) | Volba poskytovatelů externích závislostí a cílové sestavení. Bundlovaná externí závislost není totéž co interní archiv. |

Při přidání funkce nejdřív najděte existující volající a její vlastníka. Pomocnou funkci pro jediný příkaz neumisťujte automaticky do společné knihovny. U přenositelné změny zkontrolujte nativní i nezávislý objektový strom, ve vícero překladačích ověřte deklaraci, návratovou hodnotu a uvolnění zdrojů a spusťte cílený test skutečného volajícího. Pro externí integraci preferujte zdokumentovaný příkaz a jeho zdokumentovaný výstup; nepřipojujte se přímo k interním paměťovým strukturám.

## Kontinuita s 7.3.3

- **Zachováno:** [historický `src/Makefile`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/src/Makefile) i aktuální pravidla spojují interní archiv s programem. Makefily pro mapy a TCP pomocné funkce mají shodný obsah.
- **Změněno záměrně v sestavení:** nová pravidla podporují oddělení zdrojového a objektového stromu. Z této úpravy neplyne zavedení stabilního ABI pro externí programy.
- **Neověřeno za běhu:** `system.h` a `slib.c` se od `7.3.3-source` k `a53249c9` liší; shoda části názvů neprokazuje kompatibilitu binární ani zdrojovou. Nebylo spuštěno nové sestavení.
