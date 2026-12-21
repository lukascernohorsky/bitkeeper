# DOC-79: BitKeeper prakticky, bez síťového Test Drive

Tři cvičení ukazují, jak se soubor dostane do historie, kdy vznikne changeset a jak se přenese do jiného klonu. Nepotřebujete server ani vzdálený účet. Použijte běžného uživatele s nainstalovaným `bk` (ověřte `bk version`), zapisovatelné soukromé místo **mimo** Git a BitKeeper repozitáře a shell kompatibilní s POSIX. Na Windows použijte shell odpovídající příkladům, nebo převeďte shellovou syntaxi; tento návod není test nativního instalátoru.

Spouštějte bloky v pořadí ve stejném shellu a po chybě nepokračujte. Opakování patří do nového prázdného adresáře.

## 1. Soubor, delta a changeset

```sh
lab=$(mktemp -d "${TMPDIR:-/tmp}/bk-tutorial.XXXXXXXX") || exit 1
bk setup "$lab/source" || exit 1
cd "$lab/source" || exit 1
printf '%s\n' 'prvni radek' > poznamky.txt
bk new poznamky.txt
bk commit -y"Zalozeni poznamek"

bk edit poznamky.txt
printf '%s\n' 'druhy radek' >> poznamky.txt
bk delta -y"Druhy radek" poznamky.txt
bk log poznamky.txt
bk gfiles -p
bk commit -y"Rozsireni poznamek"
bk changes
```

Před druhým commitem uvidíte ve výpisu historie souboru deltu a v `bk gfiles -p` čekající soubor. Po commitu uvidíte nový komentář v historii changesetů. Pro práci s historií použijte `bk get -p poznamky.txt`, takže ověření není závislé na tom, zda checkout ponechal pracovní soubor na disku. `bk edit` nenahrazujte pouhou změnou práv souboru.

## 2. Změnu převezme druhý klon

```sh
cd "$lab" || exit 1
bk clone "$lab/source" "$lab/copy"
cd "$lab/source" || exit 1
bk edit poznamky.txt
printf '%s\n' 'treti radek' >> poznamky.txt
bk delta -y"Treti radek" poznamky.txt
bk commit -y"Pridani tretiho radku"

cd "$lab/copy" || exit 1
bk changes -aR
bk pull "$lab/source"
bk get -p poznamky.txt
bk changes
```

Před přenosem si prohlédněte příchozí changeset. Po přenosu ověřte třetí řádek a jeho komentář v historii. Cílem je interní historie BitKeeperu, ne zkopírování jednoho pracovního souboru.

## 3. Záloha, kterou lze opravdu přečíst

Ve stejném labu založte ještě jeden klon z `copy`. V novém klonu ověřte obsah přes `bk get -p poznamky.txt`, přítomnost posledního changesetu přes `bk changes` a konzistenci přes `bk check`. Porovnejte obsah vypsaný z obou klonů. Toto je zkouška malé lokální historie, **ne** kompletní záloha konfigurace, externích BAM dat ani produkčního nested produktu. Pro skutečný plán obnovy použijte příručku odpovídající vašemu nasazení. Až skončíte, odstraňte ručně jen dočasný adresář z prvního kroku.

## Kontinuita s 7.3.3

- **Zachováno:** [původní `bk commit`](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-commit.1) a [současný manuál](../../man/man1/bk-commit.1) stejně rozlišují deltu a changeset; [`bk clone`](../../man/man1/bk-clone.1) i [test klonování](../../src/t/t.clone) jsou na porovnávaných revizích shodné. `src/commit.c` se liší, což samo o sobě nedokládá změnu sémantiky.
- **Změněno záměrně v návodu:** [historické uvedení](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-bk.1) odkazuje na síťový Test Drive. Místní cvičení poskytují stejný typ praktického prvního kontaktu; nepotřebují funkční původní web. Neupravují historické manuálové stránky.
- **Neověřeno za běhu:** kroky byly sestaveny podle manuálů `setup`, `new`, `edit`, `delta`, `commit`, `get`, `clone` a `pull` v `master` na `a53249c9`. Tato konkrétní sestava cvičení nebyla spuštěna.
