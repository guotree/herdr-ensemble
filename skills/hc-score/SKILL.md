---
name: hc-score
description: Keep resumable hc task context in .hc/ across agents, checkouts and changes of plan. Use before delegated edits, for multi-turn handoffs, shared decisions, stale reports or recovery after lost history.
---

# Keep a task recoverable

The lead owns the request, decisions and acceptance. Each worker owns its reports. Use `hc-baton` for terminal operations and `hc-voices` for resource policy when applicable. Keep private bindings, approvals, credentials and unrelated conversation out of shared records.

## Start with one task

A repeatable one-turn read-only check can stay in the terminal, including a batch of independent checks. Before following up on a terminal-only check, capture the original request, reply and evidence in a task record. For writes, dependencies or resumable work, record the task **before dispatch**.

1. Create `<workspace-root>/.hc/<id>/task.md` from [task.md](templates/task.md). Use a unique timestamp and short slug, e.g. `20261224153000-login`. Create exclusively and retry collisions with a suffix. For a read-only target place records in a writable external directory and retain its path. When storing records in Git, add `*` to `.hc/.gitignore` once, preserving existing entries.
2. Keep the user's goal, reasons, hard limits, corrections and delivery boundary recoverable at the root. Preserve decisive wording or a durable source. Label assumptions separately. Map each requirement to an observable check. Link large inputs by version and section.
3. Before edits capture the [workspace baseline](references/recovery.md#before-writes). Make the worker instructions in the task self-contained. Workers append to `report.md` beside their `task.md` by default. The lead records terminal replies for read-only workers. Supply the [report format](templates/report.md) inline or as a readable copy. For a different return path, record both the worker and lead locations. A child may have no skills installed.
4. For independently owned assignments add `tasks/<slot>/task.md` recursively. The full ID includes the root and slot path, e.g. `20261224153000-login/api`. Give each child only its applicable requirements, decision meanings, exact input versions and parent link. Record dependencies and joint checks in the parent. Keep the root ID and prior evidence across splits, joins and changes of orchestration. See [changing owners](references/recovery.md#split-and-rejoin). Only the lead dispatches.

## Exchange work

- Start each task at `R0`. Increment its revision when instructions, constraints, input versions or checks change. Progress, addresses and sibling activity leave it stable. For shared or superseded rulings follow [decisions and dependencies](references/decisions.md).
- Reserve `A1` before the first dispatch. Increment the attempt when replacing the worker or restarting the assignment. A live continuation keeps its attempt. A coordinating parent with no active worker keeps its last attempt in history. Never reuse a prior attempt number. Record the expected task ID, attempt, revision, workspace and worker-visible paths before sending. Record the returned address immediately.
- Send the full ID, attempt, revision, task path and required action. Verify access from the worker's actual location. For remote or restricted workspaces map both paths, refresh copies on revisions and verify contents. Collect local entries in order before release, preserving earlier reports.
- Treat a notification as a pointer. Read the matching report entry. Match ID, attempt, revision, applicable decisions, input versions and actual output before acting. Record the last handled entry and outcome. Use the [recovery rules](references/recovery.md) for stale, duplicate, missing or conflicting evidence.

## Accept or resume

Verify the requested behavior against the user's current requirements, actual changes and checks. Record the accepted attempt, revision, inputs, output and evidence in the task. Track delivery, acceptance and integration separately. Preserve skipped checks, open questions and the next owner.

On handoff or interruption [reconcile the task](references/recovery.md#resume-or-reassign) before dispatch. Retain evidence needed for active dependents, takeover or requested history. After final delivery collect requested artifacts, then remove only disposable non-Git task records created for this work and their empty root.
