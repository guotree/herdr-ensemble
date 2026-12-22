# Multi-turn delegation and recovery

## Match the record to the work

A short check can finish in the terminal. Cite existing files, sections or commit IDs for substantial input. If only the output is large, specify an output path and ask for a summary. Use a shared record when decisions can change, history may be lost, or another worker may take over. Duration alone is a poor guide.

Use an existing ticket or project document if it supports the same handoff. Otherwise choose a unique task ID and a directory such as `.hc/<task-id>/` under the lead workspace. A caller can supply its own root, e.g. a chorus task directory. Record any custom location in the caller's index or handoff. Keep scratch files local, e.g. with a `.gitignore` containing `*` inside a new dedicated scratch directory. Respect existing tracked records.

- The lead owns the [brief](../templates/brief.md). Write scope, checks, current decisions, handoff boundary and locations before launch. Add the returned address immediately. Put current decisions first, explicitly supersede older ones and archive long discussion.
- The current worker owns the [report](../templates/report.md). Refresh the latest snapshot at milestones, questions, blockers, handoff and completion. Include the decision ID **and what it requires**, next action and evidence. Keep concerns and skipped checks visible. Archive an earlier snapshot if needed before changing writers.
- Store long output under `artifacts/` or link existing material. Assign each output a writer. Send only the task ID, change or question, and a pointer.

## Route a report

By default the worker replies in its terminal and the lead uses `hc wait` and `hc read`. For an active callback, the **lead** reads `$env:HC_TERMINAL_ID` in its own PowerShell session before dispatch (`$HC_TERMINAL_ID` in a POSIX shell). Verify the lead's address and put the resolved value in the brief. Expanding that variable inside the worker would target the worker itself.

For example, if the lead is `t7`, give the worker this instruction in the brief: “When done or blocked, run `hc send t7 '<task ID, summary and report path>'`. Do not use any other tools after reporting.” Recheck the route when the lead changes. If the address is missing, unreachable from the worker's machine, or sending is outside its tool permissions, use the terminal reply. For uncertain delivery follow the [send checks](../SKILL.md#3-wait-and-steer).

## Make the paths real

Resolve input and output from the worker's cwd and machine. Give absolute paths and check the worker can read the right revision and write to the designated location. A fresh worktree lacks the main tree's uncommitted files. See [operations](ops-and-recovery.md). If the worker can write only locally, place inputs in its worktree as needed and collect its report before cleanup. For strict read-only work ask for a short answer with evidence locations and have the lead record it. For WSL or remote machines record both paths, transfer required files explicitly and verify the destination copy.

## Example exchange

1. Lead requests a compatibility comparison. D1 proposes removing `name`. Worker saves the analysis under `artifacts/options.md` and reports `needs_context` with the question “Are legacy clients still deployed?”
2. Lead checks the relevant evidence and updates the brief to “D2 supersedes D1. Keep name for one release alongside displayName.” Notify the worker to reread D2 through the state-appropriate send path.
3. Worker acknowledges both fields in the report, implements and tests, then reports `done` with the commit and evidence. The lead checks both actual fields and old-client behavior. A decision label alone can hide a stale interpretation.

## Recover without replaying work

1. Locate the brief and latest report. Check the address and task with `hc get --json <t>` and `hc read <t>`. JSON `cwd` is the launch directory. Compare `foreground.cwd` when available with the intended worktree. Confirm the current directory, repository root, branch and HEAD from the worker's context before resuming writes. Resolve any mismatch or missing location first. Inspect artifacts, `git status --short --untracked-files=all`, staged and unstaged diffs, log and changes from recorded BASE to HEAD. Reconstruct missing or stale reports from evidence. Check side effects even after an uncertain send or failed launch.
2. **Still running** — wait, answer the outstanding question or correct the current worker. **Already delivered** — validate against the current brief before deciding what remains. **Exited or failed** — inspect the exit reason, last output, uncommitted work and any surviving writers. Terminal state describes the CLI. Report `done` requests acceptance from the lead.
3. Before reassignment, establish that the old writer has stopped or explicitly relinquished ownership. Resolve uncertainty first. Preserve partial work, save the old report as needed, update the brief with the new owner, remaining work and current decisions. Ask the successor to reconcile the existing files and commits before continuing. Recheck once and record acceptance in the caller's record or brief.

## Keep the intended context

Reuse the same live session for another review round, giving a new task its own scope and record. For an independent opinion launch a fresh context with the relevant evidence, excluding author conversation.

## Hand a terminal to the user

1. If the child must survive its parent, add `--outlive-parent` to `hc run` at launch. Check `hc get <t>` for the expected task, `state: live`, `parent` and `die_with_parent`. Check the screen for active work and pending prompts.
2. For a late request with a parent and `die_with_parent: true`, explain that the current address lasts only while both programs run. The user can attach immediately while the parent stays open. Attaching leaves that lifetime unchanged. If lifetime is unknown, report the uncertainty.
3. If survival is required for a parent-bound session, checkpoint first. After the original writer stops or releases ownership, start a replacement with `--outlive-parent` using a verified CLI resume method or the brief and report. Recheck the new address and disclose any context loss. A finished terminal also requires recovery.
4. Give the user `hc attach <t>` with the actual live address, cwd, lifetime, current task and next action. Stop sending and retain the terminal, worktree and artifacts for the user.
