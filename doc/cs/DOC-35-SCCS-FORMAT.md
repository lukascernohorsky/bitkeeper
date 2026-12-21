# DOC-35: SCCS a vnitřní historie BitKeeperu

BitKeeper používá historii odvozenou od SCCS a doplňuje ji o vlastní sémantiku repozitáře. Název nebo přípona položky na disku nejsou důkazem, že ji lze bezpečně měnit obecným nástrojem SCCS. Návod vysvětluje orientaci při údržbě; nevymezuje stabilní binární specifikaci.

| Pojem | Význam při diagnostice |
| --- | --- |
| Pracovní soubor (`gfile`) | Obsah, který uživatel čte nebo upravuje; může být jen pro čtení, nebo nemusí být přítomen podle checkout režimu. |
| Soubor historie (`sfile`) | Pro `foo` popisuje manuál jméno `SCCS/s.foo`. Obsahuje historii souboru včetně delt, nikoli jen kopii nejnovějšího pracovního obsahu. |
| Delta | Záznam revize v historii souboru. Označení čtěte v kontextu daného souboru; nejde o číslo changesetu. |
| `ChangeSet` | Eviduje vztah changesetů k deltám. Jednotlivé delty souboru a celek putující mezi klony nejsou zaměnitelné. |
| BAM | U velkých binárních dat může být samotný obsah získáván zvlášť. Přítomnost historie nestačí k závěru o dostupnosti každého obsahu. |

Vnitřní implementace má část pro skládání obsahu podle vybrané revize (ve zdroji se objevuje označení weave) a vlastní obsluhu binárních tabulek. Nevytvářejte import nebo export přímým přepisem či kopírováním vybraných `s.*` souborů do jiného aktivního repozitáře; samostatný soubor nedokládá vazby na changesety, zámky a případná binární data.

## Příklad orientace bez zásahu do formátu

V lokálním testovacím klonu vyberte evidovaný textový soubor. `bk log soubor` ukáže revize daného souboru, `bk get -p -r REV soubor` zobrazí obsah vybrané revize na standardním výstupu a `bk changes` ukáže úroveň changesetů. Porovnejte dvě nezávislé revize a jejich souvislost s changesety. U podezření na poškození nejprve uchovejte neměnnou kopii; diagnostiku `bk check` provádějte na pracovní kopii a zkontrolujte, zda nastavení nepovoluje automatické opravy.

## Kontinuita s 7.3.3

- **Zachováno:** [historické typy souborů](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-filetypes.1) a [současný manuál](../../man/man1/bk-filetypes.1) jsou shodné. Oba oddělují pracovní soubor od historie a odrazují od přímého zásahu do interních souborů.
- **Zachováno v manuálu:** [`bk check`](../../man/man1/bk-check.1) na obou revizích popisuje konzistenci souborových delt vůči `ChangeSet`.
- **Neověřeno za běhu:** `src/sccs.c` je shodný, ale `src/slib.c` a `src/sccs.h` se mezi `7.3.3-source` a `a53249c9` liší. Z toho neplyne ani prokázaná nekompatibilita, ani záruka shodného zápisu. Ověření vyžaduje čtení i zápis na kopii ve zvolených verzích a nové načtení uložených revizí.
