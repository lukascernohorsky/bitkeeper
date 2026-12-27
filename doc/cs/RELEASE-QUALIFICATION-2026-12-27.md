# Kvalifikace lokálních balíčků – 27. prosince 2026

[English](../../packaging/release-qualification-2026-12-27.md) | [Distribuční balíčky](PACKAGING.md)

Toto je datovaný záznam důkazů navazujících kandidátů [PR #295](https://github.com/lukascernohorsky/bitkeeper/pull/295), [#298](https://github.com/lukascernohorsky/bitkeeper/pull/298), [#299](https://github.com/lukascernohorsky/bitkeeper/pull/299) a [#302](https://github.com/lukascernohorsky/bitkeeper/pull/302), nikoli vydání ani nový stable. Master při kontrole zůstává `31a94a6108ddc2aa95f56c71899ccbfd50a50d92`. Úspěšný job není důkazem celého CI ani všech platformních buildů stejného commitu. Čtrnáct nativních unixových balíčkových jobů uspělo na deseti odlišných cílech; Debian, Ubuntu a FreeBSD mají následná úspěšná opakování, v každém FreeBSD jobu byly dva profily. Windows ověřuje pouze metadata.

## Přesná identita testovaného zdroje

| Označení | Commit | Strom Git |
|---|---|---|
| A | [`80c4de9515168a59ca4f0e3bbbbf8846e6ed9ec6`](https://github.com/lukascernohorsky/bitkeeper/commit/80c4de9515168a59ca4f0e3bbbbf8846e6ed9ec6) | `17e5d39d138e985ed57c5c19f1c659346ac799ed` |
| B | [`12cc481581348aa87c0ddf76090a9e1f98d396bc`](https://github.com/lukascernohorsky/bitkeeper/commit/12cc481581348aa87c0ddf76090a9e1f98d396bc) | `91d2fd8f3fbaf6575ff59f6b54639761e35e5b5f` |
| C | [`178b0110d7ade34c91d91b849ea049a288d7b2f6`](https://github.com/lukascernohorsky/bitkeeper/commit/178b0110d7ade34c91d91b849ea049a288d7b2f6) | `a80ff2bd77af7019a1570e7c8cd7a310c08a8a5a` |
| D | [`4d5b3e93a1b5b79086a6da5bf3f3867717167963`](https://github.com/lukascernohorsky/bitkeeper/commit/4d5b3e93a1b5b79086a6da5bf3f3867717167963) | `e343654bcfc28ec07fcf87991b01579e1f1eef3f` |
| E | [`794d4993b5028ba6636042e09478d727f7783c45`](https://github.com/lukascernohorsky/bitkeeper/commit/794d4993b5028ba6636042e09478d727f7783c45) | `4a69948ce68e85beeb2f57346f25faa4bd55f19b` |
| F | [`931f49441065aecf393b39c48de8d7afcb4d6052`](https://github.com/lukascernohorsky/bitkeeper/commit/931f49441065aecf393b39c48de8d7afcb4d6052) | `5f6d919f889710c5fc4078fa96a5746a89a85004` |
| G | [`e5672ce99a40723d86ddf334f4e7291c7da99428`](https://github.com/lukascernohorsky/bitkeeper/commit/e5672ce99a40723d86ddf334f4e7291c7da99428) | `5783531773793185b536ff48b1166136e858fd04` |
| W | [`82dca18b4975420f4388db9d01b943ac46547ff6`](https://github.com/lukascernohorsky/bitkeeper/commit/82dca18b4975420f4388db9d01b943ac46547ff6) | `c408aa7eae3305db6ab33c950041f2386a074093` |

G je při tomto záznamu přesná hlava testovaného kandidáta #302. F byl předchozí kandidát #299. Mezi C a D se změnil pouze RPM recept pro openSUSE a dvě dokumentace; Linuxové/FreeBSD důkazy z A/B se vztahují k původním revizím, nikoli novým. Mezi B a D se změnily společné části instalace a DEB/Arch balení; mezi A a D navíc inertní Windows test. Důkaz Windows W byl začleněn merge commitem B. Mezi D a E přibyly inventáře artefaktů a hardening společných Debian/Ubuntu pravidel. E je přesná dřívější úspěšná revize Debianu; F mění pouze LTO podmíněné linkovací příznaky společného receptu, příslušný test a dokumentaci. Nativní regresní test ve F potvrdil nezměněné standardní linkovací příznaky bez LTO; nejde o další nativní sestavení Debianu F. Mezi F a G přibyla dokumentace důkazů a dvě opravy předběžných kontrol instalátoru s regresními testy; Debian i FreeBSD byly nově nativně ověřeny na přesné revizi G. Ostatní platformy zůstávají doloženy původními revizemi. CI wrapper běží na zvláštním commitu a checkoutuje uvedenou revizi kandidáta; jeho vlastní SHA není SHA testovaného produktu.

Samostatné commity workflow (pro audit wrapperu):

- [52102686592](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52102686592): `8b689b29b4a073264f5a4fa45541d9fb6d99035a`
- [52103986910](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52103986910): `9da0bae41b1df6b1fb93d3f3e04c4f47539cd97e`
- [52108197297](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52108197297): `8bf9477a8a05186fcfc3a235b24d7fbd4d4c2fa9`
- [52107324808](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808): `90cdb99794a403cb270d185020afbe918ceb6d79`
- [52101236365](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52101236365): `0b12b787b82e3b58419851873c1d8ed49a98143d`
- [52119297620](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620): `e8389eb676b80978382781bc360f9141eeecca7a`
- [52119916671](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671): `ef408b271f594db65e98f1fbb008dd6be00b7337`
- [52097042196](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52097042196): `0d79e78e49da1d2dfbf84e10260f3907f9eaad3c`

- [52123882437](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52123882437): `75650473697a5491a0c1b3583dfb858b501263f5`
- [52125006643](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52125006643): `d759424e4467701d146495c80c2b4b38a51e8314`

- [52131688962](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52131688962): `acdb55c46d69f79159ecd7fdbd09dbcc092260a0` (strom proof wrapperu `0f0f5954735ca972cfa1be8f40fb46c4b0d788ca`)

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
| Debian 13 amd64 | E | [161174788613](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52123882437/job/161174788613) ([52123882437](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52123882437)) | 8.6.16 / 8.6.16 | Opakované nativní hlavní/debug `.deb` bajtově shodné; sestavení ze zdroje, inventáře; povinné NOW a canary před zabalením, po extrakci i instalaci; shodné debug Build ID; GUI/odinstalace. |
| Ubuntu 24.04 amd64 | F | [161178410096](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52125006643/job/161178410096) ([52125006643](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52125006643)) | 8.6.14 / 8.6.14 | Nativní hlavní `.deb` a debug `.ddeb` bajtově shodné po opravě prefix map při linkování LTO; sestavení ze zdroje, inventáře; povinné NOW a canary před zabalením, po extrakci i instalaci; shodné debug Build ID; GUI/odinstalace. |
| Debian 13 amd64 | G | [161199824454](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52131688962/job/161199824454) ([52131688962](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52131688962)) | 8.6.16 / 8.6.16 | Následná skutečná kontrola profilů a předběžných kontrol instalátoru; čisté nativní hlavní/debug `.deb` bajtově shodné, sestavení ze zdrojů, inventáře, kanonický popisovač před instalací i po ní, povinný hardening, shodné debug Build ID, GUI/odinstalace. |
| FreeBSD 15.2-RELEASE amd64 | G | [161199824108](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52131688962/job/161199824108) ([52131688962](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52131688962)) | 8.6.18 / 8.6.18; 9.1.0 / 9.1.0 | Následná skutečná kontrola profilů a předběžných kontrol instalátoru, oba lokální `.pkg`/katalogy a manifesty, instalovaný kanonický popisovač, `libcrypto.so.35`, integrita pkg, GUI/odinstalace v izolaci VNET. |
| Windows x86_64 pouze metadata | W | [161089004278](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52097042196/job/161089004278) ([52097042196](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52097042196)) | — | Nativní PowerShell ověřil inertní SFX a portable záznamy; vytvořené EXE/DLL se nespouštěly, artefakt jen log. |

Všechny zde úspěšné nativní unixové balíčky prošly běžným CLI/GUI repozitářovým smoke testem a odinstalací, v izolovaných lokálních prostředích bez vnějšího provozu kandidáta. Linuxové ELF měly přímý `libcrypto.so.3`, bez přímého `libssl` či LibTomCrypt/LibTomMath; nativní FreeBSD používá `libcrypto.so.35` (systémové OpenSSL 3). Linuxové PIE, NX a RELRO segment byly ověřeny, odkaz stack protector pozorován; okamžité vázání nebylo potvrzeno v původním Debianu 13 revize B, ale následné Debian E/G a Ubuntu F splnily povinné NOW/canary kontroly před zabalením, po extrakci i instalaci. Fedora a Alma uspěly jako jednotlivé joby v jinak neúspěšných bězích; jejich sesterské neúspěchy se nesmí označit za pass. Pozdější běhy opravily Ubuntu/Arch a openSUSE.

## Následná reprodukovatelnost Debian/Ubuntu

V běhu [52123882437](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52123882437) Debian E uspěl, zatímco [Ubuntu job 161174788306](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52123882437/job/161174788306) selhal na bajtové shodě debug `.ddeb`; hardening a inventář před porovnáním uspěly. Dva ELF Build ID z výstupu dh_strip se lišily (`638f108bff901c38b86004511f5a57af4fe3374c` a `d64fcf53428ea5ca04bac963dd625fe74e6e07b2`). Artefakt neúspěšného jobu [17982121079](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52123882437/artifacts/17982121079) byl pouze log (16 497 bajtů, SHA-256 ZIP `33d299e8bfb890f0d898d0d728daa1fdf9d847b64d226cda498ed0ad96455857`), nikoli nativní balíčky. Oprava F zachovává LTO, přenáší prefix mapy i do linkování a ověřila nezávislé LTO sestavení pomocí nativních dpkg příznaků; následný Ubuntu F job prošel bajtovou shodou obou binárních artefaktů. Debian E se znovu nespouštěl.

Následující SHA-256 jednotlivých balíčků jsou hodnoty z nativního CI po porovnání dvou nezávislých sestavení, nikoli SHA-256 ZIP artefaktů. U všech uvedených běhů bylo rovněž ověřeno shodné ELF Build ID extrahovaného debug balíčku s nainstalovaným CLI.

| Revize / distribuce | Hlavní `.deb` SHA-256 | Debug SHA-256 | Nainstalované ELF Build ID |
|---|---|---|---|
| E / Debian 13 | `dc1c2b1fd92226810b9607631ff21abccb3cd64fe180def21e9a19ac4f6f2471` | `.deb` `5c426e5bc52414a8f9265b2a3ac9cd5578c8eee0cea820148bc85e7d951751f4` | `165609f11fea493eb6786456837559950dc4c6c6` |
| F / Ubuntu 24.04 | `ef6b1b6920e01a1a535729cdc6e5e6675aa7ab521bb303f0373d7622501c5159` | `.ddeb` `44ac898a375cce0b3680ceebf1a3939db5bcfde546701d92c3c1dbf2b6321813` | `ce86b2360ceef5396204fa12266934f83dc7bf58` |
| G / Debian 13 | `a5e71896cd698d38718dcc7ca71eb5dc63aa7e1cd476b9fafdc9af8c52034eba` | `.deb` `742e2f521f470e4cfc82145f6ee66c347481b1db15533befabb57287a3272b73` | `6396e4c471bd4b64a58703c76e6c337d980ff966` |

## Následná nativní kontrola instalátoru G

Běh [52131688962](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52131688962) dokončil oba přesně připnuté joby úspěšně (2/2). Pod nativními shelly Debianu i FreeBSD prošlo 22 nekompatibilních případů profilu/rozvržení a 35 případů neplatného popisovače/kolizí známých cílových typů bez pozorované změny instalačního stromu. Tyto kontroly nejsou zárukou atomického rollbacku při pozdější chybě disku či I/O.

- Debian 13: skutečné dva nezávislé hlavní a debug binární balíčky bajtově shodné, sestavení zdrojového balíčku mimo Git, kontrola per-file manifestů, plné RELRO a canary před zabalením i po instalaci, shodné Build ID debug ELF, kanonický relativní `.bk-data-path` s jedním koncovým LF po extrakci i instalaci, GUI repozitář a odinstalace v odpojeném kontejneru.
- FreeBSD 15.2-RELEASE: skutečné 15.2 jádro a userland, VNET pouze loopback bez IPv4/IPv6 vzdálené trasy, lokální katalog dostupný neprivilegovanému nobody, oba profily Tcl/Tk 8.6.18 a 9.1.0, samostatné skutečné manifesty jednoho `.pkg` pro každý profil, nainstalovaný kanonický popisovač, `libcrypto.so.35`, integrita pkg, GUI a odinstalace. Oba profily mají stejný název souboru balíčku, ale jinou konfiguraci; nejsou deklarovány jako bajtově shodné. Obsah manifestů nebyl nezávisle stažen.

## Inventář artefaktů GitHub Actions

Následující SHA-256 jsou digesty ZIP artefaktů vrácené GitHub API (ne součty jednotlivých balíčků). Při kontrole nebyly expirovány; hlášená expirace je 27. 3. 2027. Binární data nebyla znovu stažena a přepočtena. Před publikací zkontrolujte digest staženého ZIP, v bezpečném odděleném adresáři zkontrolujte jeho inventář a nativní package metadata, potom vygenerujte a ověřte manifest jednotlivých souborů z přesné revize podle [návodu](../../packaging/release-manifest.md). Nepovažujte ZIP digest ani manifest za podpis distribuce.

| Platforma | Artefakt | Bajty | SHA-256 ZIP |
|---|---|---:|---|
| Debian 13 amd64 (B) | [17973257287](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52102686592/artifacts/17973257287) | 24738402 | `36f58f134ceb7c6b942f60fd05a09b656b09df9f1bd247b82bb2b6958105647a` |
| Fedora 44 x86_64 | [17973727470](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52103986910/artifacts/17973727470) | 12460415 | `d3e6902fc254c6baa1ca81175acc288d3371def5db1816182c21ce3fb8dbfdac` |
| AlmaLinux 10 x86_64 | [17975243213](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52108197297/artifacts/17975243213) | 15810344 | `f7d7f8589de5d08cee517bc872d717b84368fdee427c48b02d1d9e3b78d130bd` |
| Ubuntu 24.04 amd64 (C) | [17975163687](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808/artifacts/17975163687) | 15011352 | `8cfbcd0645bea34ce936739e45cf56828b5e09da61d74e4fa7cc526b8a1ed5e8` |
| Arch x86_64 | [17974654781](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52107324808/artifacts/17974654781) | 3737206 | `1e6d60e0cb3026f9a67a1d153785150c0aec24cfc11eb69dfb61da361fe0c9bb` |
| FreeBSD 15.2-RELEASE amd64 (A) | [17972314223](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52101236365/artifacts/17972314223) | 17167880 | `ba3798d55c847464f9c93a45ecd995df58e26a0b44790d7565774953d9db6a15` |
| openSUSE Tumbleweed x86_64 | [17980197428](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620/artifacts/17980197428) | 15229116 | `fd2955fe75580212530d8bda8da11335e5cb1bddd7053bed7929f2253471c56f` |
| openSUSE Leap 16.0 x86_64 | [17980147709](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119297620/artifacts/17980147709) | 15109046 | `b4ef28962d1b29356a21641baaf616a12a5280838c9350a8c4b8214db9a82c8c` |
| Alpine 3.23 x86_64 | [17979903513](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671/artifacts/17979903513) | 14348607 | `7bdcf30ebc17125ff35d5ff61edd2359deb3dd7bc9c7f671a24b7608ea0a5683` |
| Gentoo amd64 | [17981095415](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52119916671/artifacts/17981095415) | 13727041 | `339e832d8ebd82d798eb3adbad3cf8debbd495f557612d3b69acc5d2286a7748` |
| Debian 13 amd64 (E) | [17981549615](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52123882437/artifacts/17981549615) | 24761895 | `6fc960b1ca2b5415b1e12ae07c3a5870da27b881c8d683405982fe29d89d9368` |
| Ubuntu 24.04 amd64 (F) | [17981838559](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52125006643/artifacts/17981838559) | 26456361 | `98052d89e1b547d3dce2b95f7adbe40d41da75b55285064f6b3709d7137d7dbe` |
| Debian 13 amd64 (G) | [17985585572](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52131688962/artifacts/17985585572) | 24787438 | `3d387c31f706f5eafaf9ee9942c80c297d0d7a9614f28e22b7f043705de65491` |
| FreeBSD 15.2-RELEASE amd64 (G) | [17985337000](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52131688962/artifacts/17985337000) | 17168339 | `dffef5be57eab0de8f40ba176347d6204e24fc3473ca93792fa312c6c4c89106` |
| Windows x86_64 pouze metadata | [17970099623](https://github.com/lukascernohorsky/bitkeeper/actions/runs/52097042196/artifacts/17970099623) | 375 | `c9db445f6f5cfec328e123b39f1866d3149ac2f3bcd2725c4117236d084de6e2` |

## Dosud neuzavřené kvalifikace

- Nativní Windows: skutečný build, instalátor, portable EXE, Tcl/Tk runtime a GUI/CLI, aktualizace/odinstalace, podpisy; inertní metadata nejsou běh produktu.
- macOS (Intel/ARM64) a Ubuntu 26.04, Linux ARM64: žádná odpovídající nativní balíčková kvalifikace v tomto záznamu.
- Úplné CI a regrese starších repozitářů v požadovaném rozsahu stále nejsou doloženy jediným shodným finálním commitem pro všechny platformy. Debian E/G a Ubuntu F mají kvalifikované plné RELRO a reprodukovatelné nativní hlavní/debug balíčky; shodné nativní sestavení ostatních formátů z toho neodvozujte. Nativní opravy instalátoru G jsou doloženy pro Debian 13 a FreeBSD 15.2, ne pro každou platformu.
- Lokální balíčky nejsou podepsanými oficiálními distribučními balíčky. GPKG/APK/RPM/DEB/pkg podpisy a publikace na OBS apod. nejsou tímto záznamem schváleny. Distro snapshoty a verze závislostí zaznamenané v jobu jsou součástí důkazu, ne zárukou budoucí reprodukovatelnosti rolling release.

Pro nativní Windows/macOS runtime použít pouze čistý izolovaný VM cílového OS s ověřeným nativním toolchainem a Tcl/Tk připravenými před importem zdrojů, potom odpojit síťový adaptér; bez sdílených složek, přihlašovacích údajů hostitele nebo vzdálených služeb. Normální instalace a GUI v hostu nejsou náhradou za izolovaný VM. macOS vyžaduje oprávněné prostředí Apple; neobcházet omezení běžného hosted runneru. Pokud požadovaná izolace není dostupná, nativní kvalifikace zůstává otevřená.
