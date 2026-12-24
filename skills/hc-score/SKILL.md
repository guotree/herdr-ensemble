---
name: hc-score
description: Keep resumable hc task context in .hc/ across agents, checkouts and changes of plan. Use before delegated edits, for multi-turn handoffs, shared decisions, stale reports or recovery after lost history.
---

# Keep a task recoverable

The lead owns the goal, boundaries, decisions and independent acceptance. Each worker owns investigation, approach, implementation, self-checks and reports inside its assigned scope. Use `hc-baton` for terminal operations and `hc-voices` for resource policy. Keep private bindings, approvals, credentials and unrelated conversation out of shared records.

## Start with one task

A repeatable one-turn read-only check can stay in the terminal, even a batch of independent checks. Before following up on a terminal-only check, capture its request, reply and evidence in a task record. For writes, dependencies or resumable work, record the task **before dispatch**.

1. Create `<workspace-root>/.hc/<id>/task.md` from [task.md](templates/task.md). Use a unique timestamp and short slug, e.g. `20261224153000-login`. Create exclusively; retry collisions with a suffix. For a read-only target place records in a writable external directory and retain its path. When storing records in Git, add `*` to `.hc/.gitignore` once, preserving existing entries.
2. Fill only the minimal core needed to start safely: user goal and delivery boundary, hard constraints and corrections, writable scope, mechanical pre-write baseline, stop conditions, identity and return route. Do not diagnose target internals, draft check scripts or build trial outputs to populate the initial task; anything the worker can discover goes to them. Label assumptions separately and link large inputs by version and section.
3. Before edits capture the [workspace baseline](references/recovery.md#before-writes). Make worker instructions self-contained. Workers append to `report.md` beside their `task.md` by default; the lead records terminal replies for read-only workers. Supply the [report format](templates/report.md) inline or as a readable copy; map both paths if they differ. A child may have no skills installed.
4. Append decisions, session details, owned disposable paths and independent acceptance as events occur. For independently owned assignments add `tasks/<slot>/task.md` recursively; the full ID includes the root and slot path, e.g. `20261224153000-login/api`. Give each child only applicable constraints, decision meanings, exact input versions and parent link. Track dependencies and joint checks in the parent, keeping the root ID across splits, joins and mode changes. See [changing owners](references/recovery.md#split-and-rejoin). Only the lead dispatches.

## Exchange work

- Start each task at `R0`. Increment its revision when instructions, constraints, input versions or checks change. Progress, addresses and sibling activity leave it stable. For shared or superseded rulings follow [decisions and dependencies](references/decisions.md).
- Reserve `A1` before the first dispatch. Increment the attempt when replacing the worker or restarting the assignment. A live continuation keeps its attempt. A coordinating parent with no active worker keeps its last attempt in history. Never reuse a prior attempt number. Record the expected task ID, attempt, revision, workspace and worker-visible paths before sending. Record the returned address immediately.
- Send the full ID, attempt, revision, task path and required action. Verify access from the worker's actual location. For remote or restricted workspaces map both paths, refresh copies on revisions and verify contents. Collect local entries in order before release, preserving earlier reports.
- Treat a notification as a pointer. Read the matching report entry. Match ID, attempt, revision, applicable decisions, input versions and actual output before acting. Record the last handled entry and outcome. Use [recovery rules](references/recovery.md) for stale, duplicate, missing or conflicting evidence.

## Accept or resume

Verify the requested behavior independently against the user's current requirements, actual changes and checks. At acceptance, map each user requirement to an observable check and record evidence and outcome. Record the accepted attempt, revision, inputs, output and evidence in the task. Track delivery, acceptance and integration separately. Preserve skipped checks, open questions and the next owner.

For write attempts, accept only a `released` attempt with `confirmed` delivery (read-only tasks need confirmed delivery); unproven stop/release is `fenced` (`fenced != released`), not acceptable and keeps paths protected. Rule by [authority domain](references/decisions.md#rulings-on-blocking-questions); resolve `unconfirmed` sends before resending.

On handoff or interruption [reconcile the task](references/recovery.md#resume-or-reassign) before dispatch. Retain evidence needed for active dependents, takeover or requested history. Never delete a shared `.hc/` directory recursively; after final acceptance and collection, clean only owned disposable non-Git records following [release and cleanup](references/recovery.md#release-and-cleanup).
