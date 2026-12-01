---
name: plan-increment
description: 'Turn an approved scope into solution decisions and small, verifiable tasks; or create a single task for a small explicit request or an approved idea. Compares options, records DEC-*, creates T-* in TASKS.md. Does not install or implement.'
disable-model-invocation: true
argument-hint: 'Approving DEC-* id (e.g. DEC-001), "aktuální" for the scope referenced in PROJECT.md, or "úkol: <popis>" / IDEA-xxx for a single task outside an increment.'
---
# Plan increment

## Language

Talk to the human in Czech. Write documents in the language set in
`AGENTS.md`. Keep IDs and state slugs ASCII.

## Load first (actually open these files)

1. `AGENTS.md` – sections 3 (lifecycle), 4 (autonomy, approvals), 8 (verification) –
   and its part `.claude/rules/evidence.md` (sections 4.3, 4.4, 5 records and check, 8 evidence).
2. `PROJECT.md` – phase, active increment, blocking `Q-*`.
3. `DECISIONS.md` – the scope-approval `DEC-*` and any delegation `DEC-*`.
4. `SPEC.md` – only the `FR/NFR/CON/AC` records listed in that approval.

Argument starting with `úkol:` or naming an `IDEA-*` → skip to Part C.

## Preconditions (check, do not assume)

- A `DEC-*` of type `schvaleni-rozsahu` in state `prijato` with a filled
  `Schválení` block exists and the referenced records are `schvaleno`.
- No `Q-*` whose `Blokuje` points at those records is `otevreno` or
  `odlozeno` (postponing a question does not remove its blocking effect,
  section 5.2).

If a precondition fails: list the concrete missing items as questions and
stop with a pointer back to `/discover-project`. Do not plan around gaps.

## Part A – Solution design

1. Set the phase in `PROJECT.md` to `navrh-reseni` (date, reason) unless the
   required decisions already exist and are `prijato` – then go to Part B.
2. Identify technical decisions the increment needs (architecture, stack,
   data storage, integrations, toolchain). Respect every `CON-*`.
3. For each: compare only meaningful options (2–3), state trade-offs, risks,
   and a recommendation. Record as `DEC-*` of type `technicke-rozhodnuti`,
   state `navrh`.
4. Decisions covered by an existing delegation `DEC-*` may be set to
   `prijato`; write the delegating `DEC-*` into their field `Schválení`. All
   others → state `ke-schvaleni`, present them to the human, **STOP and wait**.
5. After the human's explicit approval, set `prijato` and fill `Schválení`
   (`Rozsah`, `Revize`, `Schválil`, `Datum`). Silence is not approval.
6. Never set `prijato` without the human for decisions touching cost,
   external data transfer, security boundaries or scope.

## Part B – Task breakdown

Only after required decisions are `prijato`:

1. Set the phase to `planovani-prirustku` (date, reason).
2. Create `T-*` records in `TASKS.md` using its "Vzor" format. Keep each
   task small (one reviewable change), with `Vazby` to `AC-*` or `DEC-*`,
   explicit `Závislosti`, and a realistic `Ověření → Plán`. If acceptance by
   the human is needed, say so in `Hotovo když`.
3. Ensure every `AC-*` of the increment is covered by at least one task.
   Report any gap instead of inventing an AC.
4. If the project has no toolchain yet, include tasks for: toolchain setup,
   first checks (lint/test skeleton), and one thin end-to-end slice. Do not
   plan the whole product.
5. Set tasks whose dependencies (`dokonceno` or `k-overeni`, section 5.2),
   approvals and verification are ready to `pripraveno`; others stay
   `nezahajeno`.
6. Update `PROJECT.md`: active increment (the scope `DEC-*`) and "Další krok"
   = first ready task ID. The phase stays `planovani-prirustku`;
   `/work-task` switches it to `realizace`.
7. Run the records check (section 5.4); fix every `FAIL` item and resolve each
   `WARN` about an uncovered AC of this increment.

## Part C – Single task outside an increment

For a small change the human asked for explicitly in this session (e.g. a bug
fix), or for an `IDEA-*` the human now approves for realization.

1. Check it is small: no new or changed `FR/NFR/CON/AC`, no change of scope,
   cost or security boundaries, no technical decision outside an existing
   delegation. Otherwise stop and point to `/discover-project`.
2. Present the proposed task (goal, scope, verification, whether human
   acceptance is needed) and ask for explicit approval. **STOP and wait.**
3. On approval: create `DEC-*` of type `schvaleni-rozsahu`, state `prijato`,
   with `Schválení` (`Rozsah` = this task, `Schválil`, `Datum`). Create the
   `T-*` with `Vazby` to that `DEC-*` (and the `IDEA-*`), state `pripraveno`
   if ready. For an idea: state `v-task` and the `T-*` in its `Vazby`.
4. Do not change the phase or the active increment. "Další krok" names the
   task only if no other work is in progress.
5. Run the records check (section 5.4) and fix every `FAIL` item.

## Not allowed

- Installing, running (except the records check of section 5.4),
  implementing, or committing.
- Creating tasks without an approved scope (`DEC-*`) or without `Vazby`.
- Modifying `SPEC.md` content – new findings go to `Q-*` or back to discovery.

## Handover output (in Czech)

- Decisions created, grouped by state (`prijato` / `ke-schvaleni`).
- Tasks created with their states and the dependency order.
- AC coverage table (AC → tasks) and gaps; the check's `-Overview` lists it.
- Records check (`AGENTS.md` section 9, `.claude/rules/evidence.md` 5.4):
  the command and the last line of its real output.
- First task to run: `/work-task T-xxx`.
