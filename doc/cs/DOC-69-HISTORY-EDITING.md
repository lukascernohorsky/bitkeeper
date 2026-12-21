# DOC-69 – Bezpečné úpravy historie, undo a unpull

**Revize dokumentace:** 20. 12. 2026  
**Zdrojová revize:** [master a53249c945e8eaef36de2e6226aea58e9b6fb6b5](https://github.com/lukascernohorsky/bitkeeper/tree/a53249c945e8eaef36de2e6226aea58e9b6fb6b5)  
**Stav:** příkazy potvrzeny in-tree manuály a čtením vybraných částí implementace. Příklady jsou návrhy pro izolovaný test, ne ověřené běhy.

## 1. Nejdříve zvolit správnou operaci

BitKeeper umožňuje revize souborů a changesety odstranit z historie repozitáře. Jde o jinou změnu, než je vytvoření dalšího changesetu vracejícího obsah souboru do dřívějšího stavu. Na sdíleném projektu je bezpečnější zachovat zveřejněnou historii a vytvořit novou opravnou změnu.

| Záměr | Postup |
|---|---|
| Opravit již publikovanou chybu | Udělat novou úpravu, zkontrolovat diff a commitnout opravu; zachovat původní historii. |
| Dokončit přerušený pull/merge | `bk resolve`; při potřebě opustit nedokončenou operaci koordinovaný `bk abort` (DOC-74). |
| Odstranit changesety posledního úspěšného pullu | `bk unpull`, pouze po kontrole předpokladů. |
| Odstranit přesně zvolené changesety nebo vše po konkrétní revizi | `bk undo`, pouze po záloze a posouzení dopadů. |
| Získat starší verzi souboru pro porovnání | Checkout/export požadované existující revize do odděleného umístění, bez přepisování historie. |

`bk undos` není plurál undo ani nástroj historie. Manuál potvrzuje, že se jedná o převod konců řádků DOS/UNIX.

## 2. Předpoklady a ochrana dat

- Pracujte nejdříve s izolovaným testovacím klonem; původní repozitář a jeho zálohy neměňte. Klon nemusí obsahovat všechny BAM objekty.
- Evidujte všechny místní úpravy, nesledované soubory, pending delty, changesety, tagy, vztahy mezi produkty a komponentami, a data nad rámec historie.
- Zaznamenejte cílovou revizi i její klíč, rozsah changesetů a to, zda někteří uživatelé změny již přijali.
- Prověřte locky, nevyřešený RESYNC, dostupnost komponent a BAM. Nezahajujte úpravu historie současně s jinou zapisující operací.
- Vytvořte nezávislou zálohu. Výsledný patch z undo/unpull není náhrada zálohy; nepokrývá automaticky všechna externí data.
- Ve sdíleném projektu nepoužívejte odstranění historie k vynucení synchronizace ostatních klonů. Zpětnou kompatibilitu a postup přechodu je nutné individuálně kvalifikovat.

## 3. Undo

`bk undo` odstraňuje vybraný changeset nebo množinu changesetů. Bez nuceného režimu uživatele vyzývá k potvrzení.

| Syntaxe | Význam |
|---|---|
| `bk undo -r REV` | Odstranění určeného changesetu. REV je skutečná revize nebo changeset key. |
| `bk undo -r REV1,REV2` | Výběr množiny changesetů. Nejde o prostý checkout souboru. |
| `bk undo -a REV` | Odstranění changesetů následujících po zadané revizi; zadaná revize má zůstat vrcholem příslušné historie. |
| `bk undo -v -r REV` | Rozšířené informace při potvrzení. |
| `bk undo -S ...` | Omezení na současnou komponentu, je-li to pro daný kontext povoleno. |
| `-f` | Nucený postup bez obvyklé potvrzovací interakce. |
| `-s` | Neukládat záložní patch. |
| `--force-unpopulate` | Zrušení ochranné kontroly dostupnosti odstraňované komponenty v gate; vysoce rizikové. |

Nezaměňujte volby s Git. `-r` vyžaduje zvolené changesety, ne nutně všechno po dané revizi. `-a` má jinou sémantiku. Revize a přípustné závislosti ověřte před potvrzením. Odmítne-li nástroj operaci, nepokračujte silou.

In-tree manuál popisuje standardní patch `BitKeeper/tmp/undo.patch` a jeho přepsání při dalším undo. Pokud vznikne, uchovejte jej mimo repo společně s metadaty a zálohou. Následné obnovení pomocí standardní aplikace patchů nebo aliasu repatch musí být zkoušeno na kopii; úspěch není garantován u libovolné historie, přerušené operace nebo chybějících BAM objektů.

## 4. Unpull

`bk unpull` se zaměřuje na poslední pull, nikoli na libovolný počet posledních revizí. Zdroj načítá evidenci příchozích changesetů (csets-in), zjišťuje použitelnost a volá undo. Pokud po pullu vznikl další lokální changeset, operace může být odmítnuta. To není pokyn k automatickému smazání další lokální práce.

| Syntaxe | Účel |
|---|---|
| `bk unpull` | Interaktivní odstranění změn posledního pullu, pokud to stav dovoluje. |
| `bk unpull -S` | Standalone režim pro danou komponentu, např. specifický component-level port. |
| `bk unpull -f` | Nucený postup; nepoužívat při běžné ruční práci bez kontroly. |
| `bk unpull -s` | Nevytváří patch pro záchranu odstraněných změn. |

Pokud pull vytvořil merge changeset, unpull jej podle manuálu také odstraní. Ruční práce na složitém merge tak může být ztracena. Standardní cesta záložního patche je `BitKeeper/tmp/unpull.patch`; uchovávejte mimo repo, nepředpokládejte, že jeho existence sama prokazuje možnost plné obnovy.

## 5. Vnořené repozitáře a omezení

Kód `undo.c` a `unpull.c` obsahuje kontrolu zákazu operace v gate (pro komponentu i produkt) a zákaz pro produkt v portal. Undo v product kontextu odmítá rovněž standalone volbu pro produkt. Nejde jen o doporučení pro bezpečnost, ale o konkrétní podmínky v implementaci.

Důvodem opatrnosti je, že produkt odkazuje na stav jednotlivých komponent. Odebrání changesetů v jedné komponentě může změnit dostupnost historie, na níž ostatní repo spoléhají. Scope `-S` proto používejte jen pro jasně identifikovanou component-only operaci. Interní volby a ruční manipulace s identitou gate/portal nepoužívejte k obejití kontrol.

## 6. Praktické pracovní příklady (neprovedené)

### A. Vrácení obsahu bez přepisu historie

Pracujte ve vývojovém klonu. Zjistěte požadovaný obsah ze starší revize a zachovejte současné změny; poté upravte pracovní soubor, zkontrolujte `bk diff`, zaznamenejte a commitněte novou změnu s vysvětlením. Konkrétní checkout staré revize přizpůsobte typu souboru a konfiguraci checkout; nevytvářejte nový changeset bez ověření výsledného obsahu.

### B. Odstranění nepublikovaného testovacího changesetu

1. Vytvořte samostatný klon jednoduchého testovacího repo a nezávislou zálohu.
2. V klonu vytvořte a commitněte testovací soubor. Zaznamenejte zobrazenou identitu changesetu, hodnotu před změnou a výstup `bk pending`.
3. Ověřte nápovědu: `bk help undo`. Na jednorázovém klonu zvažte interaktivní `bk undo -v -r REV` (nahraďte REV skutečným testovacím changesetem).
4. Před potvrzením zkontrolujte vypisovaný rozsah. Pokud je širší nebo nejasný, operaci odmítněte.
5. Ověřte skutečnou historii, stav souborů, existence patche a konzistenci kopie. Následně zkoušejte obnovu na další izolované kopii.
6. Do původního repo nic neposílejte.

### C. Unpull v dvojici lokálních klonů

Připravte zdrojový lokální repozitář a jeho testovací klon. Na zdroji commitněte novou změnu, v klonu přijměte pomocí běžného pullu. Zaznamenejte identitu changesetu. Pro jednorázový klon bez dalších lokálních commitů použijte interaktivní `bk unpull` po kontrole seznamu. Ověřte, že nová změna zmizela z historie klonu, ale zůstala v nedotčeném zdroji. Samostatně zkoušejte komplikovaný merge a odmítnutí po dodatečném lokálním changesetu.

## 7. Kontrolní seznam po zásahu

- [ ] Záloha a původní repo dostupné, bez zásahu.
- [ ] Změněn pouze zamýšlený testovací rozsah; známé revize zůstaly dostupné.
- [ ] Nedošlo ke ztrátě ručního merge nebo pending dat.
- [ ] Nested produkt a potřebné komponenty konzistentní.
- [ ] BAM objekty použitelné, archivovaný patch a metadata dostupné.
- [ ] `repocheck`/další kontrola provedena ve vhodném pracovním klonu.
- [ ] Nezůstaly neočekávané zámky a RESYNC.
- [ ] Pro produkční použití existuje explicitně schválený migrační/recovery plán a kontrola ostatních klonů.

## 8. Další nástroje přepisující historii – statická revize D82

- [stripdel](../../man/man1/bk-stripdel.1): nízkoúrovňový nástroj. Volba `-b` je odmítaná. Pozor: `-c` **není bezpečně read-only** – v [stripdel.c](../../src/stripdel.c) je volání `sccs_clean` před větví check-only a bez příznaku CLEAN_CHECKONLY; v [slib.c](../../src/slib.c) může tato funkce odstranit čistý pracovní soubor nebo zámek editace. U MONOTONIC souboru se také mění dangling flags a přepočítává checksum před návratem. Na originálu tuto volbu nepoužívejte k pouhému náhledu; jde o staticky zjištěný kandidát na opravu implementace, dosud bez regresního ověření.
- [collapse](../../man/man1/bk-collapse.1): `-e` je povinné, `-a REV` a `-@URL` se nekombinují; bez URL musí existovat právě jeden příchozí rodič. Nový collapse může odstranit předchozí dočasný záložní patch. Používejte pouze u nepublikované historie.
- [newroot](../../man/man1/bk-newroot.1): změna identity není povolena pro komponenty; před změnou může být nutné stáhnout BAM objekty. Běžné `-k` dovoluje nejvýše 16 malých hexadecimálních číslic, nikoli přesně 16.
- [renumber](../../man/man1/bk-renumber.1): výchozí režim je tichý, `-v` umožňuje podrobnější výpis; `-n` nepřepisuje historii.

Opravené manuály popisují současný stav; v této etapě se neměnil kód příkazů.

## 9. Regresní testy

- [t.undo](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/t/t.undo): scénář s přejmenováním a odstraněním konkrétního changesetu, testy nad známou historií.
- [t.unpull](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/t/t.unpull): úvodní komentář a část skriptu popisují změny po pullu, merge-change a odmítnutí při dalším lokálním changesetu.
- Kandidáti dle inventáře: `t.nested-undo`, `t.nested-unpull`, `t.unpull-tags`. Ještě prověřit celý rozsah a výsledky.

Doplnit kvalifikaci neexistující revize, ztracené komponenty, pokusu v gate/portal, zachování tagů, archivace patchů a opakovaného klonování. Tyto testy nebyly při tvorbě příručky spuštěny.

## 10. Zdroje

- [bk-undo.1](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-undo.1), [bk-unpull.1](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-unpull.1), [bk-undos.1](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-undos.1).
- [undo.c – volby a ochrany](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/undo.c#L79-L128), [unpull.c – scope a ochrany](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/unpull.c#L23-L57), [unpull.c – návaznost na undo](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/unpull.c#L145-L160).
- Historické příručky [undo](https://www.bitkeeper.org/man/undo.html), [unpull](https://www.bitkeeper.org/man/unpull.html).

**Navazuje:** DOC-10, DOC-16, DOC-20, DOC-22, DOC-65, DOC-74, DOC-76. Otevřeno: úplné pokrytí změn grafu, merge a patrně odlišné varianty nested workflow.
