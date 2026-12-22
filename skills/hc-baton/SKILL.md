---
name: hc-baton
description: Delegate one or more tasks through herdr-core (hc) to interactive pi, opencode mini, codex or agy agents. Use for short checks, continuing a review, exchanging large reports, handing off work, recovering interrupted tasks or operating remote terminals.
---

# Delegate with hc

Honor the user's assignments, model, sequence, retention and delivery boundary. Fill gaps only. The lead owns goals and acceptance, hc owns terminals, and each CLI owns its session history. A session can serve several tasks and a task can change hands.

## 1. Choose the handoff

- Short checks can use a prompt and terminal reply. Point to existing specs or commits. For a long answer request a file and a short summary.
- For follow-ups, interruptions, takeover or a change of writer, read [task delegation](references/task-delegation.md). Use project records or a brief and report. Record the actual address and worktree.
- Launch helper planners through baton. Review proposals before dispatch. Use `hc-voices` for optional selection and `hc-chorus` for shared contracts, dependencies or integration.
- Give each child its scope, deliverable, stop condition and a ban on nested delegation. Isolate concurrent writers in dedicated worktrees. Verify worker access. See [operations](references/ops-and-recovery.md) for Git, WSL, remote, long commands or failures.

## 2. Launch or reuse

Apply caller limits before each launch, retry, fallback and follow-up. Resolve effective CLI, model and tier including profiles, templates and reused sessions. Check required consent covers this task and turn. Pause affected work on ambiguity, conflict or missing approval. Recheck after changes or recovery.

Check the selected [CLI spec](references/cli-specs.md) for flags, isolation, templates and model verification. Reuse verified live sessions for continuity, fresh ones for independent review. For takeover after parent exit add `--outlive-parent` at launch. For late requests check `parent` and `die_with_parent` first.

- Run `hc run --bg --json --name <name> --cwd '<dir>' <interactive CLI and first task>` separately per child. If pre-send verification is required, launch an authorized empty session, verify, then send at a ready prompt. Avoid early template delivery. Omit standalone `--` and one-shot modes. Use the returned `tN` or `machine/tN` for every later command. Names can be reused. Never stop or restart the core unless asked.
- Windows PowerShell: single-quote paths, prompts and comma lists. Expand home explicitly. Put complex prompts in files. Under Codex prefix rules use separate bare `hc` commands without pipes or redirects. See [Windows host notes](references/cli-specs.md#windows-hosts) for shims and agy.
- Verify `hc get --json <t>` (launch `cwd`, current `foreground.cwd` when available, argv, delivery if present) and `hc read <t>`. Confirm the active worktree before reusing a writer. Check active model and effort, especially the agy status bar. Flag unverified tiers. Stop on a mismatch.

## 3. Wait and steer

For a Windows agy lead only, optimize short, independent, read-only replies from fresh disposable local pi or opencode mini sessions with explicit provider, model and tier. After all required checks, skip routine `hc ls`. Where supported, launch ready children together, then batch get and read. Keep commands separate. Skip wait per address only for a completed first turn with matching reply and settled prompt. Reject prompt echoes. Resolve conflicting snapshots or pending work normally. Batch cleanup only across accepted disposable addresses.

Normally use `hc wait <t>` and inspect the reply. Use `hc wait --children any` or `all` only when the attached set matches the intended batch. Check the event address. On timeout check `hc read --lines 40 <t>` and wait again if progressing. On `reason: message` return control for delivery. Verify claims. Inspect dialogs and errors. Even `ended: true` with `idle` at turn 0 can be startup.

Before following up, check `hc get <t>` for a live terminal and `status.state`, then inspect the prompt.

- `idle` at prompt → `hc send --if idle <t> '<message>'`.
- `done` at prompt → `hc send <t> '<message>'` on hc 0.1.23 (herdr-core#154). Confirm a new turn or the expected output.
- `working` → wait or deliberately steer with `hc interrupt <t>` and recheck. For a blocked dialog inspect the question. Never force input past user prompts.
- `status_mismatch` or blocked send typed nothing. For `started: null` or timeout, check get, read and artifacts before any resend or replacement.

## 4. Accept and release

Check deliverables, diffs and tests against current decisions. Retain recurring reviewers as requested. For [user takeover](references/task-delegation.md#hand-a-terminal-to-the-user), give the attach command and lifetime limits, then stop sending. For disposable terminals you created, run `hc kill <t>` if live. Run `hc rm <t>` only once finished. Recover artifacts and check retention before removing a temporary worktree.
