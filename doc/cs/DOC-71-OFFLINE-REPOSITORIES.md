# DOC-71 — Offline práce s repozitářem BitKeeperu

Lokální klon je pracovní repozitář: commit můžete vytvořit bez serveru. Požadovaná data, závislosti a konfiguraci musíte ale připravit před odpojením. Úspěšný clone sám nezaručuje dostupnost všech komponent a vzdálených BAM objektů.

## Před odpojením

1. Vyberte známý produktový changeset nebo tip, proveďte do určené testovací kopie běžný clone a zaznamenejte původ. U nested produktu vyberte alias explicitně a zkontrolujte `bk here -v` a `bk comps -h`. Pokud používáte pouze samostatný tradiční repozitář, nested příkazy se na něj nevztahují.
2. Ověřte, že lokální historie obsahuje revize potřebné pro práci. Pokud očekáváte i historické BAM objekty, [manuál BAM](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-bam.1) popisuje `bk bam pull -a` pro přednačtení potřebných dat, při němž se ignoruje lokální BAM server jako náhrada za lokální data. Předem zkontrolujte volný prostor a potvrďte zdroj; případný URL argument použijte jen pro ověřený endpoint. Nepoužívejte příkaz v jiné kopii nebo proti jinému cíli jen kvůli shodnému názvu repozitáře.
3. Proveďte skutečnou zkoušku v dočasném prostředí bez přístupu k síti. Otevřete poslední i starší požadovanou revizi reprezentativních velkých souborů. Zkuste plánované lokální operace a ověřte, že triggery ani build nespoléhají na vzdálenou službu. Pokud máte obě prostředí na stejném hostiteli, nesmí test omylem číst dostupný lokální mirror.
4. Výstupy z testů, rozpracované soubory a případné doplňkové vstupy zálohujte zvlášť. [Clone](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-clone.1) přenáší dokončené changesety, ne pracovní úpravy ani pending delty. K nezávislé kopii na stejném disku zvažte `--no-hardlinks`; nezávislost při poruše téhož disku tím nevznikne.

Při práci bez sítě potlačte historický update notifier nastavením proměnné prostředí `BK_NEVER_NAG=1` nebo konfigurace `upgrade_nonag:yes`; samotné nastavení nezakazuje explicitní síťové příkazy. Viz [manuál nápovědy](../../man/man1/bk-help.1). Pro skutečný offline test izolujte síť.

## Během práce bez sítě

Commitujte lokálně a ověřujte historii i pracovní soubory odděleně. `bk pending` ukazuje zaevidované delty mimo changeset; neukazuje všechny editace pracovních souborů. U očekávaných binárních dat zaznamenejte změny a původ, aby bylo jasné, co se musí přenést později. Pokud chybí komponenta nebo konkrétní objekt, neinterpretujte to automaticky jako poškozenou historii.

## Po připojení

1. Uložte nezávislou výchozí kopii aktuální lokální práce. Ověřte adresu a identitu serveru a zamýšlený rodičovský vztah klonu; před push musí být jasné, kam se změny pošlou.
2. Na laboratorním klonu nebo přes schválenou integrační kopii proveďte pull, vyřešte případné konflikty a spusťte relevantní test. Pokud produkt nepoužívá úplný výběr, ověřte pokrytí změněných komponent podle [manuálu pull](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-pull.1).
3. Po kontrolovaném push ověřte tip a obsah z nezávislého nového klonu, včetně načtení právě přidaných BAM objektů. To je jiná zkouška než čtení v původním pracovním klonu, který má lokální data. Nezaměňujte hotový push historie za prokázanou dostupnost objektů v ostatních prostředích.

## Kontinuita oproti 7.3.3

**Zachovaný dokumentovaný model:** [původní clone](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-clone.1) i [BAM](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-bam.1) mají shodnou verzi manuálu na `a53249c9`. Zůstává oddělení lokálních changesetů od přenosu a možnost načítat BAM na vyžádání. `src/clone.c` je shodný, ale [BAM implementace dnes](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/bam.c) se od [7.3.3](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/src/bam.c) liší. **Neověřeno za běhu:** před uznáním offline podpory otestujte celou sekvenci čerstvý klon → přednačtení → odpojení → čtení staré revize → nový klon po synchronizaci.
