# <full task ID> — <goal>

- revision: R0
- attempt: A1

Lead-maintained. Keep `R0` minimal (strip private bindings/routing/restricted consent), instructions self-contained; append events. Omit active attempt without worker.

## Goal and boundary

- Goal: <user wording or durable source, delivery endpoint, Git and retention policy>
- Constraints: <hard requirements, user corrections, exclusions, user-level acceptance goals (not pre-diagnosed defects)>
- Scope and baseline: <machine, workspace, allowed writable paths, protected work, mechanical baseline reference>
- Return and stop: <adjacent `report.md` or mapped path, format/callback route, stop conditions (consequential ambiguity, out-of-scope edits, false premise, unexpected drift, two failures on one step)>

## Worker instructions

Read on entry and every update. Match full ID, attempt, revision, workspace and decisions before writing. Acknowledge effective decisions. Own investigation, approach, implementation, self-checks in allowed scope. Delegate no further work.

On a follow-up that changes requirements/inputs/rulings (`R` bump), send restatement of changed constraints and hold affected writes until lead confirms; stop if mismatched/unclear. Ordinary first dispatches/unchanged-constraint continuations need no extra round-trip.

When plan approval is requested, stop at `checkpoint` before target edits. On repeated instructions check report/current files first. Stop on mismatch, conflicts, unexpected edits or out-of-scope work; report gap, wait for lead.

Append report entry at each `checkpoint`, `needs_context`, `needs_replan`, `blocked`, `failed` or `done`. Start `#1` per attempt; number across revisions. State evidence, skipped checks, remaining work, stopped-writing; notify lead `<full ID> <A#> <R#> <#n> <status> <report path>`. Read-only: return entry in terminal for lead to record.

## State and history

Append as events occur; omit unused R0 lines.

- Session and dispatch: <address, lifetime (`--outlive-parent`), path mapping, ownership `active/fenced/released/readonly` (`fenced != released`); `released` basis: hand-back (report ID, terminal, settled prompt/finished) or pre-first-report crash (missing report, termination, residual process, saved edits, unknowns); record time, paths, diff/no writer; per send: terminal, A/R, action, baseline, outcome `confirmed/not_delivered/unconfirmed`, evidence; last handled A/#n>
- Decisions and inputs: <local rulings or root `decisions.md` link, verified input versions, failed approaches and why>
- Children: <`tasks/<slot>/task.md` links, prerequisites and readiness evidence, shared exclusions, joint checks>
- Review and release: <delivery, lead acceptance (`pending/accepted/reopened`, attempt, revision, decisions, inputs, `requirement -> check -> evidence`), integration SHA, owned disposable paths, retained items, optional fenced risk exception (source, time, attempt, paths, action, protection, evidence)>
