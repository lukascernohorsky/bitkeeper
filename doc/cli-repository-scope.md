# Implicit repository scope for CLI commands

BitKeeper deliberately discovers the nearest `BitKeeper/etc` in the current
working directory or its ancestors. `bk root` continues to report that
repository, including its product relationship; plain `bk gfiles` continues
to list the current directory and descendants. An unqualified command such as
`bk status`, `bk pending`, or `bk changes` may instead move to that repository's
root and inspect its contents. This is expected within a true BitKeeper
working tree but surprising in a separate Git checkout nested below it.

The conservative CLI preflight checks recognized implicit whole-repository
forms of status, pending, changes, check, commit, pull, push, abort, resolve,
unpull, repostats, csets, and fast-export. It invokes the shared checkout
boundary check before command dispatch, repository logging or locking. An
unambiguous commit comment (`-y`) is not a target selector. The check is not a
replacement parser; positional operands, explicit global target/scope flags,
stdin lists and unfamiliar options retain their previous semantics. Internal
subcommands and Git/BitKeeper markers at the same physical BitKeeper root do
not trigger it, and real nested component-to-product selection is preserved.

This first pass does not claim that every possible invocation is guarded.
In particular, revision-based undo/collapse and other complex option forms
still use their existing repository discovery. A revision identifies an
operation's input, not necessarily its repository. Further coverage should be
reviewed command by command rather than changing the meaning of `bk root` or
all project lookups. When intending to operate on an ancestor, explicitly
select the BitKeeper root, for example `bk --cd=/path/to/bk-root status`.
Do not run repository-wide mutating commands until the intended root has
been verified.

The native regression creates a small, isolated ancestor with an independent
Git checkout, ordinary pending data, a dual Git/BitKeeper root, and a real
nested component. No real home directory or remote repository is involved.

## Česky

`bk root` i nadále záměrně hledá nejbližší `BitKeeper/etc`, kdežto prostý
`bk gfiles` prochází aktuální adresář a jeho podadresáře. Příkazy jako
`status`, `pending` nebo `changes` však implicitně přecházejí na kořen
repozitáře. Nová kontrola odmítá jejich bezpečně rozpoznatelné implicitní
varianty při překročení hranice samostatného Git checkoutu, včetně běžného
`commit -y komentář`. Nemění výslovný výběr adresáře, globálního rozsahu,
číslovaných revizí ani chování skutečných vnořených komponent.

Nejde zatím o ochranu všech možných kombinací příkazů. Zejména `undo` a
`collapse` se zadanou revizí a další komplexní varianty stále používají
stávající hledání repozitáře; jejich další kontrolu je potřeba řešit zvlášť.
Před změnami ověřte zamýšlený kořen a případně jej zadejte přes `--cd`.
Regresní test se provádí výhradně v nových privátních lokálních repozitářích.
