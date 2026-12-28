# Příprava BitKeeperu pro MINIX pkgsrc

[English documentation](README.md)

Společný [MINIX pkgsrc overlay #526](https://github.com/lukascernohorsky/minix3_upgrade/pull/526)
zatím používá přesně ověřený zdrojový archiv kandidáta BitKeeper #303.
Prozatímní nativní i386 test potvrdil spuštění instalovaného MINIX 3.4.0,
ale základní Clang 3.6 neumí C17 a v testované PATH nebyly bmake,
pkg-config a Tcl. Instalace BitKeeperu přes pkgsrc tedy dosud neprošla
nativní kvalifikací. Přesné hashe, požadavky na překladač, knihovny a
licenční evidenci jsou uvedeny v anglickém README.

## Kontrola systémových příkazů

V offline MINIX guestu po přípravě závislostí, s důvěryhodnou PATH
systémových a pkgsrc příkazů (bez privátního adresáře BitKeeperu):

    sh scripts/check-pkgsrc-cli-tools.sh

Kontrola vypíše skutečný systém, absolutní cesty a verze `diff`,
`patch`, `gzip` a `tar`. Vyžaduje GNU diffutils a GNU patch pod
používanými názvy. Na vlastních dočasných textových souborech ověří
návratový stav diff, běžný unified diff a patch, kompresi a dekompresi
gzip přes standardní vstup/výstup a vytvoření, seznam a rozbalení
komprimovaného tar archivu. Nespouští BitKeeper, nemanipuluje s cizím
repozitářem a nepřistupuje k síti.

Úspěch značí `BK_PKGSRC_CLI_TOOLS_OK` spolu s inventářem cest a verzí.
Výstup uložte k evidenci původu a verzí nativních pkgsrc balíčků. Samotná
kontrola nenahrazuje nativní PLIST, licenční kontrolu ani test
nainstalovaného BitKeeperu. Na FreeBSD se používá stávající kontrola
skutečného kernelu a userlandu, nejméně 15.2-RELEASE.

    sh scripts/test-pkgsrc-cli-tools.sh

Tato druhá kontrola ověřuje, že chybějící příkaz, nesprávná implementace
a falešně úspěšný výsledek vedou k selhání. Funkční zkoušky a devět
negativních kontrol prošly lokálně v Linuxu pod sh/dash/bash; nejde o
výsledek nativního MINIXu. Původní zdrojový pin #303 se zatím nemění.

## Evidence skutečných pkgsrc závislostí

Po offline bootstrapu v nativním MINIXu spusťte s důvěryhodnou PATH,
lokální databází balíčků a cestami pkg-config:

    sh scripts/check-pkgsrc-dependency-inventory.sh > dependency-inventory.tsv

Kontrola pouze čte metadata. Vypíše skutečný host, verzi pkg_info a
tabulku 16 položek: běhové příkazy, nástroje sestavení (Perl provizorně)
a čtyři vývojové knihovny. U knihoven ověří vybranou verzi modulu,
konkrétní soubor .pc a minimum libcrypto 3.0. U každé položky zaznamená
konkrétní cestu, název/verzi nainstalovaného pkgsrc balíčku, původ a
deklarovaný LICENSE. Neověřený vlastník neznamená automaticky součást
základního systému. Chybějící či nejednoznačná evidence, nepředpokládaný
původ nebo chybějící metadata vyžadují kontrolu, nikoli falešný úspěch.

`BK_PKGSRC_DEPENDENCY_METADATA_COMPLETE` znamená pouze úplná metadata,
nikoli nativní sestavení, skutečné linkování, nativní PLIST nebo dokončenou
licenční kontrolu. Deklarované licence závislostí a skutečně přibalené
licenční texty zůstávají oddělené.

    sh scripts/test-pkgsrc-dependency-inventory.sh

Lokální regresní kontrola se skutečným pkg-config, izolovanými textovými
metadaty a inertní testovací databází balíčků ověřila jeden kompletní
inventář a čtrnáct negativních případů pro sh, dash i bash. Na skutečném
linuxovém vývojovém hostu pkg_info chybí; nativní důkaz MINIXu zůstává
otevřený. Pin zdrojového archivu #303 se nemění.
