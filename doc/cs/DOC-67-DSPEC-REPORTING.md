# DOC-67 — Výstup historie pomocí DSPEC

DSPEC je jazyk pro výběr a formátování metadat v příkazech jako `bk log` a `bk changes`. Umožňuje oddělit data od výchozího lidského výpisu. Není to automaticky JSON ani garantované API stejné pro všechny verze.

## Začněte jedním polem

V testovacím repozitáři s existujícím souborem:

```sh
bk log -r+ -nd:REV: ./example.c
```

U známého changesetu (příklad čísla nahraďte existující revizí):

```sh
bk changes -r1.234 -nd:MD5KEY:
```

První příkaz žádá poslední deltu souboru, druhý formátuje metadata changesetu. Krátká čísla jako `1.234` používejte jen s odpovídajícím kontextem. Identifikátor vypsaný druhým příkazem slouží k referenci na historii, ne jako důkaz původu nebo kryptografický podpis.

Formát držte v argumentu předávaném bez vyhodnocení shellem. Při použití podmínek či iterace má DSPEC výrazy s dolarem; v POSIX shellu použijte jednoduché uvozovky, např. `bk log -nd'$if(:USER:=joe){:REV:}' ./example.c`. Pro delší formát nabízí manuál `--dspecf=FILE`. Soubor formátu vybírá integrace, ne neověřený obsah sledovaného projektu.

## Návrh pro strojové zpracování

- Vyberte sadu polí dostupných v konkrétní verzi. Dokumentace rozlišuje pole repozitáře, souboru a delty; některá dávají smysl jen pro changeset. Ověřte přítomnost hodnoty tam, kde ji skutečně potřebujete.
- Používejte malé jednoznačné dotazy. Chcete-li data v JSON, serializujte již načtené hodnoty standardní knihovnou klienta. Při vložení surového komentáře, názvu souboru nebo uživatele do šablony nevzniká automaticky správně escapovaný JSON.
- Některá pole jsou víceřádková. Prosté dělení po řádcích nebo tabulátorech není bezpečné, pokud tyto znaky může obsahovat hodnota. Požadovaný kontrakt otestujte alespoň na prázdném výstupu, unicode, tabulátoru, novém řádku, neplatné revizi a na shodných datech v různých klonech.
- Uchovejte zvlášť `stdout`, `stderr` a návratový kód. Nepoužívejte výstup jako shellový příkaz a při nečekaném formátu zobrazte diagnostiku namísto nepodloženého výsledku.

## Kontinuita oproti 7.3.3

**Zachovaná idea v dokumentaci:** původní [log](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-log.1) i dnešní [log](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-log.1) oddělují výběr revizí od formátu výstupu a popisují pole mezi dvojtečkami. Manuál se mezi revizemi změnil, takže shoda záměru není důkaz identického formátování. **Neověřeno za běhu:** výstup pro stejný vzorek na starém a modernizovaném klientu, zejména konce řádků a víceřádková pole. Test s přesným očekávaným výstupem je podmínkou automatizace.

Další zdroj: [changes](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-changes.1), včetně dokumentovaných voleb pro formát.
