---
name: hc-baton
description: Delegate one or more tasks through herdr-core (hc) to interactive pi, opencode mini, codex or agy agents. Use for short checks, continuing a review, exchanging large reports, handing off work, recovering interrupted tasks or operating remote terminals.
---

# Delegate with hc

Reserve each delegated scope for its worker from the start; the lead owns coordination and acceptance, honoring assigned models, sequence, delivery and retention.

## 1. Dispatch as soon as the assignment is ready

Three gates keep acceptance prep from stalling dispatch:

- **Start investigation:** Check only what the worker needs to start safely (goal, scope, isolation, policy, consent); hand the rest to the worker. Repeatable read-only checks (incl. same-session follow-ups) stay in terminal.
- **Protect before writes:** For edits, dependencies or resumable work, load `hc-score` before dispatch, create minimal `task.md`, and record baseline. Isolate concurrent writers in worktrees. See [handoff](references/task-delegation.md) and [ops](references/ops-and-recovery.md).
- **Final acceptance:** Verify deliverables and diffs independently after hand-back; never delay dispatch to diagnose internals, write check scripts or draft trial outputs.
- When goal, protection and consent hold, delegate investigation, implementation and self-checks end-to-end (plan review: worker drafts first; launch empty only for live preflight). Ban further delegation; set a stopping point.
- Reuse verified limits; use `hc-voices` (else host rules), `hc-maestro` or `hc-chorus` when installed. Review helper plans first.

## 2. Launch or reuse

Before each launch, retry, fallback, escalation or follow-up, verify effective CLI, provider, model, tier and tools against caller limits and remaining consent per task/worker/turn. Resolve profile, template, session; pause affected work on ambiguity, conflict, missing approval. Reuse verified facts in scope; refresh on change/recovery.

Read the [CLI spec](references/cli-specs.md) and Windows [host notes](references/cli-specs.md#windows-hosts). Reuse verified live sessions for continuity, fresh ones for independent review; add `--outlive-parent` for takeover after parent exit.

- Run `hc run --bg --json --name <name> --cwd '<dir>' <interactive CLI and first task>` per child (omit standalone `--`, one-shot modes); launch empty (no template task) only if live checks precede delivery.
- Use returned `tN`/`machine/tN`; never stop or restart the core unless asked.
- Verify startup and delivery separately:
  - **Terminal started:** `hc get --json <t>` and `hc read <t>` confirm process, argv, `cwd`/`foreground.cwd`, worktree and active model/tier. Empty boot, `first_message.sent: false` or `turn 0` prompt/gate proves startup only.
  - **Task delivered:** Confirm correlated turn/reply/report against a pre-send baseline (not `turn >= 1`/`working` alone; reject prompt echoes). Flag unverified tiers; resolve mismatches before writes.

## 3. Wait and steer

While a worker owns scope, handle separate work or verify evidence; if blocked, try authorized recovery/reassignment. Take over only under agreed fallback or explicit user direction following `hc-score`'s write-ownership rules when installed (`released` to reuse paths, fresh isolated Git worktree if `fenced`, or an explicit recorded user risk exception).

Run `hc wait <t>`; use `--children any|all` only when attached terminals match the batch. On timeout read screen (wait if progressing, else diagnose). On `reason: message` yield for delivery. `ended: true`/`idle` at turn 0 may be startup: wait if booting, else check gates/errors.

Before any follow-up, confirm no unresolved delivery and check `hc get <t>` (`status.state`) and prompt:

- `idle` at prompt → `hc send --if idle <t> '<message>'`.
- `done` at prompt → use `--if done` if `hc send --help` supports it; on `hc 0.1.23` (#154), recheck prompt and run `hc send <t> '<message>'`, confirming reply (else pause/replace).
- `working` → wait or `hc interrupt <t>` and recheck. Never force past user prompts.
- Label sends `confirmed`/`not_delivered`/`unconfirmed`. Rejected sends (`status_mismatch`/blocked send) are `not_delivered`; `started: null`/timeout/`first_message.sent: false` are `unconfirmed` (never blindly resend). See [recovery matrix](references/ops-and-recovery.md#4-failure--delivery-recovery-matrix) for the full signal-to-outcome table.

## 4. Accept and release

Independently verify deliverables, diffs and tests; confirm ownership `released` (writes) or `readonly` (read-only) per `hc-score` before acceptance (standalone read-only checks keep results in the terminal). Honor retention and [user takeover](references/task-delegation.md#hand-a-terminal-to-the-user); save evidence and record host-private family provenance before removing terminals. For created disposable terminals, `hc kill <t>` if live, confirm finished, then `hc rm <t>`. For temporary worktrees follow [release](references/ops-and-recovery.md#1-git-worktree-lifecycle-parallel-write-children). Record final state via `hc-score` for recorded tasks; retain `.hc/` locally by default and never delete recursively.
