---
name: hc-audition
description: Same-base candidate races or read-only councils; compare evidence, recommend Tier 1/2 landing. Not for single-executor delivery or pre-merge review.
---

# Run candidate auditions

Lead owns dispatch, budgets, test reruns, judging, landing; workers/judges/converge executors never dispatch. Load `hc-baton`, `hc-score`, `hc-voices`; missing: pause and give `npx skills add guotree/herdr-ensemble --skill hc-audition --skill hc-baton --skill hc-score --skill hc-voices -g`. Add `hc-chorus` for high-risk pre-merge double-blind review, write-conflict arbitration or Tier 3 fusion; missing: pause those steps, request install.

## Choose the path

- Competing candidates/read-only panels -> `hc-audition`; delivery review, high-risk double review, write arbitration -> `hc-chorus`.
- Fixed-direction execution/continuation -> `hc-maestro`; short check -> `hc-baton`.

## Modes and cross-examination

- **Mode A — Code Race.** Create `.hc/<id>/` before dispatch. Dispatch `N` candidates (default 2-3, max 4 unless the user explicitly approves more) on one `BASE` SHA in isolated worktrees. Shared Git metadata: verify each candidate reaches only its own task/report path, never other worktrees/terminals. Unverifiable: pause strict blind runs; explicit user consent alone allows labeled **parallel, not blind**.
- **Mode B — Read-Only Council.** Zero worktrees. Before dispatch verify each participant's OS read-only sandbox and record main-tree baseline; recheck unchanged afterward. A one-off short council may skip `.hc/` if host-private lineage is recorded and no later writes/cross-exam/recovery follow; else create `.hc/<id>/`. Consensus adds no evidence strength.
- **Bounded cross-examination.** Default off; explicit activation allows 1-2 rounds after Round 1 on material disagreement only: read-only, send de-identified disagreement summaries and evidence only (never edit candidate branches or main tree). Keep `A`; bump `R` for new inputs before sending; record each round number and frozen candidate SHA(s). On any change to requirements, constraints, inputs, `BASE` or gate: bump `R` before send, notify unfinished candidates and invalidate stale evidence.

## Pre-launch checklist

Use `hc-voices` per role/binding for effective CLI, provider, model, tier, tools, isolation, consent; confirm one row per role pre-send:

|Slot / role|Sends|Approval|
|---|---|---|
|`take-1..N`: race worktree/read-only sandbox|1 each|before launch|
|`Q`: same-session clarification|0 default|authorize on demand / multi-round|
|`K`: read-only cross-exam|1 each per round|off; approve to enable|
|`J`: `J=0` lead de-labeled (not blind, default) / `J=1` fresh cross-family read-only|0 / 1|pre-dispatch (required high risk/blind)|
|`R_retry`: fresh `A2` worktree|0 default|authorize on demand|
|`C`: Tier 2 converge, fresh worktree, one executor|0 default|authorize on demand|
|High-risk: `hc-chorus` handoff|2 first-pass + re-review|when triggered|

Reserve/settle authorization per worker via `hc-voices`, recheck scope on retries; hold `unconfirmed` until `hc-baton` reconciles. `J=1`: verify isolation; persist host-private lineage and label-to-frozen-SHA mapping pre-dispatch; lock scores before unblinding. Absent/failed candidate: pause and ask before continuing with `>=2` remaining or replacing unless pre-authorized. `.hc/` holds non-sensitive policy status only; counts, approvals, bindings, lineage, `Take X <-> take-N` mappings stay host-private.

## References

Use [evaluation](references/evaluation.md) for reachability, OS read-only judge vs separate test runner, clean detached checkouts, gates, real candidate-diff risk reassessment, honest `J=0`/`J=1` scoring, output matrix; [landing and recovery](references/landing-and-recovery.md) for risk-first `hc-chorus` handoff, Tier 1/2 landing, Windows harvest/cleanup, `fenced` redline, failure recovery.
