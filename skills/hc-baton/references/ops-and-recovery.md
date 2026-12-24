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
6. Collect reports, ignored files and other requested artifacts. Account for copied inputs separately. Remove only known disposable copies created for this run after verifying contents and retained originals; never delete shared `.hc/` recursively. Release disposable terminals before `git worktree remove '<worktree-path>'`. Check ownership, retention, clean status and a recoverable commit first. If Windows denies removal, inspect active processes and open handles, release only owned ones and retry. Preserve unmerged branches. For a disposable merged branch use `git branch -d '<branch>'` from the integration checkout.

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

For wait/send outcomes follow the [entry guide](../SKILL.md#3-wait-and-steer). Common `hc` exit codes: `3` (`not_found`), `7` (`needs_target`), `9` (`blocked`), `10` (`status_mismatch`), `11` (`finished`), `124` (non-`--bg` run exceeded 180s; check the returned address and wait/read before retrying).

| Signal | Likely Cause | Action |
|---|---|---|
| `hc run` registry save failure | State save failed after spawn | Check `hc ls --all` before retrying; if `--rm` already ran, verify side effects first. |
| `first_message.sent: false` | Terminal started, launch prompt not delivered (startup dialog/gate) | Record startup only; task delivery is still unconfirmed. Inspect `hc read <t>`, resolve the gate within permissions, recheck configuration, approval and readiness, then send and separately confirm a new turn before marking delivered. |
| `status: blocked` | Auth handshake (`agy`), trust dialog, permission prompt, or question | `hc read <t>`; confirm routine trust only when appropriate; escalate user prompts. Never `--force` past user prompts. |
| `status: error` / unexpected `finished` | Crash, non-zero exit, or CLI/provider error without reporting | Inspect `hc get <t>` (`exit_code`, `reason`, `argv`) and `hc read --lines 60 <t>` before retrying. |
