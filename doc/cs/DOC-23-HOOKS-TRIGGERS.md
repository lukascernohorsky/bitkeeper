# DOC-23: Triggery BitKeeperu

Trigger je program spouštěný při události BitKeeperu pod oprávněními procesu, který událost zpracovává. Není to Git hook ani nutně proces na počítači autora changesetu. Před nasazením zjistěte, ve kterém repozitáři a v jaké fázi se vaše událost vyhodnocuje.

| Úloha | Typ | Důležitá hranice |
| --- | --- | --- |
| Místně ověřit pravidlo před commitem | `pre-commit` | Nenulový návrat může operaci zastavit; zvláštní kódy závisejí na události. |
| Zapsat jednoduchý záznam po pokusu o commit | `post-commit` | Běží po dokončeném commitu i po pokusu o něj; `BK_STATUS` odliší známý výsledek. Návratový kód post-triggeru se ignoruje; nepoužívejte jej jako schvalovací bránu. |
| Prověřit příjem změn | `pre-incoming` | Používejte zavedený a spravovaný trigger na místě příjmu. |
| Zpracovat záznam po příjmu | `post-incoming` | Manuál uvádí výjimku ve výběru verze triggeru; nepředpokládejte, že nově přijatý skript nikdy neběží. |

Přesné názvy, proměnné a návratové kódy stanoví [`bk help triggers`](../../man/man1/bk-triggers.1). Repozitářové triggery jsou v `BitKeeper/triggers/`; držte se dokumentovaných jmen s předponou události. Neprovádějte z triggeru další operaci vyžadující zápis do téhož zamčeného repozitáře. Dlouhé úlohy nebo komunikaci s externími službami přesuňte mimo kritickou část.

## Pilot na lokálním testovacím klonu

1. V dočasném repozitáři použijte jednoduchý `pre-commit`, který pouze podle místního testovacího příznaku vrátí úspěch nebo chybu. Zkontrolujte dva výsledky: při úspěchu přibude zamýšlený changeset; při odmítnutí nepřibude a rozpracovaná data zůstanou dostupná.
2. Vyzkoušejte zvlášť `post-commit`, který má zapsat omezený místní záznam bez přihlašovacích údajů. Označte operaci za úspěšnou jen při `BK_STATUS=OK` a ověřte výsledný changeset; neznámý či jiný stav nepovažujte za úspěch. Ověřte také neúspěšný pokus. Chybu záznamu sledujte samostatně: úspěšný commit není důkaz úspěšného oznámení.
3. Pro sdílený provoz zaveďte revizi a omezená oprávnění triggerů, odstraňte nepotřebná tajemství z prostředí a kontrolujte změny skriptů stejně jako změny aplikačního kódu. Z nezávislého testovacího klonu ověřte, co spouští skutečný směr příjmu či odesílání.

## Kontinuita s 7.3.3

- **Zachováno:** [historický manuál](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-triggers.1) je shodný s aktuálním. Zachovává rozdíl mezi kontrolou před událostí a oznámením po ní, včetně výjimky pro `post-incoming`. Kontrolní trigger nesmí být zaměněn za novou verzi pravidla přicházející se změnou.
- **Neověřeno za běhu:** [implementace](../../src/trigger.c) a [regresní sada](../../src/t/t.triggers) se mezi `7.3.3-source` a `a53249c9` liší. Před nasazením ověřte výběr verze triggeru, chování při zamčení a návratový kód konkrétního příkazu; samotná shoda manuálu není výsledek testu.
