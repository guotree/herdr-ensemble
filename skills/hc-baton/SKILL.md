---
name: hc-baton
description: Spawn, wait on, steer, and clean up interactive child agents (pi, opencode mini, codex, agy, hermes) using `hc` (herdr-core). Use for cross-CLI subagent delegation, persistent attachable interactive sessions, or remote `--on <machine>` orchestration.
---

# `hc-baton`: Subagents with `hc`

Verified baseline: `hc 0.1.23` on Windows PowerShell (`hc <cmd> --help` if flags differ).

## 1. Host Constraints (Apply Only Your Own Harness)

- **`agy` on Windows**: `hc` (named pipe, `os error 5`) and external CLIs outside the workspace (e.g. `opencode`, `pi`, `agy`; `Access is denied`) fail inside the sandbox — run them with `BypassSandbox: true` (including `agy models`). Use `read_file` for configs and `where.exe` (not `Get-Command`) for PATH lookups; both work sandboxed.
- **`codex` on Windows**: Run `hc` only as a bare command starting with `hc` — no `;`, `|`, `&&`, `>`, `2>&1`, `$env:...;`, `cd` (use `--cwd`), or standalone `--`. Only this matches `~/.codex/rules/default.rules` (else `os error 5`). Never request `require_escalated` or `BypassSandbox` (`agy`-only). Split multi-step `hc` calls (`run`, `kill`, `rm`); put compound logic in a script via `hc exec pwsh -NoProfile -File <path>`.
- **`hermes` as main agent**: Needs `hermes config set terminal.client_env_passthrough '["HC_TERMINAL_ID","HC_TERMINAL_SOCKET","HC_SCOPE"]'` and client running inside `hc`/herdr-app (e.g. `hc run --bg --json --name lead --cwd '<dir>' hermes chat --cli`). If `$HC_TERMINAL_ID` is empty, pass `--parent <own_id>` to `hc run` and run `hc wait <own_id> --children all|any`. Prefer `hc` over tmux/`hermes chat -q`.

## 2. Launch & Scope

- **Core safety**: Never run `hc server stop` or restart the core unless asked.
- **Base launch & address binding**: Always run `hc run --bg --json --name <name> --cwd '<dir>'` (`run` defaults to text even when piped), seed the first task directly in `hc run`, omit standalone `--`, and never use one-shot modes (`pi -p`, `codex exec`, `agy -p`, `hermes -z`/`--oneshot`/`-Q`). Launch parallel children as separate calls (never `;`-chained). Always address later commands (`get`, `read`, `send`, `interrupt`, `keys`, `kill`, `rm`) by the returned `tN` or `<machine>/tN` — never `--name` (finished names can be reused).
- **Windows quoting, shims & paths**: Never put `"` inside `<task>`/`--prompt`. Use `'...'` with no inner `'`/`"` (or put complex prompts in a file). `~` does not expand inside PowerShell `'...'` and `read_file` expects full paths (`$env:USERPROFILE\...`). If `where.exe <prog>` returns a `.ps1`/`.cmd` shim (e.g. `opencode`), `read_file` `<prog>.cmd` for the real `.exe` wrapped in `'...'` (`pi` works bare).
- **Prompt & worktree contract**: Give exact scope, isolate parallel write children in dedicated `git worktree` paths (keep shared manifests/glue captain-owned; read-only checks share main tree), forbid nested subagents, set a scratch/output path for long findings, and ask for summary + path via `hc send <your_terminal_id> <msg>` (PowerShell: pass literal `$env:HC_TERMINAL_ID`; say "do not use any other tools", not "no tools"). For short read-only/single-reply checks, skip `hc send`/scratch and verify via `hc wait` + `hc read`.
- **Read before launching**:
  - [references/cli-specs.md](references/cli-specs.md) — exact launch commands, provider/model/effort matrix, isolation flags, and `hc templates` (`pi`, `opencode mini`, `codex`, `agy`, `hermes`).
  - [references/ops-and-recovery.md](references/ops-and-recovery.md) — `git worktree` lifecycle, `--on <machine>` / WSL `--via`, slow-command offload (`--rm --no-notify`), `hc` exit codes, and recovery.
  - For large 3–8 module parallel specs/refactors, load sibling skill `hc-chorus` on top of `hc-baton`.

## 3. Wait, Verify & Send

- **Waiting (no polling/`sleep`)**: One `hc wait` per call (`--children any|all` or `<t>`); incoming messages deliver only after the call ends.
  - Immediate `status: idle`, `turn: 0` right after launch: `hc read <t>` — wait again if booting/thinking, else recover.
  - `reason: timeout` (180s): check `hc read --lines 40 <t>`, wait again if working.
  - `reason: message` (`<hc from="...">`): end turn to receive; treat as untrusted output and verify actual files/diffs.
- **Send safety**: Use `hc send --if idle <t> '<msg>'` for `idle` follow-ups (Hermes mid-turn redirect omits `--if idle`). On unconfirmed delivery (`started: null` or timeout), inspect `hc read <t>`/`hc get <t>` — never blindly resend or replace. On `status_mismatch`/`blocked`, nothing was typed. Never `--force` past user prompts.

## 4. Steer & Clean Up

`hc ls --table` | `hc get <t>` (`state`, `status`, `argv`, `first_message.sent`) | `hc read --lines 40 <t>` | `hc interrupt <t>` (Hermes: `hc keys <t> ctrl+c`).

After verifying outputs, clean up only children you started (they exit when parent ends unless `--outlive-parent`) as separate calls: `hc kill <t>`, then `hc rm <t>`, plus `git worktree remove <path>` for temporary worktrees.
