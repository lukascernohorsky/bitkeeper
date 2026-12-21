# DOC-33: Obnova BitKeeperu po havárii

Tento postup obnovuje službu a její ověřené hranice, nejen adresář s historií. Pro každý repozitář znáte zdroj, potřebné komponenty, BAM server a odpovědnost za obnovu. Určete přijatelnou ztrátu posledních změn a čas do obnovení služby; cíle měřte při cvičení.

## Pořadí práce

1. **Zabraňte dalším změnám.** Izolujte postiženou službu a pozastavte zapisující úlohy i zrcadlení. Uchovejte stávající stav, logy a poslední identifikovatelnou úspěšnou operaci. Neopravujte jedinou kopii.
2. **Vyberte konzistentní bod.** Ověřte původ zálohy, datum, očekávaný changeset a dostupnost BAM potřebnou pro obnovované revize. Záloha metadat z jiného okamžiku než binární data může vést k nečitelným revizím. Zaznamenejte také známé neodeslané changesety; pracovní změny a čekající delty v klonech nejsou součástí serverové obnovy.
3. **Obnovte bokem.** Použijte oddělené umístění a testovací adresu. Nainstalujte ověřenou verzi programu, obnovte historii, komponenty, BAM, účty a práva; konfiguraci, spouštěné triggery a přístupové údaje zkontrolujte před aktivací. Zkušební systém nesmí měnit původní službu ani nechtěně sahat na starý BAM.
4. **Prokažte správnost.** Na kopii prověřte konzistenci s ohledem na nastavení automatických oprav. Z čistého klienta klonujte, ověřte hraniční changeset i starší binární revize bez původního zdroje, otestujte dostupnost komponent a práva různých rolí. Zapisujte, co skutečně proběhlo.
5. **Přepněte řízeně.** Nejprve povolte čtení, pak kontrolovaný zápis a ověřte ho z nového klonu. Přepněte rodiče či adresu pouze u schválených klientů. Původní stav zachovejte jako možnost návratu, ale nepovolte paralelní nezávislé zápisy na staré i nové místo.

**Výstup cvičení:** bod obnovy, dostupná historie, známé mezery v datech, doba do obnovy čtení a zápisu, kontrola přístupů, seznam neprovedených kroků. Úspěch nesmí záviset na infrastruktuře, jejíž výpadek cvičení předpokládá.

## Kontinuita s 7.3.3

- **Zachováno:** [historický `bk clone`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-clone.1), dnešní manuál a `src/clone.c` mají shodný obsah: klon zachycuje dokončené changesety. Shodný [manuál BAM](../../man/man1/bk-bam.1) popisuje binární data jako samostatnou součást dostupnosti.
- **Změněno záměrně v doporučení:** obnova se prokazuje z nezávislého hosta a nepočítá s tím, že zdroj bude dostupný. Nejde o nový příkaz BitKeeperu.
- **Neověřeno za běhu:** `src/check.c` se mezi `7.3.3-source` a `a53249c9` liší, ačkoli manuál kontroly je shodný. Dokument není důkaz nově provedené obnovy.
