---
name: hc-baton
description: Delegate hc tasks to CLI agents for checks/reviews/handoffs/recovery.
---

# Delegate with hc

Lead owns coordination/acceptance, models, sequence, delivery, retention; reserve. Pending intent before, outcome after, side-effect check after interruption: sends/takeover/irreversible cleanup.

## 1. Dispatch ready work

- **First send:** verify target/scope/isolation/baseline/config/auth; edits/dependencies/resumable need `hc-score`, task.md, baseline. One low-risk writer on clean tree/read-only checks may share; else `git worktree` for concurrent writers, dirty tree, risky writes/builds, explicit ask, `fenced` replacement; non-Git: baselines + restorable backups. Delegate investigation/implementation/checks (plan review: worker drafts first; empty launch preflight only); no subdelegation; stop; no pre-diagnosed internals/draft.
- Repeatable read-only, in-scope same-session follow-ups stay terminal. Use `hc-voices`/host rules, helpers; review plans. [CLI](references/cli-specs.md)/[Windows](references/cli-specs.md#windows-hosts); [handoff](references/task-delegation.md) only for structured handoffs, report routing, takeover, recovery; [ops](references/ops-and-recovery.md) only for worktrees, remote/offload, faults; ordinary short checks from launch through cleanup: 0 handoff/ops reads.

## 2. Launch or reuse

On launch/retry/fallback/escalate/follow-up verify CLI/provider/model/tier/tools/limits/consent per task/worker/turn; without `hc-voices` verify policies/bindings/remaining auth via host rules (pause restricted if unverifiable); pause on profile/template/session/approval ambiguity/conflict; reuse facts; refresh on change/recovery.

- Launch `hc run --bg --json --name <name> --cwd '<dir>' <CLI + first task>` (omit `--`, one-shot); returns `tN`/`machine/tN`; never stop/restart core unless asked; `--outlive-parent` for parent-exit takeover.
- **Started:** `hc get --json <t>`/`hc read <t>` confirm process/argv/`cwd`/`foreground.cwd`/worktree/model/tier; empty boot/`first_message.sent: false`/`turn 0` startup only. **Delivered:** correlated turn/reply/report vs baseline (not `turn >= 1`/`working`; reject echoes); flag unverified tiers; fix mismatches before writes.

## 3. Wait and steer

**Send lifecycle:** pre-send baseline (turn/report/artifacts); pending intent pre-send (first/follow-up/draft); reserve before each new send, standalone too; reuse only a verified draft hold; attributable outcome/evidence (tracked `Session and dispatch`; standalone host evidence, pause if lost); settle once on `confirmed`; release only on proven `not_delivered` for that send; hold unresolved across recovery (verified limits/private history). `hc-baton` delivery/CLI/draft; `hc-voices` limits/consent/history.

**Follow-up:** confirm delivery resolved; check `hc get <t>`/prompt, session, delivery, scope, revision, auth. On task change publish `R`/inputs first; worker sends restatement, holds affected writes until lead confirms (stop if mismatched/unclear); ordinary first dispatches/unchanged-constraint continuations add no extra round-trip.

- `idle` at prompt: `hc send --if idle <t> '<message>'`; `done`: `--if done` if supported, else `hc 0.1.23` recheck, `hc send <t> '<message>'`, confirm reply (else pause/replace); `working`: wait or `hc interrupt <t>`, recheck; never force past user prompts.
- `confirmed`/`not_delivered`/`unconfirmed`: `status_mismatch`/blocked send = `not_delivered`; `started: null`/`false`, timeout, `first_message.sent: false` = `unconfirmed` (never blind resend); generic exit `1` alone never `not_delivered`. Send fault or draft? First read [matrix](references/ops-and-recovery.md#4-failure--delivery-recovery-matrix). Enter intent only: HOLD. Missing key log, silence or draft match cannot rule out Enter. If unsure, no submit/resend. Require proven non-acceptance, no prior recovery Enter and all matrix guards.

Verify separately. `hc wait <t>`; `--children any|all` only attached; timeout: read screen (wait if progressing, else diagnose); `reason: message` yields; `ended: true`/`idle` at turn 0: startup? wait if booting, else check gates.

**Takeover:** only agreed fallback/explicit user direction per `hc-score` ownership (`released` reuse, fresh isolated worktree if `fenced`, explicitly user-authorized recorded risk exception for exact action/resource); verify ownership/actions on resource. User takeover: stop sending, preserve scene.

## 4. Accept and release

**Accept:** independently verify output/diffs/tests; for recorded tasks confirm `released`/`readonly`, record final state via `hc-score`; standalone terminal-only read-only checks verify read-only scope, isolation, matching terminal evidence directly. Honor retention/[user takeover](references/task-delegation.md#hand-a-terminal-to-the-user).

**Cleanup:** save evidence/provenance first. Block per-resource `hc kill`/`hc rm`/worktree removal until gates: ownership `released`/`readonly` (or explicitly user-authorized recorded user risk exception for exact action/resource; ownership stays `fenced`, other gates apply), no dependents/takeover, retention, output recoverable; worktree removal needs clean/recoverable tree/commit. Then lead-created terminals: `hc kill <t>` if live, confirm finished, `hc rm <t>`; worktrees: [r](references/ops-and-recovery.md#1-git-worktree-lifecycle-parallel-write-children) after gates. Retain `.hc/`; never delete recursively.
