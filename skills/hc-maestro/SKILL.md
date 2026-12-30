---
name: hc-maestro
description: One hc executor investigates, plans, implements and self-checks; lead bounds, rules on checkpoints and verifies independently. Use for maestro or single-executor mode.
---

# Plan, execute and review

Lead owns goals, boundaries, rulings and independent acceptance. One executor owns investigation, concrete plan, implementation, self-checks and fixes in scope; it delegates no further tasks even if a commit is requested, and avoids staging, committing or pushing unless requested. Default to the current checkout; honor explicit worktree requests.

Load `hc-score` for context/recovery, `hc-baton` for terminals and `hc-voices` for policy/selection; if any is missing, pause and give `npx skills add guotree/herdr-ensemble --skill hc-maestro --skill hc-baton --skill hc-score --skill hc-voices -g`. `hc-voices` owns pins, capability gaps and per-send consent; read [selection and escalation](references/protocol.md#selection-and-escalation) only for open selection or fallback/escalation.

## Plan the handoff

- Ask one focused question for consequential ambiguity. Limit preflight to goal, scope, mechanical Score baseline (protect dirty/untracked; confirm/isolate overlap) and `hc-voices` selection/consent; never diagnose internals, render/crop, write measurement scripts, list defects or trial outputs pre-dispatch.
- New request: fresh Score `task.md`. Matching prompt/file/hash never identifies a resume; protect siblings. Verify continuity per Score. Give goal, constraints, paths, baseline, return and stops; omit discoverable steps/checks. Lead read-only on target; executor plans/edits.
- Default to one end-to-end assignment (investigate → plan → implement → self-check). If the user asks to review the plan before edits, dispatch the same executor to investigate and draft it, stopping at `checkpoint` before editing target files; after lead review and user confirmation, authorize that same session (`A1`) to implement and self-check.
- Executor stops/reports false assumption, missing symbol, out-of-scope edit, unexpected change, unrelated test failure or twice-failed step; add task-specific stops.

## Execute and review

Dispatch immediately via Baton once scope/baseline/consent hold. Handle lead decisions only; never duplicate investigation or pre-build deliverables/check scripts. Enforce `hc-score` ownership/authority-domain and `hc-baton` delivery rules; on `needs_context` rule only on goals/contracts/out-of-scope requests, bouncing routine choices back. On hand-back reconcile the exact report, inspect diffs and protected paths, and run independent verification. Before acceptance—even routine `done`—always apply [review](references/protocol.md#review) covering baseline, index, unstaged/untracked/ignored deliverables, protected paths and weakened-test audits.

- **Continue** in the same session for checkpoints, rulings or scoped corrections; bump `R` only per `hc-score` revision rules including constraint changes, awaiting acknowledgment of changed decisions before affected work resumes. Reuse existing diagnosis, no repeated investigation; reactivate a released writer only per `hc-score` after verifying assignment, inputs, consent and exclusive scope, recording a new `active` interval.
- **Replace** for a broken plan, repeated failure, unusable context or model change under `hc-score` write ownership (never accept `fenced`; `released` reuse, isolated Git worktree or recorded user risk exception), retaining evidence, kept edits and failed approaches. See [continue or replace](references/protocol.md#continue-or-replace).
- **Accept** verified work only with `released` (writes) or `readonly` (read-only) ownership per `hc-score`; record evidence, gaps and owned disposable paths before release.

Fallback: route Git, sandbox or launch failures to `hc-baton` recovery first before considering escalation. Before any fallback including escalation, require `hc-score` write ownership, identify any failed capability and check policy and inputs; escalate via `hc-voices`, rechecking policy, inputs and consent before dispatch. If work becomes coordinated, hand `hc-chorus` the same root task, retained changes, verified inputs and pending decisions.
