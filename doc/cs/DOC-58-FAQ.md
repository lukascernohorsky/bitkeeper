# DOC-58: Časté otázky k BitKeeperu

**Je stažení zdrojů z GitHubu totéž co BitKeeper klon?** Ne. Git checkout obsahuje zdroje forku. [`bk clone`](../../man/man1/bk-clone.1) vytváří BitKeeper repozitář s dokončenými changesety ze zdrojového BitKeeper repozitáře. Čekající delty a nezaznamenanou práci nelze považovat za součást klonu.

**Kde najdu správnou instalaci?** Začněte [instalační příručkou](../installation-guide.md), zaznamenejte Git SHA u sestavení a `bk version` u instalace. Příručka rozlišuje nativní sestavení, lokální balíčky a staging. Windows má [Setup a Portable preview](../windows-native-preview.md) pro tři architektury; hosted CI nenahrazuje samostatný čistý desktopový test a produkční podpis.

**Musím mít Tcl/Tk?** CLI-only sestavení neobsahuje grafické nástroje, ale hostitelské generátory stále používají Tcl. Pro GUI použijte kompatibilní Tcl/Tk pár zvolený pro konkrétní sestavení; ověřte start GUI z instalace. Podmínky nativního Windows preview se mohou lišit od vlastního Unix buildu.

**Proč mám změnu v `bk log`, ale ne v `bk changes`?** Uložená delta přísluší souboru; changeset seskupuje čekající delty. Ověřte kořen a pending stav před commitem. `bk status` je čtecí pomůcka pro člověka, ne stabilní formát pro skript.

**Musí každý klon obsahovat celou kolekci i binární data?** Ne. Výběr komponent v nested produktu a dostupnost BAM obsahu jsou dvě rozdílné věci. Před odpojením nebo obnovou ověřte konkrétní historickou binární revizi a všechny potřebné komponenty.

**Lze použít starý klient nebo přejít z Gitu?** Nepředpokládejte shodu podle názvu příkazu. Na kopii vyzkoušejte požadované směry, čtení po zápisu a přístup ke starým datům. U převodu rozlišujte strom jednoho stavu, vybranou časovou linii a úplný graf; nejdřív stanovte, co potřebujete zachovat.

**Jakou má projekt licenci?** Kořenový [LICENSE](../../LICENSE) uvádí Apache 2.0 a [NOTICE](../../NOTICE) původ projektu. Závislosti mají vlastní podmínky; [inventář](../../vendor/LICENSES.md) rozlišuje doložené podklady od neuzavřených distribučních otázek. Nevyvozujte ze samotné licence projektu schválení každého artefaktu.

## Kontinuita s 7.3.3

- **Zachováno:** [historický manuál klonování](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-clone.1) a `src/clone.c` mají proti `a53249c9` shodný obsah; také LICENSE a NOTICE jsou shodné. Rozdíl mezi pracovním obsahem, historií a závislostmi se přepisem neztrácí.
- **Změněno záměrně v doporučení:** historický build a update cesta nejsou postupy pro aktuální fork.
- **Neověřeno za běhu:** FAQ je rozcestník k manuálům, nikoli nová matice nebo licenční revize artefaktů.
