# DOC-06 — BitKeeper pro Windows

**Podklad:** checkpoint [57904f16](https://github.com/lukascernohorsky/bitkeeper/commit/57904f16f162a0f6e83ceea7ae18d4e1fe6c76e1), kontrola 21. 12. 2026. [Windows workflow](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893974) prošlo všech 30 úloh. Doloženy jsou Setup a Portable preview na třech architekturách. Produkční podpis a samostatná certifikace prvního spuštění na čistém klientském Windows zůstávají oddělené.

## 1. Výběr artefaktu

| Architektura | Setup | Portable | Desktop validation kit |
| --- | --- | --- | --- |
| x86_64 (Windows x64) | [Setup](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893974/artifacts/17447020558) | [Portable](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893974/artifacts/17446119143) | [Validation](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893974/artifacts/17446811823) |
| i686 (32bitový klient na x64) | [Setup](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893974/artifacts/17445203657) | [Portable](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893974/artifacts/17447250903) | [Validation](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893974/artifacts/17447265857) |
| aarch64 (Windows 11 ARM64) | [Setup](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893974/artifacts/17445982425) | [Portable](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893974/artifacts/17444994102) | [Validation](https://github.com/lukascernohorsky/bitkeeper/actions/runs/50816893974/artifacts/17445343655) |

Artefakty z GitHub Actions mohou expirovat a stažení může vyžadovat přihlášení. Pro jiný checkout použijte jeho konkrétní odpovídající běh. Nativní 32bitový Windows ani emulace x64 na ARM64 nejsou tímto výsledkem doložené.

## 2. Instalace a portable režim

GitHub Actions dodává vnější ZIP. Nejprve jej rozbalte a zvolte jednu z následujících cest.

- **Setup:** spusťte `BitKeeper-Setup-<arch>.exe` z důvěryhodného zdroje. Výchozí per-user umístění je `%LOCALAPPDATA%\BitKeeper`. Setup umožňuje integraci nabídky Start, uživatelského PATH a Installed apps; po instalaci otevřete nový terminál. Integrace dalších zástupců je volitelná.
- **Portable:** rozbalte celý `BitKeeper-Portable-<arch>.zip` do zapisovatelného podadresáře bez středníků a spusťte `portable.exe`. Spouštěč nastaví PATH jen pro svůj proces a oddělí data do sourozeneckého adresáře s příponou `.data`. Při přemístění zachovejte oba adresáře a jejich jména. Prosté spuštění `bk.exe` mimo launcher nemá stejnou izolaci prostředí.

V novém terminálu ověřte:

```powershell
bk version
bk help bk
bk helptool
```

CLI-only archiv není totéž co GUI Setup. Neoddělujte samotný `bk.exe` od runtime dat. Testovací balíčky Windows používají statický C runtime pro Tcl/Tk a zlib a systémový Universal CRT Windows 10+. Samostatný Microsoft Visual C++ Redistributable, MSYS2 ani Tcl/Tk nejsou pro tyto balíčky vyžadovány.

## 3. Výběr Tcl/Tk

Portable, Setup a rozbalená preview používají přibalený Tcl/Tk 9.1.x. Spravovaná instalace při běžném spuštění zkouší kompatibilní lokální systémovou dvojici Tcl a Wish z určených cest v registru a Program Files. Dvojice musí odpovídat architektuře, mít stejnou major/minor verzi nejméně 8.6 a projít sondou pro Tk, ttk, zlib a velká celá čísla. Pokud nevyhoví nebo je spuštění zvýšené, použije privátní runtime. BitKeeper systémovou instalaci nemění.

CI otestovalo externí Tcl/Tk 8.6.18 a 9.0.4 na x86, x64 a ARM64. Jde o připnuté testovací kopie, ne vydávané závislosti ani prokázaný výběr na skutečné pracovní stanici. Podrobný postup je v [Windows preview](../windows-native-preview.md#tcltk-selection-on-windows).

## 4. Aktualizace a odinstalace

- Před aktualizací ukončete klienta a grafické nástroje; udržujte repozitáře a osobní data mimo spravovaný instalační adresář.
- Spravovanou instalaci aktualizujte nebo odeberte z **nového** odpovídajícího instalačního balíčku. Podrobnosti, kontrolu inventáře a návrat při selhání popisuje [příručka](../windows-native-preview.md).
- Portable aktualizujte do nové složky a ověřte funkčnost. Zachovejte původní aplikaci a `.data` do úspěšné zkoušky; nekombinujte jednotlivé DLL z různých vydání.
- Záznam o úspěšném rollbacku instalace není zárukou návratu formátu historie. Uchovávejte nezávislou zálohu repozitářů.
- Při odinstalaci zkontrolujte data, uživatelský PATH i zástupce; odstranění nesmí poškodit jiné instalace.

## 5. Sestavení, test a vydání

Zdroje se sestavují nativním LLVM-MinGW/UCRT, GNU make, Tcl generátory a nativními nástroji pro cílový Tcl/Tk. Použijte [Windows workflow](../../.github/workflows/windows-toolchain.yml) jako autoritativní recept podle architektury a [instalační příručku](../installation-guide.md#native-development-build-windows). Nevytvářejte vlastní neověřenou kombinaci build vstupů.

Pro čistou klientskou zkoušku použijte jednorázovou neprivilegovanou Windows 10/11 VM (na ARM64 Windows 11) bez cílového sdíleného VC runtime a odpovídající validační sadu z téhož CI běhu. Podle jejího README ověřte manifest, Setup, Portable a výsledný `desktop-result.json`. Hosted výsledek `strict=0` není clean-desktop výsledek. Nesnažte se odinstalovat sdílené knihovny z běžného PC.

Pro skutečný release použijte [manuální podepisování a nezávislé ověření](../windows-native-preview.md#manual-release-signing-w05). CI používá dočasné testovací klíče, nikoli certifikát vydavatele. Kontrolní součet není podpis. Neprohlašujte unsigned preview za podepsané vydání.

## Podklady

- [Autoritativní Windows preview](../windows-native-preview.md)
- [Matice platformní podpory](DOC-55-SUPPORT-MATRIX.md)
- [Tcl/Tk](DOC-12-TCL-TK.md), [release checklist](DOC-60-RELEASE-CHECKLIST.md)

Tato revize ověřila dokumentaci, zdrojové vstupy a dřívější CI včetně existence uvedených artefaktů. Žádný nový desktopový test nebyl spuštěn.
