# DOC-76 – Kontrola integrity repozitáře BitKeeper

**Revize dokumentace:** 20. 12. 2026  
**Historická zdrojová revize příručky:** [a53249c945e8eaef36de2e6226aea58e9b6fb6b5](https://github.com/lukascernohorsky/bitkeeper/tree/a53249c945e8eaef36de2e6226aea58e9b6fb6b5)

**Stav:** příkazy a popsané vlastnosti ověřeny čtením vybraných manuálů a implementace; příklady a testovací scénáře zde nebyly vykonány.

## 1. Účel a rozsah

Integrita BitKeeperu zahrnuje správnost historie jednotlivých souborů, jejich přiřazení do changesetů, metadata, schopnost rekonstruovat revize a dostupnost samostatně uložených binárních objektů. Kontrola jedné vrstvy není náhradou za všechny ostatní.

| Vrstva | Co ověřovat | Omezení |
|---|---|---|
| Changesety | Reference k souborovým deltám a hranice changesetů | Úplný soulad s obsahem repozitáře vyžaduje odpovídající rozsah kontroly. |
| Historie souborů | Struktura SCCS/BK a kontrolní součty | Kontrolní součet není kryptografický podpis ani potvrzení autorství. |
| Pracovní strom | Stav úprav, pending delty, nevyřešené konflikty | Volné či nesledované soubory mohou obsahovat jediné dostupné kopie uživatelských dat. |
| Nested | Produkt, přítomné komponenty a jejich konzistence | Neověří automaticky data v komponentách, které nejsou lokálně dostupné. |
| BAM | Reference, index, existence a neporušenost dostupných objektů | Dostupnost objektu na vzdáleném serveru neprokazuje jeho obsahovou integritu. |
| Záloha | Schopnost obnovit systém včetně BAM a konfigurace | Úspěch backup úlohy sám o sobě neověřuje obnovitelnost. |

## 2. Příkazová reference

| Příkaz | Účel | Dopad |
|---|---|---|
| `bk version` | Zaznamenejte verzi použitého programu. | Diagnostika. |
| `bk pending` | Ověřte delty dosud nezahrnuté do changesetu. | Diagnostika. |
| `bk lock -l` | Zjistěte aktivní zámky; viz DOC-75. | Může uklízet lokální stale zámky. |
| `bk repocheck` | Kontrola konzistence samostatného či nested repozitáře. | Využívá check; konfigurace oprav je relevantní. |
| `bk repocheck -S` | Omezí kontrolu na aktuální repozitář v kolekci. | Nepokryje ostatní komponenty. |
| `bk -r check -a` | Porovnání rozsahu obsahu repo a ChangeSet. | Může aktualizovat idcache a opravit metadata podle nastavení. |
| `bk -r check -ac` | Rozšíření o kontrolní součty souborů a posledních delt. | Není kompletní kontrolou všech historických delt. |
| `bk checksum soubor.c` | Kontrola součtů všech delt zadaného SCCS souboru. | Bez opravné volby je určen ke kontrole. |
| `bk checksum -r REV soubor.c` | Kontrola konkrétní revize; REV nahraďte existující revizí. | Menší rozsah než kontrola celého souboru. |
| `bk bam check` | Kontrola indexu, přítomnosti a integrity lokálních BAM dat. | U vzdálených objektů pouze omezený důkaz. |

Příkazy a volby kontrolovat s `bk help repocheck`, `bk help check`, `bk help checksum`, `bk help bam` na instalované verzi. Výstup ukládejte mimo zkoumaný repozitář. Příkazy výše nejsou slibem neměnnosti jeho interních souborů.

### Pozor: autoopravy

Zdroj `src/configvars.def` registruje `AUTOFIX` s hodnotou `on` a klíčem `autofix` (manuál používá označení auto_fix). `check_main()` vyhodnocuje konfiguraci, i když nebylo zadáno `-f`. Úplná kontrola navíc vytváří novou idcache. Proto:

- pro forenzní či incidentní diagnostiku nejprve vytvořte konzistentní neměnný snapshot nebo jinou nezávislou kopii;
- kontrolní nástroj spouštějte nad pracovní kopií tohoto důkazu, nikoliv nad jedinou zachovanou kopií;
- zjistěte účinnou konfiguraci na daném buildu; nepředpokládejte, že vynecháním `-f` získáte read-only režim;
- konfiguraci a logy před sdílením očistěte o přístupové údaje a soukromé cesty.

## 3. Provozní kontrola

1. Zjistěte rozsah repozitáře (standalone, produkt, komponenta), verzi klienta, FS a případné externí BAM úložiště.
2. Zastavte koordinovaně zapisující uživatele, bkd a plánované úlohy; vyčkejte dokončení operací. Zkontrolujte `bk lock -l` a stav `RESYNC`/ `PENDING`. Neuvolňujte cizí zámky.
3. Evidujte pending delty, pracovní úpravy a nesledované soubory. Vytvořte zálohu před případným zásahem.
4. Na pracovní kopii proveďte `bk repocheck`. Zachyťte stdout, stderr a návratový kód bez ztráty hodnoty v potrubí.
5. U standalone repozitáře podle potřeby spusťte `bk -r check -ac`. Pokud jde o jednotlivý soubor s problematickou historií, použijte `bk checksum` s přesným názvem.
6. V nested repozitáři oddělte výsledek produktu od výsledků přítomných komponent. Nepřítomné komponenty ověřte v jejich autoritativním úložišti.
7. BAM ověřujte samostatně. Pokud server obsahuje jedinou kopii historických objektů, jejich kontrolu a zálohu nepřesouvejte pouze na neúplný klientský klon.
8. Nezávisle zrekonstruujte vybrané starší revize a porovnejte jejich očekávaný obsah (například proti známým SHA-256 součtům release souborů).

Příklad záznamu ve sh na FreeBSD/Linux, spouštěný **na pracovní kopii**, v předem vytvořeném bezpečném adresáři pro protokoly:

```sh
bk repocheck > "$LOGDIR/repocheck.log" 2>&1
rc=$?
printf 'repocheck exit=%s\n' "$rc"
```

Proměnnou LOGDIR nejprve nastavte na absolutní existující adresář mimo repo. PowerShell: použijte samostatné přesměrování nebo `*> log` a ihned zaznamenejte `$LASTEXITCODE`.

Při nenulovém kódu či varování prošetřete konkrétní diagnostiku. Manuál repocheck neuvádí úplnou tabulku kódů; nespoléhejte na odhad významu jednotlivých čísel. Nulový kód není důkazem úplnosti nezálohovaných či externích dat.

## 4. Opravy a eskalace

| Situace | Doporučený postup |
|---|---|
| Chybějící nebo nesprávná delta/changeset | Uchovat důkaz, porovnat nezávislý zdravý klon, rekonstruovat pouze na kopii. |
| Poškození indexu | Nejprve ověřit, zda není poškozen skutečný obsah; zkoumat standardní opravné nástroje jen na kopii. |
| Chybějící BAM objekt | Dohledat autoritativní pool a nezávislou zálohu, viz DOC-61. |
| Nedokončený update | Postupovat podle DOC-74, neodstraňovat ručně RESYNC. |
| Podezřelá změna součtu | Nesnažit se chybu skrýt přepočítáním checksumu; porovnat data, obnovit zdravou verzi. |

`check -f` mění opravitelné položky metadat; `check -ff` dovoluje některé destruktivní opravy včetně historických údajů LOD. `checksum -f` může změnit součást klíče delty a narušit soulad s ChangeSet a ostatními klony. I `checksum --safe-fix` mění graf, byť má zachovat deltakey. Ani jedna z těchto voleb není běžný první diagnostický krok. Nepoužívejte automatické opravy ani `gone` k umlčení chyb bez zjištění jejich příčiny.

## 5. Záloha a obnovení

Před kontrolou s možným zápisem, upgradem nebo opravou zaznamenejte:
- přesný build, OS, identitu repozitáře a poslední ověřený changeset;
- umístění a role produktu, komponent, všech BAM poolů a případné závislosti na jiných repozitářích;
- pending a nezaznamenané úpravy; během obnovy nevytvářejte divergentní changesety ze stejných pending delt.

Na FreeBSD/ZFS používejte snapshoty koordinované s klidovým stavem aplikace a pokrývající všechny relevantní datasety. Snapshot na stejném poolu není nezávislá záloha. Klony jsou užitečné, ale nemusí obsahovat všechny BAM objekty. Po obnově na izolovaném místě ověřte všechny vrstvy a zkuste checkout historických revizí včetně binárních dat.

## 6. Regresní testy a kvalifikační scénáře

| Existující skript | Úloha |
|---|---|
| [t.check](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/t/t.check) | Kontrola kolize souboru s adresářem historie; vytvoření a kontrola testovacích dat. |
| [t.checksum](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/t/t.checksum) | Případ pro samostatnou revizi pokrytí kontrolních součtů (nalezen v adresáři testů). |
| [t.nested-check](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/t/t.nested-check) | Kandidát pro kontrolu nested (nalezen v adresáři testů). |

Doporučená doplňující kvalifikace: zdravý klon, porušená reference v jednorázovém fixture, chybějící BAM objekt, obnova nezávislé zálohy, částečně populovaný produkt a nesoulad EOL. Na Windows ověřit NTFS a nativní nástroje; na FreeBSD ZFS, na Linuxu zvolený FS. Zaznamenat stav před/po, výstup a kód. Nejde o tvrzení, že byly tyto testy v aktuálním CI provedeny.

## 7. Referenční podklady

- [man/man1/bk-check.1](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-check.1), [bk-repocheck.1](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-repocheck.1), [bk-checksum.1](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-checksum.1), [bk-backups.1](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-backups.1).
- [src/check.c, volby](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/check.c#L175-L220), [autoopravy a idcache](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/check.c#L315-L332), [src/configvars.def](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/configvars.def#L24-L28).
- [src/checksum.c](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/checksum.c#L44-L100).
- [FASTSUM, historická poznámka](https://www.bitkeeper.org/src-notes/FASTSUM.html), její [kopie v repozitáři](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/Notes/FASTSUM.adoc): cache pro efektivnější výpočet součtů, nikoliv kryptografické ověřování.

**Navazuje:** DOC-13, DOC-16, DOC-34, DOC-42, DOC-61, DOC-74, DOC-75. Otevřeno: úplné mapování chybových kódů, kvalifikace obnovy a přesné pokrytí CI.
