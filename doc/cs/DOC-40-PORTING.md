# DOC-40: Přidání platformy nebo architektury

Úspěšný překlad pro cílovou architekturu je první výsledek, ne hotový port. Zapište zvlášť systém, ABI a architekturu hostitele sestavení i cílového artefaktu. Zelený výsledek pro jednu kombinaci nepřenášejte na jinou.

1. **Definujte cílový rozsah:** CLI, síť, GUI, balíček a aktualizace. Stanovte, které kombinace mají být ověřené. Zvolte nativní sestavení jako referenční bod, pokud je dostupné.
2. **Připravte čisté prostředí.** Pro změnu kompilátoru, cíle či závislostí použijte čerstvý objektový strom. U cross buildu držte `BUILD_CC` a `BUILD_TCLSH` na straně stroje, kde běží generátory. Cílové hlavičky, knihovny a metadata `pkg-config` musejí patřit cílovému systému; nepřebírejte je z hostitele.
3. **Zužte platformní změny.** Před novým podmíněným kódem prozkoumejte [`src/host.mk`](../../src/host.mk), [`src/libc/system.h`](../../src/libc/system.h) a konfigurační test. Zkontrolujte velikost typů, převody délek, pořadí bajtů a chování cest. Nedoplňujte globální volbu překladače, pokud jde o rozdíl jediného cíle.
4. **Ověřte v cíli.** Po kontrole architektury výsledku nainstalujte balíček do vhodného cílového systému nebo VM. Ověřte verzi, místní změnu, klonování a opětovné čtení historie; u GUI zvlášť start z instalace, otevření skutečného dialogu a odpovídající Tcl/Tk. Pokud je součástí cíle vzdálená výměna, testujte s existujícím cílovým serverem nebo jeho izolovanou testovací instancí.
5. **Zveřejněte pokrytí:** revize, toolchain, volby, architektura, způsob ověření, stav a zbývající mezery. [Vývojová příručka](../development-guide.md) a [audit přenositelnosti](../build-portability.md) uvádějí doložené příklady, nikoli nárok na každý budoucí triplet. Nový triplet nepřidávejte do seznamu funkčních cílů jen proto, že prošel konfigurací.

## Kontinuita s 7.3.3

- **Zachováno:** [historické README](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/README.md) považuje přenositelnost za důležitou a [aktuální README](../../README.md) ji zachovává jako cíl. Starý seznam platforem nepoužíváme jako současnou testovací matici.
- **Změněno záměrně v sestavení:** v `a53249c9` přibyly samostatná [konfigurace](../../configure), pravidla hostitele a oddělení nativních generátorů od cílového překladu. Nejde o změnu formátu historie.
- **Neověřeno za běhu:** společná platformní hlavička se od `7.3.3-source` liší. Dokument nedokládá nový port ani jeho ABI; platí jen výsledky konkrétního cílového testu.
