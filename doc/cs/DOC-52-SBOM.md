# DOC-52 — Software Bill of Materials (SBOM)

**Podklad:** master `a53249c945e8eaef36de2e6226aea58e9b6fb6b5`; 20. 12. 2026.  
**Stav:** návrh metodiky. Manifest vendor/sources.lock a Windows evidence existují, ale kompletní strojově čitelný SBOM pro každý artefakt nebyl ověřen a není zde vydáván.

## 1. Rozlišit vstupy, build prostředí a výstup

BitKeeper má lock soubor sedmi upstream archivů. To není kompletní SBOM, protože nezahrnuje všechny sledované komponenty, verze systémových poskytovatelů, toolchain, nested Tcl/Tk části, patche a skutečné runtime složení.

Pro každý release připravit minimálně:

- **Source SBOM:** tracked součásti s původem a verzí, archivy přidané do full tarballu, lokální patche.
- **Build evidence:** toolchain, platforma, skutečně vybrané dependency providers, build-only generátory, odkazy a hashe vstupů.
- **Artifact SBOM:** konkrétní bitkeeper artefakt, verze, architektura, staticky linkované komponenty, přibalené DLL a runtime závislosti, licence.

System knihovna nesmí být označena jako privátně obsažená jen proto, že je v manifestu. Dynamické platformní závislosti odlišit od skutečně přibalených součástí.

## 2. Mechanizmy již dostupné v repozitáři

| Podklad | Význam | Limitace |
|---|---|---|
| vendor/sources.lock | Připnuté komponenty, verze, archiv, SHA-256 a HTTPS URL | Není skutečný build inventory |
| make config-summary | Zvolená konfigurace a providers | Nutno doplnit zjištěné systémové verze |
| sources.lock/toolchain key ve Windows artefaktu | Původ vstupů | Neřeší celý transitivní runtime |
| gui-imports.tsv | Seznam direct/delay PE importů podle providerů | Neprokazuje všechny dynamicky načtené moduly |
| notice ledger | Kontrola průkaznosti dodaných licenčních souborů | Není úplný licenční inventář |
| Windows CI runtime traces | Skutečné moduly pozorované v testovaných cestách | Nevypovídá o nepoužitých volitelných cestách |

## 3. Sběr evidence

Příklad Unix build prostředí:

```sh
git rev-parse HEAD
make config-summary
awk -F '|' '!/^#/ && NF==5 {print $1, $2, $3, $4, $5}' vendor/sources.lock
cc --version
make --version
```

Na FreeBSD použít gmake, seznam package verzí získat `pkg info`. Na Debianu použít `dpkg-query -W`. Pro důvěryhodnou lokálně sestavenou ELF binárku `ldd` poskytne dynamické závislosti; neodhalí staticky linkované části. Ty evidovat dle build konfigurace a skutečných vstupních archivů. V cross prostředí neprovádět nekompatibilní program, analyzovat target formát vhodným nástrojem.

## 4. Doporučený formát

Zvolit jeden strojově zpracovatelný standard (např. SPDX nebo CycloneDX), přesnou verzi schématu určit ve chvíli implementace. Neoznačovat interní tabulku za validní standardizovaný SBOM bez validace schématu.

Minimální záznam:

| Pole | Popis |
|---|---|
| product/build-id | Název, verze, commit, OS, architektura |
| artifact | Jméno a SHA-256 výsledného souboru |
| component | Název, verze, identifikátor/purl podle ověřené identity |
| origin | Upstream URL, tag/revision, archive SHA-256 |
| relationship | statically linked / dynamic / bundled / build-only / external prerequisite |
| license | Ověřená licence nebo NOASSERTION, odkaz na originální notice |
| patches | Jména, hash, rozsah změn a zdrojové podklady |
| evidence | Lock, config-summary, package info, runtime audit, CI job |
| completeness | Stav inventáře a známé mezery |

Ke komponentě z lock souboru lze již vyplnit název, verzi, původ a hash. Poskytovatele a vztah ke konkrétnímu artefaktu je nutné doplnit po skutečném build. U neznámé nebo neověřené licence výslovně neuzavřít licenční gate.

## 5. Navržené release workflow

1. Po configure získat skutečnou konfiguraci a provider verze.
2. Zaznamenat zdroj, toolchain a všechny vložené binární komponenty.
3. Po staging ověřit artefakt a jeho notices/importy.
4. Vygenerovat jeden SBOM pro každý artefakt/platformu, validovat schéma a kontrolovat odkazy na exact SHA-256.
5. Porovnat SBOM s manifestem; každou odchylku vysvětlit. Provést licenční a bezpečnostní review.
6. Vydat SBOM společně s odpovídajícími artefakty (a jejich integritní/signing evidencí).

Doplňková práce: automatický exporter, fixture pro nesprávnou verzi a chybějící komponentu, schema validator, oddělené CI joby pro source a jednotlivé OS. V tomto dokumentu se žádný SBOM generátor neimplementuje ani nespouští.

## Podklady

[Vendor manifest](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/vendor/sources.lock) · [License audit](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/vendor/LICENSES.md) · [Windows preview](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/windows-native-preview.md) · [Makefile](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/Makefile).
