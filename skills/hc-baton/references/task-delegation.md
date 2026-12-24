# Hand off a terminal task

## Deliver the assignment

For recorded work send the full task ID, attempt, revision, worker-visible `task.md` path and action from `hc-score`. Verify the worker can read the assigned version and inputs from its actual machine and cwd. For remote or restricted worktrees copy only required material and verify it after each update.

When scope, baseline and configuration can be confirmed before launch, send the complete task at launch. Launch an empty session (or give an inspection-only first step) only when the actual checkout, model or tier must be verified inside the live terminal before edits. Record **terminal startup** (process, argv, cwd, active model/tier) separately from **task delivery** (confirmed new turn, matching reply or report entry after sending the assignment).

## Route a report

For recorded work have the writer append the entry to `report.md` and send its full ID, attempt, revision, entry number, status and report path. Collect local entries before releasing a worktree or terminal. Read-only workers return their evidence in the terminal and the lead records it when needed.

Use `hc wait` and `hc read` for the default terminal reply. For callbacks the lead resolves its own `$env:HC_TERMINAL_ID` (`$HC_TERMINAL_ID` in POSIX) and verifies the address from the worker's context. Expanding it inside the worker targets the worker itself.

For example, a worker reporting entry 3 to lead `t7` can run `hc send t7 '20261224153000-login/web A1 R2 #3 needs_context <report path>'` and yield. Recheck the route after a lead change. Use a terminal reply if the route is unavailable or outside the worker's permissions. Follow the [send checks](../SKILL.md#3-wait-and-steer) on uncertain delivery.

## Recover a session

Check the recorded address with `hc get` and `hc read`. Verify CLI, model, session, current cwd, actual repository, branch and HEAD before writes. Inspect surviving processes, output, exit details and side effects even after failed launches. Confirm write ownership is `released` (old writer verified stopped and affected paths released) before reassignment; if unproven record `fenced` (`fenced != released`), keep workspace and paths protected, and for Git start a fresh isolated worktree from the verified BASE SHA with a new attempt rechecking inputs and consent. Return evidence to `hc-score` to reconcile the assignment before retrying.

Reuse the verified live session for another review round. Give a new task its own scope and record. For an independent opinion launch a fresh context excluding author conversation.

## Hand a terminal to the user

1. If the child must survive its parent, pass `--outlive-parent` at launch. Check `hc get <t>` for task, `state: live`, `parent` and `die_with_parent`, and read the screen for active work or prompts.
2. For a late request with `die_with_parent: true`, explain it exits with the parent even when attached. The user can attach while the parent stays open; report uncertainty if lifetime is unknown.
3. If survival is required, checkpoint first. Once the original writer stops and releases ownership (verified; otherwise record `fenced` and keep workspace and paths protected), launch a replacement with `--outlive-parent` via a verified resume method or the current task and reports. Recheck address and disclose context loss. Finished terminals also require recovery.
4. Give `hc attach <t>` with live address, cwd, lifetime, current task and next action. Stop sending and retain terminal, worktree and artifacts.
