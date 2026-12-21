# DOC-45: Vlastní CI s FreeBSD cílem

**Návrh, nikoli nasazený runner.** FreeBSD není v [seznamu podporovaných systémů oficiálního GitHub Actions runneru](https://docs.github.com/en/actions/reference/runners/self-hosted-runners#supported-operating-systems). Oddělte proto případný podporovaný orchestrátor od FreeBSD prostředí, kde se skutečně sestavuje nebo testuje. Nenazývejte úspěch z Linuxu nativním výsledkem FreeBSD.

## Pilot na dvou čistých cílech

1. Připravte oddělené FreeBSD VM. Pro obnovování čistého obrazu lze použít například bhyve podle [FreeBSD Handbook](https://docs.freebsd.org/en/books/handbook/virtualization/). Jail je možnost pro řízené úlohy používající jádro hostitele, nikoli náhrada VM pro test odlišného jádra.
2. První běh spusťte ručně pro schválenou revizi. Vyhraďte neprivilegovaný účet, čistý checkout, samostatný objektový adresář, omezenou síť a kapacitní limit. Do stroje nepřipojujte produkční datasety, klíče ani službu pro podpis.
3. Proveďte nativní build, staging a cílené regrese podle [vývojové příručky](../development-guide.md), na FreeBSD s `gmake`. Na druhém čistém cíli ověřte instalaci, CLI a podle rozsahu GUI. Zaznamenejte verzi systému, architekturu, revizi zdroje, zvolené závislosti a důvod každého přeskočeného testu.
4. Výstupy přeneste do určené složky: log, výsledky regresí, SHA zdroje, popis VM a případný balíček s kontrolním součtem. Před sdílením odstraňte přístupové údaje a informace o interní síti. Teprve poté automatizujte předání přes podporovaný orchestrátor.

Pro neschválený kód z externích PR nepoužívejte trvalý pracovní systém se soukromými přístupy. Oddělte ověření, podpis a publikaci. Sledujte i chyby infrastruktury: nedostupná VM nebo vyčerpaný disk nejsou úspěšný test ani chyba produktu.

## Kontinuita s 7.3.3

- **Zachováno:** [historický regresní Makefile](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/src/t/Makefile) i aktuální pravidla oddělují vybrané sériové zkoušky. Vlastní infrastruktura jejich izolaci nesmí obejít ve snaze zrychlit CI.
- **Změněno záměrně v doporučení:** historický build host nahrazuje izolovaný cílový host a dohledatelné výstupy; běží stejná role produktových regresí.
- **Neověřeno za běhu:** kontrola porovnala `7.3.3-source` a `a53249c9`. Ke vzniku tohoto návodu nebyla použita žádná nově zřízená VM ani automatizace.
