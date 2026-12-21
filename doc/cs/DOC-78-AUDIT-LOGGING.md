# DOC-78: Provozní logy a audit BitKeeperu

| Otázka | Zdroj | Omezení |
|---|---|---|
| Které příkazy proběhly v tomto repozitáři? | `bk cmdlog`; podrobněji `bk cmdlog -av`. | Je to místní provozní záznam, ne nezávislý a úplný audit. |
| Kdo přistupoval k serveru a zda spojení navázal? | Log démona `bkd` (volba `-l` s cestou nebo stderr podle manuálu) a log ověřujícího transportu. | Anonymní spojení nemá ověřenou uživatelskou identitu. |
| Co se změnilo v historii souboru? | `bk log` pro revize a metadata; pro historii changesetů použijte `bk changes`. | Autor revize není nutně obsluhující účet na serveru. |

`BitKeeper/log/repo_log` eviduje příkazy na úrovni repozitáře, `BitKeeper/log/cmd_log` nedávné příkazy. Podle manuálu `bk cmdlog -av` ukazuje začátky a konce příkazů a může ukázat i události triggerů. `bk cmdlog -r` dává relativní časy pouze tam, kde je daná verze zaznamenala. Při šetření ve vnořené kolekci zkontrolujte příslušnou komponentu: `-S` omezuje výstup na aktuální komponentu.

## Doporučený provozní postup

1. Na dočasném repozitáři ověřte, co skutečně zaznamená klient, `bkd` a transport. Zkuste úspěšný pull, neúspěšný pokus a ukončení testovacího triggeru. Ověřte též, které události nejsou zachyceny.
2. Pro provozní audit posílejte potřebné serverové záznamy do odděleného úložiště se správou přístupu nezávislou na účtech zapisujících v repozitáři. Slaďte čas a sledujte výpadky sběru. Při korelaci používejte ověřenou transportní identitu a čas; neodvozujte ji pouze z metadat changesetu.
3. Určete vlastníka logů, dobu uchování a pravidla rotace a exportu. Před sdílením odstraňte nepotřebné cesty, účty a argumenty příkazů; zachovejte omezeně přístupný originál podle interních pravidel. Lokálním souborům nepřisuzujte odolnost proti úpravám bez samostatného zajištění.

## Kontinuita se 7.3.3

**Zachováno:** oddělení příkazových logů od historie změn a protokolování přístupů démona. Důkaz: shodné manuály `bk-cmdlog.1`, `bk-bkd.1` a zdroje `src/cmdlog.c`, `src/bkd.c` mezi `7.3.3-source@0524ffb` a `master@a53249c`.

**Neověřeno za běhu:** `src/trigger.c` se změnil, ačkoli manuál triggerů zůstal shodný. Ověřte zachycení startu, konce a chyb triggeru na dané verzi. Oddělený sběr, retence a ochrana logů jsou doporučení pro nasazení, nikoli nová vlastnost BitKeeperu.
