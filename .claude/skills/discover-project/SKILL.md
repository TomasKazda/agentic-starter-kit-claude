---
name: discover-project
description: 'Start or resume product discovery: guided conversation about the need, users, scenarios, scope, data and constraints. Writes requirements into SPEC.md. Does not choose a stack or implement anything.'
disable-model-invocation: true
argument-hint: 'Optional: what you already know about the product, or "pokračuj" to resume.'
---
# Discover project

## Language

Talk to the human in Czech. Write documents in the language set in
`AGENTS.md`. Keep IDs and state slugs ASCII.

## Load first (actually open these files)

1. `AGENTS.md` – especially section 4 (schvalování) – and its parts
   `.claude/rules/discovery.md` (section 3.1, vedení discovery) and
   `.claude/rules/evidence.md` (sections 4.3, 4.4 and 5, evidence and the records check 5.4).
2. `PROJECT.md` – phase, open questions `Q-*`.
3. `SPEC.md` – existing records and "Předpoklady".

Phase (this prompt is the explicit human start of discovery):

- `pripraveno-ke-specifikaci`, `akceptace-prirustku`, `navrh-reseni`,
  `planovani-prirustku` or `realizace` → set `discovery` now, with today's
  date and the reason in "Poslední změna fáze". In the last three, only the
  affected part returns to discovery (`AGENTS.md` section 3); other approvals
  and tasks stay valid.
- `discovery` → keep it.
- `pozastaveno`, `uzavreno`, `bootstrap-neuplny` → do not change it; stop and
  ask the human how to continue.

If `PROJECT.md` or `SPEC.md` is missing, stop and ask the human to run
bootstrap first.

## Allowed work

- Conversation following section 3.1 (`.claude/rules/discovery.md`): one
  important question at a time, need before technology, periodic summaries
  of understanding.
- Writing **only information the human actually gave** into `SPEC.md` as
  `FR-*`, `NFR-*`, `CON-*`, `AC-*` with state `navrh`, plus `Q-*` into
  `PROJECT.md`.
- Offering options with consequences and a recommendation when the human
  says "nevím" or "doporuč". Label the recommendation as agent proposal.
- Proposing bounded research as a `Q-*` or a future task – not running it.

## Not allowed

- Choosing a stack, framework, database, or architecture (that is
  `plan-increment` after approval). A stack **prescribed by the human** is a
  `CON-*`.
- Creating tasks in `TASKS.md`.
- Filling `nezjištěno` fields by guessing; inventing numeric targets.
- Writing `schvaleno` or any `DEC-*` approval before the human grants it.
- Resolving contradictions silently – record them as `Q-*` and ask.

## Stop points

Stop and hand over to the human when:

1. A coherent increment scope is written → set the listed records to
   `ke-schvaleni`, present them as a list of IDs and ask for approval of
   **exactly that list**. On approval, create `DEC-*` of type
   `schvaleni-rozsahu` in state `prijato` with a filled `Schválení` block per
   section 4.3 (`.claude/rules/evidence.md`). Then set each listed record to
   `schvaleno` and write the DEC reference into its field `Schválení` – never
   into `Stav`, which holds only the slug (section 5.2).
2. A blocking contradiction or unknown needs a human decision.
3. The human asks to pause → update `PROJECT.md` "Bod pokračování".

Before every handover, run the records check (section 5.4) and fix every
`FAIL` item in the records you wrote.

## Handover output (in Czech)

- Summary of understanding (3–8 bullets).
- IDs written this session, grouped by type.
- Open questions `Q-*` that block approval vs. those that do not.
- Records check (`AGENTS.md` section 9, `.claude/rules/evidence.md` 5.4):
  the command and the last line of its real output.
- Explicit question: approve scope `[IDs]` or continue discovery?
- After approval: pointer to `/plan-increment`.
