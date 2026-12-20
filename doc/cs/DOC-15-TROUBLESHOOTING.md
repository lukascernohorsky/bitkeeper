# DOC-15 — Diagnostika BitKeeperu

**Podklad:** manuály a dokumentace na [revizi a53249c9](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/development-guide.md). Tento rozcestník pomáhá určit, ve které vrstvě chyba vzniká. Nepopisuje univerzální automatickou opravu.

## První dvě minuty

- Zaznamenejte přesný příkaz, návratový kód, první skutečnou chybu, OS a architekturu. Pro CI přidejte odkaz na job, identifikaci revize a první selhaný krok.
- Ověřte, který program opravdu běží: na Unixu `command -v bk` a `bk version`, na Windows v PowerShellu `Get-Command bk -All` a `bk version`. Zvlášť rozlišujte sestavení ve zdrojovém stromu a nainstalovaný balíček.
- Dokud nevíte, zda problém poškozuje data, pracujte na dočasném repozitáři. Podezřelý originál chraňte před dalším zápisem a nejprve pořiďte nezávislou kopii.

## Rozhodovací tabulka

| Příznak | První krok | Co to odliší |
| --- | --- | --- |
| CI ani nezačalo sestavovat | Podívejte se na přípravu runneru, kontejneru a závislostí. Například `toomanyrequests` při stahování obrazu není selhání kompilátoru. | Výpadek či kvóta infrastruktury oproti chybě programu. |
| `configure` nebo kompilátor odmítá závislost | Zaznamenejte konfigurační argumenty, použitý toolchain a první chybějící hlavičku, knihovnu nebo nástroj. Zkontrolujte režim system/auto/bundled podle [build dokumentace](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/development-guide.md). Opakujte ve stejném prostředí v čistém objektovém adresáři. | Chybějící systémová závislost, míchání architektur či zbytky starého buildu. |
| Po instalaci nejde spustit `bk` | Ověřte skutečnou cestu k binárce, formát a architekturu balíčku. Pro test spusťte instalovanou binárku absolutní cestou v čistém profilu. | Chybný `PATH`, záměna artefaktu nebo chybějící runtime. |
| CLI funguje, GUI se neotevře | Rozlište načtení Tcl/Tk, dostupnost grafické relace a vlastní GUI nástroj. Na X11 použijte pro reprodukci dokumentovaný GUI smoke test pod `xvfb-run -a`. Na Windows zaznamenejte, zda jde o portable ZIP nebo instalovanou variantu. | Chybějící display nebo Tk oproti chybě spouštěče či konkrétního dialogu. |
| Clone/pull/push skončí síťovou chybou | Ověřte správný cíl a transport podle [bk url](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-url.1), pak běžné DNS, dostupnost služby a autorizaci. Na izolovaném páru repozitářů porovnejte místní klon a stejnou operaci proti testovacímu serveru. | Chyba sítě nebo konfigurace oproti formátu repozitáře nebo operaci samotné. |
| Vidíte zámek nebo `RESYNC` | Nejdřív zjistěte, zda běží jiná operace. Na kopii zkontrolujte `bk lock -l`; nemažte zámky nebo `RESYNC` naslepo a nespouštějte paralelní zápis. | Běžný souběh nebo nedokončená synchronizace oproti poškození dat. |
| Chybí historie nebo binární soubor | Zachovejte původní data; na oddělené kopii ověřte typ repozitáře, kořen produktu či komponenty, dostupnost BAM a konzistenci. | Chybně zvolený rozsah, nedostupný vzdálený objekt nebo nekonzistentní metadata. |

## Diagnostika repozitáře na kopii

Z pracovního adresáře **laboratorní kopie**, bez přístupu k produkčnímu serveru:

```sh
bk version
bk repotype
bk root
bk root -S
bk pending
bk lock -l
```

U `bk lock -l` kód 1 znamená, že existují zámky, kód 2 že příkaz neběží v repozitáři. Nespouštějte tuto sadu jako skript se slepým `set -e`, pokud chcete zaznamenat i následné kroky. `bk pending` není úplný výpis nezapsaných změn pracovních souborů. Ve vnořené kolekci zaznamenejte, zda vyšetřujete produkt nebo jednu komponentu.

Pokud potřebujete `bk repocheck`, spusťte jej až na druhé pracovní kopii: volá `bk check`, jehož chování závisí i na účinném nastavení `autofix` (viz [configvars.def](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/configvars.def)). Nepřidávejte opravné volby automaticky. U BAM nezaměňujte kontrolu lokálního obsahu za potvrzení, že vzdálený server skutečně poskytl všechny potřebné objekty.

## Co přiložit k hlášení

Stačí malý reprodukční příklad s neprodukčními daty, očekávaný a skutečný výsledek, verze klienta i serveru (pokud je relevantní), způsob instalace a první chybová hláška. Popište, co se stane s nejmenším izolovaným příkladem a co nelze ověřit. Konfiguraci nebo logy před zveřejněním redigujte: vynechte klíče, tokeny, neveřejné URL, domácí cesty a cizí historii. Sběr diagnostiky nevyžaduje odeslání hlášení historickým příkazem `bk support`.

**Reference:** [instalační průvodce](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/installation-guide.md), [vývojářský průvodce](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/development-guide.md), [Windows preview](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/windows-native-preview.md), [bk lock](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-lock.1), [bk root](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-root.1), [bk repocheck](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-repocheck.1), [bk check](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-check.1), [bk bam](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-bam.1).
