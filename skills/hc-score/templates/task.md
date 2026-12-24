# <full task ID> — <goal>

- revision: R0
- attempt: A1

Lead-maintained. Fill only the minimal core needed to start safely at `R0`, keep worker instructions self-contained, and append state as events occur. Omit the active attempt while coordinating without a worker.

## Goal and boundary

- Goal: <user wording or durable source, delivery endpoint, Git and retention policy>
- Constraints: <hard requirements, user corrections, exclusions, user-level acceptance goals (not pre-diagnosed defect lists)>
- Scope and baseline: <machine, workspace path, allowed writable paths, protected work, mechanical pre-write baseline reference>
- Return and stop: <adjacent `report.md` or mapped path, report format/callback route, stop conditions (consequential ambiguity, out-of-scope edits, false premise, unexpected drift, two failures on one step)>

## Worker instructions

Read this task on entry and on every update. Match the full ID, attempt, revision, workspace and applicable decisions before writing. Acknowledge effective decisions in your own words. You own investigation, findings, concrete approach, implementation and self-checks inside the allowed scope. Delegate no further work.

On repeated instructions check your report and current files before repeating an action. Stop on mismatch, conflicting instructions, unexpected edits or work outside scope, report the gap and wait for the lead.

Append a report entry at each `checkpoint` (including a requested plan-review stop before edits), `needs_context`, `needs_replan`, `blocked`, `failed` or `done`. Start at `#1` for each attempt and keep numbering across revisions. State evidence, skipped checks, remaining work and whether you have stopped writing. Notify the lead with `<full ID> <A#> <R#> <#n> <status> <report path>`. For a read-only assignment return the entry in the terminal for the lead to record.

## State and history

Append as events occur; omit unused lines at R0.

- Session and dispatch: <terminal address, lifetime (e.g. `--outlive-parent`), path mapping, write ownership (`active / fenced / released`; `fenced != released`), per send: terminal, attempt, action, outcome (`confirmed / not_delivered / unconfirmed`) and evidence, pending action or confirmed outcome, last handled attempt and entry>
- Decisions and inputs: <local rulings or root `decisions.md` link, verified input versions, failed approaches to avoid and why>
- Children: <`tasks/<slot>/task.md` links, prerequisites and readiness evidence, shared exclusions, joint checks>
- Review and release: <delivery evidence, independent lead acceptance (`pending / accepted / reopened`, attempt, revision, decisions, inputs, output, `requirement -> observable check -> evidence/result`), integration status and target revision, owned disposable paths created by this run, retained items>
