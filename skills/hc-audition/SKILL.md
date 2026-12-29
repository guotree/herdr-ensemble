---
name: hc-audition
description: Run same-base candidate races or read-only multi-perspective councils, compare evidence and recommend Tier 1 or Tier 2 landing. Use for competing implementations or panels; not for single-executor delivery or pre-merge review.
---

# Run candidate auditions

The lead owns dispatch, budgets, test reruns, judging and landing decisions. Workers, judges and converge executors never dispatch further agents. Load `hc-baton` for terminals and worktrees, `hc-score` for records and ownership, and `hc-voices` for policy and consent; if any is missing, pause and give `npx skills add guotree/herdr-ensemble --skill hc-audition --skill hc-baton --skill hc-score --skill hc-voices -g`. Add `hc-chorus` for high-risk pre-merge double-blind review, write-conflict arbitration or Tier 3 fusion; if missing, pause those steps and request its install.

## Choose the path

1. Same question with multiple competing candidates or read-only perspectives -> `hc-audition`.
2. Independent review of an existing delivery, high-risk double review or write-conflict arbitration -> `hc-chorus`.
3. Direction fixed, single-line execution and continuation -> `hc-maestro` (a single short check uses `hc-baton`).

## Modes and cross-examination

- **Mode A — Code Race.** Create `.hc/<id>/` before dispatch. Dispatch `N` candidates (default 2-3, max 4 unless the user approves more) on the same `BASE` SHA in isolated worktrees. Same-repo worktrees share Git metadata, so isolation is not strict: verify each candidate can reach only its own task and report path, never other worktrees or terminals. If strong isolation cannot be verified, pause strict blind runs; only with explicit user consent run as labeled **parallel, not blind**.
- **Mode B — Read-Only Council.** Zero worktrees. Before dispatch verify each participant has a verified OS read-only sandbox and record the main-tree baseline; recheck no main-tree change afterward. A one-off short council may skip `.hc/` if it records host-private lineage and does not feed later writes, cross-examination or recovery; otherwise create `.hc/<id>/`. Consensus does not raise evidence strength.
- **Bounded cross-examination.** Default off; explicit activation allows 1 round (recommended) or at most 2, after Round 1 is complete and only on material disagreement. Send de-identified disagreement summaries and evidence only. Keep each candidate's `A` unchanged; on changes to requirements, constraints, inputs, `BASE` or gate, bump `R`, record each round number and frozen candidate SHA(s), and notify unfinished candidates. Read-only only: never edit candidate branches or the main tree.

## Pre-launch checklist

Use `hc-voices` to verify per-role, per-binding effective CLI, provider, model, tier, tools, isolation and remaining consent. Confirm one row per role before sending:

| Slot / stage | Role | Planned sends | Authorization |
| --- | --- | --- | --- |
| `take-1..N` | Race worktree or Council read-only sandbox | 1 each | required before launch |
| `Q` clarifications | same session | default 0 | as needed or explicit multi-round approval |
| `K` cross-exam | verified read-only | 1 each per round | default off; approve when enabled |
| `J` judge | `J=0` lead de-labeled (not blind, default) / `J=1` fresh cross-family read-only | 0 / 1 | `J=1` mandatory for high risk or user-requested blind |
| `R_retry` replacement | fresh `A2` worktree | default 0 | approve on demand |
| `C` Tier 2 converge | fresh isolated worktree, single executor | default 0 | approve on demand |
| High-risk double review | hand off to `hc-chorus` | 2 first-pass + re-review | approve when triggered |

Keep approvals single-use per worker send: reserve before sending, charge on `confirmed`, release on proven `not_delivered`, hold `unconfirmed` pending reconciliation; reuse a held reservation only for a verified intact idle unsubmitted draft via one Enter, never blind resend. Verify `J=1` isolation and persist host-private lineage and label-to-frozen-SHA mapping before dispatch; lock scores before unblinding. On an absent or failed candidate, pause and ask whether to continue with remaining `>=2` or dispatch an approved replacement unless pre-authorized. `.hc/` holds non-sensitive policy status only; keep counts, approvals, bindings, family lineage and `Take X <-> take-N` mappings host-private outside `.hc/`.

## References

Use [evaluation](references/evaluation.md) for task and report reachability, split test runner vs judge, clean detached checkouts, acceptance gates, honest `J=0`/`J=1` scoring and the output matrix. Use [landing and recovery](references/landing-and-recovery.md) for risk-first `hc-chorus` handoff, Tier 1/2 landing, Windows harvest and cleanup, the `fenced` redline and failure recovery.
