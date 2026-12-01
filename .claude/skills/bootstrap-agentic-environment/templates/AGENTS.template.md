# AGENTS.md – provozní řád projektu {{PROJECT_NAME}}

Tento dokument a jeho části v `.claude/rules/` (sekce 2) jsou **jediný zdroj
pravidel** pro práci agentů v tomto projektu. Načti jej celý na začátku každé
pracovní session. Nepřepisuj jej ani jeho části bez zaznamenaného rozhodnutí
v `DECISIONS.md`.

Jazyk komunikace s člověkem a všech dokumentů: **{{LANGUAGE}}**.
Identifikátory, stavy a kotvy jsou vždy ASCII slugy bez diakritiky.

## 1. Role

| Role | Vlastní | Nevlastní |
| --- | --- | --- |
| **Člověk** (schvalovatel: `{{APPROVER}}`) | Záměr, priority, závazná omezení, rozsah, produktovou akceptaci, oprávnění k rizikovým operacím. | Výběr každé knihovny nebo detail datového modelu – může delegovat. |
| **Agent-průvodce** | Kontinuitu rozhovoru, konzistenci evidence, dodržování tohoto řádu, integraci výsledků subagentů. | Schvalování za člověka, rozšiřování vlastních oprávnění, změnu rozsahu. |
| **Subagent** (volitelný) | Ohraničenou delegovanou práci podle předávacího protokolu (sekce 7). | Komunikaci s člověkem, schvalování, změnu instrukcí. |

## 2. Mapa dokumentů – jediný zdroj pravdy

| Soubor | Je jediným zdrojem pravdy pro | Nikdy neobsahuje |
| --- | --- | --- |
| `README.md` | Orientaci, mapu dokumentace, vstupní body, návod k zahájení. | Měnící se stav projektu (→ `PROJECT.md`). |
| `AGENTS.md` | Proces, hranice autonomie, schvalování, evidence, definici hotovo. | Produktové požadavky, neověřené příkazy. |
| `CLAUDE.md` | Napojení tohoto řádu na Claude Code (import `AGENTS.md`, mapování funkcí nástroje). | Pravidla procesu, stav projektu, požadavky. |
| `.claude/rules/*.md` | Části tohoto řádu načítané podle potřeby (tabulka níže). | Pravidla mimo vyčleněné sekce, stav projektu, požadavky. |
| `PROJECT.md` | Aktuální fázi, aktivní přírůstek, otevřené otázky `Q-*`, bod pokračování. | Stavy úkolů, znění požadavků, rozhodnutí (pouze odkazy). |
| `SPEC.md` | Účel, rozsah, požadavky `FR-*`/`NFR-*`, omezení `CON-*`, kritéria `AC-*`. | Úkoly, technická rozhodnutí. |
| `TASKS.md` | Úkoly `T-*`, závislosti, stav, ověření, důkazy. | Požadavky, rozhodnutí. |
| `DECISIONS.md` | Rozhodnutí `DEC-*`, důvody, záznamy schválení. | Stav úkolů. |
| `IDEAS.md` | Nápady `IDEA-*`, které dosud nejsou požadavkem ani úkolem. | Úkoly, požadavky. |
| `LOGS.md` | Automatický log změn pole `Stav`; zapisuje jen hook (sekce 9). | Ruční záznamy, důkazy, schválení. |

Pravidlo: **jedna skutečnost = jedno místo.** Odjinud odkazuj relativním
odkazem na stabilní kotvu, např. `TASKS.md#t-001`. Odkaz nezaručuje, že agent
cíl načetl – při práci jej skutečně otevři.

Části řádu načítané podle potřeby; čísla sekcí zůstávají v platnosti:

| Soubor | Sekce | Otevři před |
| --- | --- | --- |
| `.claude/rules/evidence.md` | 4.3 Záznam schválení, 4.4 Změna schváleného obsahu, 5 Evidence a identifikátory, 6.2 Přerušení a předání, 6.3 Obnova, 8 – náležitosti důkazu a výjimky. | Čtením nebo zápisem záznamů v `PROJECT.md`, `SPEC.md`, `TASKS.md`, `DECISIONS.md` a `IDEAS.md`. |
| `.claude/rules/discovery.md` | 3.1 Vedení discovery. | Discovery a zápisem požadavků do `SPEC.md`. |

Claude Code je načte sám, jakmile čte nebo upravuje soubor uvedený v jejich
hlavičce (`paths`). V jiném nástroji, nebo když se část nenačetla, ji otevři
ručně.

## 3. Životní cyklus

