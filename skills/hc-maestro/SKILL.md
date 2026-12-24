---
name: hc-maestro
description: Plan and review read-only while one delegated hc executor implements in the current checkout and hands back on deviations or checkpoints. Use when the user requests maestro or planner-executor mode.
---

# Plan, execute and review

The lead makes decisions and verifies the result. The executor edits the target, delegates no further tasks and avoids staging, committing or pushing unless requested. Use the current checkout by default. Honor explicit worktree requests.

Load `hc-score` for context and recovery, `hc-baton` for terminal operations and `hc-voices` for policy and executor selection. Preserve user pins, resolve other fields dynamically and check remaining consent before every launch, follow-up, retry or escalation. See [selection and escalation](references/protocol.md#selection-and-escalation).

## Plan the handoff

- Resolve consequential ambiguity with one focused question. Once clear, proceed unless the user asked to review the plan.
- In Score's `task.md` capture user requirements, ordered outcomes, contracts, allowed paths, checks and stop conditions. Keep the plan short. Leave routine implementation choices to the executor.
- Before dispatch capture Score's baseline. Protect existing dirty and untracked work. Confirm or isolate overlap first. Plan and review read-only with respect to target code.
- Have the executor stop and report a false assumption, missing symbol, need for out-of-scope edits, unexpected changes, unrelated test failures or the same step failing twice. Add task-specific conditions.

## Execute and review

Use Baton to send the current assignment pointer, strict scope, stop conditions and return path. On hand-back reconcile the exact report through Score. Inspect the actual changes and protected paths. Use [shared verification](references/protocol.md#review) and compare the outcome with the user's current request.

- **Accept** verified work. Record the evidence, outstanding items and retention before release.
- **Continue** in the same session for a clean checkpoint, an answer or a scoped correction. Change the task revision only when the assignment changes.
- **Replace** for a broken plan, repeated failure, unusable context or model change. Follow the [handoff rules](references/protocol.md#continue-or-replace) before a new attempt.

If the work grows into coordinated assignments, give `hc-chorus` the same root task, retained changes, verified input versions and any pending decisions.
