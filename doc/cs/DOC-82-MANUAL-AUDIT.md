# D82 – audit původních manuálů a kontrola dokumentace

Datum revize: 21. 12. 2026. Výchozí stav: commit [69a43352e8046356f8740fe4d48440852e405037](https://github.com/lukascernohorsky/bitkeeper/commit/69a43352e8046356f8740fe4d48440852e405037) ve větvi master.

## Rozsah a zjištění

Statická inventura zahrnula všech 165 souborů `man/man1/bk-*.1`, 446 odkazů makrem `.SA`, aliasy nápovědy a výskyt historických adres BitMoveru. Není to runtime ověření všech voleb a příkladů. Interní šablony, nedokončené manuály a historické manuály mimo tento adresář nejsou součástí tohoto rozsahu.

| Zjištění | Oprava a zdroj |
| --- | --- |
| Chybějící téma `crypto` odkazované z `base64` | Nový manuál [bk-crypto.1](../../man/man1/bk-crypto.1), podle [crypto.c](../../src/crypto.c) a [t.crypto](../../src/t/t.crypto). Popisuje přesně jeden argument, stdin pro pomlčku, MD5/SHA-1, hexadecimální a historické base64 kódování; nejde o šifrování ani bezpečný moderní hash. |
| Zastaralá služba hlášení chyb a podpory | [sendbug](../../man/man1/bk-sendbug.1), [support](../../man/man1/bk-support.1), [terms](../../man/man1/bk-terms.1): upozornění na historický transport, nepoužívat citlivá data, běžné problémy hlásit přes issue tracker forku. Zdroje: [sendbug.c](../../src/sendbug.c), [mail.c](../../src/mail.c), [bugform.tcl](../../src/gui/bugform.tcl), [supportform.tcl](../../src/gui/supportform.tcl). Historické služby nebyly kontaktovány; jejich stav není potvrzen. |
| `unlock` uváděl soubory jako argumenty | [bk-unlock.1](../../man/man1/bk-unlock.1) podle [unlock.c](../../src/unlock.c): vyžaduje alespoň jednu volbu, nepřijímá operandy a destruktivní odstranění aktivního zámku vyžaduje zastavení operací. |
| Historické adresy v ukázkách historie | Zachovány, pokud jde o příklady historických identit, výstupů, klíčů nebo topologie, nikoli doporučované živé služby. |

Při bezpečnostním hlášení nevkládejte tajné údaje do veřejného issue. Změny neupravují transport, příkazy ani bezpečnostní vlastnosti binárního programu.

## Opakovatelná statická kontrola

Z kořene zdrojového stromu:

```sh
tclsh scripts/check-documentation.tcl
```

Vyžaduje Tcl 8.6 nebo novější. Kontroluje Markdown v kořenovém README, `doc/` a `packaging/`: jednoduché relativní inline odkazy a obrázky mimo bloky a inline úseky kódu; uzavření Markdown fences; duplicitu aliasů manuálů a platnost jednoduchých odkazů `.SA`. Neověřuje dostupnost externích webů, fragmenty v cíli, referenční odkazy, URL se zakódovanými znaky ani úplnou syntaxi Markdown. Selhání kontroly má nenulový návratový kód.

Po standardním sestavení lze přidat kontrolu skutečného vygenerovaného souboru nápovědy:

```sh
tclsh scripts/check-documentation.tcl --help-file /cesta/k/bkhelp.txt
```

Tato kontrola ověří unikátnost aliasů, ukončovací značky jednotlivých záznamů a přesnou skupinu všech aliasů přiřazených jednomu zdrojovému manuálu. Skupiny přehledů odpovídají samostatnému seznamu SUM v produkčním Makefile a aliasům All z generátoru. Nenahrazuje generování přes [man2help.tcl](../../man/man2help/man2help.tcl) a [help2sum.tcl](../../man/man2help/help2sum.tcl), ani vizuální a funkční test `bk help`.

## Výsledek kontroly navržené změny

Kontrola provedena v pracovním prostředí s Tcl 8.6 nad kopiemi všech 100 udržovaných Markdown souborů a 166 manuálů po úpravě; existence cílů odkazů ověřena podle inventáře repozitáře. Výsledek: 416 lokálních odkazů a 448 odkazů `.SA`, bez chyb. Syntetický soubor nápovědy s 869 aliasy prošel, samostatné záporné případy (neexistující soubor, neexistující téma, duplicitní alias) skončily návratovým kódem 1. Skutečné formátování přes groff, běh `bk help` a příklady v binárním programu nebyly v tomto prostředí spuštěny.

## D82.2 – historie, slučování a přenos changesetů

Výchozí revize: [ca418793f1e8181b33708fa4899928357bfb3bae](https://github.com/lukascernohorsky/bitkeeper/commit/ca418793f1e8181b33708fa4899928357bfb3bae). Porovnány popisy a volby níže uvedených příkazů se zdrojovým kódem a dostupnými regresními skripty. V dalších tématech byly prohlédnuty synopse a parsování voleb; nejde o úplnou kvalifikaci jejich chování.

| Manuál | Zjištění / oprava | Podklad |
| --- | --- | --- |
| [undo](../../man/man1/bk-undo.1), [unpull](../../man/man1/bk-unpull.1) | Povinný výběr revize, omezení gate/portal, RESYNC, lokální tagy, přepis dočasných patchů; repatch může vrátit 0 i při chybějícím patchi. | [undo.c](../../src/undo.c), [unpull.c](../../src/unpull.c), [bk.sh](../../src/bk.sh), [t.undo](../../src/t/t.undo), [t.unpull](../../src/t/t.unpull), [t.unpull-tags](../../src/t/t.unpull-tags) |
| [stripdel](../../man/man1/bk-stripdel.1) | Odstraněna odmítaná volba -b, revize je povinná v jednosouborové formě; popsáno chování opravené volby `-c`. | [stripdel.c](../../src/stripdel.c), [slib.c](../../src/slib.c), [t.stripdel](../../src/t/t.stripdel) |
| [collapse](../../man/man1/bk-collapse.1) | -e povinné, -a a -@ jsou výlučné; bez URL jeden příchozí rodič, ochrana gate/portal, odstranění starého patche. | [collapse.c](../../src/collapse.c), [t.collapse](../../src/t/t.collapse) |
| [renumber](../../man/man1/bk-renumber.1), [newroot](../../man/man1/bk-newroot.1) | Tichý režim je výchozí, -v pro podrobnosti; -k nejvýše 16 malých hex číslic, zákaz změny identity komponenty, BAM předpoklady. | [renumber.c](../../src/renumber.c), [newroot.c](../../src/newroot.c), [t.renumber](../../src/t/t.renumber), [t.newroot](../../src/t/t.newroot) |
| [bisect](../../man/man1/bk-bisect.1) | Počáteční revize očekává 0; koncová ne-nulový stav (správný kontrakt 1); příklady rozlišují chybu testu od negativního výsledku; pracovní cesta nesmí existovat. | [bisect.c](../../src/bisect.c), [grep.c](../../src/grep.c), [t.bisect](../../src/t/t.bisect) |
| [takepatch](../../man/man1/bk-takepatch.1) | Chybné -t nahrazeno -T, -j v synopsi, stdin a vytvoření repozitáře v prázdném adresáři. | [takepatch.c](../../src/takepatch.c), [t.takepatch](../../src/t/t.takepatch) |
| [status](../../man/man1/bk-status.1) | Neimplementované --compat nahrazeno kompatibilní -v; síťové dotazy a návratový kód nemusí odrážet stav všech rodičů. | [status.c](../../src/status.c), [t.status](../../src/t/t.status) |
| [undos](../../man/man1/bk-undos.1) | Převod je filtr na stdout, výchozí stdin, lone CR/Ctrl-Z a -n mají specifické chování. | [undos.c](../../src/undos.c), [t.undos](../../src/t/t.undos) |
| [merge](../../man/man1/bk-merge.1) | -s není sjednocení dvou množin, ale třícestné sloučení s respektem k odstraněným položkám; samostatný výstup. | [merge.c](../../src/merge.c), [t.merge](../../src/t/t.merge) |
| [pull](../../man/man1/bk-pull.1), [push](../../man/man1/bk-push.1) | Preferovat --batch, omezený pull není důvod ke smazání zdroje, push má -r a -v; -E omezeno prefixem BKU_. | [pull.c](../../src/pull.c), [push.c](../../src/push.c), [t.pull-r](../../src/t/t.pull-r), [t.push-r](../../src/t/t.push-r) |

**Oprava `stripdel -c`**

Kontrolní režim předává `CLEAN_CHECKONLY` funkci `sccs_clean`. Zachová pracovní soubor i zámek, včetně zámku po odstranění pracovní kopie. U souborů MONOTONIC bez `-d` skončí před změnou `D_DANGLING` a přepočtem kontrolního součtu. Kontrola grafu nevytvoří `BitKeeper/tmp/run_names`. Starší sestavení před touto opravou mohou uvedená data změnit i s `-c`.

Regresní scénáře pokrývají [pracovní soubor a zámek](../../src/t/t.get), [historii MONOTONIC](../../src/t/t.monotonic) a [kontrolu přejmenovaných revizí](../../src/t/t.stripdel).

Automatická kontrola byla doplněna o samostatný Tcl testovací skript [test-check-documentation.tcl](../../scripts/test-check-documentation.tcl), který lze spustit příkazem `tclsh scripts/test-check-documentation.tcl`. Používá dočasnou izolovanou strukturu, nevyžaduje sestavení ani síť. Pokrývá platné vstupy, chybějící odkazy/témata, neuzavřený blok, duplicitní a chybějící aliasy včetně aliasu s mezerou, neukončený záznam nápovědy a chybný parametr. Všech 10 scénářů prošlo. Nad kopií zdrojového stromu po změnách také prošla statická kontrola 100 Markdown dokumentů, 472 jednoduchých lokálních odkazů, 166 manuálů a 448 odkazů .SA bez chyb. Groff a sestavený BitKeeper nebyly v pracovním prostředí dostupné; formátování a runtime příkazů zůstávají neověřené.

České příručky [DOC-69](DOC-69-HISTORY-EDITING.md) a [DOC-21](DOC-21-MERGING.md) aktualizovány souběžně s manuály. Zdroje pro reprodukci jsou uvedeny výše; příkazy a regresní skripty nebyly spouštěny.

## Další údržba

- Při další změně příkazu ověřit jeho manuál, nápovědu a příslušné regresní testy proti stejnému SHA.
- V prostředí s groff a sestaveným BitKeeperem ověřit nový manuál pomocí `bk help crypto` a příklady ze skutečného binárního programu.
- Projít zbývající možnosti příkazů proti implementaci v navazujících tematických revizích (historie, server, nested, GUI).
- Integrovat kontrolu do CI až po schválení; nevyžaduje nový balík mimo stávající Tcl.

### Ověření vlastnictví skupin aliasů (26. prosince 2026)

Původní kontrola pouze porovnávala globální množinu aliasů; přesun aliasu mezi dvěma jinak platnými záznamy proto prošel. Nová kontrola odmítá přesunutý alias, rozdělení jednoho manuálu do více záznamů, sloučení různých manuálů i smíchání s přehledem. Ověřuje též neznámou nebo neúplnou skupinu přehledu. V izolovaných textových fixture datech prošlo všech 17 scénářů. Dříve vygenerovaný soubor nápovědy s 893 unikátními aliasy a aktuální statická kontrola 101 Markdown dokumentů, 487 odkazů, 166 manuálů a 448 odkazů .SA prošly bez chyb. Nejde o nové sestavení, běh BitKeeperu ani ověření samotného textu nápovědy.

### Napojení kontroly na skutečný výstup sestavení

Existující legacy CI nyní po sestavení, ještě před regresní sadou,
spouští kontrolu konkrétního vygenerovaného `src/bkhelp.txt` v obou
layoutech (in-tree i objektovém). Není to další sestavení ani nový
runner. V rámci téže existující PR úlohy probíhá kontrola přesného
SHA-256 inventáře definic workflow a matice; není závislá pouze na
filtru cest workflow Snapshot manifest. Tato změna je připravená
k ověření nativním CI, nikoli jeho úspěšný výsledek. Offline kontrola
dříve uloženého artefaktu nápovědy ověřuje 893 unikátních aliasů;
neznamená nové generování, vizuální test ani spuštění BitKeeperu.
