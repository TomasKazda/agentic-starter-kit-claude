<!-- agentic-starter-kit -->
# Agentic Starter Kit (Claude Code)

Technologicky neutrální sada šablon a skills pro vývoj aplikace agenty ve
spolupráci s člověkem, připravená pro **Claude Code** (VS Code rozšíření
i CLI). Obsahuje **systém práce** – provozní řád, evidenci, životní cyklus,
vstupní postupy, automatickou kontrolu evidence a log změn stavů. Neobsahuje
specifikaci ani implementaci žádné aplikace.

## Obsah

```text
CLAUDE.md, README.md                      # dokumentace kitu (bootstrap je nahradí šablonami)
.claude/skills/
  bootstrap-agentic-environment/          # /bootstrap-agentic-environment – založení prostředí
    SKILL.md
    templates/
      AGENTS.template.md                  # jádro provozního řádu (< 200 řádků, načítá se vždy)
      rules-evidence.template.md          # → .claude/rules/evidence.md: evidence, schválení, důkazy, kontrola a log
      rules-discovery.template.md         # → .claude/rules/discovery.md: vedení discovery
      CLAUDE.template.md                  # adaptér pro Claude Code: import @AGENTS.md
      README.template.md                  # README cílového projektu
      PROJECT.template.md                 # fáze, bod pokračování, otázky Q-*
      SPEC.template.md                    # požadavky FR/NFR, omezení CON, kritéria AC
      TASKS.template.md                   # úkoly T-* a důkazy
      DECISIONS.template.md               # rozhodnutí DEC-* a schválení
      IDEAS.template.md                   # nápady IDEA-*
      LOGS.template.md                    # log změn stavů (zapisuje jen hook)
      settings.template.json              # → .claude/settings.json: hooks, ask/deny, předschválené kontroly
      gitignore.template                  # řádky doplněné do .gitignore
    scripts/                              # → .claude/scripts/
      check-docs.ps1                      # kontrola evidence (jen čte)
      log-status.ps1                      # hook: změny pole Stav → LOGS.md
      test-check-docs.ps1, test-status-log.ps1   # testy skriptů nad syntetickými daty
  discover-project/SKILL.md               # /discover-project – discovery → SPEC.md
  plan-increment/SKILL.md                 # /plan-increment – návrh řešení + úkoly; malý úkol mimo přírůstek
  work-task/SKILL.md                      # /work-task T-xxx – realizace jednoho úkolu
  accept-task/SKILL.md                    # /accept-task T-xxx | prirustek – akceptace člověkem
  migrate-copilot-to-claude-code/SKILL.md # převod projektu z GitHub Copilot
```

Skills jsou anglicky (přesnější instrukce pro model), šablony a komunikace
s člověkem česky. Identifikátory a stavy jsou ASCII slugy. Šablony mají
příponu `.template.md`, aby je Claude Code nenačetl jako instrukce.

## Jak to funguje v Claude Code

- `CLAUDE.md` v kořeni projektu se načítá automaticky a importuje
  `AGENTS.md` – jádro řádu. Části řádu v `.claude/rules/` se načtou samy,
  když agent čte nebo upravuje soubory evidence (hlavička `paths`).
- Vstupní postupy jsou skills s `disable-model-invocation: true` – spouští je
  člověk:

  | Skill | Fáze, kterou nastavuje | Výstup |
  | --- | --- | --- |
  | `/discover-project` | `discovery` | `FR/NFR/CON/AC` + schválení rozsahu (`DEC-*`) |
  | `/plan-increment` | `navrh-reseni` → `planovani-prirustku` | technická `DEC-*`, úkoly `T-*`; část C: jeden malý úkol bez změny fáze |
  | `/work-task T-xxx` | `realizace` | změna + důkaz; `k-overeni`, nebo `dokonceno` |
  | `/accept-task …` | `akceptace-prirustku` (u přírůstku) | `DEC-*` typu `produktova-akceptace`, `k-overeni` → `dokonceno` / vrácení |

  Úkol čekající na akceptaci (`k-overeni`) neblokuje navazující úkoly.
