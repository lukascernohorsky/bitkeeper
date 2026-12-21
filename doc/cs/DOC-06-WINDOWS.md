# DOC-06 — BitKeeper pro Windows

**Podklad:** master, revize `a53249c945e8eaef36de2e6226aea58e9b6fb6b5`. Kontrola 20. 12. 2026.  
**Stav:** nativní CLI a přemístitelné GUI ZIP mají doložené dřívější CI testy. Dokončený instalační balíček, podpis a první instalace na čistém klientském Windows nejsou v této revizi potvrzeny. Tento návod nevyhodnocuje rozpracované větve. Novější checkpoint a hranice Windows testů (včetně externího Tcl a testu osslsigncode) uvádí [DOC-55](DOC-55-SUPPORT-MATRIX.md).

## 1. Který balíček vybrat

| Architektura artefaktu | Běžné označení | Doložený způsob testování | VC v14 pro GUI |
|---|---|---|---|
| x86_64 | AMD64, x64 | Nativní x64 Windows runner | [x64](https://aka.ms/vc14/vc_redist.x64.exe) |
| i686 | x86, 32 bitů | WOW64 na x64 Windows | [x86](https://aka.ms/vc14/vc_redist.x86.exe) |
| aarch64 | ARM64 | Nativní Windows ARM64 runner | [ARM64](https://aka.ms/vc14/vc_redist.arm64.exe) |

Nativní 32bitové Windows a x64 emulace na ARM64 nejsou touto maticí ověřeny. Windows 10/11 jsou cílem klientského testování, nikoli automatická garance všech vydání.

## 2. Portable instalace

1. Získat artefakt z konkrétního úspěšného sestavení. Uchovat jeho commit a kontrolní součet, pokud byl vydán.
2. Rozbalit celý ZIP do nové složky, např. `C:\Tools\BitKeeper`. Nemíchat soubory různých architektur nebo verzí.
3. U GUI zachovat adresáře `runtime\`, `gui\`, `licenses\` a ostatní dodané soubory vedle `bk.exe`.
4. Pokud chybí Microsoft Visual C++ v14 runtime odpovídající architektury balíčku, získat oficiální redistributable z Microsoftu; není uložen v ZIPu a samostatné systémové DLL se nemají ručně kopírovat.
5. Ověřit funkčnost z PowerShellu:

```powershell
Set-Location 'C:\Tools\BitKeeper'
.\bk.exe version
.\bk.exe help bk
.\bk.exe helptool
```

Poslední příkaz vyžaduje GUI ZIP a funkční grafické sezení. CLI a GUI artefakt nejsou zaměnitelné. Portable znamená přemístitelný celý adresář a žádný povinný zápis instalátorem; neznamená absenci všech systémových runtime závislostí.

## 3. Sestavení nativního Windows

Použít PowerShell 7 a vstupy připravené podle `.github/workflows/windows-toolchain.yml`: hashově ověřený LLVM-MinGW UCRT toolchain, GNU make, nativní Tcl pro generátory, cílové C knihovny, odpovídající Tcl/Tk, Visual Studio/NMAKE pro upstream Tcl/Tk a vygenerovaný `helptxt`. Nejde o požadavek na MSYS2. Ověřit verze i cestu každé komponenty podle skutečného workflow.

Následující příklad AMD64 předpokládá, že uvedené vstupní adresáře již obsahují správné ověřené artefakty (nevytváří je automaticky):

```powershell
$work = 'C:\bk-work'
& scripts/build-windows-tcl.ps1 -Work "$work\tcl-native" -TomMathInput "$work\tcl-tommath"
& scripts/build-windows-cli.ps1 `
  -ToolchainBin "$work\llvm-mingw\bin" -Make "$work\make\make.exe" `
  -Tcl "$work\tcl-native\install\bin\tclsh91.exe" `
  -Deps "$work\windows-deps" -Output "$work\cli"
& scripts/build-windows-tcl.ps1 -WithTk -Work "$work\tcltk" -TomMathInput "$work\gui-deps"
& scripts/stage-windows-gui.ps1 -TclTkWork "$work\tcltk" -Output "$work\gui" `
  -Cli "$work\cli" -HelpFile "$work\gui-help\helptxt"
& scripts/test-windows-gui.ps1 -Stage "$work\gui" `
  -Tracer "$work\cli\runtime-trace-tools\trace.exe" -Work "$work\gui-test"
```

Výstupní adresáře musí být nové. Pro i686 nebo ARM64 nepoužívat bez úpravy AMD64 vstupy; použít odpovídající parametry Architecture, cílové knihovny a u ARM64 CLI cross-only cestu ve workflow. Výsledný program testovat na cílovém systému.

## 4. Testování závislostí na klientském Windows

Skript `windows-prerequisite.ps1` ověřuje architekturu, umístění a verzi příslušného vcruntime140.dll a spouští skutečný staged Tcl s omezeným PATH. Přítomnost DLL sama neprokazuje funkčnost. Z checkoutu lze v nativním PowerShellu 7 provést read-only kontrolu:

```powershell
. ./scripts/windows-prerequisite.ps1
Get-BkWindowsRuntimeState -Architecture x86_64
Invoke-BkWindowsTclPrerequisiteProbe -Stage 'C:\Tools\BitKeeper' -Architecture x86_64
```

Stav Ready a očekávaná verze Tcl jsou dílčí ověření, nikoliv certifikace všech GUI nástrojů.

Nezávislý consumer test bez kompilátoru vyžaduje kompletní GUI artefakt a tracer z odpovídajícího CLI artefaktu:

```powershell
.\scripts\test-windows-consumer.ps1 `
  -Architecture x86_64 -Stage C:\test\gui `
  -Tracer C:\test\cli\runtime-trace-tools\trace.exe -Work C:\test\work
```

Tracer není součástí produkčního ZIPu. Work musí být nový adresář.

Pro skutečnou první instalaci použít jednorázovou čistou VM Windows 10/11 x64, nebo Windows 11 ARM64; v ní musí odpovídající runtime nejprve chybět. Skript v režimu `-RequireMissingRuntime -Redistributable C:\test\vc_redist.x64.exe` explicitně provede ověření chybějící DLL, podpisu instalátoru a instalaci runtime (systémová změna). Vyžaduje zvýšená oprávnění. Nepouštět na běžném pracovním počítači a kvůli testu neodstraňovat sdílený runtime. Po testu obnovit snapshot. Režim `first_install=False` z hosted CI nepovažovat za splnění této brány.

## 5. Bezpečné aktualizace portable varianty

- Před aktualizací ukončit BitKeeper a související GUI procesy. Zaznamenat `bk version`.
- Zálohovat repozitáře a uživatelskou konfiguraci odděleně od distribuce.
- Rozbalit novou verzi do jiné složky a ověřit CLI i GUI na testovacím klonu. Nepřepisovat běžící soubory a nekopírovat starý runtime do nového ZIPu.
- Po úspěchu přepnout zástupce/PATH; starou distribuci ponechat pro případ návratu. Návrat binárky nemusí vrátit formát repozitáře, proto je nutná záloha.
- Odinstalování portable varianty znamená odstranění jejího adresáře až po zajištění všech uživatelských dat; sdílený Microsoft runtime neodstraňovat.

## 6. Cíle budoucího instalátoru (dosud nepotvrzené)

- Per-user instalace, bezpečný update, uninstall a nabídka Start; plná portable varianta zůstává k dispozici.
- Zachování kompatibilní systémové instalace Tcl/Tk >= 8.6, pokud je projektovými testy pro danou variantu skutečně ověřena; bez ní samostatný Tcl/Tk 9.1.0. Současný preview ZIP používá privátní runtime, nikoli tento budoucí výběr instalátoru.
- Architekturní identifikace, kontrola integrity balíčku, explicitní VC prerequisite, podpis instalátoru a bezpečné chování při selhání.
- Zachování uživatelských repozitářů a konfigurace při odinstalaci. Nezavádět historickou MSYS závislost zpět.

## Podklady a hranice

- [Instalační příručka](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/installation-guide.md)
- [Nativní preview a test první instalace](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/doc/windows-native-preview.md)
- [Windows workflow](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/.github/workflows/windows-toolchain.yml)
- [Prerekvizitní skript](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/scripts/windows-prerequisite.ps1)

Příklady zkontrolovány čtením zdrojů a dokumentace, nikoli vykonáním v Windows. Aktuální výsledky vývojových větví ani vydané podpisy nebyly nově ověřeny.
