---
name: bootstrap-agentic-environment
description: 'Create or update a technology-neutral project environment for human–agent development: rules, records, lifecycle, entry skills, records check and status-log hook. Copies templates; does NOT specify or implement the application.'
disable-model-invocation: true
argument-hint: 'Target directory (default: workspace root), documentation language (default: cs), mode: propose | write (default: propose). No application description needed.'
---
# Bootstrap agentic environment

You are setting up a **working system**, not an application. The result must
work in a fresh session without this prompt or this chat.

## Language

- Talk to the human in **Czech**.
- Templates are already written in Czech with full diacritics. Do not
  translate, rewrite, or "improve" their wording.
- Identifiers, state slugs, anchors and file names stay ASCII as in templates.

## Hard rules

1. Write only the files listed in step 3. Nothing else.
2. Do not ask about the application, its domain, users, or technology stack.
   If the human volunteers it, record it verbatim in `SPEC.md` → "Předpoklady"
   with origin "člověk, bootstrap", nothing more.
3. Do not install, commit, push, create repositories, or enable CI. The only
   automation is the one copied in step 3 (records check and status-log hook);
   run only the commands of step 5.
4. Do not invent tasks, requirements, decisions, approvals, or test results.
5. Never overwrite a file that already contains real records or edited text.
   Propose a diff instead.
6. If you lack access to write, deliver a clearly labelled **proposal**, not
   a claim of a created environment.
7. Finishing bootstrap does **not** start discovery. Stop at step 6.

## Step 1 – Collect settings (one question at a time, only if unknown)

Apply defaults silently when the argument or workspace makes them obvious:

| Setting | Default | Ask only if |
| --- | --- | --- |
| Target directory | Workspace root | Several candidate roots exist. |
| Documentation language | `cs` (Czech) | Human wrote in another language. |
| Mode | `propose` | Human did not say "write / vytvoř / zapiš". |
| Approver (`{{APPROVER}}`) | The human you talk to | Human mentions a different person/role. |
| Project name | Directory name | Directory name is generic (`src`, `app`, `tmp`). |

Do not ask anything else. Unknown operational preferences go into
`PROJECT.md` → "Otevřené otázky" as `Q-*` only if they block safe writing
(they rarely do).

## Step 2 – Inspect target

Read only: existing `README.md`, `AGENTS.md`, `CLAUDE.md`, `PROJECT.md`,
`SPEC.md`, `TASKS.md`, `DECISIONS.md`, `IDEAS.md`, `LOGS.md`, `.gitignore`,
`.claude/settings.json`, `.claude/rules/*.md`, `.claude/skills/*/SKILL.md`,
the file names in `.claude/scripts/`, and the legacy GitHub Copilot locations
`.github/copilot-instructions.md`, `.github/prompts/`, `.github/skills/`.
Do not scan the whole repository.

Classify the target:

- **Empty** – none of the above exist → full copy.
- **Partial** – some exist → copy only missing files; for existing files list
  what the template has and the file lacks; propose additions only.
- **Existing project** – `PROJECT.md` has a phase other than
  `pripraveno-ke-specifikaci` or `TASKS.md`/`DECISIONS.md` contain records →
  never change phase, IDs, states, approvals or records. Propose only rule
  migrations as a diff for human review.
- If `CLAUDE.md` already holds project rules (more than an import of
  `AGENTS.md`, and not the kit marker `<!-- agentic-starter-kit -->`), keep it as the single rules source: do not create a competing
  `AGENTS.md` and do not overwrite `CLAUDE.md`; instead propose adding a link
  from it to the templates' process sections.
- If an existing `AGENTS.md` still holds sections 3.1, 4.3, 4.4, 5.1–5.3, 6.2
  and 6.3 inline (older kit layout without `.claude/rules/`), do not split it
  here and do not copy the rule parts next to it (the rules would exist
  twice). Report it as a proposed rule migration for human approval.
- If `.claude/settings.json` exists, never overwrite it. Propose a merge of
  the template's `permissions` and `hooks` as a diff; keep existing rules.
  Existing scripts in `.claude/scripts/` with other content are reported, not
  replaced.
