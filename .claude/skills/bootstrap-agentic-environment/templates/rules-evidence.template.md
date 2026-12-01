---
paths:
  - "PROJECT.md"
  - "SPEC.md"
  - "TASKS.md"
  - "DECISIONS.md"
  - "IDEAS.md"
  - "LOGS.md"
---
# Provozní řád – evidence, schválení a důkazy

Část provozního řádu [`AGENTS.md`](../../AGENTS.md): jeho sekce 4.3, 4.4, 5,
6.2, 6.3 a náležitosti důkazu ze sekce 8, se zachovaným číslováním. Platí pro
čtení a zápis záznamů v `PROJECT.md`, `SPEC.md`, `TASKS.md`, `DECISIONS.md`,
`IDEAS.md` a pro log `LOGS.md`. Neměň bez zaznamenaného rozhodnutí v `DECISIONS.md`.

## 4.3 Záznam schválení

Každé schválení má záznam v `DECISIONS.md` (formát viz tamtéž) s:

- předmětem a přesným rozsahem,
- identifikací schválené revize (commit, nebo explicitní revize dokumentu),
- schvalující osobou/rolí a datem,
- podmínkami, výjimkami a odkazem na nahrazované schválení.

Neukládej celý chat ani nepotřebné osobní údaje.

## 4.4 Změna schváleného obsahu

Před věcnou změnou:

1. Posuď dopad na požadavky, rozhodnutí, rozhraní, úkoly, testy, náklady
   a dosavadní důkazy.
2. Zapiš dotčené odkazy.
3. Urči, co lze provést v rámci delegace a co potřebuje nové schválení.
4. Věcná změna zneplatňuje původní schválení **pouze pro dotčenou část**;
   historický záznam zachovej.
5. Oprava překlepu bez změny významu nové schválení nevyžaduje.
   Při nejistotě se zeptej.

Nový nápad není automaticky požadavek ani úkol → `IDEAS.md`.

## 5.1 Prefixy ID

| Prefix | Záznam | Dokument |
| --- | --- | --- |
| `FR-001` | Funkční požadavek | `SPEC.md` |
| `NFR-001` | Nefunkční požadavek | `SPEC.md` |
| `CON-001` | Závazné omezení | `SPEC.md` |
| `AC-001` | Akceptační kritérium | `SPEC.md` |
| `T-001` | Úkol | `TASKS.md` |
| `DEC-001` | Rozhodnutí / schválení | `DECISIONS.md` |
| `Q-001` | Otevřená otázka | `PROJECT.md` |
| `IDEA-001` | Nápad | `IDEAS.md` |

Pravidla:

- Nové ID = nejvyšší existující + 1 (pouze při serializovaném přidělování
  jedním koordinátorem).
- ID nepřečíslovávej, nepoužívej znovu, neměň při přejmenování.
- Nadpis záznamu obsahuje **pouze ID** (`## T-001`); lidský název je v poli
  `Název` pod ním. Kotva je pak stabilní: `TASKS.md#t-001`.
- Vzory v code blocích nebo v sekci „Vzor“ **nejsou záznamy** a nevyčerpávají ID.
- Číslo má nejméně tři číslice; po `999` následuje `1000`, nuly se nedoplňují.
- ID v textu vypisuj jednotlivě, nepiš rozsahy (`T-001 až T-003`); rozsah
  skryje ID před hledáním i kontrolou.
- Záznam obsahuje jen pole ze vzoru svého dokumentu, ve stejném pořadí;
  volitelná pole lze vynechat. Pokračování hodnoty odsaď alespoň dvěma
  mezerami, volný text mimo pole do záznamu nepiš.

## 5.2 Stavy

| Typ | Stavy |
| --- | --- |
| Požadavek, AC | `navrh` → `ke-schvaleni` → `schvaleno` / `zamitnuto`; později `nahrazeno` |
| Rozhodnutí | `navrh` → `ke-schvaleni` → `prijato` / `zamitnuto`; později `nahrazeno` |
| Úkol | `nezahajeno` → `pripraveno` → `rozpracovano` → `k-overeni` → `dokonceno`; kdykoli `blokovano`, `zruseno` |
| Otázka | `otevreno` → `vyreseno` / `odlozeno` |
| Nápad | `k-posouzeni` → `k-rozhodnuti` → `v-task` / `odlozeno` / `zamitnuto` |

Doplňující pravidla:

- Pole `Stav` obsahuje **jediný slug** z tabulky, bez data, odkazu
  a komentáře. Odkaz na schválení patří do pole `Schválení`, důvod do
  ostatních polí (`Poznámky`, `Výsledek`).
- `schvaleno` / `prijato` musí odkazovat na konkrétní `DEC-*` se záznamem schválení.
- `pripraveno` vyžaduje: jasný rozsah, závislosti ve stavu `dokonceno` nebo
  `k-overeni`, potřebná schválení, realizovatelný způsob ověření. Čekání na
  akceptaci neblokuje navazující práci (přednost má rychlost); vrátí-li člověk
  závislost k dopracování, posoudí se dopad na navazující úkoly.
