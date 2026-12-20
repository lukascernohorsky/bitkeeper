# DOC-24 — Práce s podmnožinou komponent BitKeeperu

**Rozsah:** nested produkt, aliasy, rozšiřování a zmenšování lokální kolekce. Příklady jsou založené na manuálech k revizi `a53249c9`; nebyly vykonány v živém repozitáři.

## Co je částečný klon

BitKeeper vybírá celé **komponenty** v produktovém repozitáři. Alias pojmenovává sadu komponent, případně odkazuje na další aliasy. Viditelné pracovní soubory uvnitř již přítomné komponenty jsou jiná otázka než to, zda byla komponenta do kolekce vůbec přenesena. Nejde o ekvivalent libovolného seznamu cest v Git sparse-checkout ani o filtr objektů Git partial clone.

`bk clone -s ALIAS` vybírá podmnožinu produktu; opakovaná volba `-s` tvoří sjednocení. Bez explicitního výběru rozhoduje `clone_default`, a pokud není nastaven, manuál uvádí `ALL`. Chcete-li reprodukovat stejný výběr, zaznamenejte vedle changesetu explicitní aliasy i jejich skutečné rozbalení.

## Vyzkoušejte práci s malým klonem

Použijte testovací produkt, kde správce připravil aliasy `CORE` a `TOOLS`. Cesty a aliasy jsou příklady.

```sh
bk clone -s CORE /path/to/lab/product /path/to/lab/core-work
cd /path/to/lab/core-work
bk here
bk here -v
bk comps -h
```

Porovnejte požadovaný alias (`bk here`), jeho rozbalení (`bk here -v`) a skutečné místní komponenty (`bk comps -h`). Když chcete přidat část produktu, nejprve ověřte, kde je dostupná, a zkontrolujte cíl, ke kterému se nástroj připojí.

```sh
bk here check TOOLS
bk populate TOOLS
bk here -v
bk comps -h
```

Z úspěšného přenosu historie komponenty neplyne, že jsou lokálně dostupná všechna její BAM data. Před odpojením sítě otevřete používané binární objekty a ověřte, že nepocházejí jen z dřívějšího lokálního cache. Pro úlohy v čistém prostředí evidujte i skutečný BAM zdroj.

## Zmenšení kolekce bez ztráty práce

`bk unpopulate TOOLS` odebere místní výběr. Nejdřív se přesvědčte, že nekoliduje s jiným vybraným aliasem, zkontrolujte rozpracované soubory a uložte samostatnou kopii. Nástroj běžně požaduje, aby práce v odebíraných komponentách existovala také jinde. Nevypínejte tuto kontrolu; pokud odebrání odmítne, vypořádejte se nejdřív s lokálními changesety, pending deltami a ostatními soubory. Část jednoho vybraného aliasu nemusí jít odebrat samostatně. Bezpečněji si připravte nový klon s přesně požadovaným aliasem a srovnejte oba stavy před zrušením staré kopie.

## Synchronizace a vydání

Pull v nested kolekci závisí na výběru na obou koncích a na režimu synchronizace. V režimu gate nelze předpokládat, že pull do vaší podmnožiny zahrnul změny nepopulovaných komponent. Před vydáním ověřte build z nového klonu se všemi komponentami uvedenými v konkrétním vydávacím profilu; stav jednoho vývojářského klonu nestačí. `bk export` také umožňuje výběr komponent, ale vývoz pracovních souborů není záloha historie ani náhrada nativního klonu.

## Kontinuita oproti 7.3.3

**Zachováno ve zdrojích prověřené revize:** [původní `here.c`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/src/here.c) i [`clone.c`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/src/clone.c) mají shodný obsah s [`here.c`](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/here.c) a [`clone.c`](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/src/clone.c) na `a53249c9`. Shodné jsou i manuály těchto příkazů. Výběr celých komponent a kontrola rozpracované práce před jejich odebráním tak v těchto podkladech zůstávají. Nejde o nový běhový test a shoda těchto souborů sama nevylučuje vliv změn v závislostech.

**Upřesněno v dokumentaci:** [původní README.nested](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/README.nested) doporučuje malý produkt a oddělené komponenty, které lze použít i v jiné kolekci. [Současná verze](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/README.nested) zachovává doporučení a výslovně odlišuje historický BitKeeper repozitář od dnešního Git checkoutu. Změna popisu není změnou modelu produktu.

**Reference: [clone](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-clone.1), [here / populate / unpopulate](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-here.1), [alias](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-alias.1), [pull](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-pull.1), [export](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-export.1).
