# DOC-50 — Návrh správy MINIXu v BitKeeperu

Toto je postup pro pilotní migraci, nikoli popis aktuálního nasazení nebo pokyn převést hlavní repozitář. Původní Git checkout, jeho historie a stávající CI zůstávají zdrojem pravdy po celou dobu pilotu.

## Rozhraní komponent

| Navržená komponenta | Co do ní patří | Kontrakt s ostatními |
| --- | --- | --- |
| `kernel` | Mikrojádro a těsně svázané hlavičky IPC/ABI. | Kompatibilita služeb s jádrem; změna ABI vyžaduje společnou kvalifikaci. |
| `services` | Systémové služby a ovladače spravované odděleně od jádra tam, kde to build dovolí. | Jednotlivé služby se musí dát spustit a obnovit bez změny rozhraní celého systému. |
| `userland` | Importovaný uživatelský prostor a navazující úpravy. | Původ importu, ABI a kompatibilní toolchain jsou zaznamenané. |
| `boot-release` | Zavaděče, instalátor, recepty sestavení a tvorby obrazů. | Odebírá přesně definované výstupy komponent; volba BIOS/UEFI není náhrada identifikace obrazu. |
| `qa` | Automatické scénáře QEMU, kontrolní data a dokumentace hardwarové kvalifikace. | Testuje přesně sestavené artefakty; neukládá soukromé diagnostické výpisy ani velké výstupy do historie. |

Začněte s méně komponentami, pokud dnešní build nebo příčné změny vyžadují společný strom. Dělení nesmí roztrhnout IPC/ABI, životní cyklus služeb, ani zpomalit vydávání tím, že se stejná verze musí ručně synchronizovat na více místech.

## Pilot na jedné reprodukovatelné revizi

1. Vyberte jeden přesný Git commit se známými výsledky. Zaznamenejte jeho identifikátor, toolchain, vstupy, strukturu stromu a stav testů. Převod kopie obsahu nepovažujte za migraci celé historie; ta vyžaduje vlastní validační úlohu.
2. V oddělené laboratoři vytvořte produkt s minimem obsahu: souhrnný build, dokumentaci hranic, seznam komponent a pravidla vydávání. Pilot přijímá změny pouze v izolované kopii.
3. Definujte aliasy například `CORE` pro práci na jádře a službách a `RELEASE` pro všechny vyžadované komponenty. Jména jsou příklad; profil RELEASE musí jít sestavit a otestovat z čerstvého klonu, bez předem připravených adresářů.
4. U každého vydávacího kandidáta uložte produktový changeset, přesné revize komponent, skutečný výběr aliasu, verzi nástrojů a kontrolní součty výsledných obrazů. CI musí opakovat výběr ze stejného produktu.
5. Oddělte test startu BIOS/UEFI, instalaci z USB na SATA, start bez média a přeinstalace od rozšířených provozních testů. Výsledek ve VM není výsledek na fyzickém stroji. Nevydávejte neotestovaný profil jen proto, že jiná kombinace prošla.

Převod rozšířte až po srovnání Git sestavení a izolovaného BitKeeper sestavení téhož vybraného obsahu. Je-li determinismus doložený, porovnejte také obrazy nebo jejich relevantní rozbalené soubory. Teprve poté rozhodněte o migraci historie a produkčním přístupu. Git ponechte jako ověřený bod návratu.

## Kontinuita oproti 7.3.3

**Zachovaná idea:** [původní README.nested](https://github.com/lukascernohorsky/bitkeeper/blob/0524ffb3f6f15ae8d3922b28da581f334475fe61/README.nested) doporučuje malý produkt a oddělené komponenty a používá právě sestavení unixové distribuce jako příklad. [Současná poznámka](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/README.nested) objasňuje historický kontext a tento princip zachovává. Manuály [clone](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-clone.1) a [here](https://github.com/lukascernohorsky/bitkeeper/blob/a53249c945e8eaef36de2e6226aea58e9b6fb6b5/man/man1/bk-here.1) jsou oproti 7.3.3 obsahově shodné; odpovídající samotné soubory `src/clone.c` a `src/here.c` jsou také shodné. **Neověřeno:** navržené členění MINIXu, praktická migrace a výsledná kompatibilita jeho sestavení.
