# Distribuční balíčky BitKeeperu

Původní podklad: 19. 12. 2026. Aktualizace 21. 12. 2026 podle [matice ověřeného checkpointu](DOC-55-SUPPORT-MATRIX.md). Referenční recepty nejsou oficiální balíčky distribucí.

## Debian 13+

Nainstalujte Build-Depends z [packaging/debian/control](../../packaging/debian/control) a dpkg-dev. V čistém commitnutém checkoutu:

```sh
make package-deb
ls -l build/packages
```

Výsledný .deb lze po kontrole nainstalovat příkazem `sudo apt install ./cesta-k-balicku.deb` (nahraďte skutečnou cestou). Metadata lze před instalací zkontrolovat `dpkg-deb --info` a `dpkg-deb --contents`.

## FreeBSD

Nainstalujte závislosti podle [packaging/freebsd/Makefile](../../packaging/freebsd/Makefile).

```sh
gmake package-pkg
ls -l build/packages
```

Výsledný balíček instalujte pomocí `pkg add` se skutečnou cestou k souboru. Pro Tcl/Tk 9.x použijte odpovídající TCLSH, WISH, TCL_PACKAGE a TK_PACKAGE. Lokální metadata lze upravit pomocí PACKAGE_VERSION a PACKAGE_MAINTAINER.

## Zásady balení

- Použít `--with-deps=system` a `DESTDIR`, nikoli historický `bk _install`; výslovná výjimka pro dvě připnuté Tom knihovny je popsaná v experimentálním Alpine receptu.
- Zachovat relativní symlinky, runtime data, manuály a licenční oznámení.
- Ověřit čistou instalaci, upgrade, odinstalaci a základní operace repozitáře.
- Dokončit inventář autorských práv, zejména Debian DEP-5; Apache-2.0 neplatí automaticky pro každý soubor třetí strany.

## Další testovací balíčky a zdrojové archivy

- Debian: `make package-deb-source` vytváří unsigned zdrojovou sadu pro testy v `build/debian-source/<SHA>`. Není to schválené vydání.
- [Arch Linux](../../packaging/arch/README.md), [Ubuntu LTS](../../packaging/ubuntu/README.md), [RPM](../../packaging/rpm/README.md), [Alpine](../../packaging/alpine/README.md) a [Gentoo](../../packaging/gentoo/README.md) mají samostatné recepty a testovací postupy.
- [Manifest](../../packaging/release-manifest.md) spojuje artefakty, revizi a kontrolní součty; samotný hash nepotvrzuje původ vydavatele.

## Open Build Service – budoucí integrace

Používejte jediný aktuální [návod pro vzdálené build služby](../../packaging/build-services.md). Před nahráním zdrojů je třeba schválit identitu správce, licence, metadata, cílové repozitáře a instalační testy. Dosud provedené CI neprokazuje veřejnou publikaci ani podpis balíčků. OBS zůstává odděleným krokem.

## Podklady

- https://github.com/lukascernohorsky/bitkeeper/blob/master/packaging/README.md
- https://github.com/lukascernohorsky/bitkeeper/blob/master/README.md
