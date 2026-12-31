# Worktrees, Remote/Offload Operations & Recovery

Always address terminals by `tN` or `<machine>/tN` (never `--name`). Basic wait/send rules live in [the entry guide](../SKILL.md).

## 1. Git Worktree Lifecycle (Parallel Write Children)

Use separate `git worktree` (outside `~/.gemini/antigravity-cli/brain/`) for concurrent writers, dirty tree, risky builds, `fenced` replacement or explicit ask; one low-risk writer on clean tree/read-only checks may share.

1. Resolve target via `git rev-parse --verify '<ref>^{commit}'`; record BASE. New branch: `git worktree add -b '<new-branch>' '<worktree-path>' '<base-sha>'`. Existing: check `git worktree list --porcelain`/owner if in use, else `git worktree add '<worktree-path>' '<existing-branch>'`.
2. Verify path/branch, `git -C '<worktree-path>' rev-parse HEAD`; record starting HEAD. Stop on new-branch SHA mismatch; review existing-branch divergence/edits. Fresh checkout lacks uncommitted inputs: preserve prior work, init deps or copy agreed inputs only, no secrets.
3. Launch `--cwd '<worktree-path>'`; confirm assigned `task.md`/report access (restricted/read-only: [verified copy or terminal reply](task-delegation.md#route-a-report)); check `git status`/`git diff` there (writable checkouts may restrict Git metadata).
4. Inspect `git log --oneline <BASE>..HEAD`, `git diff <BASE>...HEAD`, staged/unstaged diffs, `git status --short --untracked-files=all`, ignored deliverables; compare start HEAD/target; resolve unrelated changes pre-delivery.
5. Inaccessible Git dir: record failure, preserve files, stop writer. Lead staging needs verified `released` or an authorized `hc-score` risk exception for that exact `fenced` action/resource. Replace `fenced` paths from verified BASE in a fresh isolated worktree under a new attempt and separate report path per `hc-score`; check existing commits and record SHA.
6. Collect reports, ignored files/artifacts (track copied inputs). Before releasing terminals/removing worktree verify `released`/`readonly` (or an authorized `hc-score` risk exception), no dependents/takeover. Retain `.hc/<id>`; clean owned disposable files non-recursively per `hc-score` on request; never shared `.hc/` recursively. Require clean status, recoverable commit and finished terminals before `git worktree remove`. Preserve unmerged branches; `git branch -d` merged disposable ones.

Windows: never require workers to commit (`index.lock`/`invalid gitfile`); harvest diffs and untracked deliverables from outside, then `hc kill` -> confirm `state: finished` -> `hc rm` before `git worktree remove` (always skipping `fenced`). Sandboxed leads (`agy`/`codex workspace-write`) need the same permission/escalation flow for staging, worktrees and recovery.

## 2. Cross-Machine & WSL (`--on <machine>`)

- List `hc machine ls`; register SSH hosts `hc machine add <name>`; Windows local WSL: `hc machine add --via 'wsl.exe -d Ubuntu -e sh -c' --name wsl`.
- Pass `--on <machine>` to `hc run`/`exec`/`file read|write|edit`; remote `hc run` returns `<machine>/tN`, replacing `<t>`. Always pass explicit `--cwd` on remote `hc run` (otherwise remote home).
- Query target-host model catalogs via `hc exec --on <m> ...`; never assume local catalogs.
- Headless Linux remote `agy` lacks `SSH_*` under `hc` and hits keyring `blocked (auth)`: set per-command `SSH_CONNECTION=127.0.0.1` (`hc exec --env` or `hc run ... env SSH_CONNECTION=127.0.0.1 agy --no-server --model <slug>`), never `.bashrc`. If login still prompts (expired token), pause for user auth.

## 3. Slow Commands (Non-Blocking Offload)

Offload slow builds, tests or CI watches that would block child reports:

```powershell
hc run --bg --json --no-notify --name <unique-name> --cwd '<dir>' cargo test
hc wait --json <t>
hc get --json <t>
hc read --lines 60 <t>
```

Wait again after messages/timeouts. Confirm address, `reason: exit`, `state: finished`, numeric `exit_code` (normally 0); wait success can hide failure; missing/conflicting results unverified. Save logs before `hc rm <t>`; on 0.1.23 `--rm` may erase a fast exit—check artifacts/side effects before retry. Servers: `hc read`/health probe with `hc wait <t> --timeout 15 --output ready` (new output only); re-check timeout. After use save logs, `hc kill <t>`, confirm finished, `hc rm <t>`.

## 4. Failure & Delivery Recovery Matrix

Compare each action to its own pre-send terminal, turn, report position and artifacts. Keep CLI observations, delivery, reports and ownership separate. Apply `hc-voices` consent accounting (or host rules) on the delivery verdict below.

| Outcome | Required evidence | Allowed | Forbidden | Next |
| --- | --- | --- | --- | --- |
| `confirmed` | New turn, matching reply/report or artifact attributable to this action vs baseline | Wait, verify | Echo/turn count/generic change | Check report/ownership |
| `not_delivered` | Explicit zero-input rejection, or proof of no input, draft, new turn or side effects. An empty prompt alone is insufficient. | Diagnose rejection | Resend into finished terminal | Recheck target, state and consent before retry |
| `unconfirmed` | Timeout, `started: false`/`null`, `first_message.sent: false`, insufficient/conflicting evidence | Inspect terminal/reports/disk; preserve scene | Blind resend, follow-up, acceptance | Unlock only with evidence above, else pause |

| CLI observation | Continue verifying |
| --- | --- |
| `idle` | Startup phase, prompt, draft, blocking gate, background processes |
| `working` | Relation to this action and actual progress |
| `done` | Matched report, output, stop-write evidence |
| `blocked` | Auth/trust/permission/ordinary question; distinct from rejected send and missing prerequisite |
| `finished` | Exit reason, surviving processes, disk side effects |
| `error` | Partial execution, old output, recovery preconditions |

Use the original command's native code and JSON `error.kind`. A wrapper exit `1` alone and a later `hc get` exit `3` (`not_found`) after timeout cannot prove rejection. For exit `124` (non-`--bg` over 180s), inspect address and output before retry.

| Observed signal | Outcome | Next action |
| --- | --- | --- |
| New evidence unique to this action | `confirmed` | Verify or wait (settle once in `hc-voices`). |
| `hc send` rejects with `10`/`status_mismatch` or `9`/`blocked` before typing | `not_delivered` | Inspect state or gate before retry. Distinguish a blocked terminal below. |
| `hc send` rejects with `11` (`finished`) before typing | `not_delivered` | Inspect effects. Do not resend. Follow [session recovery](task-delegation.md#recover-a-session). |
| `hc send` rejects with `3` (`not_found`) or `7` (`needs_target`) before typing | `not_delivered` | Verify address via `hc ls --all` before retry. |
| Timeout, failed start flag or conflicting snapshots | `unconfirmed` | Inspect `hc get`, `hc read`, reports and disk against baseline until delivery or rejection is proved. For a draft apply the rule below. |
| `hc run` registry save failure | `unconfirmed` | Find terminal via `hc ls --all`; require independent non-delivery proof and no side effects before retry; else `unconfirmed`; check `--rm` effects. |
| Terminal `status: blocked` | Gate pending | Inspect `hc read <t>`. Wait through auth. Only the user approves trust or permissions. Never `--force`. Pause or deny and offer an in-scope alternative. For in-scope questions use the CLI's supported response or idle/done rules after verified delivery. Otherwise pause or replace safely. Route scope changes to user. Recheck state and delivery after clearing. |
| `status: error` / unexpected `finished` | failed/exited | Inspect `hc get <t>` (`exit_code`, `reason`, `argv`) and `hc read --lines 60 <t>` before retry. |

**Single-Enter draft rule**

1. A pending Enter intent with no outcome freezes submission. Do not press, paste or resend. A missing key log, unchanged hash, empty history or cached screen cannot exclude a prior press. On attributable acceptance settle once and stop.
2. Require positive proof both that the initial submission was never accepted and that no recovery Enter occurred. After interruption require independent evidence covering the gap. Without proof keep `unconfirmed`, including when standalone host history is lost.
3. With valid consent, log intent and immediately recheck the same live terminal, exact original idle draft, no new turn and no gate. On any doubt hold. Otherwise use `hc keys <t> enter` once as a continuation of that send. Log the key result, then await attributable delivery. A successful key alone cannot settle it.

Same-`A/R` counterexample: first send changes a title, follow-up keeps subtitle. If only title differs after follow-up timeout, first send stays delivered, follow-up `unconfirmed` until executor answers second request or uniquely attributable evidence appears.