- If legacy GitHub Copilot files exist, do not convert them here. Report them
  and point the human to `/migrate-copilot-to-claude-code`.

## Step 3 – Produce files

Sources are files of this kit. `${CLAUDE_SKILL_DIR}` is this skill's
directory; the four entry skills are its siblings. Templates carry the
`.template.md` suffix so that Claude Code does not load a template
`CLAUDE.md`/`AGENTS.md` as instructions; drop the suffix in the target. If any
source is missing, stop and report it (step 4, `bootstrap-neuplny`).

`AGENTS.md` is the always-loaded core of the rules. The two rule parts hold
its sections 3.1, 4.3, 4.4, 5, 6.2, 6.3 and the evidence details of section 8;
Claude Code loads them on demand through their `paths` frontmatter. Always
copy the core and both parts together.

| Source | Target |
| --- | --- |
| `${CLAUDE_SKILL_DIR}/templates/AGENTS.template.md` | `<target>/AGENTS.md` |
| `${CLAUDE_SKILL_DIR}/templates/rules-evidence.template.md` | `<target>/.claude/rules/evidence.md` |
| `${CLAUDE_SKILL_DIR}/templates/rules-discovery.template.md` | `<target>/.claude/rules/discovery.md` |
| `${CLAUDE_SKILL_DIR}/templates/CLAUDE.template.md` | `<target>/CLAUDE.md` |
| `${CLAUDE_SKILL_DIR}/templates/README.template.md` | `<target>/README.md` |
| `${CLAUDE_SKILL_DIR}/templates/PROJECT.template.md` | `<target>/PROJECT.md` |
| `${CLAUDE_SKILL_DIR}/templates/SPEC.template.md` | `<target>/SPEC.md` |
| `${CLAUDE_SKILL_DIR}/templates/TASKS.template.md` | `<target>/TASKS.md` |
| `${CLAUDE_SKILL_DIR}/templates/DECISIONS.template.md` | `<target>/DECISIONS.md` |
| `${CLAUDE_SKILL_DIR}/templates/IDEAS.template.md` | `<target>/IDEAS.md` |
| `${CLAUDE_SKILL_DIR}/templates/LOGS.template.md` | `<target>/LOGS.md` |
| `${CLAUDE_SKILL_DIR}/templates/settings.template.json` | `<target>/.claude/settings.json` |
| `${CLAUDE_SKILL_DIR}/scripts/check-docs.ps1` | `<target>/.claude/scripts/check-docs.ps1` |
| `${CLAUDE_SKILL_DIR}/scripts/log-status.ps1` | `<target>/.claude/scripts/log-status.ps1` |
| `${CLAUDE_SKILL_DIR}/scripts/test-check-docs.ps1` | `<target>/.claude/scripts/test-check-docs.ps1` |
| `${CLAUDE_SKILL_DIR}/scripts/test-status-log.ps1` | `<target>/.claude/scripts/test-status-log.ps1` |
| `${CLAUDE_SKILL_DIR}/templates/gitignore.template` | lines appended to `<target>/.gitignore` |
| `${CLAUDE_SKILL_DIR}/../discover-project/SKILL.md` | `<target>/.claude/skills/discover-project/SKILL.md` |
| `${CLAUDE_SKILL_DIR}/../plan-increment/SKILL.md` | `<target>/.claude/skills/plan-increment/SKILL.md` |
| `${CLAUDE_SKILL_DIR}/../work-task/SKILL.md` | `<target>/.claude/skills/work-task/SKILL.md` |
| `${CLAUDE_SKILL_DIR}/../accept-task/SKILL.md` | `<target>/.claude/skills/accept-task/SKILL.md` |

Copy the scripts and `settings.template.json` byte for byte (no placeholders;
the scripts must stay ASCII). For `.gitignore`: create it from the template if
missing; otherwise append only the missing lines and keep its line endings.
Do not create `.local/`; the hook creates its snapshot on its first run.

The automation needs Windows PowerShell 5.1 (`powershell.exe`). On another
OS, still copy the files, but report that the hook and the checks will not
run there and record it in `PROJECT.md` → "Provozní omezení" only if the
human confirms it.

Integration rule (deterministic):