- **Kontrola evidence** (`check-docs.ps1`) ověřuje formát a pole záznamů,
  povolené stavy, existenci a jedinečnost ID, vazby (schválení → `DEC-*`,
  závislosti úkolů, nápad ↔ úkol, nahrazování rozhodnutí), fázi, lokální
  odkazy a kotvy a frontmatter skills. `-Overview` vypíše stavy, pokrytí AC
  úkoly a další volná ID. Agent ji spouští po každé změně evidence.
- **Log stavů**: hook při `SessionStart`, `PostToolUse` a `Stop` porovná pole
  `Stav` všech záznamů se snapshotem v `.local/status-log/` a každou změnu
  připíše do `LOGS.md` (UTC, starý → nový stav). Je odolný vůči přerušení
  a souběhu; chyba je neblokující.
- `settings.json` předschvaluje čtyři příkazy kontrol, vyžaduje dotaz před
  commitem, pushem, větví, PR a zahozením změn a zakazuje čtení `.env`
  a `secrets.*`.

**Požadavek:** automatizace používá Windows PowerShell 5.1 (součást Windows,
nic se neinstaluje). Na Linuxu/macOS se soubory zkopírují, ale hook a kontroly
nepoběží.

## Použití

### A. Nový projekt v tomto repozitáři

1. Zkopíruj nebo naklonuj kit jako základ projektu a otevři ho v Claude Code.
2. Spusť `/bootstrap-agentic-environment . cs write`.
3. Agent zkopíruje šablony a skripty, doplní placeholdery, nahradí tento
   README a `CLAUDE.md` šablonami, spustí kontroly a nastaví fázi
   `pripraveno-ke-specifikaci`.
4. Otevři novou session (hooks se načtou až v ní), ověř `/hooks` a pokračuj
   příkazem `/discover-project`.

### B. Existující repozitář

1. Zkopíruj adresář `.claude/skills/` do cílového repozitáře (nebo spusť
   Claude Code s `--add-dir <kit>`).
2. Spusť `/bootstrap-agentic-environment` (výchozí režim `propose` ukáže,
   co by vzniklo; přidej `write` pro zápis).
3. Existující dokumenty ani `.claude/settings.json` bootstrap nepřepisuje –
   navrhne jen chybějící části a sloučení nastavení. Nálezy kontroly evidence
   v existujících záznamech předloží jako návrh, záznamy sám neupravuje.
4. Projekt na GitHub Copilot převeď nejdřív `/migrate-copilot-to-claude-code`.

### C. Jiný nástroj než Claude Code

Předej agentovi tělo `bootstrap-agentic-environment/SKILL.md` jako zadání.
Vstupní postupy skončí v `docs/workflows/`, `CLAUDE.md` ani
`.claude/settings.json` nevzniknou; kontrolu a log stavů spouštěj ručně.

## Placeholdery v šablonách

| Token | Nahrazuje se |
| --- | --- |
| `{{PROJECT_NAME}}` | název projektu |
| `{{LANGUAGE}}` | jazyk dokumentace (česky, např. `čeština`) |
| `{{APPROVER}}` | osoba/role, která schvaluje |
| `{{DATE}}` | datum bootstrapu `RRRR-MM-DD` |

Skripty a `settings.template.json` se kopírují beze změny.

## Údržba

- Pravidlo procesu měň v `AGENTS.template.md` nebo v části řádu
  (`rules-*.template.md`), ne ve skills. Jádro drž pod 200 řádky.
- Formát záznamu měň v příslušné šabloně **a zároveň** v tabulce `$registers`
  v `check-docs.ps1` (pole, pořadí, povinnost, stavy); jinak kontrola začne
  hlásit chyby. Nové stavy doplň i do sekce 5.2 v `rules-evidence.template.md`.
- Skripty drž čistě ASCII (Windows PowerShell 5.1 čte soubory bez BOM jako
  ANSI); české texty ve fixtures piš jako `\uXXXX`.
- Po každé změně skriptů spusť z kořene kitu oba testy:

  ```powershell
  powershell.exe -NoProfile -File .claude/skills/bootstrap-agentic-environment/scripts/test-check-docs.ps1
  powershell.exe -NoProfile -File .claude/skills/bootstrap-agentic-environment/scripts/test-status-log.ps1
  ```

  Test hooku v kitu ověřuje `templates/settings.template.json`, v projektu
  `.claude/settings.json`.
- Skills drž krátké; odkazují na sekce řádu a neopisují je.
