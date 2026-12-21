# DOC-80: Rychlá příkazová reference

Než začnete, zjistěte `bk version` a pro přesný tvar použijte `bk help <příkaz>` z téže instalace. Tabulky vybírají běžné operace; historický manuál nebo seznam podporovaných platforem není důkazem, že je příkaz v každém sestavení dostupný.

## Orientace, práce a historie

| Cíl | Příkaz | Co ověřit |
| --- | --- | --- |
| Najít správný repozitář | [`bk root`](../../man/man1/bk-root.1) | U nested kolekce ukáže kořen produktu; `bk root -S` kořen komponenty. |
| Najít nápovědu | [`bk help topics`](../../man/man1/bk-help.1) | Seznam témat má dodat instalovaná verze. |
| Zjistit stav a pracovní rozdíl | [`bk status`](../../man/man1/bk-status.1), [`bk diff README`](../../man/man1/bk-diff.1) | `status` slouží člověku, jeho formát není stabilní API. `diff` bez rozsahu ukazuje pracovní rozdíl od zaznamenané verze. |
| Přidat, upravit nebo přečíst soubor | [`bk new README`](../../man/man1/bk-new.1), [`bk edit README`](../../man/man1/bk-edit.1), [`bk get -p README`](../../man/man1/bk-get.1) | `new` zakládá historii, `edit` připravuje řízenou editaci, `get -p` vypisuje na standardní výstup. |
| Zapsat změnu | [`bk delta README`](../../man/man1/bk-delta.1), [`bk commit`](../../man/man1/bk-commit.1) | Delta je revize souboru; commit seskupí čekající delty do changesetu. Před commitem ověřte, co čeká, např. pomocí [`bk gfiles -p`](../../man/man1/bk-gfiles.1). |
| Prohlédnout historii nebo poslední revizi | [`bk changes`](../../man/man1/bk-changes.1), [`bk log -r+ README`](../../man/man1/bk-log.1) | Changeset a revize jednotlivého souboru nejsou totéž. |
| Zkontrolovat změny graficky | [`bk citool`](../../man/man1/bk-citool.1) | Jde o nástroj pro zápis změn; pouze otevření okna nic nepotvrzuje. Potřebuje fungující grafické prostředí. |

## Klony a provoz

| Cíl | Příkaz | Co ověřit |
| --- | --- | --- |
| Kopie se sledovanou historií | [`bk clone /cesta/zdroj kopie`](../../man/man1/bk-clone.1) | Rozlišujte zdroj a cíl. Při nested/BAM ověřte dostupnost potřebných komponent a dat. |
| Zkontrolovat směr výměny | [`bk parent`](../../man/man1/bk-parent.1), [`bk changes -aR` / `bk changes -aL`](../../man/man1/bk-changes.1) | `-R` srovnává příchozí, `-L` odchozí; zkontrolujte skutečné adresy rodičů. |
| Převzít nebo publikovat | [`bk pull`](../../man/man1/bk-pull.1), [`bk push`](../../man/man1/bk-push.1) | Oba mění stav. Push předpokládá, že máte změny rodiče; konflikt řešte v lokálním klonu. |
| Dokončit řešení konfliktu | [`bk resolve`](../../man/man1/bk-resolve.1) | Po nezdařeném sloučení nejprve ověřte stav a vlastní změny; nespouštějte ručně po každém úspěšném pullu. |
| Zjistit naplnění kolekce | [`bk here -v`](../../man/man1/bk-here.1) | Ukazuje použité aliasy; nepopleťte jej s `here set`, který výběr mění. |
| Diagnostikovat konzistenci | [`bk check`](../../man/man1/bk-check.1) | Neberte jako bezpodmínečně read-only: respektuje nastavení automatické opravy. U incidentu začněte kopií; BAM má [vlastní nástroje](../../man/man1/bk-bam.1). |

`undo`, `unpull` a opravné volby nejsou rutinní kontrolní příkazy. Nejprve ověřte zálohu a přečtěte si varování v manuálu nainstalované verze. Pro automatizaci nepřebírejte lidský formát tabulkového výpisu; vyberte jednotlivý zdokumentovaný formát a ověřte ho na skutečných datech a cílových verzích.

## Kontinuita s 7.3.3

- **Zachováno:** [historický `bk commit`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-commit.1) a současná stránka mají shodnou definici changesetu. Stránky `clone`, `parent` a `here` jsou také shodné; zdroj `src/here.c` je beze změny. To zachovává v referenci rozdíl mezi klonem, rodičem a výběrem komponent.
- **Změněno záměrně v dokumentaci:** orientace podle úlohy na jednom místě. Autoritativní syntax zůstává v manuálech a lokální nápovědě.
- **Neověřeno za běhu:** `src/changes.c` a `src/check.c` se mezi `7.3.3-source` a `master` (`a53249c9`) liší; kontroloval se význam uvedených voleb v manuálech, nikoli výstup všech kombinací verzí či chování automatických oprav.
