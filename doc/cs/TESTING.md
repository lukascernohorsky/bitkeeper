# Testování a vydávání BitKeeperu

Podklad: master, 19. 12. 2026. Žádné CI ani testy nebyly při tvorbě dokumentu spuštěny.

## Lokální testy

Spouštějte pod běžným uživatelem s funkčním rozlišením plného hostname a připraveným lokálním SSH a síťovými předpoklady.

```sh
make test-build
make test-regression REGRESSION_JOBS=2
```

Pro objektový strom:

```sh
make -C /tmp/bk-objects test-regression REGRESSION_JOBS=2
```

Příprava objektového stromu nově vytváří přesnou pracovní kopii aktuálních
testů a fixture souborů v soukromém adresáři. Odstraněné či přejmenované
vstupy se nepřenášejí do dalšího běhu. Předchozí označený strom zůstane
uchován v `src/.bk-test-history/run.*/t`, včetně případných místních
výstupů. Starší neoznačený `src/t` se nepřepisuje; zachovejte jej a použijte
čistý objektový adresář. Nespouštějte souběžné regrese v jednom objektovém
stromu (zámek chrání pouze přípravu). Historii odstraňte výslovně až po
uchování potřebných důkazů. Offline test `scripts/test-prepare-object-tests.sh`
ověřuje tuto přípravu na inertních datech, nikoli spuštění BitKeeperu.

Na FreeBSD použijte gmake. Běžící jádro i instalovaný userland musí mít
15.2-RELEASE nebo novější RELEASE. Obě varianty `test-regression`,
`test-build` a nativní balení kontrolují skutečný host před sestavením
nebo spuštěním testu. Selhání příkazu freebsd-version se odmítne i v případě,
že vypíše zdánlivě správnou verzi. Při přímém spuštění historické sady
v src/t nejprve použijte `sh scripts/check-freebsd-test-release.sh --if-freebsd`.
Uchovávejte logy a BAD.t.* artefakty; neignorujte selhání.

## Ověřený checkpoint 21. 12. 2026

[PR #207](https://github.com/lukascernohorsky/bitkeeper/pull/207), commit [`57904f16f162a0f6e83ceea7ae18d4e1fe6c76e1`](https://github.com/lukascernohorsky/bitkeeper/commit/57904f16f162a0f6e83ceea7ae18d4e1fe6c76e1): všech 11 workflow a 64 úloh úspěšných. Rozsah a odkazy na jednotlivé běhy jsou v [matici platformní podpory](DOC-55-SUPPORT-MATRIX.md). Výsledky platí pro tento SHA, nikoli automaticky pro pozdější změny dokumentace nebo kódu.

## Historicky doložená matice

Dokument build-portability.md uvádí 22 úspěšných jobů pro commit c31c009ebfef5b488dd232c6d4f4152d5ef24d0c: Linux AMD64/ARM64, FreeBSD 15.0 CLI a 15.1 GUI, systémové a privátní závislosti, oddělené objekty, cross-buildy a reprodukovatelné balíčky. Nejde o kontrolu posledního CI ani důkaz funkčnosti všech pozdějších commitů.

## Windows

Testujte Setup a Portable odděleně, včetně přemístění aplikace i `.data`. Ověřte CLI, GUI, repozitářové operace a nepřítomnost MSYS/Cygwin. Pro čistou první instalaci použijte odpovídající validační sadu z téhož CI, na jednorázovém čistém klientu bez cílového sdíleného VC runtime. Runtime musí zůstat nepřítomný; redistributable neinstalujte. Viz [Windows preview](../windows-native-preview.md#clean-desktop-test-with-the-two-release-packages). `strict=0` z hosted CI není clean-desktop důkaz.

Přímý generátor Setup/Portable sestavuje oba výstupy do soukromého
adresáře a před publikací ověřuje portable inventář i skutečný rozbalený
ZIP. Chybějící portable.exe, obsazený výstup nebo výstup uvnitř
zdrojového stage se odmítnou. Offline test
`scripts/test-windows-package-metadata.ps1` používá inertní soubory,
nikoli spouštění sestavených programů. Je připraven pro stávající
Windows workflow; na jiném hostu není nativně ověřen.

## Navržená release brána

- Zaznamenat přesný commit a konfiguraci sestavení.
- Úspěšné regresní testy a smoke test instalovaných balíčků.
- Ověřit portable ZIP a čistou instalaci Windows odděleně.
- Porovnat reprodukovatelné buildy se shodnými nástroji.
- Zkontrolovat licence, metadata a kontrolní součty artefaktů.
- Publikovat pouze po schválení správce projektu.

## Podklady

- https://github.com/lukascernohorsky/bitkeeper/blob/master/doc/build-portability.md
- https://github.com/lukascernohorsky/bitkeeper/blob/master/doc/windows-native-preview.md
- https://github.com/lukascernohorsky/bitkeeper/blob/master/README.md

Od 25. 12. 2026 je minimum pro nové testy FreeBSD 15.2-RELEASE nebo
novější RELEASE, včetně patchlevelu. Kontroluje se běžící jádro i
instalovaný userland. Historické výsledky pro 15.0/15.1 nejsou ověřením
15.2; nové nativní a cross CI zatím čeká.

Podrobnosti kompletní kvalifikační matice: [FULL-QUALIFICATION](FULL-QUALIFICATION.md).
