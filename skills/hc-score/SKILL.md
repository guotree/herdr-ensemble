---
name: hc-score
description: Keep hc tasks recoverable across edits, handoffs, shared decisions and interrupted sessions.
---

# Keep a task recoverable

Only the lead dispatches, rules, edits tasks/decisions and accepts. Workers investigate, implement, check and report. Use `hc-baton` for terminals and `hc-voices` for policy. Exclude credentials, private routing, bindings, approvals and chat from shared records and prompts.

## Start with one task

Repeatable read-only checks (including independent batches and scoped same-session follow-ups) can stay in terminals. Before dispatching writes, dependent tasks, handoffs or resumable work, capture the task and any prior request, reply and evidence.

1. Use native file tools and [task.md](templates/task.md). Create a fresh `.hc/<id>/task.md` with a unique timestamped ID or a child `tasks/<slot>/task.md`. Protect siblings. Resume only by referenced full ID plus verified workspace or recorded mapping. Prompt/file/hash matches alone never suffice. Preserve `.hc/.gitignore` entries with `*` once.
2. Before writes capture Git branch, HEAD/BASE, `git status --short --untracked-files=all` and staged/unstaged diffs. Prefer isolation. For non-Git or uncommitted/untracked/ignored inputs record allowed/protected paths and digests. Make restorable copies before overwrite. Keep backups and diffs outside `.hc/`.
3. Give self-contained goals, bounds, assumptions, baseline, versioned inputs, return route and stops. Leave diagnosis, scripts and trial outputs to workers. Provide [report format](templates/report.md) inline or mapped. Writers append to their assigned `report.md`. Lead records read-only replies or complete numbered worker entries on authorized terminal fallback.
4. Root tracks decisions, dependencies, child links, joint checks and history across modes. Children carry parent link, relevant constraints and input versions. Append events as they occur.

## Exchange work

- Start `A1 R0`. Replace/restart increments `A`, live continuation keeps it. Record full ID, A/R, workspace and scope before dispatch, then map the returned address.
- Bump `R` only for changed instructions, constraints, inputs or checks. Publish first. On changed revisions require restatement and lead confirmation before affected writes. No extra turn for first sends or unchanged continuations.
- Log intent before sends, replacement, takeover, merge, risk actions or irreversible cleanup and outcome after. Check effects before replay. Freeze unresolved one-use permissions.
- For each send log terminal, A/R, action, prior turn/report/artifacts and attributable outcome. Send ID, A/R, task path and action. Verify access. Read task and assigned reports directly with native tools. Collect entries before release. Advance only through verified consecutive reports per A.

## Accept, replace, merge or resume

**Write scope:** One writer per real resource. Before granting writes verify assignment, inputs, consent and exclusive scope. Reconcile the report tail, reopen affected acceptance and joint checks, then log `active` with the verified report tail #n (0 for new A). Repeat before reactivating even the same A/R. Only later entries tied to this grant count.

**Hand-back:** Log time, A, terminal, protected paths, diff and independent evidence ruling out live writers (process check or enforced loss of write access). Require a report handing back this grant plus settled prompt or finished terminal for normal `released`. Idle, `done` or self-report alone cannot prove stop. On conflict, surviving writer or uncertain stop mark `fenced` and protect the scene.

**Accept:** Require eligible ID/A/R, matching inputs and rulings, confirmed relevant sends and independent behavior/diff/protection/test checks. Writes need `released` and the matching `done` that closed the latest grant. Read-only needs `readonly` and matching terminal evidence. Never accept `fenced` or `unconfirmed`. Log delivery, acceptance (`pending/accepted/reopened`), integration, gaps and owner separately.

**Merge:** Recheck acceptance, endpoint, target, exact content, dependencies and reviews. Verify actual target and joint checks, including squash/cherry-pick/revert.

## Conditional references

Skip these for routine dispatch and return.

- Blocking questions or changed requirements, constraints, inputs or checks: [decisions and consumers](references/decisions.md).
- Faults, interruption, cross-session recovery, stale/partial/duplicate/conflicting or missing reports, `fenced`, replacement or split/rejoin: [recovery](references/recovery.md). Preserve prior attempts, verified work and remaining scope. Reuse writable paths only after release. For protected Git paths use a fresh isolated worktree at verified BASE and a separate report under new A. Non-Git reuse while fenced requires a recorded user risk exception for that action and resource.
- Retain `.hc/` by default. Only on explicit request use [per-path cleanup](references/recovery.md#release-and-cleanup). Never delete recursively or follow links. Preserve protected items, dependents, takeover and evidence outside the deletion scope.