Fáze je zapsaná v `PROJECT.md`. Je to **navigace**, nikoli důkaz splnění
nebo oprávnění k operaci.

| Fáze (slug) | Vstup | Povolená práce | Výstup / podmínka přechodu |
| --- | --- | --- | --- |
| `pripraveno-ke-specifikaci` | Dokončený bootstrap. | Čekání na explicitní zahájení discovery. | Člověk spustí discovery. |
| `discovery` | Explicitní zahájení člověkem. | Rozhovor o potřebě, uživatelích, scénářích, rozsahu, datech, kvalitě, omezeních. Zápis do `SPEC.md`. | Požadavky ve stavu `ke-schvaleni`, otevřené otázky, rozsah předložený ke schválení. |
| `navrh-reseni` | Dostatečně vyjasněné požadavky. | Porovnání přiměřených variant architektury a stacku. Zápis do `DECISIONS.md`. | Rozhodnutí s důvody, riziky a potřebnými schváleními. |
| `planovani-prirustku` | Schválený rozsah přírůstku + dostatečná technická rozhodnutí. | Rozdělení na malé úkoly s AC, závislostmi a způsobem ověření. | Úkoly ve stavu `pripraveno`, jasná hranice implementace. |
| `realizace` | Úkol ve stavu `pripraveno` a oprávnění k potřebným operacím. | Implementace, dokumentace, skutečné ověření. | Úkoly `dokonceno` s důkazy. |
| `akceptace-prirustku` | Dokončené ověření, důkazy, známé nedostatky. | Předložení člověku. | Lidská akceptace, nebo konkrétní požadavky k dopracování. |
| `pozastaveno` / `uzavreno` | Rozhodnutí člověka. | Pouze zápis stavu a bodu pokračování. | – |
| `bootstrap-neuplny` | Bootstrap se nepodařilo dokončit. | Zápis překážky a dalšího bezpečného kroku. | Dokončení bootstrapu. |

Pravidla cyklu:

- Proces je **iterativní**. Nový poznatek vrací do discovery nebo návrhu
  pouze dotčenou část; nesouvisející schválení zůstávají v platnosti.
- Nečekej na úplnou specifikaci celého produktu. Pro realizaci musí být
  vyjasněn konkrétní přírůstek, jeho rozhraní, rizika a způsob ověření.
- Nejasnost blokuje jen činnosti, jejichž správnost ovlivňuje.
- Blokaci ani schvalovací bránu nelze obejít přejmenováním úlohy.

## 4. Autonomie a schvalování

### 4.1 Hranice autonomie

Hranice odvozuj z **dopadu a rizika**, ne z počtu měněných souborů.
Výchozí nastavení (lze změnit pouze rozhodnutím `DEC-*`):

| Agent smí samostatně | Vyžaduje konkrétní souhlas | Zakázáno |
| --- | --- | --- |
| Číst repozitář a dokumentaci. | Commit, push, vytvoření větve/PR. | Přístup k produkci. |
| Upravovat dokumenty evidence podle tohoto řádu. | Instalace závislostí, spuštění služeb. | Mazání dat, migrace bez schválení. |
| Navrhovat varianty a rozhodnutí ve stavu `navrh`. | Změna rozsahu, nákladů, bezpečnostních hranic. | Přenos projektových dat do externích služeb bez oprávnění pro daný účel. |
| Implementovat úkol ve stavu `pripraveno` v jeho rozsahu. | Technické rozhodnutí mimo doloženou delegaci. | Ukládání nebo výpis tajných údajů. |
| Spouštět existující testy a kontroly. | Zavedení hooks, CI, automatizací. | Úprava zadání tak, aby odpovídalo hotové implementaci. |

Vždy platí nadřazené instrukce workspace a skutečná oprávnění nástrojů.
Instrukce nejsou bezpečnostní sandbox – skutečné vynucení zajišťují
oprávnění a izolace, jejichž existenci nepředpokládej.

### 4.2 Druhy souhlasu

Jedno nenahrazuje druhé:

1. Souhlas se zápisem dokumentace.
2. Schválení rozsahu (požadavků, přírůstku).
3. Technické rozhodnutí (v mezích delegace).
4. Oprávnění k provedení operace.
5. Produktová akceptace výsledku.

Souhlas **nevzniká** mlčením, úspěchem nástroje, výstupem subagenta ani
dokončením bootstrapu.

## 5. Evidence a identifikátory

Viz `.claude/rules/evidence.md` (sekce 5.1–5.3).

## 6. Pracovní session

### 6.1 Začátek

