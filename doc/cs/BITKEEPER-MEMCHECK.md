# Plošná kvalifikace paměti před vydáním

Běžné integrační CI zůstává stejné: standardní CLI/GUI a čtyři
instrumentované části ASan, UBSan a LeakSanitizer. Před vydáním lze
samostatně spustit workflow **Integrated BitKeeper regression and defensive
qualification** s parametrem `release_memcheck=true`. Nespouští se po
každém commitu a nevyžaduje novou runtime závislost BitKeeperu.

* Čtyři samostatné části Memcheck používají stejný přesný seznam všech
  historických CLI testů (nyní 382) a samostatné neinstrumentované nativní
  sestavení. Valgrind sleduje spuštěné procesy i jejich potomky, kontroluje
  neinicializované hodnoty, neplatné přístupy a definitivní, nepřímé
  a možné úniky; dosažitelná paměť je vykázána samostatně.
* Další část ověří všech 29 existujících GUI skriptů pod ASan/UBSan/LSan
  v izolovaném Xvfb. Diagnostiku jednotlivých procesů zachová i tehdy,
  pokud skript přesměruje stderr.
* Hostitel pro Valgrind má volitelně nainstalovaný Valgrind a ladicí
  symboly systémové knihovny. Nepřidává se žádný balíček pro běžný provoz.
* Testovací prostředí zůstává oddělené, bez externí sítě; SSH služby
  spuštěné nezávisle na sledovaném stromu procesů nejsou automaticky
  zahrnuté do Memcheck. Toto není důkaz instrumentace každého procesu
  na hostiteli. Běžné izolované CLI a ASan/UBSan/LSan testy zůstávají
  samostatnými povinnými kontrolami.

Každému CLI testu náleží XML reporty jednotlivých procesů. Chybějící,
neúplný, poškozený report, chybějící report nativního `bk` nebo
jakákoli nedosažitelná/neurčitá ztráta či jiná chyba znamená neúspěch
kvalifikace. Potenciální nálezy z externí knihovny nebo nástroje
jsou vykázány odděleně, nikoli automaticky potlačeny. Časový limit,
signál a nedokončený test nejsou úspěch. Strojově čitelný souhrn
a původní XML zůstávají v artefaktu.

Hostitelský test kontroluje skutečný příkaz z Makefile v obyčejném
a výslovně instrumentovaném režimu a parser s řízenými XML případy.
Nejde o skutečné spuštění Valgrindu: ten musí být následně ověřen
na odpovídajícím CI runneru v plném rozsahu. Před vydáním musí být
ověřen přesný commit, bez nahrazení běžných nebo sanitizovaných testů.
