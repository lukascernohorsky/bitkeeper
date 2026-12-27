# DOC-47: Skriptování BitKeeperu

Skript má spouštět zdokumentovaný příkaz s výslovnými argumenty a zpracovat jeho návratový kód. Výstup určený člověku není stabilní API. Uvádějte verzi BitKeeperu a při automatizaci změn nejprve potvrďte skutečný kořen, místní stav a povolený cíl.

## Místní čtecí kontrola v POSIX shellu

```sh
#!/bin/sh
set -eu
[ "$#" -eq 1 ] || { printf '%s\n' 'Použití: bk-inspect REPO' >&2; exit 2; }
case $1 in
    /*) repo=$1 ;;
    *)  repo=./$1 ;;
esac
cd "$repo"
root=$(bk root)
printf 'Kořen: %s\n' "$root"
bk version
bk gfiles -c
```

Je to místní diagnostika změněných (zamčených a upravených) souborů, nikoli úplný stav repozitáře. Příkaz [`bk status`](../../man/man1/bk-status.1) se dotazuje nakonfigurovaných rodičů na příchozí/odchozí changesety, případně po síti, a některé chyby rodičů pouze vypíše bez nenulového návratového kódu. Nezařazujte jej do kontroly, která musí fungovat bez sítě. U nested kolekce ukáže `bk root` produkt; pro výslovně komponentový scénář zkontrolujte `bk root -S`. Pro seznam souborů zvolte podle [`bk gfiles`](../../man/man1/bk-gfiles.1) potřebný filtr. Pro názvy se speciálními znaky použijte `-0` a spotřebitele podporujícího NUL; nevkládejte jeho výstup do shellové proměnné a nerozdělujte ho podle mezer nebo řádků.

## Tcl a činnosti měnící stav

V Tcl sestavte argumenty jako seznam, např. `set command [list bk root]`; program spusťte `exec {*}$command` a zpracujte případnou chybu pomocí `catch`. Nevyhodnocujte výstup jako kód. Nepleťte typ chyby procesu s jeho standardním výstupem. Výpis pro dlouhodobý sběr navrhněte s explicitním formátem a ověřte escapování na neobvyklých názvech i znakových sadách.

Pro mutace oddělte plán od provedení, před zápisem znovu ověřte kořen a rodiče a po úspěchu nezávisle zkontrolujte changeset či cílový stav. Při chybě zastavte další zápisy; nepovažujte znovuspuštění za bezpečné bez ověření, zda první pokus částečně neproběhl.

## Kontinuita s 7.3.3

- **Zachováno:** [historický `gfiles`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-gfiles.1) a stránky `root` a `status` byly shodné na referenci `a53249c9`; NUL oddělovač je původní dokumentované rozhraní a lidský formát statusu zůstává nestálý. Současný manuál `status` navíc výslovně upozorňuje na dotaz rodičů a návratový kód.
- **Změněno záměrně v doporučení:** Tcl a POSIX shell jsou příklady integrace přes CLI, ne nové interní API.
- **Neověřeno za běhu:** `src/gfiles.c` se mezi `7.3.3-source` a `a53249c9` liší, aktuální zdroj obsahuje větev pro NUL. Příklady a kombinace voleb na všech platformách nebyly spuštěny.
