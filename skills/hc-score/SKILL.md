---
name: hc-score
description: Keep resumable hc task context in .hc/ across agents, checkouts and changes of plan. Use before delegated edits, for multi-turn handoffs, shared decisions, stale reports or recovery after lost history.
---

# Keep a task recoverable

The lead owns the goal, boundaries, decisions and independent acceptance. Each worker owns investigation, approach, implementation, self-checks and reports inside its assigned scope. Use `hc-baton` for terminal operations and `hc-voices` for resource policy. Keep private bindings, approvals, credentials and unrelated conversation out of shared records.

## Start with one task

A repeatable one-turn read-only check can stay in the terminal, even a batch of independent checks. Before following up on a terminal-only check, capture its request, reply and evidence in a task record. For writes, dependencies or resumable work, record the task **before dispatch**.

1. Run [New-HcTask.ps1](scripts/New-HcTask.ps1) (`-SpecJson <file>`, or `-WorkspaceRoot`, `-Slug`, `-Goal`, `-Constraints`, `-AllowedPaths`, `-ProtectedPaths`; optional `-TaskId`, `-BaseRef`, `-RecordRoot`, `-BackupDir`, `-PrivatePatches`, `-CoordinatingOnly`, `-ParentTaskDir`/`-Slot`, `-Json`) to create `.hc/<id>/` (or `tasks/<slot>/`), maintain `.hc/.gitignore`, capture the mechanical [baseline](references/recovery.md#before-writes) (`baseline.json`, patches, SHA-256), write `manifest.json` and scaffold minimal `R0` [task.md](templates/task.md). All three helper scripts accept `-SpecJson`; on PowerShell 5.1, use bare `powershell -NoProfile -File` (never `@(...)` after `-File`). On sandbox denial (`Access is denied`, pipeline, or `AuthorizationManager`), use host permission/escalation — never copy scripts into target repos. `-Goal` and `-Constraints` are worker-shareable: strip private model bindings, routing notes and restricted consent before creating the record or prompt.
2. Keep initial `task.md` minimal (goal, constraints, scope, baseline ref, return route, stop conditions); never pre-diagnose internals, draft check scripts or build trial outputs before dispatch. Label assumptions and link large inputs by version.
3. Make worker instructions self-contained (a child may lack skills). Writers append to adjacent `report.md`; lead records read-only terminal replies. Provide [report format](templates/report.md) inline or as a mapped readable copy.
4. Append decisions, sessions, owned paths and acceptance as events occur. Child tasks carry only applicable constraints, input versions and parent link; root tracks dependencies, joint checks and history across splits and mode changes ([changing owners](references/recovery.md#split-and-rejoin)). Only the lead dispatches.

## Exchange work

- Start at `R0`; bump `R` only when instructions, constraints, inputs or checks change ([decisions and dependencies](references/decisions.md)).
- Reserve `A1` before dispatch; increment `A` only on replacement/restart (never reuse). Live continuation keeps `A`. Record expected ID, attempt, revision, workspace and returned address immediately.
- Send full ID, attempt, revision, task path and action; verify worker access and collect local entries before release.
- Treat notifications as pointers. Validate `-TaskDir` (`task.md`, `report.md` or `-ReportPath`, and optional `-Notification`) with [Test-HcTaskState.ps1](scripts/Test-HcTaskState.ps1), then match ID, attempt, revision, decisions, inputs and output. Use [recovery rules](references/recovery.md) for stale, duplicate, missing or conflicting evidence.

## Accept or resume

Verify requested behavior independently against current requirements, diffs and checks; map each requirement to observable evidence. Track delivery, acceptance and integration separately; preserve skipped checks, open items and next owner.

Run [Test-HcTaskState.ps1](scripts/Test-HcTaskState.ps1) with `-CheckAccept`, `-WriteOwnership` and `-DeliveryOutcome` (writes require `released` + `confirmed` and a matching active `A# R#` `done` entry; read-only requires `readonly` + `confirmed`, or pass `-LeadRecordedReply` when the lead recorded the terminal reply without a report file; pass `-ReportPath` for replacement attempts using a separate report file). Never accept `fenced` or `unconfirmed` ([ownership rules](references/recovery.md#resume-or-reassign)). Route blocking prompts by [authority domain](references/decisions.md#rulings-on-blocking-questions).

On handoff or interruption [reconcile the task](references/recovery.md#resume-or-reassign) first. Retain records for active dependents, takeover or requested history. Never delete shared `.hc/` recursively; clean owned disposable non-Git records via [Remove-HcTaskRecord.ps1](scripts/Remove-HcTaskRecord.ps1) ([release and cleanup](references/recovery.md#release-and-cleanup)).
