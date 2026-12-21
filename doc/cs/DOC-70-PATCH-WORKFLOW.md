# DOC-70: Přenos změn pomocí patchů

Pro běžnou synchronizaci klonů používejte `bk pull` nebo `bk push`. Soubor s patchem je užitečný, když klony nemají přímé spojení nebo příjemce BitKeeper nepoužívá. Tyto dvě situace vyžadují různé formáty.

## Mezi klony BitKeeperu

1. Na odesílateli určete společný výchozí changeset a přesný rozsah, který se má přenést. Příjemci předejte identitu výchozího bodu a seznam očekávaných změn odděleně od přílohy.
2. V čistém pracovním klonu vytvořte soubor pomocí `bk makepatch -r "$range" > "$patch"`. Výstup ukládejte mimo strom repozitáře. Pokud si příjemce nemůže stáhnout potřebná BAM data, manuál popisuje `-B` pro jejich zahrnutí. Volba `-C` cílí na nejstarší **podporovaný** formát, nezaručuje kompatibilitu s libovolným historickým klientem.
3. Přijímejte jen očekávaný patch od ověřeného odesílatele. Použijte oddělený dočasný klon bez přístupových údajů a s čistým výchozím stavem. Nízkourovňový postup podle manuálu je `bk takepatch -a -f "$patch"`; `-a` zahrnuje resolve, `-f` soubor čte bez ukládání další kopie. Neopakujte neúspěšnou operaci naslepo v rozpracovaném klonu.
4. Porovnejte changesety, historii dotčených souborů a obsah. Je-li součástí BAM, zkuste přečíst příslušnou binární revizi bez sítě. U vnořených repozitářů zkontrolujte také dotčené komponenty a jejich dostupnost. Teprve poté synchronizujte ověřený klon obvyklým způsobem.

## Textový patch pro jiné nástroje

`bk export -tpatch` vytváří textový diff mezi vybranými stavy, nikoli přenos identity a historie changesetů. Při opačném směru se řiďte sekcí PATCH OPTIONS v `bk help import`: před aplikací ověřte základ, cesty a očekávané přejmenování. Zvlášť zkontrolujte binární soubory a změny režimu; textový diff nenahrazuje klon nebo zálohu.

## Kontinuita se 7.3.3

**Zachováno:** oddělení nativní výměny changesetů od textového exportu a volitelné přibalení BAM. Důkaz: shodný obsah manuálů `bk-makepatch.1`, `bk-takepatch.1`, `bk-export.1` a `bk-import.1` mezi `7.3.3-source@0524ffb` a `master@a53249c`.

**Neověřeno za běhu:** `src/takepatch.c` se mezi revizemi změnil. Před nasazením ověřte převzetí stejných changesetů v obou směrech mezi používanými verzemi, konflikt a čtení přibalené BAM revize bez serveru. Shodné manuály nezaručují shodné chování.
