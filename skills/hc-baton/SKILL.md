---
name: hc-baton
description: Delegate one or more tasks through herdr-core (hc) to interactive pi, opencode mini, codex or agy agents. Use for short checks, continuing a review, exchanging large reports, handing off work, recovering interrupted tasks or operating remote terminals.
---

# Delegate with hc

Reserve each delegated scope for its worker from the start. The lead owns coordination and acceptance. Honor assigned models, sequence, delivery and retention.

## 1. Dispatch as soon as the assignment is ready

- Read only what is needed to define scope, safe inputs and checks. The worker investigates and produces the assigned result, including for read-only work. Give the worker a stopping point and prohibit further delegation. One-turn checks can use the terminal alone.
- For delegated edits, dependencies, follow-ups or resumable tasks load `hc-score` by name before dispatch. Use its task and report protocol across all modes. Send the exact identity and worker-visible pointer supplied by the lead. See [handoff](references/task-delegation.md) for paths, callbacks, session recovery and takeover.
- Isolate concurrent writers in dedicated worktrees. See [operations](references/ops-and-recovery.md) for worktrees, WSL, remote tasks, background commands and failures.
- Reuse verified caller limits. Use `hc-voices` for selection gaps or outstanding policy checks, `hc-maestro` for requested plan-and-execute, and `hc-chorus` for shared contracts or integration. Review helper planners' proposals before dispatch.

## 2. Launch or reuse

Before each launch, retry, fallback and follow-up, verify the effective CLI, provider, model, tier and tools against caller limits and remaining consent for that task, worker and turn. Resolve profile, template and session settings. Pause affected work on ambiguity, conflict or missing required approval. Reuse verified facts within scope and refresh on changes or recovery.

Read the relevant [CLI spec](references/cli-specs.md) for launch flags, isolation and model verification. On Windows read the [host notes](references/cli-specs.md#windows-hosts) for applicable host-specific procedures. Reuse verified live sessions for continuity, fresh ones for independent review. Add `--outlive-parent` for planned takeover after parent exit.

- Run `hc run --bg --json --name <name> --cwd '<dir>' <interactive CLI and first task>` per child. Omit standalone `--` and one-shot modes. If verification must precede delivery, start an authorized empty session with no automatic template task, verify, then send at a ready prompt.
- Use the returned `tN` or `machine/tN` for later commands. Never stop or restart the core unless asked.
- Verify `hc get --json <t>` and `hc read <t>` for identity, argv, cwd, delivery and active model/tier. Confirm the actual worktree before writes. Flag unverified tiers and stop on mismatches. In `get`, `cwd` is the launch directory, `foreground.cwd` is current when available. Resolve missing or conflicting evidence before resuming writes.

## 3. Wait and steer

While a worker owns a scope, handle separate work or verify returned evidence. If dispatch or progress is blocked, try authorized recovery or reassignment. Take over only under an agreed fallback or explicit user direction. If a worker started, confirm it stopped or handed back first.

Normally use `hc wait <t>` and inspect the reply. Use `--children any` or `all` only when the attached set matches the intended batch. Check the event address. On timeout read the screen, wait if progressing or diagnose a stall. On `reason: message` return control for delivery. Even `ended: true` with `idle` at turn 0 can be startup. Read the screen and wait again if booting or thinking; inspect trust, login and errors otherwise.

Before following up, check `hc get <t>` for a live terminal and `status.state`, then inspect the prompt.

- `idle` at prompt → `hc send --if idle <t> '<message>'`.
- `done` at prompt → `hc send <t> '<message>'` on hc 0.1.23 (herdr-core#154). Confirm a new turn or the expected output.
- `working` → wait or deliberately steer with `hc interrupt <t>` and recheck. For a blocked dialog inspect the question. Never force input past user prompts.
- `status_mismatch` or blocked send typed nothing. Recheck readiness. For `started: null` or timeout, check get, read and artifacts, resolve delivery and recheck authorization before any resend or replacement. See [other failures](references/ops-and-recovery.md#4-failure--delivery-recovery-matrix).

## 4. Accept and release

Check deliverables, diffs and tests against current decisions. Honor session retention and [user takeover](references/task-delegation.md#hand-a-terminal-to-the-user). Save required terminal evidence and artifacts. For disposable terminals you created, run `hc kill <t>` if live and confirm finished before `hc rm <t>`. For temporary worktrees use [the release procedure](references/ops-and-recovery.md#1-git-worktree-lifecycle-parallel-write-children). For recorded tasks give `hc-score` the final evidence and release state.
