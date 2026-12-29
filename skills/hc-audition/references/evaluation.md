# Evaluation, judging and output

The lead owns the frozen task inputs, the test runner, acceptance gates and the final report. Candidates and judges never dispatch further agents.

## Pre-dispatch inputs and reachability

- Before creating worktrees or dispatching, capture the main checkout baseline: `git rev-parse HEAD`, `git status --short --untracked-files=all` and staged/unstaged diffs. Fresh worktrees do not carry uncommitted or untracked main-tree edits.
- If the task needs local uncommitted or untracked inputs, copy only the listed non-sensitive files into each worktree, record their SHA-256 digests, and mark them as protected inputs. Never stage them or include them in the candidate diff.
- Verify from each worker's actual `cwd` that its assigned `task.md` path is readable and its dedicated `report.md` path is writable. If an isolated worktree cannot safely write the main-tree `.hc/<id>/` path, fall back to terminal replies recorded by the lead or to a dedicated report path excluded from the candidate diff.
- Reports, task records and protected input fixtures must never enter the candidate code diff. Pin the same `BASE` SHA, allowed paths, forbidden paths, commands and any authorized test-edit fallback rule in every candidate task.

## Split test runner and judge

- **Test runner:** builds, runs baseline tests and hidden checks, and creates caches and temp files. It is the lead's machine or an isolated writable scratch checkout with an explicit owner and cleanup plan.
- **Read-only judge (`J=1`):** strictly read-only. It never runs builds or tests and only reads the de-identified test matrix, build log summaries and de-identified diffs.
- Candidate self-reports are leads only, never gate evidence.

## Clean judge checkout and mechanical gates

For every harvested candidate snapshot (commit SHA or verified patch), run fixed commands in a **fresh detached clean checkout**. Never reuse a candidate worktree, ignored files or caches.

Before dispatch, record the extended baseline protected manifest at `BASE` with paths and SHA-256 or `git diff <BASE>`: existing tests and fixtures, build config and task scripts, CI gate config, dependency lockfiles, and test discovery/filter/init config such as `conftest.py`, `jest.config.*`, `pytest.ini` or `vitest.config.*`.

- Unauthorized changes to those paths, or removed/weakened assertions, `skip`, `xfail`, `only` or deleted checks, are `gate-fail`.
- If the task explicitly authorizes editing existing tests, apply the fallback rule agreed in `D1`: run the untouched baseline suite or baseline runner first, then review new assertion strength. Agree on that fallback before launch.
- Optional hidden checks for high-risk fixes live outside the candidate worktree and are run by the test runner only.
- Separate `env-error` from `gate-fail`: port conflicts, cache lock contention, dependency install failure, sandbox or system faults are `env-error` and trigger a serial rerun or environment repair, not a candidate defect.

For concurrency, give each candidate its own port range or random port, `TMP` and test data directory, and build output directory. If shared caches contend, keep implementations parallel but do not leave tests concurrent: either preload dependencies serially beforehand or run mechanical gates serially inside the writable test runner.

## Stage 1: Score acceptance and gate matrix

First verify the `hc-score` gate for each candidate: matching current task ID, active `A# R#`, current frozen inputs and gate version, and status `done` plus delivery `confirmed` plus ownership `released`. Any missing condition blocks evaluation; `fenced` or active timed-out paths must not enter judging.

Then run the fresh detached checkout gates:

| Gate | Check | Failure tag |
| --- | --- | --- |
| Scope | Only allowed paths changed; no junk, reports or protected inputs | `gate-fail` |
| Baseline protection | Tests, build, CI, lockfiles and test discovery unchanged or authorized fallback applied | `gate-fail` |
| Build and static checks | Compile, type and lint pass | `gate-fail`, or `env-error` for confirmed environment fault |
| Unified test judge | Baseline core tests plus agreed fallback or hidden checks | `gate-fail`, or `env-error` |
| Snapshot freeze | All changes preserved in a recoverable commit SHA or verified patch | Pause before Stage 2 until satisfied |

If 0 candidates pass, output the failure attribution matrix and do not force a winner; recommend revising the request or gate or dispatching a new attempt. If 1 passes, skip candidate comparison but still run the risk-level check (high risk still requires `hc-chorus` double review). With `>=2` passing, proceed to Stage 2 and optional bounded cross-examination.

## Stage 2: honest scoring

Fixed dimensions in order: correctness and edge coverage; minimal intrusion and contract consistency; maintainability and testability; performance and compatibility risk.

Before scoring, reassess risk against the actual candidate diffs rather than the pre-dispatch brief alone: if any passing candidate touches core modules, auth or security boundaries, shared manifests, lockfiles or CI config, escalate to `J=1` (and `hc-chorus` double review before landing).

- **`J=0` — lead de-labeled scoring (not blind), the default.** Because the lead dispatched, read terminals and packaged diffs, never call this anonymous blind review. Score de-labeled summaries on the fixed dimensions and label the result **"Lead de-labeled scoring (not blind)"**. Require `J=1` for high-risk changes or user-requested blind scoring.
- **`J=1` — fresh cross-family read-only blind judge.** Verify the fresh judge's isolation before dispatch, and persist host-private lineage plus the label-to-frozen-SHA mapping before dispatch. The judge must come from a family different from every candidate and must not access `.hc/<id>/tasks/take-*`, other terminal records or the host-private mapping ledger. Give it only the de-identified requirements, randomly labeled `Take A/B/C` de-identified changes (`diff --stat` plus key diff), and the test matrix. Lock the returned scores before the lead unblinds using the host-private mapping ledger.

## Council and cross-examination rules

- For Mode B verify each participant's OS read-only sandbox before dispatch and record main-tree baseline (`HEAD`, `git status --short --untracked-files=all`, key file digests). Recheck after the council that the main tree is unchanged. If a sandbox cannot be verified, refuse shared-tree read-only access and use a clean read-only snapshot or drop that path.
- Summarize verifiable evidence and unresolved disagreements. State explicitly that **consensus does not raise evidence strength**; high-risk conclusions still require evidence or verification.
- Run cross-examination only after Round 1 outputs are complete and screened, only on material disagreement, at most 1 round (recommended) or 2. Distribute only de-identified disagreement summaries, test evidence and core arguments, with no source, terminal or raw conversation data. Specify `R` bumps for changes to requirements, constraints, inputs, `BASE` or gate while keeping each candidate's `A`, recording both the round number and the frozen candidate SHA(s) for every round so challenges and replies tie to exact evidence; notify unfinished candidates when `R` changes.

## Standard output matrix

1. **Test and gate matrix**, one row per candidate. Show real ownership state (`active`/`fenced`/`released`/`readonly`) separately from outcome tag (`pass`/`gate-fail`/`env-error`/`aborted`; never record `timeout` as an ownership state). Include build, baseline tests, hidden checks, tamper check, scope check and duration.
2. **Consensus and disagreement boundary**, with evidence references. For Council note that consensus is not stronger evidence.
3. **Scoring and limits disclosure**: state whether scoring was lead de-labeled (not blind) or independent cross-family blind, disclose same-family perspective limits and absent candidates.
4. **Landing recommendation and risk decision**: give Tier 1 or Tier 2 advice and mark whether `hc-chorus` pre-merge double review or Tier 3 handoff is triggered.
