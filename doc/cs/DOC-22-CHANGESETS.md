# DOC-22: Changesety BitKeeperu

Changeset spojuje logicky související revize souborů. Jeden soubor může mít v témže changesetu více delt. Naopak samotná uložená delta ještě nemusí patřit do changesetu. Pro přenos práce mezi klony je důležitý changeset, nikoli jen aktuální podoba pracovních souborů.

## Před a po záznamu

1. `bk diff soubor` ukazuje pracovní rozdíl, `bk log soubor` evidované revize souboru. Podle toho rozeznáte, zda hledáte lokální editaci, nebo už uloženou deltu.
2. `bk gfiles -p` najde soubory s čekajícími deltami. Před `bk commit` prohlédněte tento seznam z kořene správného repozitáře. Běžný commit bez seznamu na standardním vstupu seskupuje čekající delty; nezaměňujte ho za interaktivní výběr jednoho souboru.
3. Po commitu použijte `bk changes`. Pokud vás zajímá konkrétní záznam, použijte `bk changes -r REV` s ověřeným označením changesetu. Při vyhledávání jednotlivého souboru berte jeho číslo revize v kontextu souboru, ne jako identifikátor celé změny.
4. Pro vydání lze ochranný bod označit symbolem podle [manuálu `bk tag`](../../man/man1/bk-tag.1). Pro záznam přenosu poznamenejte vedle označení také zdroj, cílový klon a revizi klienta; datum nebo komentář samy identitu nedokládají.

## Kontrola na druhém klonu

V dočasném repozitáři připravte dva soubory, zapište jejich delty a seskupte je do jednoho changesetu. Klon založený před změnou jej má před příjmem vidět jako příchozí přes `bk changes -aR`. Po příjmu porovnejte historii **i oba soubory**. Nestačí stejný komentář ani jeden shodný soubor. Při zkoušce rozbíhajících se historií ověřte, že výsledek obsahuje obě potřebné změny; podle historie může vzniknout také slučovací changeset.

Soubor `ChangeSet` odkazuje na delty; nejde o textový seznam určený k ručním úpravám. [`bk check`](../../man/man1/bk-check.1) popisuje kontrolu vzájemné konzistence a hranic changesetů. Při podezření na poškození pracujte na kopii: automatická oprava může podle nastavení měnit stav.

## Kontinuita s 7.3.3

- **Zachováno:** [původní `bk commit`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-commit.1) a [současná stránka](../../man/man1/bk-commit.1) jsou shodné. Totéž platí pro manuál `check`, který popisuje seskupení delt a jejich vzájemnou konzistenci.
- **Změněno záměrně v dokumentaci:** návod staví vedle sebe pracovní rozdíl, revizi souboru a přenositelný changeset. Nevydává je za jeden druh identifikátoru.
- **Neověřeno za běhu:** `src/commit.c` i `src/changes.c` se mezi `7.3.3-source` a `a53249c9` liší. Shoda popsaného principu v manuálu nedokládá shodu všech okrajových případů ani formát výpisu mezi verzemi.
