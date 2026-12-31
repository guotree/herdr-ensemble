# hc-maestro protocol

## Selection and escalation

Declare an **executor capability profile** from known task needs without pre-diagnosing target internals: read/write and command execution in the target checkout, multimodal/rendering need when applicable, reliable instruction following, multi-turn follow-up support, and lower cost or latency where feasible.

Resolve pins, presets, open selection and consent through `hc-voices`.

For two consecutive failures on one step, repeated drift or a newly discovered capability mismatch, consider a stronger fallback via `hc-voices`. First identify the failed model capability and why changing configuration fixes it; route Git-access, sandbox or launch-config failures through `hc-baton` recovery first instead of repurposing role-scoped presets. Apply `hc-score` write-ownership rules before replacing, then recheck policy, inputs and consent before dispatch. Request multi-turn scope upfront when appropriate for restricted executors.

## Continue or replace

Use `hc-score` recovery after interruption and before any change of writer. Continue the same `task.md` and append to the same `report.md` (when replacing a `fenced` attempt, update `task.md`'s active `attempt` and mapped report path before dispatch so the `fenced` writer cannot race writes). A new executor starts a new attempt at `#1` and keeps the current revision unless the assignment changes. Retain prior attempt evidence, kept/reverted edits and failed approaches. Apply `hc-score` write-ownership rules before reassignment or takeover (never accept `fenced`). Release disposable terminals and recheck effective configuration and consent before any send.

| Condition | Lead action |
| --- | --- |
| `checkpoint` | Review stop at a requested gate: review completed work or an executor-drafted plan (when the user asked to review before edits). After confirmation, continue in the same attempt (`A#`): keep `R` when merely advancing to the next stage, or bump `R` per `hc-score` whenever instructions, constraints, input versions or acceptance checks change (reopen affected plan review and require acknowledgment of changed decisions/behavior before continuing). |
| `needs_context` | Rule only on goals, boundaries, shared contracts or out-of-scope requests, routing prompts and consent per `hc-score` authority domains; bounce routine choices back to the executor. Send the current task pointer, require acknowledgment of changed decisions, and ask one focused question at a time. |
| Minor review gap | Send exact diff or test evidence and scope to the same warm session for a focused correction (rechecking `hc-voices` consent and `hc-score` write reactivation); do not silently patch target business files as lead. |
| `blocked` | Missing external prerequisite, not a question or ruling: resolve it or surface it. Resume only when it holds. |
| `needs_replan`, two failures on a step, looping or unusable context | Start a fresh attempt after reconciling edits and revising the plan. |
| Escalation, model or CLI change | Select and authorize the replacement before dispatch, rechecking inputs and consent. |
| `failed`, crash or terminal loss | Inspect side effects, reconcile disk and outstanding processes, and replace if work remains. |

## Review

The executor submits self-checks and evidence with `done`. Verify ownership is `released` (writes) or `readonly` (read-only) per `hc-score` before acceptance. Independently check the result against the user's current request and Score's original baseline; audit executor checks for honest coverage (reject weakened assertions, missed constraints or unexplained edits), rerunning critical checks or targeted inspection when evidence is incomplete.

Inspect the Git index, unstaged differences, untracked and ignored deliverables, protected file contents, and `HEAD` against the starting commit and approved changes. Outside Git check target and relevant sibling files.
