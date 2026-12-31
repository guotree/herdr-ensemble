# Hand off a terminal task

## Deliver the assignment

For recorded work send the full task ID, attempt, revision, worker-visible `task.md` path and action from `hc-score`. Verify the worker can read the assigned version and inputs from its actual machine and cwd. For remote or restricted worktrees copy only required material and verify it after each update.

Send the complete task at launch when scope, baseline and configuration verify upfront; otherwise follow the entry's empty-boot check and record startup separately from task delivery.

## Route a report

For recorded work have the writer append the entry to `report.md` (or its assigned separate report path when replacing a `fenced` attempt per `hc-score`) and send its full ID, attempt, revision, entry number, status and report path. Collect local entries before releasing a worktree or terminal. Read-only workers return their evidence in the terminal and the lead records it when needed.

Use `hc wait` and `hc read` for the default terminal reply. Keep direct terminal-only replies concise (roughly <= 80 display lines) so PTY scrollback does not truncate the top; treat `[hc] incomplete` as incomplete evidence and pause acceptance until missing sections are retrieved. For writable tasks, write larger deliverables to a mapped report file; for read-only workers without write scope, return one concise terminal entry, or request missing sections in a scoped follow-up only when multi-turn consent is authorized or newly approved. For callbacks the lead resolves its own `$env:HC_TERMINAL_ID` (`$HC_TERMINAL_ID` in POSIX) and verifies the address from the worker's context. Expanding it inside the worker targets the worker itself.

For example, a worker reporting entry 3 to lead `t7` can run `hc send t7 '20261224153000-login/web A1 R2 #3 needs_context <report path>'` and yield. Recheck the route after a lead change. Use a terminal reply if the route is unavailable or outside the worker's permissions. Follow the [send checks](../SKILL.md#3-wait-and-steer) on uncertain delivery.

## Recover a session

Check the recorded address with `hc get` and `hc read`. Verify CLI, model, session, current cwd, actual repository, branch and HEAD before any task send (including read-only or planning). Inspect surviving processes, output, exit details and side effects even after failed launches. Verify `released`/`readonly` per `hc-score` before reassignment; apply `hc-score` `fenced` rules otherwise.

Reuse the verified live session for another review round. Give a new task its own scope (and its own record when tracked via `hc-score`). For an independent opinion launch a fresh context excluding author conversation.

## Scope granularity and session reuse

Apply this three-tier dispatch gate before launching a new terminal:

| Tier | When it applies | Dispatch action |
| --- | --- | --- |
| Direct (no `hc run`) | Trivial bounded local work (~1–3 reads/edits/commands, low context pollution) with no explicit delegation, capability/cost tier, sandbox isolation or independent review requirement. | Lead completes the work directly without cold-starting a terminal. |
| Single-worker batch or warm reuse | End-to-end bounded work (investigate → plan → implement → self-check), or consecutive lightweight same-domain tasks with no independence requirement. | Bundle sequential micro-tasks into one numbered checklist brief for a single worker to finish in one `done` hand-back, or send scoped follow-ups to the same verified warm session via `hc send`. |
| Multi-worker cold spawn | Truly parallel disjoint scopes with independent black-box verification value; required fresh independent context (cross-family review, blind judge, competing race); replacement after a broken plan, context loss or escalation; or write isolation (`fenced` / isolated worktree). | Launch a fresh terminal per independent unit or isolated role. |

Hard carve-outs:

- Explicit user delegation, named CLI/model/tier pins, capability/cost/sandbox needs or independent review gates always override direct execution.
- Warm reuse never skips `hc-voices` scope and remaining-consent rechecks (or host rules when `hc-voices` is absent).
- Never merge an author session with an independent or blind review; fresh-context independence stays mandatory.

Lead anti-sinking boundaries:
- **Preflight:** mechanical checks only (goal/scope, paths, baseline, policy/consent, at most one clarifying question); never pre-diagnose target internals, list defects, write check scripts or draft trial outputs.
- **In-flight:** wait or coordinate separate work; never duplicate target investigation or make speculative edits.
- **Post-handback:** verify independently and never silently patch worker files; route in-scope defects per the active mode (e.g. warm-session fix, fresh converge or replacement). Permitted lead actions: independent verification commands, Windows sandbox Git harvest/commit recovery, agreed/directed takeover under `hc-score`, and any lead-owned edits explicitly authorized by the active orchestrator.

## Hand a terminal to the user

1. If the child must survive its parent, pass `--outlive-parent` at launch. Check `hc get <t>` for task, `state: live`, `parent` and `die_with_parent`, and read the screen for active work or prompts.
2. For a late request with `die_with_parent: true`, explain it exits with the parent even when attached. The user can attach while the parent stays open; report uncertainty if lifetime is unknown.
3. If survival is required, checkpoint first. Verify `released`/`readonly` per `hc-score` (apply `hc-score` `fenced` rules otherwise), then launch a replacement with `--outlive-parent` via a verified resume method or the current task and reports. Recheck address and disclose context loss. Finished terminals also require recovery.
4. Give `hc attach <t>` with live address, cwd, lifetime, current task and next action. Stop sending and retain terminal, worktree and artifacts.
