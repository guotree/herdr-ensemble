---
name: hc-maestro
description: Delegate target investigation, planning, implementation and self-checks to one hc executor while the lead sets boundaries, rules on checkpoints and verifies independently. Use when the user requests maestro or single-executor mode.
compatibility: Requires herdr-core (hc), hc-baton, hc-score, and hc-voices.
---

# Plan, execute and review

The lead owns goals, boundaries, consequential rulings and independent acceptance. One executor owns investigation, concrete plan, implementation, self-checks and fixes inside the assigned scope, delegates no further tasks and avoids staging, committing or pushing unless requested. Use the current checkout by default. Honor explicit worktree requests.

Load `hc-score` for context and recovery, `hc-baton` for terminal operations and `hc-voices` for policy and executor selection; if any is missing, pause and give `npx skills add guotree/herdr-ensemble --skill hc-maestro --skill hc-baton --skill hc-score --skill hc-voices -g`. Preserve user pins, resolve gaps from known capability needs and check remaining consent before every launch, follow-up, retry or escalation. See [selection and escalation](references/protocol.md#selection-and-escalation).

## Plan the handoff

- Resolve consequential ambiguity with one focused question. Limit preflight work to user goal, writable scope, mechanical Score baseline (protecting dirty and untracked work; confirm or isolate overlap first) and `hc-voices` selection/consent. Do not diagnose target internals, render/crop artifacts, write measurement scripts, list defects or build trial outputs before dispatch.
- Write Score's minimal initial `task.md`: goal, hard constraints, allowed paths, baseline reference, return route and stop conditions. Do not pre-fill steps or checks the executor can discover itself. Keep the lead read-only on target code; the executor drafts the plan and makes edits.
- Default to one end-to-end assignment (investigate → plan → implement → self-check). If the user asked to review the plan before edits, still dispatch the same executor to investigate and draft the plan, stopping at a `checkpoint` before editing target files. After lead review and user confirmation, authorize that same session (`A1`) to implement and self-check.
- Have the executor stop and report a false assumption, missing symbol, need for out-of-scope edits, unexpected changes, unrelated test failures or the same step failing twice. Add task-specific conditions.

## Execute and review

Once scope, baseline and consent hold, dispatch immediately through Baton before implementation. While the executor works, handle lead decisions only; never run parallel duplicate investigation or pre-build deliverables/check scripts. Before continuing, replacing or accepting, read [continue or replace](references/protocol.md#continue-or-replace) and [review](references/protocol.md#review), enforcing `hc-score` ownership/authority-domain rules and `hc-baton` delivery checks. On `needs_context`, rule only on goals, contracts or out-of-scope requests and return routine choices to the executor. On hand-back, reconcile the exact report through Score, inspect changes and protected paths, and run [independent verification](references/protocol.md#review).

- **Accept** verified work once ownership is `released` (writes) or `readonly` (read-only) per `hc-score`. Record evidence, open items and owned disposable paths before release.
- **Continue** in the same session for a plan/progress checkpoint, ruling answer or scoped correction. Bump `R` only when requirements, inputs or checks change.
- **Replace** for a broken plan, repeated failure, unusable context or model change, following `hc-score`'s write-ownership rules (`released` to reuse the same checkout, fresh isolated Git worktree or explicit recorded user risk exception when `fenced`; never accept a `fenced` attempt). See [handoff rules](references/protocol.md#continue-or-replace).

If the work grows into coordinated assignments, give `hc-chorus` the same root task, retained changes, verified input versions and any pending decisions.
