# DOC-63: Checkout režimy a pracovní soubory

Pracovní soubor je zobrazení nějakého stavu historie a místo pro místní editaci. To, že po záznamu není v adresáři, samo o sobě neznamená ztrátu uložené revize. Zjistěte účinný režim příkazem `bk config -v`, také `BAM_checkout`, pokud jsou relevantní binární data.

| Režim | Co popisuje dokumentace |
| --- | --- |
| `get` | Po záznamu získat pracovní soubor jen pro čtení. |
| `edit` | Po záznamu ponechat nebo znovu získat soubor v režimu editace se zámkem. |
| `last` | Zachovat předchozí stav souboru; pro nový klon se podle manuálu chová jako `none`. |
| `none` | Po záznamu pracovní soubor odstranit, historii ponechat. |

[`bk get`](../../man/man1/bk-get.1) ve výchozím režimu získá soubor jen pro čtení; `bk checkout` použije konfiguraci. [`bk edit`](../../man/man1/bk-edit.1) není ekvivalent `chmod +w`: připravuje řízenou editaci a zohledňuje expanzi klíčových slov. `bk get -p SOUBOR` umožňuje porovnat uložený obsah bez nutnosti vytvořit pracovní soubor. Při klonování může [`--checkout`](../../man/man1/bk-clone.1) ovlivnit i další práci v cílovém klonu, protože volba může zůstat uložená.

V testovacím klonu vyzkoušejte pro každý potřebný režim čtení, zahájení editace, záznam delty a stav po něm. Sledujte přítomnost souboru i možnost zápisu; ověřte, že záznam zůstal čitelný z historie. Pro binární soubory opakujte s vlastní BAM konfigurací a odpovídajícím runtime.

## Kontinuita s 7.3.3

- **Zachováno:** [historická konfigurační stránka](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/man/man1/bk-config-etc.1), stránky `get`, `edit`, `delta` a zdroj klonování mají proti `a53249c9` shodný obsah. Režim pracovního souboru zůstává odlišný od existence uložené revize.
- **Neověřeno za běhu:** `src/proj.c` se liší. Manuál konfigurace uvádí výchozí režim pro nenastavený klíč, zatímco `delta` mluví o výchozím nastavení nového repozitáře. Není to doklad regrese; ověřte účinný klíč u čerstvého i převzatého repozitáře, místo tvrzení o jednom univerzálním výchozím režimu.
