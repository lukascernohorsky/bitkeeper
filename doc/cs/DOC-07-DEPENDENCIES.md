# DOC-07 — Závislosti BitKeeperu

**Podklad:** master, revize `a53249c945e8eaef36de2e6226aea58e9b6fb6b5`; 20. 12. 2026.  
**Stav:** manifest a rozhraní configure ověřeny čtením repozitáře; nejde o analýzu aktuálních CVE ani minimálních verzí všech systémových knihoven.

## Připnuté privátní komponenty

| Komponenta | Verze | Úloha knihovny (obecně) | Override configure |
|---|---|---|---|
| LibTomMath | 1.3.0 | Vícepřesnostní aritmetika | --with-tommath |
| LibTomCrypt | 1.18.2 | Kryptografické primitivy a algoritmy | --with-tomcrypt |
| PCRE2 | 10.49 | Regulární výrazy | --with-pcre2 |
| LZ4 | 1.11.1 | Rychlá komprese a dekomprese | --with-lz4 |
| zlib | 1.4 | Komprese DEFLATE a související formáty | --with-zlib |
| Tcl | 9.1.0 | Skripty, generátory a runtime nástrojů | --with-tcl |
| Tk | 9.1.0 | Grafické rozhraní | --with-tk |

Jedná se o přesné verze v `vendor/sources.lock`; systémové verze se mohou lišit. Tabulka popisuje roli komponent, ne úplnou mapu všech volání a kryptografických protokolů. Tcl/Tk mohou obsahovat vlastní dílčí upstream závislosti; jejich verze a ABI nejsou z této sedmipoložkové tabulky odvoditelné. Zejména privátní Tcl LibTomMath DLL ve Windows není zaměnitelná se samostatnou systémovou knihovnou.

## Rozhodování o poskytovateli

| Režim | Výběr | Použití |
|---|---|---|
| auto | Systémová kompatibilní knihovna, jinak privátní z ověřeného cache | Vývoj a flexibilní lokální sestavení |
| system | Pouze kompatibilní systémový poskytovatel | Debian/FreeBSD packaging |
| bundled | Verze uvedené v manifestu a sestavené ze zdrojových archivů | Samostatná a offline distribuce |

```sh
./configure --with-deps=system
make config-summary
make -j4
```

Na FreeBSD použít `gmake`. Při změně poskytovatelů nebo toolchainu založit nový objektový adresář. Jednotlivý override očekává hodnotu auto, system nebo bundled. Tcl/Tk musí tvořit kompatibilní pár.

Příklad potřebných privátních knihoven s nativním Tcl/Tk:

```sh
make fetch-deps COMPONENTS="libtommath libtomcrypt pcre2 lz4 zlib"
make check-deps COMPONENTS="libtommath libtomcrypt pcre2 lz4 zlib"
./configure --with-deps=bundled --with-tcl=system --with-tk=system
make config-summary
make -j4
```

Toto je Unix konfigurace, nikoliv Windows build návod. V system režimu se nevyžadují vendor archivy.

## Build-time a runtime

Build potřebuje nativní C toolchain, GNU make, bison, lex/flex, GNU gperf, GNU groff >= 1.23, Ghostscript a Tcl >= 8.6, plus nástroje a vývojové balíčky používané konkrétní platformou. U CLI bez GUI je Tk možné vypnout, Tcl generátory zůstávají:

```sh
./configure --with-deps=system --disable-gui
make -j4
```

Pro privátní Tk 9.1 na X11 jsou součástí platformních předpokladů i X11, Xft a HarfBuzz vývojové knihovny. Na Debian 13 například libx11-dev, libxft-dev, libharfbuzz-dev. Na FreeBSD libX11, libXft, harfbuzz. Selhání configure Tk může požadovat další systémové balíčky. Tyto platformní součásti nejsou jednotlivými položkami vendor manifestu.

Distribuční balíček deklaruje systémové runtime závislosti, privátní distribuce obsahuje potřebnou část runtime a dokumentaci. V ELF sestavení prověřit dynamické knihovny např. `ldd` na zkompilované důvěryhodné lokální binárce; na cross artefaktu analyzovat target formát vhodným nástrojem místo jeho spouštění na hostiteli.

## Zdrojový manifest a ověření

Každý řádek lock souboru nese název, verzi, název archivu, SHA-256 a HTTPS URL.

```sh
awk -F '|' '!/^#/ && NF==5 {print $1, $2, $3, $4}' vendor/sources.lock
make fetch-deps
make check-deps
```

Skript odmítne neznámou komponentu, chybný digest a neověřený archiv. Cache je standardně vendor/archives, absolutní externí cache lze nastavit BK_VENDOR_ARCHIVES. Poškozený soubor není automaticky přepsán. Vyřadit pouze konkrétní chybný archiv z cache a znovu jej získat podle lock souboru. Neobcházet SHA-256.

## Aktualizace závislosti — maintainer workflow

1. Zjistit současnou verzi a použití komponenty; ověřit dopad na ABI a změny upstream rozhraní.
2. Získat oficiální release archive a nezávislé důvěryhodné checksum informace, prověřit licence a oznámení.
3. Navrhnout samostatnou změnu manifestu pomocí existujícího nástroje `scripts/update-deps.sh` (top-level cíl update-dep používá NAME, VERSION, ARCHIVE, SHA256, URL). Parametry ověřit proti danému skriptu před použitím.
4. Sestavit čistý system i bundled build, podle rozsahu změny GUI, CLI a cross varianty; otestovat staré repozitáře na kopii.
5. Zaznamenat původ archivu, hash, případné patche, změny licencí, build konfiguraci a výsledné artefakty.
6. Aktualizaci vydat až po review; pin sám o sobě neznamená bezchybnost ani absenci známé zranitelnosti.

Návod pro práci s licencemi je v DOC-51. Pro SBOM používat skutečný build, nikoli pouze tuto deklaraci.

## Podklady

- [Připnutý manifest](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/vendor/sources.lock) (blob 50129f487ec0c2c8f3afda4fe71d821aed334e9e).
- [Vendor policy](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/vendor/README.md)
- [Configure](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/configure)
- [Vendor skript](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/scripts/vendor.sh)

Žádné sestavení ani bezpečnostní sken nebyly při přípravě provedeny.