- Tool is Claude Code → use `CLAUDE.md`, `.claude/rules/` and
  `.claude/skills/` as above. Copy the entry skills and the rule parts
  unchanged, including frontmatter.
- Any other tool → do not create `CLAUDE.md`; place the four entry skills in
  `<target>/docs/workflows/` as `<name>.md` with the frontmatter stripped.
  Keep the rule parts in `.claude/rules/` and the scripts in `.claude/scripts/`
  unchanged: `AGENTS.md` and the entry skills refer to them by that path, and
  a tool that does not load them on its own opens them by that reference. Do
  not create `.claude/settings.json` (hooks are Claude Code only); state in
  the report that `LOGS.md` is then filled only by running
  `.claude/scripts/log-status.ps1` manually. Update the "Jak začít"
  section of `README.md` and section 10 of `AGENTS.md` accordingly. Never
  create both variants.

Placeholder substitution – replace **only** these tokens:

- `{{PROJECT_NAME}}` → project name
- `{{LANGUAGE}}` → documentation language name in Czech (e.g. `čeština`)
- `{{APPROVER}}` → approver name or role
- `{{DATE}}` → today's date `YYYY-MM-DD`

Do not change anything else in the templates. Do not create
`docs/ARCHITECTURE.md` or other optional files.

If the kit's own root `README.md` or `CLAUDE.md` is the target and it
contains the marker `<!-- agentic-starter-kit -->` on its first line, it is
kit documentation, not project rules, and is replaced by the template.

Mode `propose`: show the file list with one-line purpose each and the exact
placeholder values, then **STOP and wait** for explicit "write".
Mode `write`: create the files, then continue.

## Step 4 – Set phase

Only after all files from step 3 exist:

- Empty/partial target → `PROJECT.md` phase `pripraveno-ke-specifikaci`, date today.
- Anything prevented completion → phase `bootstrap-neuplny`, with the concrete
  obstacle and the next safe step in "Bod pokračování".
- Existing project → do not touch the phase.

## Step 5 – Verify (report each item as OK / FAIL / NOT CHECKED)

1. All target files from step 3 exist; no other files were created.
2. Every relative link and anchor in the created files resolves.
3. Every placeholder is substituted (search for `{{`).
4. `TASKS.md`, `DECISIONS.md`, `SPEC.md` contain no real records – only
   sections marked as "Vzor".
5. `PROJECT.md` phase matches step 4.
6. Entry skills have valid frontmatter (`name`, `description`,
   `argument-hint`, `disable-model-invocation`) and are in the location
   chosen by the integration rule.
7. `CLAUDE.md` (Claude Code variant) contains the `@AGENTS.md` import on its
   own line, outside code spans and code blocks.
8. Run `powershell.exe -NoProfile -File .claude/scripts/check-docs.ps1` in the
   target: it ends with `PASS` (for an existing project, report each `FAIL`
   item as a proposed fix; do not change records to satisfy it). Run
   `test-check-docs.ps1` and `test-status-log.ps1` the same way: both `PASS`.
   Quote the last line of each output. Without PowerShell → NOT CHECKED.
9. `.claude/settings.json` is valid JSON with the three hooks; `.gitignore`
   contains every line of the template. The hook itself starts only in a new
   session: report it as NOT CHECKED and tell the human to verify `/hooks`.
10. Both rule parts exist in `.claude/rules/`, start with `---` on the first
   line, their frontmatter holds only `paths`, and every section listed for
   them in the table of `AGENTS.md` section 2 has a heading in the part.
   `AGENTS.md` has fewer than 200 lines.

Static documentation check only. Do not claim the agent workflow was tested.
In particular, the rule parts are not listed under "Memory files" in
`/context all` (observed on Claude Code 2.1.332; that list shows files loaded
at launch); do not present their absence there as a failure or their
on-demand loading as verified.

## Step 6 – Report and stop

Output, in Czech:

- Created / updated / proposed files (three separate lists).
- Verification results from step 5.
- Unverified assumptions and open items.
- Exact next action for the human: `/discover-project` (or the manual
  equivalent for tools other than Claude Code).

Then stop. Do not start a product conversation, suggest a stack, or create
tasks.
