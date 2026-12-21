# Distribuční balíčky BitKeeperu

Podklad: master, 19. 12. 2026. Referenční recepty nejsou oficiální balíčky distribucí.

## Debian 13+

Nainstalujte Build-Depends z debian/control a dpkg-dev. V čistém commitnutém checkoutu:

```sh
make package-deb
ls -l build/packages
```

Výsledný .deb lze po kontrole nainstalovat příkazem `sudo apt install ./cesta-k-balicku.deb` (nahraďte skutečnou cestou). Metadata lze před instalací zkontrolovat `dpkg-deb --info` a `dpkg-deb --contents`.

## FreeBSD

Nainstalujte závislosti podle freebsd/Makefile.

```sh
gmake package-pkg
ls -l build/packages
```

Výsledný balíček instalujte pomocí `pkg add` se skutečnou cestou k souboru. Pro Tcl/Tk 9.x použijte odpovídající TCLSH, WISH, TCL_PACKAGE a TK_PACKAGE. Lokální metadata lze upravit pomocí PACKAGE_VERSION a PACKAGE_MAINTAINER.

## Zásady balení

- Použít --with-deps=system a DESTDIR, nikoli historický bk _install.
- Zachovat relativní symlinky, runtime data, manuály a licenční oznámení.
- Ověřit čistou instalaci, upgrade, odinstalaci a základní operace repozitáře.
- Dokončit inventář autorských práv, zejména Debian DEP-5; Apache-2.0 neplatí automaticky pro každý soubor třetí strany.

## Open Build Service – návrh budoucí integrace

RPM a další distribuce jsou odloženou etapou. Následující příkazy jsou návrh workflow, nikoli ověřený recept tohoto repozitáře. Vyžadují účet OBS, existující projekt a připravená metadata balíčku.

```sh
osc checkout HOME_PROJECT bitkeeper
cd HOME_PROJECT/bitkeeper
# Vložit core tarball a distribuční metadata.
osc addremove
osc status
# Až po schválení publikace:
# osc commit -m 'Update BitKeeper package'
# osc results
```

HOME_PROJECT nahraďte skutečným projektem. Pro Debian je nutné připravit zdrojový balíček (.dsc a příslušné archivy) a nastavit Debian 13+ build target. Pro RPM bude nutný samostatný .spec, seznam BuildRequires a ověřené cílové distribuce. Tyto recepty zde nevytváříme ani nepublikujeme.

Alternativy: Debian sbuild/pbuilder, Fedora COPR pro RPM, FreeBSD poudriere pro ports. Jejich integrace není tímto dokumentem ověřena.

## Podklady

- https://github.com/lukascernohorsky/bitkeeper/blob/master/packaging/README.md
- https://github.com/lukascernohorsky/bitkeeper/blob/master/README.md
