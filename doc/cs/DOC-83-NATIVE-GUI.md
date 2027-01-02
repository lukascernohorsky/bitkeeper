# Adaptivní nativní vzhled grafických nástrojů BitKeeperu

Cíl je společná znovupoužitelná infrastruktura vzhledu pro BitKeeper, IDE a
Agent, avšak každá aplikace se sestavuje a spouští samostatně. Libai ani CLI
nezískají žádnou grafickou závislost. Nepřidáváme povinné GTK ani Qt.

## První etapa

Všechny grafické nástroje mají společnou inicializaci ještě před zobrazením
hlavního okna. Na Windows/macOS zůstává aktivní nativní motiv Tk. V XFCE,
prostředích GNOME a KDE/Plasma se podle skutečně dostupných volitelných
čtecích nástrojů zjišťuje nastavení motivu a systémového písma. Čtení je
časově omezené a nemění žádné systémové nastavení. Samotné jméno desktopu
není důkaz dostupnosti nativního vzhledu.

Při úspěšném ověření barev se přizpůsobí světlý/tmavý vzhled Ttk prvků
(včetně kontrastního výběru). Při ověření písma se použijí systémové
výchozí hodnoty. KDE čte nastavení barevného schématu a běžný popis
písma QFont. Již zvolený vlastní motiv Ttk se nepřepisuje. Nejde zatím o
skutečné vykreslování ovládacích prvků GTK nebo Qt. Klasické obsahové
plochy, sémantické barvy diffu/merge a hledání, uživatelská konfigurace i
uložená velikost písma zůstávají zachovány. Změny barev Ttk se sledují jen
při ověřené dostupnosti motivu; chybné následné čtení ponechá poslední
ověřené nastavení a při ukončení okna se časovač odstraní.

V potvrzeném nativním režimu hlavní okno/podřízená okna dědí systémový
kurzor. Po operaci s čekacím kurzorem hlavní okno obnoví původní hodnotu.
Explicitní kurzory a nativní dialogy Tk zůstávají nedotčeny. Tato první
etapa prošla CI #38 na Linuxu a FreeBSD s Tcl/Tk 8.6 a 9.1.

Při nedostupnosti adaptéru zůstává současný vzhled jako fallback. Všechny
změny vzhledu lze vypnout explicitně:

```sh
BK_GUI_THEME=legacy bk difftool
```

## Druhá etapa: skutečný volitelný modul Xcursor

Při nativním Unixovém sestavení se systémovým Tcl/Tk se volitelně sestaví
modul Xcursor, jen pokud jsou dostupné odpovídající vývojové soubory Tcl/Tk
a X11 a jejich ověřená verze souhlasí s vybraným interpretem. Používají se
Tcl/Tk stubs a systémová libXcursor se načítá dynamicky až v GUI. CLI ani
hlavní binární soubor tím nezískávají povinné grafické knihovny. Při chybějícím
SDK, jiné platformě, cross sestavení či nedostupné vlastnosti zůstává
současné chování. Neprovádějí se žádné systémové změny.

Výchozí volba je `NATIVE_CURSOR=auto`. Pro kvalifikaci lze sestavení vyžadovat
příkazem `make NATIVE_CURSOR=yes`, nebo vynechat `make NATIVE_CURSOR=no`;
stejnou volbu používejte při `make install`. Architektonicky závislý soubor
se v instalaci ukládá do soukromé cesty BitKeeperu `BKDIR/nativeui`; datový
adresář GUI obsahuje pouze kontrolovaný relativní odkaz. Relokace instalace,
instalace s/bez kompatibilních odkazů a přechod na fallback jsou otestovány.
Explicitní `BK_GUI_THEME=legacy` nenačte modul ani tehdy, je-li sestavený.

BitKeeper při startu Wish znovu využívá sdílené ověřené čtecí mechanismy
nastavení, bez změny prostředí nebo systémových hodnot. Výslovné hodnoty
`XCURSOR_THEME` a `XCURSOR_SIZE` mají přednost. Funkčnost skutečné knihovny
a obrázku se ověří v dočasném nezobrazeném okně; až poté se nativní kurzor
uplatní před prvním zobrazením hlavního/dialogového klientského okna.
Po čekacím kurzoru se obnoví předchozí role a znovu použije nativní obrázek.
Explicitní kurzory, textové a další role a systémové dialogy neměníme.
Sdílený jediný časovač sleduje původně nepřepsaná nastavení motivu a velikosti
bez globálních změn; při ukončení okna se odstraní.

