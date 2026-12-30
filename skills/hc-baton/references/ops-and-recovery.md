# Worktrees, Remote/Offload Operations & Recovery

Always address terminals by `tN` or `<machine>/tN` (never `--name`). Basic wait/send rules live in [the entry guide](../SKILL.md).

## 1. Git Worktree Lifecycle (Parallel Write Children)

Use separate `git worktree` (outside `~/.gemini/antigravity-cli/brain/`) for concurrent writers, dirty tree, risky builds, `fenced` replacement or explicit ask; one low-risk writer on clean tree/read-only checks may share.

1. Resolve target via `git rev-parse --verify '<ref>^{commit}'`; record BASE. New branch: `git worktree add -b '<new-branch>' '<worktree-path>' '<base-sha>'`. Existing: check `git worktree list --porcelain`/owner if in use, else `git worktree add '<worktree-path>' '<existing-branch>'`.
2. Verify path/branch, `git -C '<worktree-path>' rev-parse HEAD`; record starting HEAD. Stop on new-branch SHA mismatch; review existing-branch divergence/edits. Fresh checkout lacks uncommitted inputs: preserve prior work, init deps or copy agreed inputs only, no secrets.
3. Launch `--cwd '<worktree-path>'`; confirm assigned `task.md`/report access (restricted/read-only: [verified copy or terminal reply](task-delegation.md#route-a-report)); check `git status`/`git diff` there (writable checkouts may restrict Git metadata).
4. Inspect `git log --oneline <BASE>..HEAD`, `git diff <BASE>...HEAD`, staged/unstaged diffs, `git status --short --untracked-files=all`, ignored deliverables; compare start HEAD/target; resolve unrelated changes pre-delivery.
5. Inaccessible Git dir: record failure, preserve files, stop writer. Lead staging needs verified `released` or an explicitly user-authorized recorded user risk exception for exact `fenced` action/resource in `Review and release` (source, time, attempt, paths, action, protection, evidence; `Session and dispatch` keeps `fenced`). If `fenced`, replace from verified BASE with fresh isolated worktree under new attempt and own report path (e.g., `reports/A2.md`); check existing commits, record SHA.
6. Collect reports, ignored files/artifacts (track copied inputs). Before releasing terminals/removing worktree verify `released`/`readonly` (or explicitly user-authorized recorded user risk exception for exact `fenced` action/resource), no dependents/takeover. Retain `.hc/<id>`; clean owned disposable files non-recursively per `hc-score` on request; never shared `.hc/` recursively. Require clean status, recoverable commit, finished terminals before `git worktree remove`; on Windows denial inspect owned processes/handles and retry. Preserve unmerged branches; `git branch -d` merged disposable ones.

Windows: verify worker Git access (writable checkout can fail on Git metadata `index.lock`/invalid gitfile). Sandboxed leads (`agy`/`codex workspace-write`) need same permission/escalation flow for staging/worktree/recovery.

## 2. Cross-Machine & WSL (`--on <machine>`)

- List `hc machine ls`; register SSH hosts `hc machine add <name>`; Windows local WSL: `hc machine add --via 'wsl.exe -d Ubuntu -e sh -c' --name wsl`.
- Pass `--on <machine>` to `hc run`/`exec`/`file read|write|edit`; remote `hc run` returns `<machine>/tN`, replacing `<t>`.
- Always pass explicit `--cwd` on remote `hc run` (otherwise remote home).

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

Follow [entry](../SKILL.md#3-wait-and-steer) for outcomes; judge sends against pre-send terminal, turn, report position/artifacts. Observation, delivery, report, ownership separate. `hc-baton` authoritative for delivery/CLI observation/single-Enter intact-draft checks; `hc-voices` owns limits/reservation/settlement/release/host-private history.

| Outcome | Required evidence | Allowed | Forbidden | Next |
| --- | --- | --- | --- | --- |
| `confirmed` | New turn, matching reply/report or artifact attributable to this action vs baseline | Wait, verify | Echo/turn count/generic change | Check report/ownership |
| `not_delivered` | Explicit rejection nothing typed, or verified empty prompt with proof of no input (empty prompt alone after transient paste insufficient), no draft/turn/side effects | Diagnose rejection | Resend into finished terminal | Recheck target/state/permissions/consent before resend |
| `unconfirmed` | Timeout, `started: false`/`null`, `first_message.sent: false`, insufficient/conflicting evidence | Inspect terminal/reports/disk; preserve scene | Blind resend, follow-up, acceptance | Unlock only with evidence above, else pause |

| CLI observation | Continue verifying |
| --- | --- |
| `idle` | Startup phase, prompt, draft, blocking gate, background processes |
| `working` | Relation to this action and actual progress |
| `done` | Matched report, output, stop-write evidence |
| `blocked` | Auth/trust/permission/ordinary question; distinct from rejected send and missing prerequisite |
| `finished` | Exit reason, surviving processes, disk side effects |
| `error` | Partial execution, old output, recovery preconditions |

Common `hc` exit codes: `3` (`not_found`), `7` (`needs_target`), `9` (`blocked`), `10` (`status_mismatch`), `11` (`finished`), `124` (non-`--bg` >180s; check address/read before retry). Read JSON `error.kind` with native codes. **Never** treat generic host exit `1` (e.g., PowerShell folding) alone as `not_delivered` or release consent reservation. Counterexample: `hc get` exit `3` (`not_found`) after send timeout is not proof of `not_delivered` or reservation release.

| Observed signal | Outcome | Next action |
| --- | --- | --- |
| Correlated new turn, reply/report or artifact vs baseline | `confirmed` | Verify or wait for next report. |
| `hc send` exits `10`/`status_mismatch` or `9`/`blocked` (nothing typed) | `not_delivered` | Distinct from terminal `status: blocked`; inspect gate, resolve, recheck consent, resend. |
| `hc send` exits `11` (`finished`) | `not_delivered` | Finished, nothing typed; inspect side effects, do not resend; replace per [recovery](task-delegation.md#recover-a-session). |
| `hc send` exits `3` (`not_found`) or `7` (`needs_target`) | `not_delivered` | Invalid/missing address, nothing typed; verify via `hc ls --all` before resending. |
| `first_message.sent: false`, `started: null`/`false`, timeout/conflicting snapshots | `unconfirmed` | Record startup only if applicable; never blind resend/follow-up. Inspect `hc get`/`hc read`/artifacts vs baseline; unlock only on correlated turn/reply/report/artifact, or release/resend with fresh reservation after proving `not_delivered` and rechecking consent; apply draft rule. |
| `hc run` registry save failure | `unconfirmed` | Find terminal via `hc ls --all`; require independent non-delivery proof and no side effects before retry; else `unconfirmed`; check `--rm` effects. |
| Terminal `status: blocked` (auth/trust/permission/question) | gate unresolved | `hc read <t>`; wait through `auth`. Only user approves permission/trust prompts (never `--force`); without verifiable consent pause/deny with in-scope alternative. In-scope questions follow `idle`/`done` rule (persistent prompts: CLI-supported mechanism only, else pause/replace); route out-of-scope to user. Recheck `hc get`/`hc read` after clearing (initial delivery stays `unconfirmed` until correlated). Apply `hc-score`/`hc-voices` authority/consent rules when installed (CLI `status: blocked` != Score state). |
| `status: error` / unexpected `finished` | failed/exited | Inspect `hc get <t>` (`exit_code`, `reason`, `argv`) and `hc read --lines 60 <t>` before retry. |

**Single-Enter draft rule:** Intent without outcome: `unconfirmed`. No keypress recorded does NOT prove no press. Hold; no Enter/resend on doubt, conflict or mismatch. Require proven non-acceptance, no prior recovery Enter, exact original draft at idle, no new turn or gate, valid consent. Log intent first; reuse hold once without re-paste/recount, `hc keys <t> enter` once. Await attributable evidence; log result. Short checks: use host evidence; pause if lost.

Same-`A/R` counterexample: first send changes a title, follow-up keeps subtitle. If only title differs after follow-up timeout, first send stays delivered, follow-up `unconfirmed` until executor answers second request or uniquely attributable evidence appears.
