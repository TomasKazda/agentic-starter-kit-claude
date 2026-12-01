---
name: accept-task
description: 'Record the human decision on tasks awaiting acceptance (k-overeni) and on a finished increment: present evidence, record DEC-* of type produktova-akceptace, set states and phase. Does not implement fixes and never accepts on the human''s behalf.'
disable-model-invocation: true
argument-hint: 'Task id(s), e.g. T-003 T-004; "prirustek" for the active increment; empty to list tasks awaiting acceptance.'
---
# Accept task

## Language

Talk to the human in Czech. Write documents in the language set in
`AGENTS.md`. Keep IDs and state slugs ASCII.

## Load first (actually open these files)

1. `AGENTS.md` – sections 4.2 (kinds of consent), 8 (verified vs. accepted) –
   and its part `.claude/rules/evidence.md` (sections 4.3 approval record,
   5 records and check, 8 evidence and exceptions).
2. `PROJECT.md` – phase, active increment, "Bod pokračování".
3. `TASKS.md` – the selected tasks, their `Hotovo když`, `Ověření → Výsledek`
   and every task whose `Závislosti` name them.
4. Referenced `AC-*` in `SPEC.md` and the scope `DEC-*` in `DECISIONS.md`.

## Select

- Task IDs from the argument; each must be `k-overeni`.
- `prirustek` → the active increment from `PROJECT.md` (its scope `DEC-*`
  and the tasks linked to its `AC-*`).
- No argument → list tasks in `k-overeni` (the check's `-Overview` helps) and
  ask which to present.

## Present the evidence (before asking)

For each task, briefly: what `Hotovo když` asks the human to confirm, the
recorded result (revision, command/procedure, outcome), checks not run,
known deviations, and the `AC-*` it covers. Say plainly what was **not**
verified. Do not re-run checks unless the human asks; if the recorded
evidence does not cover the current worktree, say so.

Then ask for an explicit decision per task: **přijmout**, **přijmout
s výhradou** (exception), or **vrátit k dopracování**. Silence, approval of
a tool prompt, or "pokračuj" without naming the task is not acceptance
(section 4.2). **STOP and wait.**

## Record the decision

- **Accepted** → `DEC-*` of type `produktova-akceptace`, state `prijato`,
  `Schválení` with `Rozsah` (task IDs), `Revize`, `Schválil` (the human, not
  you), `Datum`. One DEC may cover several tasks accepted together. Set each
  task to `dokonceno` and write the DEC reference into its `Poznámky`.
- **Accepted with exception** → as above, plus in `Podmínky / výjimky`: scope,
  reason and residual risk (section 8). A follow-up task or idea is created
  only if the human asks; an unverified `AC-*` stays unverified.
- **Returned** → task back to `pripraveno`; `Poznámky` = reason and what must
  change. Keep the old `Výsledek` as history. List the tasks that depend on
  it and are already beyond `nezahajeno` (allowed because `k-overeni` does
  not block, section 5.2) and ask the human whether they need rework; do
  not change their state on your own.

## Increment acceptance (`prirustek`)

1. Precondition: every task of the increment is `dokonceno` or `zruseno`.
   Otherwise list the missing ones and stop.
2. Set the phase to `akceptace-prirustku` (date, reason). Present the AC
   coverage (`-Overview`), which `AC-*` have real evidence and which do not,
   accepted exceptions and known defects.
3. On the human's explicit decision: `DEC-*` of type `produktova-akceptace`
   for the increment (`Rozsah` = scope DEC and its `AC-*`), or concrete
   requests for rework recorded as `Q-*`/tasks via `/plan-increment`.
4. After acceptance: in `PROJECT.md` mark the active increment as accepted
   (DEC reference) and set "Další krok" to what the human chooses (next
   discovery, pause, close). Do not choose for the human. The phase stays
   `akceptace-prirustku` until the next skill or the human changes it.

## Not allowed

- Accepting, or setting `dokonceno`, without the human's explicit decision.
- Implementing fixes, changing `SPEC.md` or an `AC-*` to match the result,
  weakening tests, committing.

## Finish

Update `PROJECT.md` "Bod pokračování". Run the records check (section 5.4)
and fix every `FAIL` item.

## Handover output (in Czech)

- Decision per task and the `DEC-*` recorded.
- Tasks returned for rework and dependent tasks that may be affected.
- Exceptions and residual risks; `AC-*` still unverified.
- Records check: the command and the last line of its real output.
- Next step: `/work-task T-xxx` for returned tasks, or the human's choice
  after an increment.