Skutečný modul se zde sestavil přísným překladem proti privátně extrahovaným
oficiálním Debian SDK Tcl/Tk 8.6.16 a X11; všech 14 nástrojů prošlo skutečným
GUI Make cílem. ELF64 má závislosti pouze na libX11 a libc. Stejný zdroj se
přeložil a slinkoval i vůči hlavičkám/stubs Tcl/Tk 9.1, ale novější Debian
interpreter zde nemohl běžet kvůli novější glibc. Jde pouze o ověření
překladu/linku, nikoli o běžící Tk9.1. Lokálně byly ověřeny skutečné
referenční obrázky Adwaita 48/24 a Breeze 24. Místní hostitel neumožňuje
izolovaný X11 socket; skutečné vykreslení musí potvrdit navazující CI.
Existující Linux GUI brána nyní vyžaduje Xvfb 1920×1080 a porovnání skutečných
pixelů kurzoru, rozměrů a hotspotu při otevření okna a změně velikosti/motivu;
FreeBSD 8.6/9.1 vyžaduje skutečné načtení modulu a použití před zobrazením.
Fyzické desktopy XFCE/KDE, nativní Wayland a GTK/Qt dialogy zůstávají k
samostatné kvalifikaci. Druhá etapa následně prošla CI #39 (všech pět úloh,
šest skutečných porovnání obrazů XFixes na Linuxu, první mapování okna na
FreeBSD Tcl/Tk 8.6 a 9.1).

## Třetí etapa: živá písma, DPI a klasické nabídky

Od ověřeného masteru `fe33224ae89bb7d0a699f679e36196c683e6bd72` se
stávající jeden časově omezený monitor přizpůsobuje i skutečně ověřenému
systémovému písmu bez dostupného barevného adaptéru. Aktualizuje pouze
vlastněná výchozí Tk písma a výchozí pojmenovaná písma BitKeeperu pro tlačítka,
tučné popisky a oznámení. Každý parametr původní hodnoty se porovnává s
aktuálním stavem; explicitní globální nebo nástrojová konfigurace, uložené
písmo a ruční změna vypnou další automatické přepisování dané role.
Nástrojové nastavení má při současném explicitním globálním požadavku
přednost. Pevná písma pro kód, diff/merge a uložený zoom se nemění. Neplatné
nebo neúspěšně přečtené nastavení ponechá poslední ověřenou hodnotu. Pokud
se mění jen písmo, nepřestavuje se styl Ttk ani klasické nabídky.

Malé dodávané navigační a zavírací ikony při vytvoření využívají měřítko
`tk scaling` a společný výpočet nativeui. Používají omezené celočíselné
zvětšení 1–4×, bez další knihovny, při zachování původních pixelů a průhlednosti.
Zvětšení se nepoužije u log, sémantických obrázků historie/merge ani
uživatelského obsahu. Jde o první podporu DPI pro tyto rastrové ikony,
nikoli již načítání celého systému ikon nebo přepočet existujících obrázků
na každém monitoru. Při explicitním legacy fallbacku či nedostupnosti
ověřeného systémového vzhledu zůstávají původní rozměry.

Klasické výchozí nabídky používají kontrastní pár pozadí/popředí, stav
přejetí, zakázané popisky a indikátor zaškrtnutí. Výslovně stylované
nabídky, položky a uživatelské resources se nepřebírají; u vlastněné
nabídky se sleduje její aktuální dvojice barev. Při pozdějším explicitním
nastavení se automatické vlastnictví vzdá a obnoví pouze stále vlastněné
původní hodnoty. Nové návrhy ani živé změny motivu tak nepřepisují explicitní
nastavení. Ostatní klasické prvky a sémantické barvy diffu/merge/hledání
zůstávají na dosavadních čitelných plochách. Při zavření okna nebo kořene
se odstraňují naplánované callbacky a stopy vytvoření nabídky.

Skutečné Tcl procedury jsou lokálně ověřeny na modelech vlastnictví písem,
nabídek, resources, explicitních položek a DPI obrázků; normální sestavení
GUI skriptů pro Unix i Windows a celkový `make test-build` proběhly. Pro
živé vlastnosti Tk jsou rozšířeny existující Linux/FreeBSD GUI brány. Místní
hostitel nepovoluje izolovaný X11 displej, takže skutečný Tk výsledek této
etapy musí potvrdit CI. Plný nativní GTK/Qt vzhled, fyzické desktopy a
skutečné dialogy i změna DPI mezi monitory zůstávají samostatným cílem.

## Čtvrtá etapa: volitelné skutečné systémové ikony PNG

