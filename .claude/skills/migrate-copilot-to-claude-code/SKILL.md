---
name: migrate-copilot-to-claude-code
description: 'Převede agentní prostředí projektu z GitHub Copilot na Claude Code: inventura, plán, přesun instrukcí, skills a oprávnění, zápis do evidence, statické ověření. Nemění aplikaci, necommituje.'
disable-model-invocation: true
argument-hint: 'Režim: navrh | zapis (výchozí: navrh). Volitelně poznámky k projektu.'
---
# Převod projektu z GitHub Copilot na Claude Code

Převádíš **pracovní prostředí agenta**, ne aplikaci. Výsledek musí fungovat
v nové session Claude Code bez tohoto dokumentu a bez tohoto chatu.

Zadané argumenty (mohou být prázdné): $ARGUMENTS

Použití v jiném projektu (pro člověka):

- zkopíruj složku tohoto skillu do `~/.claude/skills/` (na Windows
  `%USERPROFILE%\.claude\skills\`) a v cílovém projektu spusť
  `/migrate-copilot-to-claude-code`, nebo
- spusť Claude Code v cílovém projektu s `--add-dir <repozitář s tímto skillem>`,
  nebo
- vlož tělo tohoto souboru jako zadání.

Fakta o Claude Code v tomto dokumentu byla ověřena proti dokumentaci
`https://code.claude.com/docs/en/` pro verzi 2.1.330 (2026-11-30); načítání
částí řádu podle `paths` (4.9, Příloha C) navíc testem na verzi 2.1.332.
Liší-li se
`claude --version` výrazně, nebo narazíš na artefakt, který první migrace
neobsahovala (označeno „ověř“), otevři příslušnou stránku dokumentace
(`memory`, `skills`, `permissions`, `settings`, `sub-agents`, `mcp`, `hooks`)
dřív, než formát zapíšeš.

## Zásady

1. **Pravidla projektu mají přednost.** Má-li projekt provozní řád
   (`AGENTS.md`, `CONTRIBUTING.md`, …), řiď se jím včetně pravidel pro
   schvalování, evidenci a zakázané operace. Tento dokument je nenahrazuje.
2. **Jedna skutečnost = jedno místo.** Pravidla nekopíruj do `CLAUDE.md`;
   importuj je.
3. **Historii nepřepisuj.** Staré záznamy rozhodnutí, úkolů a auditů, které
   zmiňují Copilot nebo `.github/…`, zůstávají beze změny. Nahrazuj novým
   záznamem a propoj oba směry.
4. **Bez vedlejších operací.** Bez výslovného souhlasu žádný `git add`,
   `git mv`, commit, push, instalace, spuštění služeb ani mazání
   neprázdných složek. Přesuny dělej v souborovém systému; git přejmenování
   rozpozná při commitu.
5. **Žádná tajemství.** Nečti a nevypisuj soubory s přihlašovacími údaji
   (`.env`, `secrets.*`, tokeny v konfiguraci MCP). Zjišťuj jen jejich
   existenci.
6. **Oprávnění jen zpřísňuj.** Do sdíleného nastavení zapisuj `ask` a `deny`.
   Pravidla `allow` navrhni člověku, nezapisuj je sám.
7. **Nic si nedomýšlej.** Neznámý artefakt nepřeváděj odhadem – popiš ho
   a zeptej se.

## Krok 0 – Režim

- `navrh` (výchozí): proveď kroky 1–3, předlož plán a **zastav se**.
- `zapis`: člověk už souhlasil s převodem; po kroku 3 pokračuj, ale i tak se
  zastav u všeho, co zásady nebo pravidla projektu vyžadují schválit zvlášť.

Komunikuj jazykem projektu (podle jeho pravidel, jinak jazykem člověka).

## Krok 1 – Inventura (jen čtení)

Zjisti a zapiš si skutečný stav, nic neměň:

| Co | Kde hledat |
| --- | --- |
| Pravidla projektu | `AGENTS.md`, `.github/copilot-instructions.md`, `README.md`, `CONTRIBUTING.md` |
| Instrukce podle cest | `.github/instructions/*.instructions.md` (pole `applyTo`) |
| Znovupoužitelné prompty | `.github/prompts/*.prompt.md` |
| Skills | `.github/skills/*/SKILL.md` |
| Vlastní agenti, chat módy | `.github/agents/*.agent.md`, `.github/chatmodes/*.chatmode.md` |
| Šablony a jiné soubory, na které se odkazují prompty/skills | např. `.github/templates/` |
| MCP servery | `.vscode/mcp.json`, klíč `mcp` ve `.vscode/settings.json` |
| Hooks a cloudový agent | `.github/hooks/`, `.github/workflows/copilot-setup-steps.yml` |
| Nastavení editoru | klíče `github.copilot.*` a `chat.*` ve `.vscode/settings.json` |
| Textové zmínky | hledání `copilot`, `Copilot Chat`, `.github/(skills\|prompts\|instructions\|agents\|chatmodes\|templates)`, `.prompt.md`, `chatmode` ve všech `*.md` a konfiguraci |
| Už existující Claude Code | `CLAUDE.md`, `CLAUDE.local.md`, `.claude/`, `.mcp.json` v projektu i v nadřazených složkách |
| Rozsah pravidel | počet řádků řádu a `CLAUDE.md`; zda je řád už rozdělen do `.claude/rules/` |
| Stav gitu | větev, necommitnuté a nesledované změny, co ignoruje `.gitignore` |
| Evidence projektu | soubory rozhodnutí, úkolů a stavu; jejich formát, ID a konce řádků |
| Prostředí | `claude --version`, operační systém, zda je složka pod OneDrive |

U každého nálezu rozliš: **živý** (agent se jím řídí), **historický** (záznam
o minulosti), **cizí** (CI a šablony GitHubu nesouvisející s Copilotem –
`.github/workflows/*`, `ISSUE_TEMPLATE`, `dependabot.yml` – ty se nepřevádějí
a `.github/` kvůli nim zůstává).

## Krok 2 – Mapování

| GitHub Copilot | Claude Code | Poznámka |
| --- | --- | --- |
| `AGENTS.md` v kořeni | zůstává + tenký `CLAUDE.md` s importem | Příloha A. Claude Code ≥ 2.1.277 umí `AGENTS.md` číst i sám, ale jen když nikde ve stromu není `CLAUDE.md` ani `CLAUDE.local.md`; import je spolehlivější. |
| `.github/copilot-instructions.md` | `AGENTS.md` nebo `CLAUDE.md` | Má-li projekt už `AGENTS.md`, obsah slouč tam (bez duplicit). Jinak přejmenuj na `CLAUDE.md`. |
| `.github/instructions/*.instructions.md` | `.claude/rules/*.md` | Frontmatter `applyTo: "glob"` → `paths:` (seznam globů). Bez `paths` se pravidlo načítá vždy. |
| `.github/prompts/<n>.prompt.md` | `.claude/skills/<n>/SKILL.md` | Viz 4.3. |
| `.github/skills/<n>/SKILL.md` | `.claude/skills/<n>/SKILL.md` | Stejný otevřený formát; přesun celé složky. |
| `.github/agents/*.agent.md`, chat módy | `.claude/agents/<n>.md` | Ověř frontmatter v dokumentaci `sub-agents`. Názvy nástrojů a modelů se liší – nepřenášej je mechanicky. |
| `.vscode/mcp.json` (`servers`) | `.mcp.json` (`mcpServers`) nebo `claude mcp add` | Ověř v dokumentaci `mcp`. Tokeny nikdy do gitu; servery nastavené jen u uživatele ve VS Code v repozitáři nejsou – jen je vyjmenuj člověku. |
| `.github/hooks/` | `hooks` v `.claude/settings.json` | Jen se souhlasem; ověř v dokumentaci `hooks`. |
| `copilot-setup-steps.yml` | bez ekvivalentu | Slouží cloudovému agentovi Copilotu. Ponechání nebo odstranění rozhodne člověk. |
| Klíče `github.copilot.*`, `chat.*` ve `.vscode/settings.json` | bez ekvivalentu | Neodstraňuj sám; vyjmenuj je člověku (`.vscode/` bývá mimo git). |
| Automatické schvalování nástrojů ve VS Code | `permissions` v `.claude/settings.json` | Příloha B. |
| Vyloučení obsahu, ignorování souborů | `permissions.deny` s `Read(...)` | Soubor `.claudeignore` nemá žádný účinek. |
| Copilot Memory | nepřenáší se | Trvalá fakta patří do pravidel projektu nebo dokumentace. |

`claude import` (2.1.330) umí jen `codex`, `gemini` a `cursor`; Copilot ne.
Zkontroluj `claude import --help`, zda zdroj nepřibyl; pokud ano, použij
nejdřív `--dry-run` a výsledek porovnej s tímto postupem.

## Krok 3 – Plán a souhlas

Předlož člověku:

1. seznam souborů: přesunout / upravit / vytvořit / ponechat (s důvodem),
2. kde bude jediný zdroj pravidel a co bude v `CLAUDE.md`,
3. navržená pravidla `ask`/`deny` a ke kterému pravidlu projektu se vážou,
4. co se nepřevádí a proč (historie, cizí soubory, nejasné artefakty),
5. které kroky potřebují zvláštní souhlas podle pravidel projektu
   (typicky změna provozního řádu, commit),
6. zda je řád nad doporučeným rozsahem a jak ho navrhuješ rozdělit (4.9) –
   jako samostatnou položku, kterou lze schválit nebo odmítnout zvlášť,
7. jak bude převod zapsán do evidence.

V režimu `navrh` se zde zastav a počkej na výslovné „zapiš“.

## Krok 4 – Provedení

### 4.1 Zdroj pravidel a `CLAUDE.md`

- Vytvoř `CLAUDE.md` v kořeni podle Přílohy A: import pravidel + krátké
  mapování funkcí Claude Code. Žádná pravidla, žádný stav projektu.
- Import musí být na samostatném řádku mimo zpětné apostrofy a bloky kódu.
- V importovaném souboru vyhledej znak `@` mimo kód (e-maily, `@uživatel`,
  balíčky `@org/pkg`): za importy by se považovaly cesty začínající `@`.
  Takové výskyty dej do zpětných apostrofů.
- Je-li importovaný řád spolu s `CLAUDE.md` výrazně delší než zhruba 200
  řádků, nekrať ho sám; postupuj podle 4.9.

### 4.2 Skills

- Přesuň každou složku `.github/skills/<n>/` do `.claude/skills/<n>/`.
- Frontmatter: ponech `name`, `description`, `argument-hint`,
  `disable-model-invocation`. Neznámá pole Claude Code tiše ignoruje, takže
  je odstraň, ať nematou. Pozor na `model` (název modelu Copilotu je v Claude
  Code neplatný) a `tools` (v Claude Code se pole jmenuje `allowed-tools`
  a znamená předschválení, ne omezení).
- `---` musí být na úplně prvním řádku souboru.
- Vstupní body, které má spouštět jen člověk, mají
  `disable-model-invocation: true`.
- V těle oprav cesty (`.github/…` → `.claude/…`) a zmínky o nástroji.
  Slash příkazy (`/název`) fungují stejně.
- Zkontroluj v těle zástupné symboly Claude Code, které by se nechtěně
  nahradily: znak dolaru následovaný číslicí nebo slovem ARGUMENTS
  (v tomto dokumentu psáno `\$ARGUMENTS`, zpětné lomítko je escape)
  a vykřičník těsně před zpětným apostrofem, který spouští příkaz shellu.
  Neúmyslné výskyty uvoď zpětným lomítkem nebo přeformuluj.

### 4.3 Prompty (`*.prompt.md`)

- `.github/prompts/<n>.prompt.md` → `.claude/skills/<n>/SKILL.md`.
- Frontmatter: `description` a `argument-hint` ponech, doplň `name`;
  `mode`, `agent`, `model`, `tools` odstraň.
- `${input:nazev}` a podobné proměnné Copilotu nahraď za `\$ARGUMENTS`
  (případně pojmenované argumenty přes pole `arguments`).
- Odkazy `#file:cesta` nahraď pokynem „otevři soubor `cesta`“; odkazy na
  nástroje (`#tool`, `#codebase`) vypusť nebo popiš slovy.
- Prompt, který měl jen omezovat nástroje, doplň o `allowed-tools` jen se
  souhlasem člověka.

### 4.4 Šablony a podpůrné soubory

- Soubory, které používá jediný skill, přesuň do jeho složky
  (např. `.claude/skills/<n>/templates/`) a odkazuj na ně proměnnou
  `CLAUDE_SKILL_DIR` (zapisuje se s dolarem a složenými závorkami).
- **Šablony pojmenované `CLAUDE.md` nebo `AGENTS.md` přejmenuj**
  (např. na `*.template.md`). Claude Code načítá soubory těchto jmen
  i z podsložek, jakmile v nich čte jiný soubor – šablona by se stala
  druhým řádem s nevyplněnými zástupnými texty.
- Popisuje-li projekt vlastní zakládací postup (bootstrap), uprav v něm
  cílové cesty na `CLAUDE.md` a `.claude/skills/`.

### 4.5 Oprávnění – `.claude/settings.json`

- Vytvoř podle Přílohy B. Ke každému pravidlu musíš umět uvést pravidlo
  projektu, ze kterého plyne; ostatní vynech.
- Pořadí vyhodnocení: `deny`, pak `ask`, pak `allow`. `ask` proto platí
  i tehdy, když si člověk později uloží `allow`, a platí i v auto režimu.
- Na Windows zapiš každé příkazové pravidlo dvakrát: pro `Bash` i pro
  `PowerShell`.
- Pravidla podle textu příkazu nejsou bezpečnostní hranice (stejný program
  jde zavolat jinak). `Read(...)` v `deny` neplatí pro podprocesy – překladač
  nebo skript soubor přečte dál. Uveď to v předání.
- Nezapisuj `allow`, `defaultMode` ani `hooks`.

### 4.6 `.gitignore`

Doplň `.claude/settings.local.json` a `CLAUDE.local.md`. Zachovej konce
řádků souboru. Ověř, že `CLAUDE.md`, `.claude/settings.json` a skills
ignorovány **nejsou**.

### 4.7 Dokumentace

- `README.md` a další živé dokumenty: nahraď návod pro Copilot návodem pro
  Claude Code (spuštění `claude` v kořeni, stejné slash příkazy).
- Mapu dokumentů a tabulku vstupních bodů v provozním řádu uprav jen
  v rozsahu nutném pro převod (řádek pro `CLAUDE.md`, nové cesty skills).
- Technickou dokumentaci aplikace neměň, pokud Copilot nezmiňuje.

### 4.8 Úklid

- Po přesunu smaž jen **prázdné** složky, nerekurzivně. Zbyde-li v `.github/`
  cokoli cizího, složka zůstává.
- Pod OneDrive mají složky atribut jen pro čtení, který brání smazání
  i prázdné složky; u prázdné složky ho zruš a smaž ji nerekurzivně.

### 4.9 Rozsah řádu – jádro a části (jen se souhlasem člověka)

Claude Code doporučuje soubory instrukcí do 200 řádků. Import rozsah
nesnižuje: importovaný soubor se načte celý. Soubory v `.claude/rules/`
s hlavičkou `paths` se načtou, až když agent čte nebo upravuje odpovídající
soubor. Rozdělení mění provozní řád, proto ho jen navrhni (krok 3)
a proveď až po výslovném souhlasu:

- **Nepřeformulovávej a nekrať.** Přesouvej celé sekce doslova.
- **Do částí** patří pravidla vázaná na konkrétní soubory: formát a stavy
  záznamů, náležitosti schválení a důkazu, postup změny schváleného obsahu
  (spouštěč: soubory evidence), vedení specifikace (spouštěč: soubor
  specifikace).
- **V jádru zůstává** vše, co musí platit před první akcí nebo nemá
  souborový spouštěč: role, mapa dokumentů, životní cyklus, hranice
  autonomie a druhy souhlasu, zahájení session a zastavení, delegování,
  definice hotovo, vstupní body.
- **Čísla sekcí zachovej** (i v částech), aby platily odkazy z evidence.
  V jádru nech tabulku „soubor – sekce – otevři před“ a doplň výslovné odkazy
  do skills, které části potřebují. To je pojistka pro případ, že se část
  nenačte, a pro jiné nástroje.
- **Hlavička části** obsahuje jen `paths`. Název souboru bez cesty
  (např. `SPEC.md`) odpovídá i souboru v kořeni.
- **Jedna skutečnost = jedno místo:** žádný řádek nesmí být v jádru
  i v části.
- Úspora platí při startu. Session, která čte soubor uvedený v `paths`
  (např. stav projektu na začátku práce), si část načte.

Projekty se startovací sadou – ověřené rozdělení (řád 325 → 196 řádků):

| Část | `paths` | Sekce řádu |
| --- | --- | --- |
| `.claude/rules/evidence.md` | `PROJECT.md`, `SPEC.md`, `TASKS.md`, `DECISIONS.md`, `IDEAS.md` | 4.3, 4.4, 5.1–5.3, 6.2, 6.3 a ze sekce 8 odstavce „Důkaz v `TASKS.md` uvádí“ a „Výjimka musí mít“ |
| `.claude/rules/discovery.md` | `SPEC.md` | 3.1 |

V jádru se dále: úvodní věta rozšíří na „tento dokument a jeho části
v `.claude/rules/`“, do mapy dokumentů (sekce 2) přibude řádek pro
`.claude/rules/*.md` a tabulka částí, sekce 5 se nahradí odkazem. Skills
`discover-project`, `plan-increment`, `work-task` (a `accept-task`, je-li) dostanou odkazy na části
v „Load first“; `README.md` řádek v mapě. Je-li k dispozici skill
`bootstrap-agentic-environment`, použij jako vzor jeho šablony
`AGENTS.template.md`, `rules-evidence.template.md`
a `rules-discovery.template.md` (liší se jen zástupnými texty).

### 4.10 Evidence

Vede-li projekt evidenci, zapiš převod podle jejích pravidel a formátu:

- rozhodnutí člověka o změně nástroje (odděleně od technických voleb agenta),
- technické volby agenta s odkazem na toto pověření,
- úkol s plánem a skutečným výsledkem ověření,
- odkaz od nahrazovaných záznamů k novým a zpět (text starých neměň),
- bod pokračování pro další session.

Nic neoznačuj jako schválené nebo akceptované bez výslovného vyjádření
člověka. Zachovej kódování a konce řádků souborů evidence (bývají smíšené).

Projekty se startovací sadou (`AGENTS.md`, `PROJECT.md`, `SPEC.md`,
`TASKS.md`, `DECISIONS.md`): `DEC-*` typu `delegace` se schválením člověka,
navazující `DEC-*` typu `technicke-rozhodnuti`, `T-*` ve stavu `k-overeni`,
doplnění pole „Nahrazuje / Nahrazeno“ u rozhodnutí o umístění skills,
„Bod pokračování“ v `PROJECT.md`. Rozdělení řádu (4.9) má vlastní `DEC-*`
se schválením člověka a vlastní `T-*`. Fázi projektu neměň.

## Krok 5 – Ověření

Proveď skutečně a u každého bodu uveď OK / CHYBA / NEOVĚŘENO:

1. **Zbytky:** hledání z inventury nenajde v živých souborech žádnou zmínku
   o Copilotu ani starou cestu. Zbylé výskyty vyjmenuj a zdůvodni
   (historický záznam, záznam o převodu, tento skill).
2. **Odkazy:** každý relativní odkaz a každá cesta `.claude/…` zmíněná
   v `CLAUDE.md`, provozním řádu, `README.md` a ve skills existuje.
3. **Skills:** každý `SKILL.md` začíná `---`, frontmatter má jen známá pole,
   `name` odpovídá názvu složky.
4. **Nastavení:** `.claude/settings.json` je platný JSON, každé pravidlo má
   tvar `Nástroj(specifikátor)`; `claude doctor` (čte nastavení bez spuštění
   session) nehlásí chybu nastavení.
5. **Instrukce:** import v `CLAUDE.md` míří na existující soubor; v podsložkách
   není žádný další `CLAUDE.md` ani `AGENTS.md`, který tam nemá být.
6. **Git:** `git status` ukazuje jen očekávané změny, index je nedotčený,
   v rozdílu nejsou tajné údaje, `git check-ignore` potvrzuje pravidla z 4.6.
7. **Kód:** zdrojové soubory aplikace se nezměnily (`git diff --stat`).
8. **Části řádu** (jen po rozdělení podle 4.9): každý neprázdný řádek
   původního řádu je v jádru nebo v některé části (kromě záměrně přepsané
   úvodní věty); žádný řádek není v jádru i v části; přesunuté sekce jsou
   doslovné; hlavičky částí mají jen `paths` a jejich cíle existují; čísla
   sekcí v tabulce jádra odpovídají nadpisům v částech.

Změny `CLAUDE.md`, skills a nastavení se projeví až v nové session; chování
v ní proto veď jako NEOVĚŘENO a předej člověku tento seznam:

- `/context all` – v „Memory files“ je `CLAUDE.md` i importovaný řád. Části
  z `.claude/rules/` s `paths` tam uvedené nejsou ani po načtení; jejich
  nepřítomnost není chyba,
- načtení částí řádu – jen testem podle Přílohy C,
- `/skills` – jsou vidět všechny převedené skills,
- `/permissions` – jsou vidět pravidla `ask` a `deny`, bez varování při startu,
- zkušební příkaz zachycený pravidlem `ask` vyvolá dotaz,
- volitelně `/doctor prompt-audit` (kontrola zastaralých a protichůdných
  instrukcí).

## Krok 6 – Předání

Stručně, jazykem projektu:

- přesunuté / upravené / vytvořené / ponechané soubory,
- výsledky ověření včetně NEOVĚŘENO,
- co se nepřevedlo a proč; co musí člověk udělat sám (MCP servery, přihlášení,
  živá kontrola, commit),
- známá omezení pravidel oprávnění,
- zápisy v evidenci a jejich stav.

Pak skonči. Necommituj a nezačínej další práci na projektu.

## Známá úskalí

- `CLAUDE.local.md` se počítá jako `CLAUDE.md`: v projektu, který spoléhá jen
  na `AGENTS.md` bez importu, jeho vytvoření řád potichu vypne.
- Skill s `disable-model-invocation: true` nemá popis v kontextu; agent se
  o něm dozví jen z odkazu v pravidlech nebo od člověka.
- Dotaz na oprávnění potvrzený člověkem není totéž co schválení podle
  pravidel projektu; zapiš to do `CLAUDE.md` (Příloha A).
- Nástroj použitý k migraci nemusí být Claude Code. Běžíš-li jinde,
  nespouštěj `claude` s promptem (přenos dat projektu a náklady bez souhlasu);
  `claude --version`, `claude doctor` a `--help` jsou v pořádku.
- Trvalé `ask` na příkaz, který agent smí běžně spouštět (např. testy na
  počítači), obtěžuje a nejde zrušit pravidlem `allow` – cílí úzce.
- „Memory files“ v `/context all` ukazuje soubory načtené při startu. Části
  řádu načítané podle `paths` v něm nejsou, ani když je agent v kontextu má
  (pozorováno na 2.1.332). Neslibuj člověku, že je tam uvidí; načtení
  dokládá jen událost `InstructionsLoaded` (Příloha C).
- Pravidlo, které nemá souborový spouštěč (např. povinný protokol pro
  delegování), do části nepřesouvej: nic by jeho načtení nevyvolalo.

## Příloha A – vzor `CLAUDE.md`

Nahraď název projektu a soubor pravidel; řádky, které se projektu netýkají,
vypusť. Odkazy na sekce uprav podle skutečného řádu.

```markdown
# CLAUDE.md – adaptér projektu <NÁZEV> pro Claude Code

Tento soubor neobsahuje pravidla, stav ani požadavky projektu. Jediným
zdrojem pravidel je provozní řád, který se sem načítá importem:

@AGENTS.md

## Claude Code v tomto projektu

Následující body pouze mapují funkce Claude Code na provozní řád výše.
Při rozporu platí `AGENTS.md`.

- **Vstupní body** jsou skills v `.claude/skills/`: `/<skill> …`.
- **Oprávnění:** `.claude/settings.json` technicky vynucuje jen část hranic
  řádu (<výčet>). Není to úplný výčet ani sandbox. Potvrzení dotazu na
  oprávnění ani uložené pravidlo `allow` nenahrazuje souhlas a jeho záznam
  podle řádu.
- **Paměť a plány:** auto memory, plan mode a interní seznam úkolů Claude
  Code nejsou evidence projektu.
- **Subagenti** (nástroj Agent) se řídí pravidly řádu pro delegování.
```

## Příloha B – vzor `.claude/settings.json`

Obecný základ; ponech jen pravidla podložená pravidly projektu a doplň
projektová (nasazení, nahrání do zařízení, migrace databáze, instalace).
Na jiném systému než Windows řádky `PowerShell(...)` vynech.

```json
{
  "$schema": "https://json.schemastore.org/claude-code-settings.json",
  "permissions": {
    "deny": [
      "Read(**/.env)",
      "Read(**/secrets.*)"
    ],
    "ask": [
      "Bash(git commit *)",
      "Bash(git push *)",
      "Bash(git checkout -b *)",
      "Bash(git switch -c *)",
      "Bash(gh pr create *)",
      "Bash(git reset --hard*)",
      "Bash(git clean *)",
      "Bash(git restore *)",
      "Bash(git checkout -- *)",
      "PowerShell(git commit *)",
      "PowerShell(git push *)",
      "PowerShell(git checkout -b *)",
      "PowerShell(git switch -c *)",
      "PowerShell(gh pr create *)",
      "PowerShell(git reset --hard*)",
      "PowerShell(git clean *)",
      "PowerShell(git restore *)",
      "PowerShell(git checkout -- *)"
    ]
  }
}
```

Příklady projektových pravidel `ask` (hvězdička zastupuje libovolný text,
i na začátku): `Bash(* -t upload*)` pro nahrání firmwaru přes PlatformIO,
`Bash(*pip install*)`, `Bash(npm install *)`, `Bash(*terraform apply*)`.

## Příloha C – test načtení částí řádu

Jednorázový test, že se části z `.claude/rules/` načtou. Spouští session
Claude Code (zpracování dat projektu službou, náklady – při první migraci
asi 0,2 USD), proto jen s výslovným souhlasem člověka. Hook nepatří do
nastavení projektu: všechny soubory testu vytvoř v dočasné složce mimo
repozitář a po testu ji smaž.

1. `log_hook.py` v dočasné složce (zapíše vstup události do souboru):

   ```python
   import sys
   with open(r"<dočasná složka>/instructions.jsonl", "a", encoding="utf-8") as f:
       f.write(sys.stdin.read() + "\n")
   ```

2. `settings.json` v dočasné složce:

   ```json
   {
     "hooks": {
       "InstructionsLoaded": [
         { "hooks": [ { "type": "command", "command": "python", "args": ["<dočasná složka>/log_hook.py"] } ] }
       ]
     }
   }
   ```

3. V kořeni projektu spusť (jeden soubor z `paths` každé části):

   ```text
   claude -p "Use the Read tool to read the first 5 lines of <soubor>. Do not modify anything." --settings <dočasná složka>/settings.json --allowedTools Read --no-session-persistence --max-budget-usd 1
   ```

4. V `instructions.jsonl` má být pro každý načtený soubor jeden záznam
   s poli `file_path` a `load_reason`:

   | `load_reason` | Význam |
   | --- | --- |
   | `session_start` | načteno při startu (`CLAUDE.md`) |
   | `include` | načteno importem (řád importovaný z `CLAUDE.md`) |
   | `path_glob_match` | část načtená podle `paths`; `trigger_file_path` je soubor, který načtení vyvolal |

   Chybí-li záznam `path_glob_match` pro některou část, zkontroluj její
   hlavičku (`---` na prvním řádku, platný YAML, vzor odpovídá cestě souboru)
   a `claude --debug`. Test dokládá čtení; načtení při úpravě souboru
   a v interaktivní session jím ověřeno není.
