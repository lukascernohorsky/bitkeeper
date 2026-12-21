# DOC-37: Vývoj příkazů BitKeeperu

Nový příkaz potřebuje více než nový soubor C: musí se dostat do sestavení a registrace, mít dokumentovaný kontrakt a regresní test z pohledu uživatele. U změny čistě místního příkazu nepřidávejte vzdálenou variantu automaticky.

1. **Vymezte rozhraní.** Zvolte název, argumenty, návratové kódy a rozdíl mezi standardním výstupem a chybami. Popište, kdy má příkaz vyžadovat repozitář a co mění. Pro výpis určený strojům určete přesný a testovatelný formát.
2. **Najděte analogický příkaz.** [`src/bk.c`](../../src/bk.c) je dispečer. [`src/cmd.tcl`](../../src/cmd.tcl) popisuje registraci a generuje tabulku. Pro interní příkazy zkontrolujte používaný tvar funkce `*_main` a příslušnou položku v [`src/Makefile`](../../src/Makefile). Neupravujte vygenerované `cmd.c` nebo `cmd.h` ručně.
3. **Doplňte manuál.** Použijte stejnou strukturu jako příbuzné stránky v `man/man1/`. Ověřte nainstalovaný `bk help <příkaz>`, ne jen existenci textu ve zdrojích; Makefile vytváří podklady pro zabudovanou nápovědu.
4. **Regrese v `src/t`.** Testujte minimálně úspěšný výsledek, neplatný argument a spuštění z nesprávného kontextu. U nového zapisujícího příkazu ověřte, že odmítnutá operace nezmění výchozí stav. Pro uspořádání harnessu je příklad [`t.version`](../../src/t/t.version); nepřebírejte jeho síťové předpoklady, pokud nový příkaz síť nepotřebuje.
5. **Sestavte z čistého stavu.** Ověřte vygenerovanou registraci, výsledek cíleného testu a po instalaci také nápovědu. U změny generátoru otestujte nezávislý objektový strom; postup konfigurace a izolace uvádí [vývojová příručka](../development-guide.md).

## Kontinuita s 7.3.3

- **Zachováno:** [historické `cmd.pl`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/src/cmd.pl) i současný `cmd.tcl` dokládají generovanou registraci a mapování interních příkazů na jejich funkce. Test `t.version` je na obou revizích shodný.
- **Změněno záměrně v sestavení:** v porovnávaném `master` (`a53249c9`) registraci generuje Tcl místo historického Perlu. Není to pokyn k přejmenování existujících příkazů.
- **Neověřeno za běhu:** zdroj dispečeru se liší; pro provozní kompatibilitu je potřeba ověřit spuštění a nápovědu na konkrétním sestavení. Tento text nic neregistruje ani nespouští.