Od ověřeného masteru `7a0f1e4b8af8f3355dd0e719b49c8c646d394001`
(CI #41, 5/5 včetně skutečného Tk 8.6/9.1) se zjišťuje skutečné nastavení
motivu ikon XFCE (`/Net/IconThemeName`), GNOME (`icon-theme`) nebo KDE
(`Icons/Theme`). Samotný název desktopu není dostačující. Pokud je motiv
ověřen a nainstalovaný, lze pro stávající navigační tlačítka a zavírání
vybrat `go-previous`, `go-next` a `window-close` ve formátu PNG. Zachovává
se pořadí uživatelských a systémových XDG cest, omezené dědění motivů
včetně `hicolor`, deklarovaný rozměr a skutečná geometrie 16/32/48/64 px.
Nespouští se obsah motivu, není nutný GTK/Qt ani SVG dekodér; neplatná nebo
chybějící data a nepodporované rozměry/formáty použijí dosavadní dodávané
ikony. Explicitní legacy režim zachovává původní pixely, loga a sémantické
ikony zůstávají beze změny. Windows/macOS zachovávají stávající nativní Tk.
Nové nastavení se použije pro nově vytvořené ikony; živá výměna již
existujících obrázků a fyzické desktopy jsou samostatná další etapa.
Nejde o tvrzení plné podpory GTK/Qt. Testy ověřují skutečné soubory motivů,
dědění, velikosti a fallback; skutečná Tk brána navíc kontroluje známé
RGB pixely samostatného PNG a původní dodávaný obrázek.

## Pátá etapa: skutečné ověřené barevné role desktopu

Od ověřeného masteru `f1d525d5ac57dfbb143d9e68040f0ccc2e46de77`
(CI #42, 5/5 včetně skutečných pixelů systémové ikony) lze na X11 načíst
kompletní barvy z uživatelského souboru KDE `kdeglobals`: sekce
Colors:Window, Colors:View a Colors:Selection. Cesta je určena
XDG_CONFIG_HOME či HOME/.config, velikost je omezena na 64 KiB. XFCE
může dodat úplné exportované role přes volitelné `/Gtk/ColorScheme`
a stávající časově omezenou XSettings sondu. Tato schopnost není dostupná
v každé konfiguraci; bez ní platí předchozí ověřená aproximace nebo legacy
fallback. Nevyžaduje se knihovna GTK/Qt, nastavení systému se nemění.

Úplné dvojice pozadí/popředí okna, pole a výběru musí mít kontrast nejméně
4,5:1. Hover a zakázané popisky se ověří samostatně (4,5:1, resp. 3:1),
při chybějících rolích lze odvodit čitelné doplňkové barvy. Ttk pole a
výběr používají vlastní skutečné role, výchozí vlastněné nabídky barvy
okna. Explicitní styly a resources, uživatelská témata a sémantické
barvy diff/merge se nemění. Neplatný nebo neúplný nenulový výsledek se
nekombinuje se starými rolemi, použije se původní ověřený motiv. Při
přechodném nedostupném čtení se ponechá poslední ověřená sada, pokud se
nezměnil známý motiv. Bez validního motivu nebo role se uvolní vlastněná
menu a obnoví původní Tk motiv. Monitor zachytí i samostatnou změnu barvy
textu výběru. Testy používají skutečný lokální soubor KDE a hodnoty
XSettings; existující skutečná Tk brána kontroluje nezávislé role pole,
výběru, nabídky, explicitní styl a obsah. Fyzické desktopy a plné GTK/Qt
kreslení se nadále kvalifikují samostatně.

## Další dlouhodobý plán (UI-N01 až UI-N09)

- **UI-N01:** přesná detekce desktopu, XSettings a Wayland/portal; bez
  spoléhání na pouhé jméno prostředí.
- **UI-N02:** skutečné volitelné adaptéry GTK/Qt a systémové dialogy;
  zachovat rodiče dialogu, zrušení, fokus a fallback Tk.
- **UI-N03:** systémové barvy, písma a ikony, vlastní konfigurace a
  bezpečná čitelnost všech sémantických barev.
- **UI-N04:** plný světlý/tmavý režim včetně klasických kontrol a dialogů.
- **UI-N05:** DPI všech ikon, geometrie a škálování na více monitorech;
  1920×1080 a běžná vysoká DPI.
- **UI-N06:** skutečný nativní kurzor včetně velikosti a motivu, při
  otevření hlavního/dialogového okna, textu, změně rozměrů a čekání.
- **UI-N07:** živé změny motivu/písma/ikon/DPI/kurzoru bez přepsání
  uživatelských hodnot, zoomu a fokusu.
- **UI-N08:** samostatná kvalifikace Tcl/Tk 8.6 a 9.x.
- **UI-N09:** multiplatformní GUI regrese (Linux, FreeBSD, Windows,
  macOS; XFCE/KDE/GNOME), nativní i zdrojové sestavení, dialogy a fokus.

První etapa byla ověřena také na skutečném Tk v CI #38. Druhá etapa má
navazující regresní testy ve stejných existujících Linux/FreeBSD CI branách,
nikoli další povinnou komponentu pro uživatele. Nativní GTK/Qt kreslení, fyzické desktopy a výsledná vizuální
shoda musí být prokázány samostatně. Identita převzatých modulů, přesné
kontrolní součty a podrobnější stav požadavků jsou v [anglické dokumentaci](../gui-native-appearance.md).
