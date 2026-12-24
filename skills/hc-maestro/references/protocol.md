# hc-maestro protocol

## Selection and escalation

Declare an **executor capability profile** from known task needs without pre-diagnosing target internals: read/write and command execution in the target checkout, multimodal/rendering need when applicable, reliable instruction following, multi-turn follow-up support, and lower cost or latency where feasible.

Resolve through `hc-voices` with four-level precedence:

1. **User pin** — honor explicit CLI, provider, model, tier or template choices; fill gaps only.
2. **Presets role** — match `executor` or `implementer` (including fallback notes).
3. **Complexity-matched choice** — match `Inventory`/`Knowledge` to request risk from the user prompt and known scope (without pre-reading target internals): fast low-cost options for routine edits, stronger edit accuracy for subtle multi-file logic, and locally verified Windows/sandbox behavior when relevant.
4. **No personal config** — suggest an installed local CLI and flag unverified model, tier, cost and policy details.

For two consecutive failures on one step, repeated drift or a newly discovered capability mismatch, consider a stronger fallback via `hc-voices`. Confirm the old writer stopped and verify fresh policy and authorization for the escalated choice before dispatch. Request multi-turn scope upfront when appropriate for restricted executors.

## Continue or replace

Use `hc-score` recovery after interruption and before any change of writer. Continue the same `task.md` and append to the same `report.md`. A new executor starts a new attempt at entry `#1` and keeps the current revision unless the assignment changes. Retain evidence of prior attempts, which edits were kept or reverted, failed approaches and why. Use Baton to verify the old writer and release disposable terminals. Recheck the effective configuration and consent before any send.

| Condition | Lead action |
| --- | --- |
| `checkpoint` | Review completed work or an executor-drafted plan (when the user asked to review before edits). After confirmation, send the next authorization in the same attempt; bump `R` only if requirements or constraints change. |
| `needs_context` | Rule only on goals, boundaries, shared contracts or out-of-scope requests. Send the current task pointer, require acknowledgment of changed decisions, and leave routine choices to the executor. |
| Minor review gap | Give exact diff or test evidence and scope for a focused correction. |
| `blocked` | Resolve the prerequisite or surface it. Resume only when it holds. |
| `needs_replan`, two failures on a step, looping or unusable context | Stop the old writer, reconcile edits, revise the plan as needed and start a fresh attempt. |
| Escalation, model or CLI change | Confirm the old writer stopped. Select and authorize the replacement before dispatch. |
| `failed`, crash or terminal loss | Inspect side effects, reconcile disk and outstanding processes, then replace if work remains. |

## Review

The executor submits self-checks and evidence with `done`. After hand-back, verify the result independently against the user's current request and Score's original baseline. Audit the executor's checks for honest coverage (reject weakened assertions, missed constraints or unexplained edits), rerun critical checks or run targeted independent inspection (such as rendering/behavior spot checks) when evidence is incomplete.

Inspect the Git index, unstaged differences, untracked and ignored deliverables, protected file contents, and `HEAD` against the starting commit and approved changes. Outside Git check target and relevant sibling files.
