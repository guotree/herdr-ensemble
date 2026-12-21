# Worktrees, Remote/Offload Operations & Recovery

Always address terminals by `tN` or `<machine>/tN` (never `--name`). Basic wait/send rules live in `SKILL.md` §3.

## 1. Git Worktree Lifecycle (Parallel Write Children)

Isolate concurrent write children in separate `git worktree` paths (outside `~/.gemini/antigravity-cli/brain/`); read-only checks may share the main tree.

1. **Create** from the target base (uncommitted main-tree changes are NOT copied):
   ```powershell
   git worktree add '<worktree-path>' -b '<branch-name>'
   ```
2. **Captain-owned files**: Root manifests/glue files (`package.json`, `Cargo.toml`, `pyproject.toml`, registries, lockfiles) stay owned by the main agent; children report needed edits instead of modifying them.
3. **Launch** with `--cwd '<worktree-path>'`.
4. **Verify & merge serially**: Inspect `git status` and `git diff`, run tests, and merge/cherry-pick one branch at a time (never merge concurrently).
5. **Clean up**: After `hc kill <t>` and `hc rm <t>`, remove the worktree and merged branch:
   ```powershell
   git worktree remove '<worktree-path>'
   git branch -d '<branch-name>'
   ```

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
hc run --bg --json --rm --no-notify --name tests --cwd '<dir>' cargo test
hc wait <t>
```
- Omit `--rm` if you still need `hc read` on output after exit.
- Omit `--no-notify` if you want an automatic exit note instead of waiting immediately.
- For servers, wait on readiness with `hc wait <t> --output ready` (matches output printed after the wait starts).

## 4. Failure & Delivery Recovery Matrix

Common `hc` exit codes: `3` (`not_found`), `7` (`needs_target`), `9` (`blocked`), `10` (`status_mismatch`), `11` (`finished`), `124` (non-`--bg` `hc run` hit its 180s timeout — prints `[hc] still running as tN`, process keeps running; wait/read instead of duplicating).

| Signal | Likely Cause | Action |
|---|---|---|
| `hc run` registry save failure | State save failed after spawn | Check `hc ls --all` before retrying; if `--rm` already ran, verify side effects first. |
| `status: idle`, `turn: 0` right after launch | CLI-flag-seeded turn (e.g. Hermes `-q`, `opencode mini --prompt`) has not transitioned yet | `hc read <t>`; wait again if booting/thinking, else recover from trust/login/error. |
| `first_message.sent: false` | Launch prompt not delivered (startup dialog/gate) | `hc read <t>`, clear routine readiness/trust prompt (`hc keys <t> ...`), then send task. |
| `status_mismatch` on `send --if idle` | Child left `idle` before send; nothing was typed | Re-check `hc get <t>` and `hc read --lines 40 <t>`; `hc wait <t>` if `working`. |
| Unconfirmed delivery (`started: null` / timeout) | Input may already have started executing | **Never blindly resend or replace.** Inspect `hc read <t>` and `hc get <t>` first. |
| `status: blocked` | Auth handshake (`agy`), trust dialog, permission prompt, or question | `hc read <t>`; confirm routine trust only when appropriate; escalate user prompts. Never `--force` past user prompts. |
| `status: error` / unexpected `finished` | Crash, non-zero exit, or CLI/provider error without reporting | Inspect `hc get <t>` (`exit_code`, `reason`, `argv`) and `hc read --lines 60 <t>` before retrying. |
| `reason: timeout` (180s) | Periodic check-in while running or quietly stuck | `hc read --lines 40 <t>`; wait again if progressing, else diagnose/interrupt. |
