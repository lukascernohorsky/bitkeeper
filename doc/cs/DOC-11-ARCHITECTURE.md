# DOC-11: Architektura BitKeeperu

BitKeeper eviduje revize jednotlivých souborů a seskupuje jejich delty do changesetů. Klon má vlastní historii a výměnou changesetů se synchronizuje s jinými klony. Git checkout s kódem této aplikace je jiná věc než repozitáře, které aplikace spravuje.

| Vrstva | Odpovědnost | Kde začít číst |
| --- | --- | --- |
| Příkazová řádka | Vstup do příkazů a jejich globální volby. Nápovědu pro příkaz poskytuje instalovaný klient. | [Manuál `bk`](../../man/man1/bk-bk.1) |
| Historie | Pracovní soubor není úložiště historie. Delta je revize souboru; changeset vymezuje logickou skupinu zaznamenaných delt. | [`bk commit`](../../man/man1/bk-commit.1), [`bk check`](../../man/man1/bk-check.1) |
| Výměna změn | Klon může pracovat lokálně. `pull` přijímá práci od rodiče; `push` očekává, že cílový rodič nemá změny, které místní klon nezná. | [Klonování](../../man/man1/bk-clone.1), [pull](../../man/man1/bk-pull.1), [push](../../man/man1/bk-push.1) |
| Produkt a komponenty | Produkt sdružuje komponentové repozitáře. Výběr naplněných komponent je místní; není to filtr jednotlivých souborů. | [Poznámka k návrhu](../../README.nested), [`bk here`](../../man/man1/bk-here.1) |
| BAM | Velká binární data se podle nasazení získávají až při potřebě. Záloha musí pokrýt i dostupnost potřebných objektů, nejen metadata repozitáře. | [`bk bam`](../../man/man1/bk-bam.1) |
| Grafické nástroje | Zpřístupňují práci s historií, rozdíly nebo check-inem. Vlastní Tcl/Tk runtime je otázka sestavení a balení, ne nový formát repozitáře. | [`bk citool`](../../man/man1/bk-citool.1), [vývojová příručka](../development-guide.md) |

## Co ověřit při úpravě vrstvy

- **Nové balení:** ověřte, že nainstalovaný klient a GUI fungují po přesunutí podporovaného balíčku; samotné sestavení neověří dostupnost běhových dat.
- **Historie a výměna:** v izolovaném labu vytvořte vícesouborový changeset, přeneste jej do jiného klonu a porovnejte historii i obsah. Při změně transportu přidejte zkoušku se starším klientem a zvlášť zaznamenejte směry přenosu.
- **Komponenty a BAM:** otestujte výběr podmnožiny a následné doplnění komponent; zvlášť ověřte načtení staré revize s binárními daty ze zálohy.

## Kontinuita s 7.3.3

- **Zachováno:** [historický `bk commit`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-commit.1), klonovací manuál a `src/clone.c` mají proti `a53249c9` shodný obsah. [Historické README.nested](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/README.nested) vysvětluje lehký produkt a opětovné použití samostatných komponent. Současné README tento princip ponechává.
- **Změněno záměrně v dokumentaci:** historická organizace zdrojů jako BitKeeper produktu není vydávána za návod k práci v dnešním Git checkoutu.
- **Neověřeno za běhu:** manuál BAM je shodný, `src/bam.c` se však liší. Samotné srovnání textu a zdroje nepotvrzuje interoperabilitu ani obnovitelnost binárních dat.
