# hc-maestro protocol

## Selection and escalation

Declare an **executor capability profile** instead of hardcoding a CLI or model: read/write and command execution in the target checkout, reliable instruction following, multi-turn follow-up support, and lower cost or latency where feasible.

Resolve through `hc-voices` with four-level precedence:

1. **User pin** — honor explicit CLI, provider, model, tier or template choices; fill gaps only.
2. **Presets role** — match `executor` or `implementer` (including fallback notes).
3. **Complexity-matched choice** — match `Inventory`/`Knowledge` to plan risk: fast low-cost options for routine edits, stronger edit accuracy for subtle multi-file logic, and locally verified Windows/sandbox behavior when relevant.
4. **No personal config** — suggest an installed local CLI and flag unverified model, tier, cost and policy details.

For two consecutive failures on one step, repeated drift or a capability mismatch, consider a stronger fallback via `hc-voices`. Verify authorization for the new choice. Request multi-turn scope upfront when appropriate for restricted executors.

## Continue or replace

Use `hc-score` recovery after interruption and before any change of writer. Continue the same `task.md` and append to the same `report.md`. A new executor starts a new attempt at entry `#1` and keeps the current revision unless the assignment changes. Retain evidence of prior attempts, which edits were kept or reverted, failed approaches and why. Use Baton to verify the old writer and release disposable terminals. Recheck the effective configuration and consent before any send.

| Condition | Lead action |
| --- | --- |
| `checkpoint` | Verify completed work, record progress and send the next step in the same attempt. |
| `needs_context` | Answer or record a ruling. Send the current task pointer and require acknowledgment of changed decisions. |
| Minor review gap | Give exact diff or test evidence and scope for a focused correction. |
| `blocked` | Resolve the prerequisite or surface it. Resume only when it holds. |
| `needs_replan`, two failures on a step, looping or unusable context | Stop the old writer, reconcile edits, revise the plan as needed and start a fresh attempt. |
| Escalation, model or CLI change | Confirm the old writer stopped. Select and authorize the replacement before dispatch. |
| `failed`, crash or terminal loss | Inspect side effects, reconcile disk and outstanding processes, then replace if work remains. |

## Review

Write checks once. Reuse a shared command or script, or audit the executor's check for honest coverage and rerun it. Keep routine review with the lead unless a required modality is missing or the user requests independent review.

Verify current disk state against Score's original baseline and retained changes. Inspect the index, unstaged differences, untracked and ignored deliverables, and protected file contents. Check HEAD against the starting commit and approved changes. Outside Git check target and relevant sibling files. Reject weakened tests and unexplained edits. Rerun critical checks when the evidence is incomplete.
