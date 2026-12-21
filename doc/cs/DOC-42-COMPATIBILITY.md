# DOC-42 — Ověření kompatibility BitKeeperu

**Podklad:** manuály a instalační dokumentace na [revizi a53249c9](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/installation-guide.md). Toto je kvalifikační postup a prázdná matice, ne seznam certifikovaných kombinací ani nově provedený test.

## Kompatibilita není jediná vlastnost

| Vrstva | Co ověřit |
| --- | --- |
| Klient a platforma | Stejný balíček, správná architektura, příkazový řádek, popřípadě Tcl/Tk a GUI. Release artefakt identifikujte verzí a hashem. |
| Klient a formát úložiště | Otevření historických dat, čtení nově zapsaných dat, repozitářové příznaky. Kontrolujte po zápisu a opětovném otevření, ne jen po úvodním čtení. |
| Klient a server | Clone a pull mohou mít jiný výsledek než push. Uveďte verzi v obou rolích, transport a směr operace. |
| Nested a BAM | Kontrola jediné komponenty není důkazem úplnosti kolekce. Ověřte reprezentativní binární objekt z čistého klonu, včetně načtení ze zamýšlené BAM služby. |
| Přenos mezi systémy | V testovacích vzorcích pokryjte použitá pravidla pro velikost písmen v cestách, netypické znaky, konce řádků a typy souborů. Selhání lze připsat platformě až po izolaci od síťové a formátové vrstvy. |

## Inventarizace formátu

Na laboratorní kopii zaznamenejte skutečnou verzi instalovaného klienta a příznaky repozitáře:

```sh
bk version
bk repotype
bk features
bk features -m
bk features --all
```

Podle [bk features](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-features.1) vypíše `bk features -m` nejstarší vydání, které může s daným repozitářem pracovat. Je to užitečná informace pro výběr kandidátů, nikoli náhrada testu push/pull, dostupnosti BAM, konfigurace transportu nebo kvalifikace modernizovaných neoficiálních sestavení. `bk features --all` ukazuje příznaky známé klientovi, ne všechny aktivní v daném repozitáři. Jednotlivý příznak lze testovat přes návratový kód, jeho znalost ale sama o sobě neověří práci s reálnými daty.

## Zkušební matice

Starou a novou verzi testujte na samostatných instalacích nebo v oddělených VM. Pro každý řádek začněte čistou kopií téhož testovacího repozitáře a vyhraďte jiný serverový adresář. Nespouštějte push proti produkci. Pokud na některém směru nezáleží, uveďte **mimo rozsah**; bez testu jej nepovažujte za podporovaný.

| Klient | Server | Směr/kroky | Výsledek |
| --- | --- | --- | --- |
| Starý | Starý | Kontrolní clone → pull → push → ověření z druhého klonu. | Neprovedeno |
| Nový | Starý | Clone → pull → push, poté starý klient znovu přečte změny. | Neprovedeno |
| Starý | Nový | Clone → pull → push, poté nový klient znovu přečte změny. | Neprovedeno |
| Nový | Nový | Kontrolní clone → pull → push, restart služby a nezávislý klon. | Neprovedeno |
| Starý po zápisu novým | Podle cílového nasazení | Otevření, nové čtení historie a binárních dat a kontrolovaný zápis na další kopii, pokud to má být podporované. | Neprovedeno |

Pro každý řádek zopakujte používané varianty: samostatný repozitář, produkt s očekávanými komponentami, případně BAM. V protokolu oddělte **prošlo**, **selhalo**, **neprovedeno** a **mimo rozsah**. Zaznamenejte přesné verze klienta a serveru, transport, typ repozitáře, výchozí a výsledný changeset a první chybový krok. Nepřikládejte tajné údaje.

## Starší formát a hranice doporučení

Manuál [bk clone](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-clone.1) popisuje `--downgrade` jako volbu **nového klonu** ve starším formátu s možným dopadem na výkon. Není to univerzální převod, garance podpory starého klienta ani příkaz pro změnu originálu. Volbu vyzkoušejte pouze na nové izolované kopii a znovu změřte celý relevantní řádek matice. Známou starou verzi serveru nenahrazujte bez důkazu novou tím, že změníte pouze formát dat.

Pokud starý klient po zápisu novým nepřečte změny nebo očekávané komponenty či BAM data chybí, zatím nemíchejte klienty s právem zápisu. Zachovejte výchozí kopii, oddělte problém formátu od protokolu a připravte nový validační běh před nasazením.

**Reference:** [bk features](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-features.1), [bk repotype](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-repotype.1), [bk clone](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-clone.1), [bk pull](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-pull.1), [bk push](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-push.1), [bk bam](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-bam.1); související migrační postup DOC-10.