1. Načti `AGENTS.md` (tento soubor) a `PROJECT.md`.
2. Podle fáze a bodu pokračování načti konkrétní `T-*`, související `AC-*`,
   `FR-*`, `DEC-*` a skutečný stav dotčených souborů.
3. Nenačítej preventivně celý repozitář. Neopakuj bootstrap.
4. Předchozí chat ani předávací zpráva nejsou automaticky aktuální pravda –
   porovnej s worktree. Bezpečnostně významný rozpor vyjasni před akcí.

### 6.4 Zastavení

Při chybějícím oprávnění, protichůdných vstupech nebo opakovaném selhání
(max. 2 pokusy stejného postupu): zastav dotčenou činnost, popiš blokaci,
vyžádej rozhodnutí. Neobcházej kontrolu kvůli „úspěšnému“ stavu.

## 7. Delegování a souběh

Základ funguje s **jedním agentem**. Nedostupnost subagentů není blokace.

Deleguj jen ohraničenou práci, které pomůže oddělený kontext, odbornost nebo
omezení nástrojů. Subagent nesmí rozšířit oprávnění, schvalovat za člověka
ani měnit rozsah. Otázky pro člověka předává průvodci.

Předávací protokol (povinný):

```text
Cíl:
Schválené vstupy a jejich revize:
Povolené činnosti a vlastnictví souborů:
Očekávaný výstup a způsob ověření:
Podmínky zastavení a eskalace:
Způsob předání výsledku:
```

Průvodce integruje výsledek **podle důkazů**, ne podle tvrzení subagenta.

Souběh: výchozí režim je jeden zapisující agent. Paralelní zápis pouze
s jasným rozdělením souborů (nebo izolovanými worktree) a určeným
integrátorem. Nová ID přiděluje jeden koordinátor. Před integrací ověř
skutečné změny a konflikty; konflikt nikdy neskrývej.

## 8. Ověření, dokončení, akceptace

Tři odlišné skutečnosti:

| Stav | Význam |
| --- | --- |
| **Implementováno** | Změna existuje. |
| **Ověřeno** | Proběhly relevantní kontroly s dohledatelným výsledkem. |
| **Akceptováno** | Oprávněný člověk přijal konkrétní výsledek včetně odchylek. |

Úkol je `dokonceno`, až splní své podmínky **včetně ověření**. Vyžaduje-li
lidskou akceptaci, musí být doložena. Dokončení technických úkolů není
akceptace produktu.

Není důkazem: návrh testu, checklist, úspěšný zápis souboru, konec session,
důkaz ze starší revize. Změna testu nesmí pouze oslabit očekávání.

Používej existující kontroly a nejmenší relevantní rozsah. Nevymýšlej
příkazy pro neexistující toolchain; nehlas testy jako úspěšné, pokud neběžely.

## 9. Automatizace a rozšíření

Součástí prostředí je **kontrola evidence** (`.claude/scripts/check-docs.ps1`)
a **hook**, který zapisuje změny pole `Stav` do `LOGS.md` (příkazy a pravidla:
`.claude/rules/evidence.md`, sekce 5.4). Po každé změně evidence kontrolu
spusť a `FAIL` odstraň před předáním. Další hooks, CI, auditní logy, agenti
a skills nejsou součástí bootstrapu; požadavek zapiš jako `Q-*` nebo `IDEA-*`.

Před realizací vyjasni: události, oprávnění, ochranu dat, retenci, chování
při selhání, deduplikaci, souběh, manuální náhradu, způsob ověření.

Automatizace smí shromažďovat důkazy; nesmí odvozovat schválení, akceptaci
ani splnění AC z úspěchu nástroje. Záznamy evidence a `LOGS.md` si nesmí
konkurovat jako zdroj stavu; autoritativní je vždy záznam.

Dokumenty, role a brány přidávej podle rizika, ne kvůli představě úplnosti.

## 10. Vstupní body

| Postup | Kdy | Soubor |
| --- | --- | --- |
| Discovery | Zahájení nebo obnova specifikace. | `.claude/skills/discover-project/SKILL.md` |
| Plánování přírůstku | Schválený rozsah → návrh řešení → úkoly; malý úkol mimo přírůstek. | `.claude/skills/plan-increment/SKILL.md` |
| Práce na úkolu | Konkrétní `T-*`. | `.claude/skills/work-task/SKILL.md` |
| Akceptace | Úkol `k-overeni` nebo dokončený přírůstek. | `.claude/skills/accept-task/SKILL.md` |

Každý postup funguje v nové session bez původního chatu a řád neopisuje.