- `k-overeni` → `dokonceno` jen po výslovném rozhodnutí člověka zapsaném jako
  `DEC-*` typu `produktova-akceptace` (`/accept-task`); vrácení k dopracování
  → `pripraveno` s důvodem v `Poznámky`.
- `blokovano` má důvod a podmínku odblokování. `zruseno` zachová důvod a vazby.
- `odlozeno` u otázky neruší její blokující dopad.
- `v-task` znamená převedení, ne dokončení; důkazy patří do `TASKS.md`.
- Pořadí v souboru není závislost.

## 5.3 Vazby

- Každé `AC-*` schváleného **aktivního** přírůstku je pokryto alespoň jedním
  `T-*`. Budoucí požadavky mimo aktivní přírůstek úkoly mít nemusí.
- Implementační úkol odkazuje na `AC-*`. Průzkum, příprava toolchainu,
  procesní práce a malá změna mimo přírůstek (`/plan-increment`, část C)
  odkazují na `DEC-*`, které je schválilo.
- Nahrazující záznam odkazuje na nahrazovaný a naopak.
- Nápad ve stavu `v-task` a úkol z něj vzniklý se odkazují navzájem v poli
  `Vazby`.
- Pokrytí není splnění.

## 5.4 Kontrola evidence a log stavů

Příkazy spouštěj z kořene projektu (Windows PowerShell 5.1, bez instalace;
fungují v nástroji Bash i PowerShell):

| Kdy | Příkaz |
| --- | --- |
| Po každé změně záznamů nebo odkazů | `powershell.exe -NoProfile -File .claude/scripts/check-docs.ps1` |
| Přehled stavů, pokrytí AC, další volná ID | `powershell.exe -NoProfile -File .claude/scripts/check-docs.ps1 -Overview` |
| Po změně `check-docs.ps1` | `powershell.exe -NoProfile -File .claude/scripts/test-check-docs.ps1` |
| Po změně hooku nebo `.claude/settings.json` | `powershell.exe -NoProfile -File .claude/scripts/test-status-log.ps1` |

- Kontrola pouze čte. Ověřuje formát a pole záznamů, povolené stavy,
  jedinečnost a existenci ID, vazby podle 5.2 a 5.3, fázi, lokální odkazy
  a kotvy, frontmatter skills a částí řádu. Musí skončit řádkem `PASS`. Při
  `FAIL` oprav každý vypsaný problém a spusť ji znovu. `WARN` (např. schválené
  AC bez úkolu) neblokuje, ale v aktivním přírůstku jej vyřeš.
- Kontrola ověřuje formu a vazby, ne věcnou správnost ani splnění AC.
  Úspěch nehlas bez skutečného výstupu příkazu.
- `LOGS.md` zapisuje **pouze hook** (`.claude/scripts/log-status.ps1`) při
  událostech Claude Code `SessionStart`, `PostToolUse` a `Stop`. Ručně do
  něj nepiš. Autoritativní stav zůstává v záznamech; log není důkaz ani
  souhlas.
- Hook nesleduje soubory: více mezikroků mezi událostmi splyne, nové
  a odebrané záznamy se nelogují. Chyba hooku je neblokující; oprav vadný
  záznam nebo obnov chybějící soubor.
- Lokální snapshot `.local/status-log/state.json` (mimo git) při chybě
  nemaž; nejprve zjisti příčinu. Skripty, hook a `.claude/settings.json`
  měň jen na základě `DEC-*`.

## 6.2 Přerušení a předání

Zapiš do existujících evidencí (nic nového nezakládej):

- `TASKS.md` – stav a důkazy aktuálního úkolu,
- `SPEC.md` / `DECISIONS.md` – změněné požadavky nebo rozhodnutí,
- `PROJECT.md` – odkaz na aktivní práci, poslední bod pokračování,
  neověřené změny, další bezpečný krok.

## 6.3 Obnova

Porovnej záznam se skutečným worktree a dostupností důkazů. Stav `dokonceno`
nenastavuj jen podle předchozího shrnutí.

## 8. Náležitosti důkazu a výjimky

Důkaz v `TASKS.md` uvádí:

1. Co a proti jakému AC/podmínce se ověřovalo.
2. Jakou revizi nebo stav worktree pokrývá.
3. Použitý postup/příkaz a skutečný výsledek.
4. Prostředí a omezení opakovatelnosti.
5. Neprovedené kontroly, chyby, známé odchylky.

Výjimka musí mít rozsah, důvod, schvalujícího a záznam zbytkového rizika nebo
navazujícího úkolu. Neověřené AC zůstává neověřené, i když člověk přijal
vydání s tímto omezením.
