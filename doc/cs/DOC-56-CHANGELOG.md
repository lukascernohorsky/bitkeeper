# DOC-56: Přehled změn od BitKeeperu 7.3.3

Toto je přehled modernizovaného zdrojového snímku `a53249c9`, nikoli poznámky k novému vydání. [Původní poznámky k vydáním](../../RELEASE-NOTES.md) mají samostatnou historickou roli. Verzi produktu, revizi zdroje, obsah balíčku a ověřené běhy uvádějte odděleně.

| Oblast | Doložená změna | Dopad na práci |
| --- | --- | --- |
| Sestavení | Kořenová POSIX konfigurace, výběr systémových či privátních knihoven a samostatný objektový strom. [Konfigurace](../../configure), [příručka](../development-guide.md). | Volbu poskytovatele evidujte u binárky; staré kroky nad historickým BitKeeper checkoutem nejsou výchozí. |
| Generátory | Současné sestavení používá Tcl generátor registrace a odděluje hostitelské generátory od cílových binárek. [Pravidla](../../src/Makefile). | Při křížovém sestavení se netestuje spuštění cílové binárky na hostiteli. |
| Balení | Současný staging a lokální reference pro Debian a FreeBSD. [Pravidla balení](../../packaging/README.md). | Lokálně sestavený balíček není distribucí schválené vydání. Staging není instalace do živého systému. |
| Windows | [Nativní ZIP preview](../windows-native-preview.md) a ukončení starého MSYS balení. | Ověřujte zvlášť architekturu, požadovaný runtime, portable přesun a čistou instalaci. Preview není konečný instalátor. |
| Údržba | Dokumentace vymezuje starou HTTP aktualizaci a původní instalátor jako historické postupy. [Mapa](../documentation-status.md), [upgrade](../../man/man1/bk-upgrade.1). | Pro tento fork nepoužívejte původní update endpoint; zvolte podporovaný postup pro svůj typ balení. |

Změny v jiných větvích ani výsledky PR se do tohoto přehledu nepočítají jako součást vybraného snímku. U nového milníku přidejte konkrétní commit, případné porušení kompatibility, postup migrace a odkaz na výsledek pro stejnou verzi.

## Kontinuita s 7.3.3

- **Zachováno:** [historické release notes](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/RELEASE-NOTES.md) zůstávají zdrojem historie; dnešní soubor přidává označení jejich rozsahu. Manuál commit a zdroj klonování jsou mezi kontrolovanými revizemi shodné, takže přehled nezaměňuje změnu balení za nahrazení changesetů či klonů.
- **Změněno záměrně:** zde popsaná sestavovací a instalační cesta, včetně ukončení historického MSYS balení, je doložená aktuálními pravidly a dokumentací.
- **Neověřeno za běhu:** neprováděla se nová matice kompatibility starých a nových klientů. Doložený rozsah běhů uvádí [audit přenositelnosti](../build-portability.md).
