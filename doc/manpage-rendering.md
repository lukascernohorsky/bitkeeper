# Manual page rendering / Generování manuálových stránek

Run `make test-manpages` (GNU groff 1.23 or newer and Tcl 8.6 or newer).
The test uses the same scripts as the build to render every published
command page and category summary into an isolated temporary directory.
Groff escape warnings are enabled explicitly, not filtered or suppressed.
The test rejects warnings and preserves examples containing shell syntax
and documented backslash sequences.

The reported 128 diagnostics came from 18 unnecessary escapes in 11 man
pages; a reused option-formatting macro expanded the same escape repeatedly.
Only the unnecessary escapes were removed. The actual generated help text
for 166 pages and all ten category summaries was byte-identical before and
after on groff 1.23.0 and 1.25.0. Both versions reported 128 warnings before
and zero after. The negative control fails against the old sources.

## Česky

`make test-manpages` používá skutečný generátor nápovědy, nikoli maketu.
Kontroluje všech 166 aktuálně publikovaných příkazových manuálů a deset
souhrnů. Varování groffu jsou výslovně zapnutá. Opraveno bylo 18 nadbytečných
zpětných lomítek v 11 souborech; opakované volání makra způsobovalo velkou
část 128 hlášení. Groff 1.23.0 i 1.25.0 nyní generují stejný výstup jako před
opravou, ale bez těchto varování. Test se spouští i v existující CI kvalifikaci
Linuxu a FreeBSD.
