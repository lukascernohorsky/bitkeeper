# Ověření správy paměti před začleněním

Cílená větev `tests/bitkeeper-master-memory-fixes-20270101` je oddělená
od širokého vývoje. Na základě CI #7 (6f71f405) zůstaly v instrumentovaných
testech `t.smerge` tři přímo viditelné úniky (dvě databáze resolve a seznam
konfliktů); `t.merge` skončil chybou bez viditelné diagnostiky potomka.

Oprava `src/resolve.c` sjednocuje uvolňování databází, souborů logu
a dočasných seznamů při úspěchu a chybě. Uzavřené databáze a log
se vynulují, aby opakovaný úklid nebyl dvojím uvolněním. Regresní
test zkompiluje přímo části implementace a ověří 64 opakování
s počítaným vlastnictvím. Původní úklid selhal; běžná varianta a
UBSan nové verze prošly. Produkční soubor se sestavil na ELF64.
Lokální LeakSanitizer nemůže dokončit kontrolu kvůli omezení hostitele;
ASan/UBSan/LSan se proto vyžadují i nadále v CI.

Cílená kvalifikace vyžaduje všech sedm historických CLI testů a
běžný GUI smoke test. Instrumentovaná varianta zachovává samostatný
diagnostický soubor každého procesu i při přesměrování stderr.
Neprázdný sanitizer report znamená neúspěch a je uložen do artefaktu.
Nejde o náhradu plošného testování všech 382 historických testů ani
úplnou kvalifikaci pro stable.
