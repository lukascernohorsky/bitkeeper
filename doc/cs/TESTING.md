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

Na FreeBSD použijte gmake. Historická sada je v src/t. Uchovávejte logy a BAD.t.* artefakty; neignorujte selhání.

## Ověřený checkpoint 21. 12. 2026

[PR #207](https://github.com/lukascernohorsky/bitkeeper/pull/207), commit [`57904f16f162a0f6e83ceea7ae18d4e1fe6c76e1`](https://github.com/lukascernohorsky/bitkeeper/commit/57904f16f162a0f6e83ceea7ae18d4e1fe6c76e1): všech 11 workflow a 64 úloh úspěšných. Rozsah a odkazy na jednotlivé běhy jsou v [matici platformní podpory](DOC-55-SUPPORT-MATRIX.md). Výsledky platí pro tento SHA, nikoli automaticky pro pozdější změny dokumentace nebo kódu.

## Historicky doložená matice

Dokument build-portability.md uvádí 22 úspěšných jobů pro commit c31c009ebfef5b488dd232c6d4f4152d5ef24d0c: Linux AMD64/ARM64, FreeBSD 15.0 CLI a 15.1 GUI, systémové a privátní závislosti, oddělené objekty, cross-buildy a reprodukovatelné balíčky. Nejde o kontrolu posledního CI ani důkaz funkčnosti všech pozdějších commitů.

## Windows

Preview ZIP musí být testován po přemístění celého adresáře. Ověřit CLI, GUI, repozitářové operace a nepřítomnost MSYS/Cygwin. Čistou první instalaci testovat na jednorázovém snapshotu bez cílového VC runtime podle doc/windows-native-preview.md. Testovací skript test-windows-consumer.ps1 vyžaduje odpovídající artefakty a oficiální podepsaný redistributable. Přítomnost runtime na CI runneru není důkazem první instalace.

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
