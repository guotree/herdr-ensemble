---
name: hc-score
description: Keep resumable hc task context in .hc/; use before edits or recovery.
---

# Keep a task recoverable

Lead sets scope/goal, rules, accepts; worker acts/checks/reports. `hc-baton` terminals, `hc-voices` policy. Keep credentials/bindings/approvals/chat private. Log intent before sends/replacement/takeover/merge/irreversible cleanup, outcome after. On interruption verify effects first.

## Start with one task

Repeatable read-only + scoped same-session follow-ups stay terminal. Writes/dependencies/handoffs/resumable or multi-worker tasks: record task + prior request/reply/evidence pre-dispatch.

1. Use host native file tools for `.hc/<id>/task.md` (or `tasks/<slot>/task.md`) from [task.md](templates/task.md), new unique timestamp ID. Protect siblings. Resume: verify referenced full ID AND workspace/recorded map, never prompt/file/hash alone; pause if unclear. `.hc/.gitignore` has `*` once preserving existing entries. Strip bindings/routing/restricted consent before records/prompts.
2. **Pre-write baseline:** Git branch, `HEAD`/BASE, `git status --short --untracked-files=all`, `git diff`/`git diff --cached`; prefer isolated worktree. Non-Git/uncommitted/untracked/ignored: allowed/protected paths, digests, restorable copies **outside** `.hc/` pre-overwrite, no backups/diffs inside. [recovery](references/recovery.md) only for fault/crash/interrupt, reassignment, `fenced`, split/rejoin, explicit `.hc/` cleanup (targeted); skip normal dispatch/hand-back.
3. Minimal goal, bounds, paths, baseline, return/stops; label assumptions, version inputs. No prediagnosis/check scripts/outputs.
4. Self-contained instructions; writers append `report.md`, lead logs read-only replies; [format](templates/report.md) inline/mapped.
5. Event-log decisions/sessions/owned paths/acceptance; children carry parent link/constraints/input versions; root tracks dependencies/joint checks/split-mode ([owners](references/recovery.md#split-and-rejoin)); only lead dispatches. Keep independent tasks, historical versions/effective `R`, send outcomes, last handled report, ownership/acceptance recovery-verifiable.

## Exchange work

- Start `R0`; bump only on instruction/constraint/input/check change ([decisions](references/decisions.md)). On such `R` bump, executor sends changed-constraint restatement, holding affected writes until Lead confirms (stop if mismatched/unclear). Ordinary first dispatches/unchanged-constraint continuations add no extra round-trip.
- Reserve `A1` before dispatch; increment only on replace/restart (never reuse); live continuation keeps `A`. Record ID/attempt/revision/workspace/address now.
- **Send:** pre-send baseline (turn/report/artifacts); pending intent before send; attributable outcome/evidence (tracked `Session and dispatch`; standalone host evidence, pause if lost). Send full ID/attempt/revision/path/action; verify access; collect entries pre-release.
- Read `task.md`/`report.md` (or mapped) natively; match ID/attempt/revision/decisions/inputs/output/terminal state. Compare entry to last handled; advance only complete verified consecutive entries. Stale/duplicate/missing/conflict/`fenced`: [r](references/recovery.md#resume-or-reassign).

## Accept, replace, merge or resume

**Accept:** verify behavior/diff/protections/tests independently. Require current eligible ID/`A/R`, matching inputs/decisions, confirmed relevant sends. Log delivery, `pending/accepted/reopened`, integration, gaps/owner. Log writable hand-back time, `A`, terminal, protected paths, diff and process evidence. Matching report + settled prompt/finished + no writer => `released`. Stop unproven, surviving writer or conflict => `fenced` even if idle + `done`. Writes require `released` + `done`. Read-only: `readonly` + matching terminal evidence (no `done`). Never accept `fenced`/`unconfirmed` ([o](references/recovery.md#resume-or-reassign)); prompts [a](references/decisions.md#rulings-on-blocking-questions).

**Replace:** preserve old `A`/output/remaining work; reuse paths only after `released`; protected/`fenced`: fresh isolated Git worktree from verified BASE + separate report path, or recorded risk exception for non-Git same-path. Recheck inputs/auth pre-new `A`.

**Resume:** before authorizing same-session writes after release, verify valid assignment/inputs/consent/exclusive scope and record a new `active` interval.

**Merge:** require valid current acceptance, allowed delivery, matching target/content/dependencies/reviews; verify target/joint checks/squash/cherry-pick/revert.

**Cleanup:** retain `.hc/<id>/` (clean only on explicit user request). Gates: terminals (`released`/`readonly`, no dependents/takeover); worktrees clean/recoverable; deliverables/backups collected/recoverable, dependents/takeover/retention before disposal; shared `.hc/` `released`/`readonly`, acceptance, artifacts collected, no live terminal/dependents/takeover/protection. Then [cleanup](references/recovery.md#release-and-cleanup) non-recursive: per-path ownership/type/location/parent/dependents/protection; skip siblings/unknown/legacy/protected/unaccepted/surviving-writer; never follow symlinks/junctions, unlink only owned releasable links; outside-scope retained record logs pending deletion intent before deleting + `deleted`/`skipped`/`retained`+reason; risk exception only listed action/resource, keep `fenced`.

Handoff/interruption: use [r](references/recovery.md); keep audit/dependents/takeover/history.
