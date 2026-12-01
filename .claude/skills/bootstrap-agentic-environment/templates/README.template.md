# {{PROJECT_NAME}}

Projekt vyvíjený agenty ve spolupráci s člověkem podle provozního řádu
v [`AGENTS.md`](AGENTS.md).

> Aktuální stav, fázi a bod pokračování najdeš vždy v [`PROJECT.md`](PROJECT.md).
> Tento soubor stav nekopíruje.

## Mapa dokumentace

| Dokument | Účel |
| --- | --- |
| [`AGENTS.md`](AGENTS.md) | Provozní řád: proces, autonomie, schvalování, evidence, definice hotovo. |
| [`CLAUDE.md`](CLAUDE.md) | Napojení provozního řádu na Claude Code; pravidla neobsahuje. |
| [`.claude/rules/`](.claude/rules/) | Části provozního řádu načítané podle potřeby (evidence a schválení, vedení discovery). |
| [`PROJECT.md`](PROJECT.md) | Aktuální fáze, aktivní přírůstek, otevřené otázky, bod pokračování. |
| [`SPEC.md`](SPEC.md) | Účel, rozsah, požadavky, omezení, akceptační kritéria. |
| [`TASKS.md`](TASKS.md) | Úkoly, závislosti, stav, ověření, důkazy. |
| [`DECISIONS.md`](DECISIONS.md) | Rozhodnutí, důvody, záznamy schválení. |
| [`IDEAS.md`](IDEAS.md) | Nápady, které dosud nejsou požadavkem ani úkolem. |
| [`LOGS.md`](LOGS.md) | Automatický log změn stavů záznamů; zapisuje jen hook. |
| [`.claude/scripts/`](.claude/scripts/) | Kontrola evidence, hook logu stavů a jejich testy. |

## Jak začít

Projekt je po bootstrapu ve fázi `pripraveno-ke-specifikaci`. Specifikace
aplikace zatím neexistuje – vzniká v discovery, které **zahajuje člověk**.

### V Claude Code

1. Spusť `claude` v kořeni projektu (terminál nebo rozšíření Claude Code
   pro VS Code). Provozní řád se načte přes [`CLAUDE.md`](CLAUDE.md).
2. Spusť `/discover-project`.
3. Postupuj podle otázek agenta; rozsah ke schválení ti předloží explicitně.

Další vstupní body:

| Příkaz | Použij když |
| --- | --- |
| `/discover-project` | Zahajuješ nebo obnovuješ specifikaci. |
| `/plan-increment` | Máš schválený rozsah a chceš návrh řešení a úkoly. |
| `/plan-increment úkol: …` | Chceš malou změnu mimo přírůstek (např. opravu chyby). |
| `/work-task T-xxx` | Chceš realizovat konkrétní úkol. |
| `/accept-task T-xxx` | Úkol čeká na tvou akceptaci, nebo chceš akceptovat přírůstek (`prirustek`). |

### V jiném nástroji

Otevři odpovídající soubor `.claude/skills/<název-postupu>/SKILL.md`, zkopíruj
jeho tělo (část pod frontmatterem) jako zadání agentovi a připoj pokyn, aby
nejprve načetl `AGENTS.md` a `PROJECT.md`.

## Kontroly a log stavů

Vyžadují Windows PowerShell 5.1 (součást Windows), nic se neinstaluje.
Spouštěj z kořene projektu:

```powershell
powershell.exe -NoProfile -File .claude/scripts/check-docs.ps1            # kontrola evidence
powershell.exe -NoProfile -File .claude/scripts/check-docs.ps1 -Overview  # přehled stavů a další volná ID
powershell.exe -NoProfile -File .claude/scripts/test-check-docs.ps1       # test kontroly
powershell.exe -NoProfile -File .claude/scripts/test-status-log.ps1       # test hooku
```

- Kontrola pouze čte a končí `PASS`, nebo `FAIL` se seznamem problémů.
  Ověřuje formu a vazby záznamů, ne věcnou správnost ani splnění AC.
- Hook v [`.claude/settings.json`](.claude/settings.json) zapisuje každou
  pozorovanou změnu pole `Stav` do [`LOGS.md`](LOGS.md). První běh jen uloží
  výchozí stav do `.local/status-log/` (mimo git). Funguje jen ve Windows;
  v nové session ověř `/hooks` (složka musí být důvěryhodná).
- Pravidla pro agenta: [`.claude/rules/evidence.md`](.claude/rules/evidence.md),
  sekce 5.4.

## Co tu (zatím) není

Instalace, spouštění, CI, licence a architektura aplikace budou doplněny až
po příslušných rozhodnutích v `DECISIONS.md`. Nehledej je zde dříve.
