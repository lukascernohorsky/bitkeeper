# Plán údržby dokumentace BitKeeperu

Původní návrh DOC-01 až DOC-80 vznikl 19.–20. 12. 2026. Aktuální přiřazení všech témat k souborům je v [rozcestníku](README.md); není nutné kopírovat obsah existujících příruček. Historická výchozí revize `7.3.3-source` a podklady z 20. 12. 2026 zůstávají doloženy v [registru zdrojů](BITKEEPER-DOCUMENTATION-SOURCES.md). Pro novou změnu používejte konkrétní SHA.

## Priorita následné práce

| Priorita | Oblast | Akceptační kritérium |
| --- | --- | --- |
| P0 | Instalace, bezpečnost, integrita, obnova, kompatibilita, balení a vydání | Přesná syntaxe; izolovaný test na odpovídajícím OS, bezpečná práce s daty, evidence závislostí a kontrolní součty. |
| P1 | Práce s historií, komponenty, server, GUI, vývoj a CI | Aktualizace příručky společně s dotčeným manuálem, zdrojem a testem; ověřené příklady a odkazy. |
| P2 | Integrace, benchmarky, rozšiřování podpory | Odlišit návrhy od implementace; zveřejnit skutečná měření a samostatná ověření. |

## D82 – revize manuálů a kontrola dokumentace

Podrobnosti, zjištění, zdrojové soubory a způsob opakování kontroly jsou uvedeny v [protokolu D82](DOC-82-MANUAL-AUDIT.md). Statickou kontrolu lze spustit příkazem `tclsh scripts/check-documentation.tcl` z kořene repozitáře. Kontrola generované nápovědy je volitelná a následuje po standardním sestavení.

## Kontrolní seznam revize

- [ ] Uvést commit, cílový OS/architekturu a rozsah kontroly.
- [ ] Ověřit příkaz, volby a návratový kód proti manuálu a případně implementaci.
- [ ] Ukázky ověřovat na izolované kopii, nikoli na produkční historii.
- [ ] Při změně manuálů ověřit vygenerovanou nápovědu.
- [ ] Prověřit interní odkazy a odstranit duplicitní či protichůdné návody.
- [ ] Odlišit statickou revizi, skutečný runtime test, preview, plán a historický podklad.
- [ ] Pro nové výsledky uvést skutečný CI run a přesný testovaný SHA.
- [ ] Při distribuci prověřit licenční oznámení, metadata, podpis a schválení publikace.

Referenční kvalifikace k 21. 12. 2026: [PR #207](https://github.com/lukascernohorsky/bitkeeper/pull/207), commit [`57904f16f162a0f6e83ceea7ae18d4e1fe6c76e1`](https://github.com/lukascernohorsky/bitkeeper/commit/57904f16f162a0f6e83ceea7ae18d4e1fe6c76e1); 11 workflow / 64 úloh prošlo. Neznamená automatickou certifikaci všech příkladů, produkční podpis ani vydání. Pro OBS a další distribuční služby je autoritativní [návod správce balíčků](../../packaging/build-services.md); napojení a publikace zůstávají samostatným krokem.

Původní rozsáhlý plán je dostupný v historii [PR #140](https://github.com/lukascernohorsky/bitkeeper/pull/140).
