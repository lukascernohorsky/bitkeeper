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

Tato kontrola ověří unikátnost aliasů, ukončovací značky jednotlivých záznamů a přítomnost aliasů ze zdrojových manuálů. Nenahrazuje generování přes [man2help.tcl](../../man/man2help/man2help.tcl) a [help2sum.tcl](../../man/man2help/help2sum.tcl), ani vizuální a funkční test `bk help`.

## Výsledek kontroly navržené změny

Kontrola provedena v pracovním prostředí s Tcl 8.6 nad kopiemi všech 100 udržovaných Markdown souborů a 166 manuálů po úpravě; existence cílů odkazů ověřena podle inventáře repozitáře. Výsledek: 416 lokálních odkazů a 448 odkazů `.SA`, bez chyb. Syntetický soubor nápovědy s 869 aliasy prošel, samostatné záporné případy (neexistující soubor, neexistující téma, duplicitní alias) skončily návratovým kódem 1. Skutečné formátování přes groff, běh `bk help` a příklady v binárním programu nebyly v tomto prostředí spuštěny.

## Další údržba

- Při další změně příkazu ověřit jeho manuál, nápovědu a příslušné regresní testy proti stejnému SHA.
- V prostředí s groff a sestaveným BitKeeperem ověřit nový manuál pomocí `bk help crypto` a příklady ze skutečného binárního programu.
- Projít zbývající možnosti příkazů proti implementaci v navazujících tematických revizích (historie, server, nested, GUI).
- Integrovat kontrolu do CI až po schválení; nevyžaduje nový balík mimo stávající Tcl.
