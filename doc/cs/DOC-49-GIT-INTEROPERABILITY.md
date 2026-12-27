# DOC-49: Převod mezi BitKeeperem a Git

Volbu nástroje řídí cíl migrace. Přenos obsahu jednoho vybraného stavu, časová řada importovaných stavů a věrný převod grafu se všemi metadaty nejsou totéž. Pracujte na záloze nebo čtecí kopii; veškeré importy provádějte do nového ověřovacího cíle.

| Směr a cíl | Doložené rozhraní | Hranice |
| --- | --- | --- |
| BitKeeper → prostý strom | [`bk export -tplain`](../../man/man1/bk-export.1) | Strom souborů při zvolené revizi, nikoli dějiny projektu. |
| BitKeeper → Git | [`bk fast-export`](../../man/man1/bk-fast-export.1) a Git fast-import | Proud určený pro import; ověřte mapování značek, rodičů, autorů, přejmenování a komponent. Nezaměňujte s kopií úložiště BAM. |
| Git → BitKeeper | [`bk git2bk`](../../src/git2bk.sh) v aktuálním stromu, [Tcl implementace](../../src/contrib/git2bk.tcl) | Nový cíl v plném režimu bez vzorkování (`--all`, `--stride=1`) vybírá topologicky všechny revize dosažitelné z vybraného tipu, včetně sloučených vedlejších větví; využívá import výměnného proudu nebo replay podle historie. Není to automaticky bezeztrátová kopie všech referencí, nezávislých větví a metadat. |

Při aktualizaci dříve importovaného cíle používá plný režim posloupnost po prvním rodiči od uloženého bodu (vyžaduje, aby předchozí commit ležel na této linii). Režim `--stride=N` s N > 1 vybírá každý N-tý snapshot na linii po prvním rodiči, kdežto `--tagged` přenáší vybrané označené stavy. Tyto režimy neznamenají zachování úplného původního grafu. Přesný výběr lze předem zobrazit pomocí `--list-revs`.

### Přejímací kontrola

1. Sepište přesné zdrojové revize, větve, značky a požadované vlastnosti. Udělejte malý vzorek s přejmenováním, binárním souborem, změnou režimu a sloučením. Samostatně zvažte submoduly, nested komponenty a BAM; jejich dostupnost nepředpokládejte.
2. U importu z Gitu použijte `bk git2bk --list-revs ZDROJ CIL` pro náhled na novém cíli, porovnejte rozsah a teprve poté proveďte import. `--verify` kontroluje obsah importovaných stromů, ne zachování původního grafu. Volby pro vynechání cest nebo revizí patří do záznamu migrace.
3. Po exportu/importu porovnejte obsah na vybraných revizích, autory a časy podle přejímacích požadavků, počet a typ rodičů, značky i čitelnost starých binárních dat. Zaznamenejte každé záměrné vynechání a rozdíly, které blokují přepnutí.
4. Zdroj ponechte jako autoritativní, dokud není nový cíl přijat. Neplánujte obousměrnou průběžnou synchronizaci jen na základě jednoho úspěšného převodu.

## Kontinuita s 7.3.3

- **Zachováno:** [historická stránka fast-export](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-fast-export.1) a nynější manuály exportu i importu shodně odlišují výměnný formát od pracovního stromu.
- **Změněno záměrně v nástrojích:** ve stromu `a53249c9` přibyla Tcl cesta Git → BitKeeper s výslovným výběrem a ověřováním. Starý export má jinou roli.
- **Neověřeno za běhu:** `src/fast-export.c` se od historické verze liší a [`t.git2bk`](../../src/t/t.git2bk) je doklad existence scénáře, ne nového provedení. Nelze z toho vyvodit bezeztrátový převod tam a zpět.
