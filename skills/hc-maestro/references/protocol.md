# hc-maestro protocol

## Selection and escalation

Declare an **executor capability profile** from known task needs without pre-diagnosing target internals: read/write and command execution in the target checkout, multimodal/rendering need when applicable, reliable instruction following, multi-turn follow-up support, and lower cost or latency where feasible.

Resolve through `hc-voices` with four-level precedence:

1. **User pin** — honor explicit CLI, provider, model, tier or template choices; fill gaps only.
2. **Presets role** — match `executor` or `implementer` (including fallback notes).
3. **Complexity-matched choice** — match `Inventory`/`Knowledge` to request risk from the user prompt and known scope (without pre-reading target internals): fast low-cost options for routine edits, stronger edit accuracy for subtle multi-file logic, and locally verified Windows/sandbox behavior when relevant.
4. **No personal config** — suggest an installed local CLI and flag unverified model, tier, cost and policy details.

For two consecutive failures on one step, repeated drift or a newly discovered capability mismatch, consider a stronger fallback via `hc-voices`. Verify write ownership is `released` (old writer stopped and released affected paths); if unproven, record `fenced` (`fenced != released`), do not accept that attempt and apply the `fenced` rule below (Git fresh isolated worktree from the verified BASE SHA; non-Git same-path pause). Verify fresh policy, inputs and authorization for the escalated choice before dispatch. Request multi-turn scope upfront when appropriate for restricted executors.

## Continue or replace

Use `hc-score` recovery after interruption and before any change of writer. Continue the same `task.md` and append to the same `report.md`. A new executor starts a new attempt at entry `#1` and keeps the current revision unless the assignment changes. Retain evidence of prior attempts, which edits were kept or reverted, failed approaches and why. Use Baton to verify the old writer stopped and released ownership; unproven stop/release -> `fenced` (`fenced != released`), not acceptable, and its workspace and paths stay protected. When `fenced`, Git replacement uses a fresh isolated worktree from the verified BASE SHA with a new attempt and rechecked inputs/consent; non-Git same-path work stays paused pending a recorded user-authorized risk exception in Score. Release disposable terminals and recheck the effective configuration and consent before any send.

| Condition | Lead action |
| --- | --- |
| `checkpoint` | Review stop at a requested gate: review completed work or an executor-drafted plan (when the user asked to review before edits). After confirmation, send the next authorization in the same attempt; bump `R` only if requirements or constraints change. |
| `needs_context` | Missing information or ruling. Rule only on goals, boundaries, shared contracts or out-of-scope requests within user constraints, and bounce routine implementation choices back to the executor. Only the user approves user-level constraint changes and CLI permission or trust prompts (the lead may deny a prompt and give an in-scope alternative route); host-private resource consent goes through `hc-voices` only and is never written to shared `.hc/` records. Send the current task pointer, require acknowledgment of changed decisions, and ask one focused question at a time. |
| Minor review gap | Give exact diff or test evidence and scope for a focused correction. |
| `blocked` | Missing external prerequisite, not a question or ruling: resolve it or surface it. Resume only when it holds. |
| `needs_replan`, two failures on a step, looping or unusable context | Verify `released` (else apply the `fenced` rule). Reconcile edits, revise the plan as needed and start a fresh attempt. |
| Escalation, model or CLI change | Verify `released` (else apply the `fenced` rule, including non-Git pause). Select and authorize the replacement before dispatch, rechecking inputs and consent. |
| `failed`, crash or terminal loss | Inspect side effects and reconcile disk and outstanding processes; verify `released` or apply the `fenced` rule. Replace if work remains. |

## Review

The executor submits self-checks and evidence with `done`. Verify write ownership is `released` (verified stop and release); a `fenced` attempt cannot be accepted and its workspace and paths stay protected. After hand-back, verify the result independently against the user's current request and Score's original baseline. Audit the executor's checks for honest coverage (reject weakened assertions, missed constraints or unexplained edits), rerun critical checks or run targeted independent inspection (such as rendering/behavior spot checks) when evidence is incomplete.

Inspect the Git index, unstaged differences, untracked and ignored deliverables, protected file contents, and `HEAD` against the starting commit and approved changes. Outside Git check target and relevant sibling files.
