---
name: hc-baton
description: Delegate one or more tasks through herdr-core (hc) to interactive pi, opencode mini, codex or agy agents. Use for short checks, continuing a review, exchanging large reports, handing off work, recovering interrupted tasks or operating remote terminals.
---

# Delegate with hc

Reserve each delegated scope for its worker from the start. The lead owns coordination and acceptance. Honor assigned models, sequence, delivery and retention.

## 1. Dispatch as soon as the assignment is ready

Three gates keep acceptance prep from stalling dispatch:

- **Start investigation:** Check only what the worker needs from you to start safely (goal, scope, isolation, policy and consent). Hand everything else to the worker. One-turn read-only checks use the terminal alone.
- **Protect before writes:** For edits, dependencies, follow-ups or resumable work, load `hc-score` before dispatch, create its minimal `task.md` and capture the mechanical baseline. Isolate concurrent writers in worktrees. See [handoff](references/task-delegation.md) and [ops](references/ops-and-recovery.md).
- **Final acceptance:** Verify deliverables and diffs independently after hand-back. Never delay dispatch to diagnose internals, write check scripts or draft trial outputs.
- When goal, protection and consent hold, delegate investigation, implementation and self-checks end-to-end (for plan review, a delegated worker still drafts the plan first; launch empty only when live preflight is required). Ban further delegation and set a stopping point.
- Reuse verified limits. Use `hc-voices` for selection or policy checks, `hc-maestro` for single-executor runs, and `hc-chorus` for shared contracts or integration. Review helper plans before dispatch.

## 2. Launch or reuse

Before each launch, retry, fallback, escalation and follow-up, verify effective CLI, provider, model, tier and tools against caller limits and remaining consent for that task, worker and turn. Resolve profile, template and session settings. Pause affected work on ambiguity, conflict or missing approval. Reuse verified facts within scope; refresh on changes or recovery.

Read the [CLI spec](references/cli-specs.md) and, on Windows, its [host notes](references/cli-specs.md#windows-hosts). Reuse verified live sessions for continuity, fresh ones for independent review. Add `--outlive-parent` for takeover after parent exit.

- Run `hc run --bg --json --name <name> --cwd '<dir>' <interactive CLI and first task>` per child (omit standalone `--` and one-shot modes). Launch empty (no automatic template task) only when live checks must precede delivery.
- Use returned `tN` or `machine/tN` later. Never stop or restart the core unless asked.
- Verify startup and delivery separately:
  - **Terminal started:** `hc get --json <t>` and `hc read <t>` confirm process, argv, `cwd`/`foreground.cwd`, worktree and active model/tier. Empty boot, `first_message.sent: false`, or `turn 0` prompt/gate proves startup only.
  - **Task delivered:** Confirm the prompt or pointer started work (`turn >= 1`, `working`, matching reply or report update; reject prompt echoes). Flag unverified tiers and resolve mismatches before writes.

## 3. Wait and steer

While a worker owns a scope, handle separate work or verify returned evidence. If blocked, try authorized recovery or reassignment. Take over only under an agreed fallback or explicit user direction, after confirming the worker stopped or handed back.

Normally run `hc wait <t>`. Use `--children any|all` only when attached terminals match the batch. Check the event address. On timeout read the screen: wait if progressing or diagnose a stall. On `reason: message` return control for delivery. `ended: true` with `idle` at turn 0 can be startup: wait if booting, or inspect trust, login and errors.

Before following up, check `hc get <t>` for a live terminal and `status.state`, then read the prompt.

- `idle` at prompt → `hc send --if idle <t> '<message>'`.
- `done` at prompt → `hc send <t> '<message>'` on hc 0.1.23 (herdr-core#154). Confirm a new turn or output.
- `working` → wait or steer with `hc interrupt <t>` and recheck. Never force input past user prompts.
- `status_mismatch`/blocked send typed nothing. On `started: null` or timeout, check get, read and artifacts, resolve delivery and recheck consent before resending or replacing. See [failures](references/ops-and-recovery.md#4-failure--delivery-recovery-matrix).

## 4. Accept and release

Independently verify deliverables, diffs and tests against current decisions. Honor retention and [user takeover](references/task-delegation.md#hand-a-terminal-to-the-user). Save required evidence and artifacts. For disposable terminals you created, run `hc kill <t>` if live and confirm finished before `hc rm <t>`. For temporary worktrees follow [release](references/ops-and-recovery.md#1-git-worktree-lifecycle-parallel-write-children). Record final evidence and release state via `hc-score`; never delete shared `.hc/` recursively.
