# Worktrees, Remote/Offload Operations & Recovery

Always address terminals by `tN` or `<machine>/tN` (never `--name`). Basic wait/send rules live in [the entry guide](../SKILL.md).

## 1. Git Worktree Lifecycle (Parallel Write Children)

Isolate concurrent write children in separate `git worktree` paths (outside `~/.gemini/antigravity-cli/brain/`); read-only checks may share the main tree.

1. Resolve the agreed target or prerequisite with `git rev-parse --verify '<ref>^{commit}'`. Record this SHA as BASE before creating the checkout. For a new branch:
   ```powershell
   git worktree add -b '<new-branch>' '<worktree-path>' '<base-sha>'
   ```
   For an existing branch, inspect `git worktree list --porcelain`. Verify its checkout and owner if already in use, or run `git worktree add '<worktree-path>' '<existing-branch>'`.
2. Check command success, path, branch and `git -C '<worktree-path>' rev-parse HEAD`. Record starting HEAD separately. Stop if a new branch starts at a different SHA from BASE. For existing branches review divergence and pending edits against the agreement before dispatch. Preserve prior work. A fresh checkout lacks uncommitted inputs. Initialize dependencies or copy only agreed inputs. Keep secrets out of scratch areas.
3. Launch with `--cwd '<worktree-path>'`. Confirm access to the assigned `task.md` and report location. For restricted or read-only workers use [a verified copy or terminal reply](task-delegation.md#route-a-report). Check `git status` and `git diff` from that context. A writable checkout may still have restricted Git metadata.
4. Inspect `git log --oneline <BASE>..HEAD`, `git diff <BASE>...HEAD`, `git diff --cached`, `git diff` and `git status --short --untracked-files=all`. Check ignored deliverables separately. Compare against starting HEAD for this assignment and against the current target for the full proposed merge. Resolve unrelated changes before delivery.
5. For an inaccessible Git directory, record the exact failure, preserve files and stop the writer. An authorized lead can inspect the diff in that checkout, verify new paths and stage only accepted files there. Record the resulting SHA. Check for an existing commit first.
6. Collect reports, ignored files and other requested artifacts. Account for copied inputs separately. Before deleting disposable copies, releasing disposable terminals or running `git worktree remove '<worktree-path>'`, verify ownership, retention, and that no active dependency or user takeover applies: cleanup normally requires verified `released` (never `active` or `fenced`; `fenced != released`), and a `fenced` workspace or path stays protected unless an explicit user-authorized risk decision recorded in `Review and release` (source, time, attempt, exact paths, permitted action, protection conditions, evidence location) permits specific removal actions while ownership remains `fenced`. Re-verify each listed path immediately before deleting it, remove only known disposable copies created for this run after verifying retained originals, never delete shared `.hc/` recursively, release disposable terminals, and record `deleted` or `skipped/retained + reason` in a retained review record. Verify clean status and a recoverable commit before `git worktree remove '<worktree-path>'`. If Windows denies removal, inspect active processes and open handles, release only owned ones, recheck the ownership/dependency/takeover gates above and retry. Preserve unmerged branches. For a disposable merged branch use `git branch -d '<branch>'` from the integration checkout.

On Windows, verify Git access from the worker. A writable linked checkout can still fail on Git metadata outside its writable roots (`index.lock` or invalid gitfile). Use the lead-side recovery above when needed.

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
- For servers, wait on readiness with `hc wait <t> --output ready` (matches output printed after the wait starts).

## 4. Failure & Delivery Recovery Matrix

For wait/send outcomes follow the [entry guide](../SKILL.md#3-wait-and-steer). Label each send outcome `confirmed` (correlated new turn, matching reply/report or artifact, excluding prompt echoes), `not_delivered` (nothing typed) or `unconfirmed` (unknown); confirmation requires a pre-send baseline plus post-send task-matching evidence. On `unconfirmed`, do not resend or send follow-ups to that terminal or attempt until delivery is diagnosed and reconciled; timeout triggers inspection only and conflicting evidence stays paused. Common `hc` exit codes: `3` (`not_found`), `7` (`needs_target`), `9` (`blocked`), `10` (`status_mismatch`), `11` (`finished`), `124` (non-`--bg` run exceeded 180s; check the returned address and wait/read before retrying).

| Signal | Likely Cause | Action |
|---|---|---|
| `hc run` registry save failure | State save failed after spawn | Check `hc ls --all` before retrying; if `--rm` already ran, verify side effects first. |
| `first_message.sent: false` | Terminal started, launch prompt delivery unproven (startup dialog/gate) | Record startup only; task delivery is `unconfirmed`, never blindly resend. Inspect `hc read <t>` and `hc get <t>`, resolve the gate within permissions, recheck configuration, approval, readiness and delivery evidence against the pre-send baseline. Resend only after establishing verified `not_delivered` and reconciling; then separately confirm a correlated new turn before marking `confirmed`. |
| `status: blocked` | Auth handshake (`agy`), trust dialog, permission prompt, or question | `hc read <t>`; wait through normal `auth` handshakes. Confirm routine folder trust only when within explicit user authorization; otherwise escalate to the user or deny the prompt and give an in-scope alternative route. Never `--force` past user prompts. User-level constraint changes and CLI permission prompts are user-approved only; host-private resource consent goes through `hc-voices` only and never into shared records. Distinguish CLI `status: blocked` (gate awaiting resolution) from Score `blocked` (external prerequisite), `needs_context` (missing info or ruling) and `checkpoint` (review stop). |
| `status: error` / unexpected `finished` | Crash, non-zero exit, or CLI/provider error without reporting | Inspect `hc get <t>` (`exit_code`, `reason`, `argv`) and `hc read --lines 60 <t>` before retrying. |
