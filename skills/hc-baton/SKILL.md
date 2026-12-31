---
name: hc-baton
description: Delegate hc checks, reviews and edits to CLI agents. Continue sessions, recover delivery or hand off terminals.
---

# Delegate with hc

Reserve each delegated scope for its worker. Lead coordinates, verifies and honors assigned models, sequence, delivery and retention.

## 1. Dispatch ready work

- Keep trivial 1–3-step local work direct unless delegation, capability/cost, isolation or review applies. Batch consecutive light tasks or reuse a warm session.
- Check goal, scope, isolation, baseline, config, consent. Delegate end-to-end (worker drafts plans first); set stops, forbid subdelegation, skip prediagnosis/trial outputs.
- Keep repeatable read-only checks in terminals; use `hc-score` before writes, dependencies, handoffs or resumable work.
- Read-only or one low-risk writer may share a clean checkout. Use Git worktrees for concurrent writers, dirty trees, risky writes/builds, `fenced` replacements or requests; non-Git uses exclusive paths and restorable backups.

## 2. Launch or reuse

Reuse verified sessions for same-domain follow-ups; cold-launch only for parallelism, fresh review/opinion, replacement or isolation. Before any launch or send (including retries and fallback/upgrade) verify effective CLI/provider/model/tier/tools, limits and consent per task/worker/turn via `hc-voices` if installed, else host rules. Resolve profiles/templates/session. Reuse verified facts until change/recovery. Pause on conflicts, ambiguity or unverified consent.

Read [CLI notes](references/cli-specs.md). Apply send checks below before launching with a task. Run `hc run --bg --json --name <name> --cwd '<dir>' <interactive CLI and first task>` without `--` or one-shot mode. Launch empty only for live preflight. Use `tN` or `machine/tN`. Add `--outlive-parent` to survive parent exit. Never stop/restart core unless asked.

Verify startup via `hc get --json <t>` and `hc read <t>` (process, argv, cwd/foreground.cwd, worktree, model/tier). Flag unverified tiers. Fix mismatches before writes. Empty boot and turn 0 prove startup at most.

## 3. Wait and steer

**Every send:** log intent, action, turn/report/artifact baseline, outcome and evidence in task or host history; pause if lost. Report `confirmed` (attributable new turn, reply, report or artifact, never echo/count alone), `not_delivered` (proven zero-input rejection for this send) or `unconfirmed`. Apply `hc-voices` consent accounting (or host rules) to that verdict; hold `unconfirmed` across recovery.

**Fault or draft:** `started: false/null`, `first_message.sent: false`, timeout or conflict means unknown. Exit 1 alone proves nothing. Block resends, follow-ups and acceptance. Read [delivery matrix](references/ops-and-recovery.md#4-failure--delivery-recovery-matrix). Pending Enter intent with unknown result: hold, no key or resend. Missing logs and matching drafts cannot prove no press. Only the matrix's verified single-Enter draft submission continues the prior send without a new dispatch.

Use `hc wait <t>` (`--children any|all` only for matching attached batches). Yield on `reason: message`. On timeout read the screen and check progress. For `ended: true` or idle at turn 0 check startup and gates.

**Follow-up:** reconcile delivery first. Check session, scope, revision, consent and actual prompt via `hc get <t>` and screen. Apply `hc-score` revision and acknowledgment rules before affected writes.
- `idle`: `hc send --if idle <t> '<message>'`.
- `done`: use `--if done` if supported. On hc 0.1.23 recheck prompt, `hc send <t> '<message>'` and verify reply or pause.
- `working`: wait or `hc interrupt <t>` and recheck. Never bypass user prompts.

## 4. Accept and release

Independently verify output, diffs and tests. Never silently patch worker files; route in-scope gaps per the active mode (e.g. authorized warm-session follow-up, fresh converge or replacement). Apply `hc-score` gates and log final state for tracked tasks. Standalone checks need verified read-only isolation and a matching confirmed reply.

Take over only by agreement or explicit direction under Score ownership. Stop sending on user takeover. Save evidence (and private provenance via `hc-voices`) and log takeover/cleanup intent and outcome per `hc-score` before replay.

Before kill/removal verify `released`/`readonly` (or an authorized `hc-score` risk exception), recoverable output, retention and no dependents/takeover; never touch `fenced` paths otherwise. For own disposable terminals `hc kill <t>` if live, confirm finished, then `hc rm <t>`. Never recursively delete `.hc/`.

Read [handoff](references/task-delegation.md) for structured reports, lead anti-sinking/granularity, takeover or recovery and [operations](references/ops-and-recovery.md) for worktrees, remote/offload or faults; skip for short checks.
