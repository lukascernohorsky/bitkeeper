# DOC-10 — Migrace existujícího repozitáře BitKeeperu

**Rozsah:** přechod z historického klienta na modernizovaný BitKeeper se zachováním historie nebo vědomý převod pouze aktuálního stavu. Příkazy vycházejí z [manuálů na revizi a53249c9](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-clone.1); nejde o protokol provedené migrace konkrétního repozitáře.

## Vyberte, co má zůstat zachováno

| Cíl | Postup | Co tím není zaručeno |
| --- | --- | --- |
| Zachovat historii BitKeeperu a dál pracovat v BK | Vyzkoušet nativní klon a ověřit jej na izolované kopii. | Klon nepřenese necommitované změny ani pending delty. Dostupnost BAM objektů a úplnost kolekce ověřte zvlášť. |
| Aktualizovat pouze program, ponechat formát a server | Vyzkoušet starý a nový klient na samostatných kopiích a otestovat směry čtení i zápisu. | To, že nový klient otevře starý repozitář, nedokazuje opačný směr po zápisu novým klientem. |
| Převést pouze známý stav souborů | Použít export do nové složky a import do nového prázdného repozitáře. | Nejde o přenos historie, identit changesetů, tagů, topologie nested, BAM infrastruktury ani serverové konfigurace. |

## 1. Inventura a bod návratu

1. Zaznamenejte verzi starého klienta i serveru, typ repozitáře, poslední schválený changeset, tagy, seznam komponent a BAM endpoint. Lokální a serverové konfigurace, triggery, oprávnění a případný samostatný BAM server mají vlastní zálohu.
2. Domluvte pozastavení zápisů. Pořiďte konzistentní nezávislou kopii nebo snapshot všech relevantních svazků. Zachovejte necommitované pracovní soubory a pending delty mimo vlastní klon; jejich existenci nelze odvodit z úspěšného klonování.
3. Proveďte zkušební obnovu do prázdného umístění a ověřte její čitelnost starým klientem. Než začnete pokusy, pořiďte druhou pracovní kopii a každému klientovi dejte vlastní izolovaný testovací adresář.

Inventuru dělejte na kopii. Příkazy jako kontrola konzistence mohou aktualizovat metadata podle nastavení; neprovádějte je na jediné zachované záloze. Při zveřejňování protokolu skryjte neveřejné URL, konfiguraci a přihlašovací údaje.

## 2. Zkouška nativního přechodu

Na obnovené laboratorní kopii ověřte nejdřív starý klient. Pak sestavte nebo instalujte nový klient [samostatně](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/installation-guide.md) a jeho procesy směrujte výhradně na laboratorní server a kopie. Použijte absolutní cesty k oběma instalacím; nespoléhejte na pořadí v `PATH`.

```sh
# Použijte výhradně lokální testovací cesty.
OLD_BK=/path/to/old/bin/bk
NEW_BK=/path/to/new/bin/bk
SOURCE=/path/to/lab/source
TARGET=/path/to/lab/new-clone

"$OLD_BK" version
"$NEW_BK" version
"$NEW_BK" repotype "$SOURCE"
test ! -e "$TARGET" && "$NEW_BK" clone --no-hardlinks "$SOURCE" "$TARGET"
```

U produktu nejprve ověřte výběr komponent v `bk help clone`. Výchozí klon může respektovat konfiguraci `clone_default`. Porovnejte skutečně přítomné komponenty s inventurou. Pokud klon zdědí BAM URL, nechte jej v laboratoři používat pouze schválenou testovací službu. Zkontrolujte také cíle operací pull/push: nativní klon si pamatuje zdrojový repozitář jako rodiče.

Porovnejte tip a alespoň jednu starší důležitou revizi včetně historie, tagů, obsahů textových souborů a reprezentativních BAM objektů. Ověřte klonování ze serveru, pull a push oběma používanými verzemi podle plánované konfigurace. Po testovacím zápisu novým klientem ověřte čitelnost a skutečný round-trip starým klientem na další kopii. Nevyvozujte kompatibilitu jen z návratového kódu jednoho příkazu.

## 3. Pouhý export/import aktuálního stavu

Tento postup použijte jen tehdy, když zachování původní historie výslovně není požadováno. V příkladu je zdroj samostatný repozitář. U vnořené kolekce nejprve ověřte rozsah exportu a mapování komponent; nepoužívejte příklad jako náhradu za nativní převod kolekce.

```sh
# Spusťte z laboratorní kopie zdrojového repozitáře.
export_dir=/path/to/lab/exported-tree
import_repo=/path/to/lab/imported-repo
test ! -e "$export_dir" && test ! -e "$import_repo" || exit 1
bk export -tplain "$export_dir" &&
    bk import -tplain "$export_dir" "$import_repo"
```

Před a po převodu porovnejte seznam souborů, jejich obsah a pro projekt důležitá práva/symlinky. Volitelné rozbalování klíčových slov při exportu může ovlivnit bajtové porovnání; viz [bk export](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-export.1). Záznam o importu není potvrzením, že byla zachována historie.

## 4. Přepnutí a návrat

Přepínejte až po úspěšné zkoušce obnovy, kontrole formátu, BAM a klient/server kombinací. Naplánujte dobu, během níž produkční repozitář přijímá zápisy jen na jedné straně. Ponechte starou kopii beze změny a uložte výsledek migrační kontroly. Pokud nový systém po přepnutí již přijal zápisy, jednoduché obnovení starého snapshotu by tyto zápisy zahodilo: nejprve je odděleně zajistěte, vyhodnoťte jejich přenos a teprve poté rozhodněte o návratu.

**Reference:** [bk clone](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-clone.1), [bk export](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-export.1), [bk import](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-import.1), [bk repotype](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-repotype.1), [bk bam](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-bam.1), [bk upgrade](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-upgrade.1).
