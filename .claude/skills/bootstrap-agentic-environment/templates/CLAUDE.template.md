# CLAUDE.md – adaptér projektu {{PROJECT_NAME}} pro Claude Code

Tento soubor neobsahuje pravidla, stav ani požadavky projektu. Jediným
zdrojem pravidel je provozní řád, který se sem načítá importem:

@AGENTS.md

## Claude Code v tomto projektu

Následující body pouze mapují funkce Claude Code na provozní řád výše.
Při rozporu platí `AGENTS.md`.

- **Vstupní body** (sekce 10) jsou skills v `.claude/skills/`:
  `/discover-project`, `/plan-increment`, `/work-task T-xxx`,
  `/accept-task T-xxx`. Mají
  `disable-model-invocation: true`, spouští je tedy člověk.
- **Oprávnění:** `.claude/settings.json` technicky vynucuje jen část hranic
  ze sekce 4.1 (dotaz před commitem, pushem, větví, PR a zahozením změn;
  zákaz čtení `.env` a `secrets.*`) a předschvaluje čtyři příkazy kontrol ze
  sekce 5.4 části `.claude/rules/evidence.md`. Není to úplný výčet ani
  sandbox. Potvrzení dotazu na oprávnění ani uložené pravidlo `allow`
  nenahrazuje souhlas a jeho záznam podle sekcí 4.2 a 4.3.
- **Hooks** (sekce 9): `.claude/settings.json` spouští
  `.claude/scripts/log-status.ps1` při `SessionStart`, `PostToolUse` a `Stop`
  a zapisuje změny pole `Stav` do `LOGS.md`. Vyžaduje Windows PowerShell;
  stav ověříš příkazem `/hooks`.
- **Paměť a plány:** auto memory, plan mode a interní seznam úkolů Claude
  Code nejsou evidence. Stav, požadavky, úkoly a rozhodnutí patří jen do
  dokumentů podle sekce 2.
- **Subagenti** (nástroj Agent) se řídí sekcí 7 včetně předávacího protokolu.
