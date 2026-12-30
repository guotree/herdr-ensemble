# <full task ID> — <goal>

- revision: R0
- attempt: A1

Lead-maintained. Keep `R0` minimal (strip private bindings/routing/restricted consent), instructions self-contained; append events. Omit active attempt without worker.

## Goal and boundary

- Goal: <user wording or durable source, delivery endpoint, Git and retention policy>
- Constraints: <hard requirements, user corrections, exclusions, user-level acceptance goals (not pre-diagnosed defects)>
- Scope and baseline: <machine, workspace, allowed writable paths, protected work, mechanical baseline reference>
- Return and stop: <adjacent `report.md`, mapped path or authorized terminal return, format/callback route, stop conditions (consequential ambiguity, out-of-scope edits, false premise, unexpected drift, two failures on one step)>

## Worker instructions

Read on entry and every update. Match full ID, attempt, revision, workspace and decisions before writing. Acknowledge effective decisions. Own investigation, approach, implementation, self-checks in allowed scope. Delegate no further work.

On a changed revision, restate new instructions, constraints, inputs or checks. Hold affected writes until lead confirmation. No extra turn for first dispatch or unchanged continuation.

Stop at `checkpoint` before edits if plan review is requested. Check repeated instructions against reports and files before acting. Report conflicts, drift or scope gaps and wait.

Append each `checkpoint`, `needs_context`, `needs_replan`, `blocked`, `failed` or `done`. Number from `#1` across revisions per attempt. Include evidence, skipped checks, remaining work and write status. After renewed writes submit a fresh entry even at unchanged A/R. Notify lead `<full ID> <A#> <R#> <#n> <status> <report path>`. Read-only or assigned terminal fallback: return the entry in terminal.

## State and history

Append as events occur; omit unused R0 lines.

- Session and dispatch: <address, lifetime (`--outlive-parent`), path map, ownership `active/fenced/released/readonly`. Log each grant with prior verified #n or 0. Release proof: time, A, terminal, paths, diff, independent stop proof. Also require either fresh hand-back # and settled prompt/finished or verified crash, residual check, saved edits and gaps. Per send: terminal, A/R, action, baseline, `confirmed/not_delivered/unconfirmed` and evidence. Last handled A/#n>
- Decisions and inputs: <local rulings or root `decisions.md` link, verified input versions, failed approaches and why>
- Children: <`tasks/<slot>/task.md` links, prerequisites and readiness evidence, shared exclusions, joint checks>
- Review and release: <delivery, `pending/accepted/reopened`, A/R, latest grant's closing `done` # for writes, decisions, inputs, checks per requirement, evidence, integration SHA, disposable and retained paths. Risk exception: source, time, A, paths, action, protection, evidence. Log intent before acting and outcome after. Freeze unresolved one-use actions.>
