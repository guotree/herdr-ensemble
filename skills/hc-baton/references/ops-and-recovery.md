# Worktrees, Remote/Offload Operations & Recovery

Always address terminals by `tN` or `<machine>/tN` (never `--name`). Basic wait/send rules live in [the entry guide](../SKILL.md).

## 1. Git Worktree Lifecycle (Parallel Write Children)

Use a separate `git worktree` (outside `~/.gemini/antigravity-cli/brain/`) for concurrent writers, dirty-tree protection, risky builds, `fenced` replacement, or explicit user requests; a single low-risk writer on a clean tree and read-only checks may share the current checkout.

1. Resolve the agreed target or prerequisite with `git rev-parse --verify '<ref>^{commit}'`. Record this SHA as BASE before creating the checkout. For a new branch:
   ```powershell
   git worktree add -b '<new-branch>' '<worktree-path>' '<base-sha>'
   ```
   For an existing branch, inspect `git worktree list --porcelain`. Verify its checkout and owner if already in use, or run `git worktree add '<worktree-path>' '<existing-branch>'`.
2. Check command success, path, branch and `git -C '<worktree-path>' rev-parse HEAD`. Record starting HEAD separately. Stop if a new branch starts at a different SHA from BASE. For existing branches review divergence and pending edits against the agreement before dispatch. Preserve prior work. A fresh checkout lacks uncommitted inputs. Initialize dependencies or copy only agreed inputs. Keep secrets out of scratch areas.
3. Launch with `--cwd '<worktree-path>'`. Confirm access to the assigned `task.md` and report location. For restricted or read-only workers use [a verified copy or terminal reply](task-delegation.md#route-a-report). Check `git status` and `git diff` from that context. A writable checkout may still have restricted Git metadata.
4. Inspect `git log --oneline <BASE>..HEAD`, `git diff <BASE>...HEAD`, `git diff --cached`, `git diff` and `git status --short --untracked-files=all`. Check ignored deliverables separately. Compare against starting HEAD for this assignment and against the current target for the full proposed merge. Resolve unrelated changes before delivery.
5. For an inaccessible Git directory, record the failure, preserve files and stop the writer. Lead-side staging there requires verified `released` (or a recorded user risk exception in `Review and release` listing source, time, attempt, exact paths, permitted action, protection conditions and evidence, while `Session and dispatch` keeps `fenced`); if `fenced`, replace in a fresh isolated worktree from verified BASE SHA under a new attempt with its own writer-owned report path (e.g., `reports/A2.md`). Check existing commits first and record the SHA.
6. Collect reports, ignored files and artifacts (tracking copied inputs separately). Before releasing terminals or removing a worktree, verify `released` (writes) or `readonly` (read-only) — `fenced` stays protected unless a recorded user risk exception permits listed actions — with no active dependents or user takeover. Retain `.hc/<id>` records locally by default (only clean owned disposable files non-recursively per `hc-score` when explicitly requested; never delete shared `.hc/` recursively). Verify clean status and a recoverable commit before `git worktree remove`; on Windows denial inspect owned processes/handles and retry. Preserve unmerged branches; delete merged disposable branches with `git branch -d`.

On Windows, verify Git access from the worker. A writable checkout (linked worktree or, under Codex `workspace-write`, even a normal repo) can fail on Git metadata (`index.lock` or invalid gitfile). Sandboxed leads (`agy` default or `codex workspace-write`) need the same host permission/escalation flow for lead-side staging, worktree, or recovery commands.

## 2. Cross-Machine & WSL (`--on <machine>`)

- List with `hc machine ls`; register SSH hosts via `hc machine add <name>`.
- On Windows, register a local WSL distro via `--via`:
  ```powershell
  hc machine add --via 'wsl.exe -d Ubuntu -e sh -c' --name wsl
  ```
- Pass `--on <machine>` to `hc run`, `hc exec`, or `hc file read|write|edit`. Remote `hc run` returns `<machine>/tN`, which replaces `<t>` everywhere.
- Always pass an explicit `--cwd` on remote `hc run` (otherwise defaults to remote home).

## 3. Slow Commands (Non-Blocking Offload)

Running slow builds, tests, or CI watches in your harness shell blocks incoming child reports. Offload them to `hc`:

```powershell
hc run --bg --json --no-notify --name <unique-name> --cwd '<dir>' cargo test
hc wait --json <t>
hc get --json <t>
hc read --lines 60 <t>
```
- Wait again after messages or timeouts while running. Confirm the address, `reason: exit` from wait, `state: finished` from get and the child's numeric `exit_code` (normally 0). A successful wait can report a failed program. Treat missing or conflicting results as unverified.
- Save the result and required logs before `hc rm <t>`. On 0.1.23, `--rm` can erase a fast exit before wait begins. Check artifacts and side effects before retrying a lost task.
- For servers, inspect existing output with `hc read` (or a health probe) before or alongside bounded `hc wait <t> --timeout 15 --output ready` (which only matches output printed after wait starts); on timeout, re-check with `hc read` or a health probe before failing. After use, save logs, `hc kill <t>`, confirm `state: finished`, and `hc rm <t>`.

## 4. Failure & Delivery Recovery Matrix

For wait/send outcomes follow the [entry guide](../SKILL.md#3-wait-and-steer). Confirmation requires a pre-send baseline plus post-send task-matching evidence (excluding prompt echoes). Timeout triggers inspection only; conflicting evidence stays paused. Common `hc` exit codes: `3` (`not_found`), `7` (`needs_target`), `9` (`blocked`), `10` (`status_mismatch`), `11` (`finished`), `124` (non-`--bg` run exceeded 180s; check the returned address and wait/read before retrying).

| Observed signal | Outcome | Next action |
|---|---|---|
| Correlated new turn, matching reply/report, or artifact vs pre-send baseline (not prompt echo) | `confirmed` | Proceed to read/verify or wait for next report. |
| `hc send` exits `10` (`status_mismatch`) or `9` (`blocked` send rejection; nothing typed) | `not_delivered` | Distinct from a terminal sitting in `status: blocked` after startup/turn. Inspect state/gate (use the state-specific send rule in [the entry guide](../SKILL.md#3-wait-and-steer) or the `status: blocked` row below), resolve within permissions, recheck consent, then resend. |
| `hc send` exits `11` (`finished`) | `not_delivered` | Terminal already finished; nothing typed. Inspect `hc get`/side effects; do not resend. Replace per [recovery](task-delegation.md#recover-a-session). |
| `hc send` exits `3` (`not_found`) or `7` (`needs_target`) | `not_delivered` | Invalid or missing target address; nothing typed. Verify address via `hc ls --all` before resending. |
| `first_message.sent: false`, `started: null` or `false`, send timeout, or conflicting screen/event snapshots | `unconfirmed` | Record startup only if applicable; never blindly resend or send follow-ups. Inspect `hc get`/`hc read`/artifacts vs pre-send baseline; unlock `unconfirmed -> confirmed` only on correlated turn/reply/report/artifact, or release and resend under a fresh reservation only after proving `not_delivered` (nothing typed into the prompt, no unsubmitted draft, and no new turn or artifact after inspection) and rechecking consent. If inspection proves the exact original draft sits unsubmitted in an idle prompt with no new turn, no blocking gate (`auth`/trust/permission/question prompt), and unchanged authorization, press Enter once via `hc keys <t> enter` (reusing the held send reservation without re-pasting or counting a second invocation) and wait for correlated evidence (`unconfirmed -> confirmed`); on any draft mismatch, changed turn, gate, or conflict stay paused. |
| `hc run` registry save failure | `unconfirmed` | Check `hc ls --all` before retrying; if `--rm` already ran, verify side effects first. |
| Terminal `status: blocked` (auth, trust, permission, or question prompt) | gate awaiting resolution | `hc read <t>`; wait through `auth`. Only the user may approve permission/trust prompts (never `--force`); without verifiable consent, pause or deny/reject and offer an in-scope alternative. Answer in-scope questions via the matching `idle`/`done` send rule (persistent CLI question prompts: use only that CLI's supported prompt-response mechanism, else pause or replace); route out-of-scope questions to the user. Recheck `hc get`/`hc read` after clearing (initial-task delivery stays `unconfirmed` until correlated evidence appears). Apply `hc-score`/`hc-voices` authority-domain and consent rules when installed (CLI `status: blocked` != Score state). |
| `status: error` / unexpected `finished` | failed / exited | Inspect `hc get <t>` (`exit_code`, `reason`, `argv`) and `hc read --lines 60 <t>` before retrying. |
