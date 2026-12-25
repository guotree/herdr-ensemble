---
name: hc-score
description: Keep resumable hc task context in .hc/ across agents, checkouts and changes of plan. Use before delegated edits, for multi-turn handoffs, shared decisions, stale reports or recovery after lost history.
compatibility: Standalone for task records; pair with hc-baton for delegation.
---

# Keep a task recoverable

The lead owns the goal, boundaries, decisions and independent acceptance. Each worker owns investigation, approach, implementation, self-checks and reports inside its assigned scope. Use `hc-baton` for terminal operations and `hc-voices` for resource policy. Keep private bindings, approvals, credentials and unrelated conversation out of shared records.

## Start with one task

A repeatable read-only check can stay in the terminal, including a batch of independent checks and same-session in-scope clarifications or follow-ups. Before escalating a terminal-only check into persistent or multi-worker tracked work, capture its request, reply and evidence in a task record. For writes, dependencies, cross-session handoffs or resumable work, record the task **before dispatch**.

1. Use the host's native file tools to create `.hc/<id>/task.md` (or `tasks/<slot>/task.md`) exclusively from [task.md](templates/task.md) with a unique timestamp and slug (e.g. `20261224153000-login`). When recording inside a Git repo, ensure `.hc/.gitignore` contains `*` once (preserving existing entries). Capture the [workspace baseline](references/recovery.md#before-writes) via Git (`rev-parse`, `status`, `diff`), or explicit digests/backups only when editing outside Git or over uncommitted local files. Goal and constraints are worker-shareable: strip private model bindings, routing notes and restricted consent before creating the record or prompt.
2. Keep initial `task.md` minimal (goal, constraints, scope, baseline ref, return route, stop conditions); never pre-diagnose internals, draft check scripts or build trial outputs before dispatch. Label assumptions and link large inputs by version.
3. Make worker instructions self-contained (a child may lack skills). Writers append to adjacent `report.md`; lead records read-only terminal replies. Provide [report format](templates/report.md) inline or as a mapped readable copy.
4. Append decisions, sessions, owned paths and acceptance as events occur. Child tasks carry only applicable constraints, input versions and parent link; root tracks dependencies, joint checks and history across splits and mode changes ([changing owners](references/recovery.md#split-and-rejoin)). Only the lead dispatches.

## Exchange work

- Start at `R0`; bump `R` only when instructions, constraints, inputs or checks change ([decisions and dependencies](references/decisions.md)).
- Reserve `A1` before dispatch; increment `A` only on replacement/restart (never reuse). Live continuation keeps `A`. Record expected ID, attempt, revision, workspace and returned address immediately.
- Send full ID, attempt, revision, task path and action; verify worker access and collect local entries before release.
- Treat notifications as pointers. Read `task.md` and `report.md` (or the assigned separate report path) directly with native file tools, then match ID, attempt, revision, decisions, inputs and actual output or terminal state. Use [recovery rules](references/recovery.md) for stale, duplicate, missing or conflicting evidence.

## Accept or resume

Verify requested behavior independently against current requirements, diffs and checks; map each requirement to observable evidence. Track delivery, acceptance and integration separately; preserve skipped checks, open items and next owner.

Verify deliverables directly against requirements, diffs, checks and live terminal state (reading `task.md`, `report.md` or any separate report path natively). Writes require verified `released` + `confirmed` delivery and a matching active `A# R#` `done` entry; read-only requires `readonly` + `confirmed` delivery (lead-recorded terminal reply when no report file exists). Never accept `fenced` or `unconfirmed` ([ownership rules](references/recovery.md#resume-or-reassign)). Route blocking prompts by [authority domain](references/decisions.md#rulings-on-blocking-questions).

On handoff or interruption [reconcile the task](references/recovery.md#resume-or-reassign) first. Retain `.hc/<id>/` records locally by default (ignored via `.hc/.gitignore`) for audit, dependents, takeover or history. Never delete shared `.hc/` recursively; only when the user explicitly requests cleanup, remove verified owned disposable files non-recursively following [release and cleanup](references/recovery.md#release-and-cleanup).
