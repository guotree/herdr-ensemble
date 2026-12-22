---
name: hc-baton
description: Delegate one or more tasks through herdr-core (hc) to interactive pi, opencode mini, codex or agy agents. Use for short checks, continuing a review, exchanging large reports, handing off work, recovering interrupted tasks or operating remote terminals.
---

# Delegate with hc

Honor the user's assignments, model, sequence, retention and delivery boundary. Fill gaps only. The lead owns goals and acceptance, hc owns terminals, and each CLI owns its session history. A session can serve several tasks and a task can change hands.

## 1. Choose the handoff

- Short checks, including parallel independent research, need only a prompt and `hc wait` + `hc read`. Point to existing specs or commits. For a long answer request a file and a short summary.
- For follow-ups, interruptions, takeover or a change of writer, read [task delegation](references/task-delegation.md). Reuse project records or the optional brief and report. Record the actual address and worktree.
- Launch a helper planner like any other child. Review its proposal before dispatch. Use `hc-voices` for optional selection and `hc-chorus` for shared contracts, dependencies or integration.
- Give each child its scope, deliverable, stop condition and a ban on nested delegation. Isolate concurrent writers in dedicated worktrees. Check access from the worker's side. See [operations and recovery](references/ops-and-recovery.md) for Git, Windows, WSL, remote machines, long commands and errors.

## 2. Launch or reuse

Check [CLI specs](references/cli-specs.md) for the selected CLI, exact flags, isolation, templates and model verification. Reuse a verified live address for continuing work. Start a fresh session for independent review. For takeover after the parent exits, launch with `--outlive-parent`. For a late request, check `parent` and `die_with_parent` via `hc get <t>` before promising persistence.

- Run `hc run --bg --json --name <name> --cwd '<dir>' <interactive CLI and first task>` separately per child. Omit standalone `--` and one-shot modes. Use the returned `tN` or `machine/tN` for every later command. Names can be reused. Never stop or restart the core unless asked.
- Windows PowerShell: single-quote paths and prompts, avoid embedded quotes, expand home paths explicitly. Quote comma-separated tool lists. Put complex instructions in a file. Resolve shims via `where.exe` and inspect the .cmd for the real executable.
- Under Codex Windows prefix rules, issue bare `hc` commands individually, without shell prefixes, pipes or redirects. Use `--cwd`. Under agy, a denied pipe or external binary may require the host's approved sandbox exception. Follow current host permissions.
- Verify `hc get --json <t>` (launch `cwd`, current `foreground.cwd` when available, argv, delivery if present) and `hc read <t>`. Confirm the active worktree before reusing a writer. Check actual model and effort, especially the agy status bar. Stop on a mismatch.

## 3. Wait and steer

Use `hc wait <t>` or, for attached children, `hc wait --children any` / `all`. Inspect the address that generated the event. A timeout means check progress via `hc read --lines 40 <t>` and wait again if working. On `reason: message` let the host deliver the message. Treat messages as claims to verify. An immediate `idle` with turn 0 can be startup. Read the screen for activity, dialogs and errors.

Before following up, check `hc get <t>` for a live terminal and `status.state`, then inspect the prompt.

- `idle` at prompt → `hc send --if idle <t> '<message>'`.
- `done` at prompt → `hc send <t> '<message>'` on hc 0.1.23 (herdr-core#154). Confirm a new turn or the expected output.
- `working` → wait or deliberately steer with `hc interrupt <t>` and recheck. For a blocked dialog inspect the question. Never force input past user prompts.
- `status_mismatch` or blocked send typed nothing. For `started: null` or timeout, check get, read and artifacts before any resend or replacement.

## 4. Accept and release

Check the actual deliverable, diff and tests against the latest decision. Keep recurring reviewers as requested. For [user takeover](references/task-delegation.md#hand-a-terminal-to-the-user), give the attach command and lifetime limits, then stop sending. For disposable terminals you created, run `hc kill <t>` if live, then `hc rm <t>` separately. Recover artifacts and check retention before removing a temporary worktree.
