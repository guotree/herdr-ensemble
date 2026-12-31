# Landing, cleanup and recovery

The lead decides landing and owns every cleanup action. Reuse `hc-score`'s `task.md` and `report.md` templates for all records: add minimal field-fill hints below, never ship duplicate template files.

## Risk-first gate

Risk level outranks candidate count and Tier. Whenever the final change touches core modules, auth or security boundaries, shared manifests, lockfiles, CI config or contested files, hand off to `hc-chorus` for pre-merge cross-family double-blind review regardless of whether 1 candidate passed or Tier 1/2 was chosen. The author, first reviewer and second reviewer must come from three distinct families; if lineage or authorization is insufficient, pause landing.

| Tier | Owner | Rule |
| --- | --- | --- |
| Tier 1 (default) | `hc-audition` v1 | Land the whole winning branch or deliver a manual branch. |
| Tier 2 (next) | `hc-audition` v1 | Winning SHA plus an explicit small patch list in `decisions.md`; dispatch one `converge` executor in a fresh isolated worktree (separate authorization `C`), verify `released`, rerun the full clean-checkout judge, then land. |
| Tier 3 (major cross-branch fusion) | hand off to `hc-chorus` | Not handled inside `hc-audition`; label as explicit high risk, forbid lead hand-merging, let `hc-chorus` implement independently with double review and full regression. |
| Write-conflict arbitration | hand off to `hc-chorus` | Use its single-round read-only arbitration; any implementation needs separate repair authorization and a writable worktree. |

## Pre-landing recheck and landing

Before integrating, recheck the target branch SHA and local edits; if the target moved or a post-merge regression appears, record the actual state and pause acceptance. Verify the accepted SHA matches the reviewed one, follow `hc-baton`/Git fast-forward checks (on non-fast-forward or blocked merge, deliver the manual branch and report the gap), rerun relevant tests on the final target, and record the resulting SHA, checks, skipped checks and open items.

## Windows worktree harvest and cleanup

Follow `hc-baton`'s Windows worktree teardown (never require candidates to commit; kill, confirm `state: finished`, `rm`, then `git worktree remove`; skip `fenced` per `hc-score`). Audition-specific steps before removing a `released` losing worktree (no dependents/takeover):

1. Harvest diffs and deliverable untracked files from outside the worktree (excluding reports and protected inputs); with explicit user confirmation, save them as a recoverable commit on the losing branch and confirm clean status.
2. Retain unmerged losing branch refs by default until the user confirms deletion (`git branch -d` only for already-merged temporary branches).
3. Verify no process holds any temporary detached judge checkout before removing it.

## Failure and recovery matrix

| Scenario | Action |
| --- | --- |
| All candidates `gate-fail` | See Stage 1 output matrix; do not force a winner; revise requirements/gate or run a new attempt. |
| Tie | List the smallest disagreements and tradeoffs for user decision; if `K >= 1` is authorized, trigger one round of anonymous cross-examination. |
| Timeout or stuck gate | Never use `--force` on permission or trust prompts. On a true hang, stop per policy and check for stop-write evidence; without evidence mark `fenced`. Use the per-role default absent rule to decide whether remaining candidates continue. |
| One candidate `fenced` | Always skip it in judging and cleanup and protect its worktree/path. Only with pre-authorization or new approval dispatch an `A2` replacement from `BASE` in a fresh worktree with its own report path. |
| Host-private mapping loss | Pause unblinding and landing; re-package and re-score from frozen snapshots that already passed the gate. |
| Host-private lineage loss | Pause `J=1` blind judging, cross-examination independence claims and high-risk double review; disclose the gap to the user. |
| Requirements, constraints, inputs, `BASE`, gate or target branch moved | Bump `R`, notify unfinished candidates, and invalidate stale evidence/reviews; on target movement or regression pause landing. |
| `env-error` concurrency interference | Rerun serially in the test runner; never tag as `gate-fail`. |
| Mid-run crash or lost history | Create `.hc/<id>/` before Mode A dispatch; recover per `hc-score` from `.hc/<id>/`, verify each terminal with `hc get`/`hc read` (keep `unconfirmed` pending) and reconcile both host-private ledgers. |

## Minimal field-fill hints for shared templates

- Root `task.md`: goal and endpoint, fixed `BASE` SHA, dirty baseline snapshot, gate commands, allowed/forbidden paths, authorized test-edit fallback, non-sensitive policy status (for example "policy checked" or "pending"), candidate links and acceptance criteria.
- Root `decisions.md`: `D1` spec/gate/fallback rule, `D2` selection and frozen snapshots, `D3` landing ruling.
- Each `tasks/take-N/task.md`: minimal `R0` assignment with worktree, branch, `BASE`, forbidden paths and reachable report path.
- Each `tasks/take-N/report.md`: append ID, attempt, revision, status, evidence and remaining work per `hc-score` format; read-only judges and council members return replies to the lead for recording.
