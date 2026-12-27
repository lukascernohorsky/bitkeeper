# Kvalifikace lokálních balíčků – 27. prosince 2026

[English](../../packaging/release-qualification-2026-12-27.md) | [Distribuční balíčky](PACKAGING.md)

Toto je datovaný záznam důkazů kandidáta [PR #295](https://github.com/lukascernohorsky/bitkeeper/pull/295), nikoli vydání ani nový stable. Master při kontrole zůstává `31a94a6108ddc2aa95f56c71899ccbfd50a50d92`. Úspěšný job není důkazem celého CI ani všech platformních buildů stejného commitu. Deset nativních unixových balíčkových jobů uspělo; FreeBSD má dva profily v jednom jobu. Windows ověřuje pouze metadata.

## Přesná identita testovaného zdroje

| Označení | Commit | Strom Git |
|---|---|---|
| A | [`80c4de9515168a59ca4f0e3bbbbf8846e6ed9ec6`](https://github.com/lukascernohorsky/bitkeeper/commit/80c4de9515168a59ca4f0e3bbbbf8846e6ed9ec6) | `17e5d39d138e985ed57c5c19f1c659346ac799ed` |
| B | [`12cc481581348aa87c0ddf76090a9e1f98d396bc`](https://github.com/lukascernohorsky/bitkeeper/commit/12cc481581348aa87c0ddf76090a9e1f98d396bc) | `91d2fd8f3fbaf6575ff59f6b54639761e35e5b5f` |
| C | [`178b0110d7ade34c91d91b849ea049a288d7b2f6`](https://github.com/lukascernohorsky/bitkeeper/commit/178b0110d7ade34c91d91b849ea049a288d7b2f6) | `a80ff2bd77af7019a1570e7c8cd7a310c08a8a5a` |
| D | [`4d5b3e93a1b5b79086a6da5bf3f3867717167963`](https://github.com/lukascernohorsky/bitkeeper/commit/4d5b3e93a1b5b79086a6da5bf3f3867717167963) | `e343654bcfc28ec07fcf87991b01579e1f1eef3f` |
| W | [`82dca18b4975420f4388db9d01b943ac46547ff6`](https://github.com/lukascernohorsky/bitkeeper/commit/82dca18b4975420f4388db9d01b943ac46547ff6) | `c408aa7eae3305db6ab33c950041f2386a074093` |

D je při tomto záznamu přesná hlava kandidáta. Mezi C a D se změnil pouze RPM recept pro openSUSE a dvě dokumentace; Linuxové/FreeBSD důkazy z A/B se vztahují k původním revizím, nikoli novým. Mezi B a D se změnily společné části instalace a DEB/Arch balení; mezi A a D navíc inertní Windows test. Důkaz Windows W byl začleněn merge commitem B. CI wrapper běží na zvláštním commitu a checkoutuje uvedenou revizi kandidáta; jeho vlastní SHA není SHA testovaného produktu.

Samostatné commity workflow (pro audit wrapperu):

- [52102686592](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52102686592): `8b689b29b4a073264f5a4fa45541d9fb6d99035a`
- [52103986910](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52103986910): `9da0bae41b1df6b1fb93d3f3e04c4f47539cd97e`
- [52108197297](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52108197297): `8bf9477a8a05186fcfc3a235b24d7fbd4d4c2fa9`
- [52107324808](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808): `90cdb99794a403cb270d185020afbe918ceb6d79`
- [52101236365](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52101236365): `0b12b787b82e3b58419851873c1d8ed49a98143d`
- [52119297620](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620): `e8389eb676b80978382781bc360f9141eeecca7a`
- [52119916671](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671): `ef408b271f594db65e98f1fbb008dd6be00b7337`
- [52097042196](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52097042196): `0d79e78e49da1d2dfbf84e10260f3907f9eaad3c`

## Úspěšné joby a rozsah

| Platforma | Revize | Job (běh) | Tcl / Tk | Skutečný rozsah |
|---|---|---|---|---|
| Debian 13 amd64 | B | [161107085460](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52102686592/job/161107085460) ([52102686592](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52102686592)) | 8.6.16 / 8.6.16 | Nezávislá bajtově shodná sestavení `.deb`, sestavení ze zdroje, metadata, GUI, odinstalace; okamžité vázání neověřeno. |
| Fedora 44 x86_64 | B | [161111271285](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52103986910/job/161111271285) ([52103986910](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52103986910)) | 9.0.2 / 9.0.2 | Sestavení SRPM mimo Git, uchován hlavní RPM; debug RPM vytvořeny, v této evidenci neuchovány. |
| AlmaLinux 10 x86_64 | C | [161124820732](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52108197297/job/161124820732) ([52108197297](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52108197297)) | 8.6.13 / 8.6.13 | SRPM + hlavní RPM + debuginfo + debugsource, shodné ELF build ID. |
| Ubuntu 24.04 amd64 | C | [161122017384](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808/job/161122017384) ([52107324808](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808)) | 8.6.14 / 8.6.14 | Skutečný `.ddeb`, přesné součty v `.buildinfo`/`.changes` a shodné ELF build ID. |
| Arch x86_64 | C | [161122017705](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808/job/161122017705) ([52107324808](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808)) | 8.6.16 / 8.6.16 | makepkg, odmítnutí změněného archivu, shodný součet instalačního stromu před/v fakeroot, nativní balíček. |
| FreeBSD 15.2-RELEASE amd64 | A | [161102401092](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52101236365/job/161102401092) ([52101236365](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52101236365)) | 8.6.18 / 8.6.18; 9.1.0 / 9.1.0 | Oba profily v jednom nativním VNET jail jobu, lokální katalog pkg, instalace/kontrola/GUI/odinstalace; libcrypto.so.35. |
| openSUSE Tumbleweed x86_64 | D | [161160218632](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620/job/161160218632) ([52119297620](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620)) | 8.6.18 / 8.6.18 | SRPM + hlavní RPM + debuginfo + debugsource, shodné build ID; PIE/NX/RELRO/NOW/canary před zabalením i po instalaci. |
| openSUSE Leap 16.0 x86_64 | D | [161160218847](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620/job/161160218847) ([52119297620](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620)) | 8.6.15 / 8.6.13 | Shodné hlavní a vedlejší číslo Tcl/Tk, ne patch; stejné RPM a hardening kontroly jako Tumbleweed. |
| Alpine 3.23 x86_64 | D | [161162141746](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671/job/161162141746) ([52119916671](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671)) | 8.6.17 / 8.6.17 | Nativní funkce APKBUILD, SHA512 zdroje, místní nepodepsaný `apk mkpkg`, GUI a odinstalace; nikoli abuild podpis/dělení doc. |
| Gentoo amd64 | D | [161162141350](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671/job/161162141350) ([52119916671](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671)) | 8.6.17 / 8.6.17 | Nativní Portage ebuild/GPKG, přesný tenký Manifest a odmítnutí změny, místní instalace/GUI/odinstalace. |
| Windows x86_64 pouze metadata | W | [161089004278](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52097042196/job/161089004278) ([52097042196](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52097042196)) | — | Nativní PowerShell ověřil inertní SFX a portable záznamy; vytvořené EXE/DLL se nespouštěly, artefakt jen log. |

Všechny zde úspěšné nativní unixové balíčky prošly běžným CLI/GUI repozitářovým smoke testem a odinstalací, v izolovaných lokálních prostředích bez vnějšího provozu kandidáta. Linuxové ELF měly přímý `libcrypto.so.3`, bez přímého `libssl` či LibTomCrypt/LibTomMath; nativní FreeBSD používá `libcrypto.so.35` (systémové OpenSSL 3). Linuxové PIE, NX a RELRO segment byly ověřeny, odkaz stack protector pozorován; okamžité vázání nebylo potvrzeno v Debianu 13. Fedora a Alma uspěly jako jednotlivé joby v jinak neúspěšných bězích; jejich sesterské neúspěchy se nesmí označit za pass. Pozdější běhy opravily Ubuntu/Arch a openSUSE.

## Inventář artefaktů GitHub Actions

Následující SHA-256 jsou digesty ZIP artefaktů vrácené GitHub API (ne součty jednotlivých balíčků). Při kontrole nebyly expirovány; hlášená expirace je 27. 3. 2027. Binární data nebyla znovu stažena a přepočtena. Před publikací zkontrolujte digest staženého ZIP, v bezpečném odděleném adresáři zkontrolujte jeho inventář a nativní package metadata, potom vygenerujte a ověřte manifest jednotlivých souborů z přesné revize podle [návodu](../../packaging/release-manifest.md). Nepovažujte ZIP digest ani manifest za podpis distribuce.

| Platforma | Artefakt | Bajty | SHA-256 ZIP |
|---|---|---:|---|
| Debian 13 amd64 | [17973257287](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52102686592/artifacts/17973257287) | 24738402 | `36f58f134ceb7c6b942f60fd05a09b656b09df9f1bd247b82bb2b6958105647a` |
| Fedora 44 x86_64 | [17973727470](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52103986910/artifacts/17973727470) | 12460415 | `d3e6902fc254c6baa1ca81175acc288d3371def5db1816182c21ce3fb8dbfdac` |
| AlmaLinux 10 x86_64 | [17975243213](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52108197297/artifacts/17975243213) | 15810344 | `f7d7f8589de5d08cee517bc872d717b84368fdee427c48b02d1d9e3b78d130bd` |
| Ubuntu 24.04 amd64 | [17975163687](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808/artifacts/17975163687) | 15011352 | `8cfbcd0645bea34ce936739e45cf56828b5e09da61d74e4fa7cc526b8a1ed5e8` |
| Arch x86_64 | [17974654781](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808/artifacts/17974654781) | 3737206 | `1e6d60e0cb3026f9a67a1d153785150c0aec24cfc11eb69dfb61da361fe0c9bb` |
| FreeBSD 15.2-RELEASE amd64 | [17972314223](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52101236365/artifacts/17972314223) | 17167880 | `ba3798d55c847464f9c93a45ecd995df58e26a0b44790d7565774953d9db6a15` |
| openSUSE Tumbleweed x86_64 | [17980197428](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620/artifacts/17980197428) | 15229116 | `fd2955fe75580212530d8bda8da11335e5cb1bddd7053bed7929f2253471c56f` |
| openSUSE Leap 16.0 x86_64 | [17980147709](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620/artifacts/17980147709) | 15109046 | `b4ef28962d1b29356a21641baaf616a12a5280838c9350a8c4b8214db9a82c8c` |
| Alpine 3.23 x86_64 | [17979903513](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671/artifacts/17979903513) | 14348607 | `7bdcf30ebc17125ff35d5ff61edd2359deb3dd7bc9c7f671a24b7608ea0a5683` |
| Gentoo amd64 | [17981095415](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671/artifacts/17981095415) | 13727041 | `339e832d8ebd82d798eb3adbad3cf8debbd495f557612d3b69acc5d2286a7748` |
| Windows x86_64 pouze metadata | [17970099623](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52097042196/artifacts/17970099623) | 375 | `c9db445f6f5cfec328e123b39f1866d3149ac2f3bcd2725c4117236d084de6e2` |

## Dosud neuzavřené kvalifikace

- Nativní Windows: skutečný build, instalátor, portable EXE, Tcl/Tk runtime a GUI/CLI, aktualizace/odinstalace, podpisy; inertní metadata nejsou běh produktu.
- macOS (Intel/ARM64) a Ubuntu 26.04, Linux ARM64: žádná odpovídající nativní balíčková kvalifikace v tomto záznamu.
- Opakování Debianu na stejném konečném commitu a ověření okamžitého vázání; úplné CI a regrese starších repozitářů v požadovaném rozsahu. Neodvozovat reprodukovatelnost všech formátů z Debianu.
- Lokální balíčky nejsou podepsanými oficiálními distribučními balíčky. GPKG/APK/RPM/DEB/pkg podpisy a publikace na OBS apod. nejsou tímto záznamem schváleny. Distro snapshoty a verze závislostí zaznamenané v jobu jsou součástí důkazu, ne zárukou budoucí reprodukovatelnosti rolling release.

Pro nativní Windows/macOS runtime použít pouze čistý izolovaný VM cílového OS s ověřeným nativním toolchainem a Tcl/Tk připravenými před importem zdrojů, potom odpojit síťový adaptér; bez sdílených složek, přihlašovacích údajů hostitele nebo vzdálených služeb. Normální instalace a GUI v hostu nejsou náhradou za izolovaný VM. macOS vyžaduje oprávněné prostředí Apple; neobcházet omezení běžného hosted runneru. Pokud požadovaná izolace není dostupná, nativní kvalifikace zůstává otevřená.
