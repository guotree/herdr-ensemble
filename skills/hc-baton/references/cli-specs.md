# Child CLI Launch Specs & Model Verification

Common `hc run --bg --json --name <name> --cwd '<dir>'` and Windows quoting/path rules live in [the launch guide](../SKILL.md). Paths shown with `~` below require `$env:USERPROFILE\...` (full path) in `read_file` and PowerShell single-quoted strings.

Placeholders: `<provider>` = provider key; `<model_id>` = provider-scoped ID (may contain `/`); `<slug>` = exact catalog slug; `<level>` = thinking/reasoning/effort tier.

## Windows hosts

- Under an agy **lead**, if the current sandbox denies the hc pipe (OS error 5), use the host's permission flow for affected standalone hc calls. Keep PATH and file checks separate. Confirm delivery and side effects before retrying uncertain launches or sends.
- For the [Windows agy short checks](../SKILL.md#3-wait-and-steer) only, skip unrelated config and catalog lookups after resolving policy, tools, isolation and routing. Use bare `pi` when available. Resolve opencode via `where.exe opencode` and inspect the selected shim. Reuse the resolved exe only within the same run and environment. Skip redundant `Test-Path`. Resolve afresh on changes, ambiguity or failure.

## 1. Provider / Model / Lookup Matrix

| CLI | Provider | Model | Thinking / Effort | Config / Fast Lookup |
|---|---|---|---|---|
| `pi` | `--provider <provider>` or `<provider>/` prefix | `--model <model_id>` or `--model <provider>/<model_id>[:<level>]` | `--thinking <level>` or `:<level>` | `pi --list-models` + `~/.pi/agent/models.json` (`thinkingLevelMap`) + `settings.json` |
| `opencode mini` | Embedded in `-m` (first `/` splits) | `-m <provider>/<model_id>[#<level>]` | `#<level>` suffix | `~/.config/opencode/opencode.jsonc` (`opencode models` last resort: ~10–15s, omits `#<level>`) |
| `codex` | `-c 'model_provider="<provider>"'` / `-p <profile>` (or `config.toml`) | `-m <slug>` (no provider prefix) | `-c 'model_reasoning_effort="<level>"'` | `codex debug models` + `~/.codex/config.toml` (+ `model_catalog_json`) |
| `agy` | Account catalog (Gemini + Claude) | `--model <slug>` or `--model <family>` | Encoded in `<slug>` OR `--effort <level>` | `agy models` |

## 2. Launch Templates & CLI-Specific Gotchas

### `pi`
```powershell
hc run --bg --json --name <name> --cwd '<dir>' pi [--provider <provider>] --model <model_id> --thinking <level> [--tools 'read,grep,find,ls'] [--no-session] [--no-skills] '<task>'
```
- Levels: `off|minimal|low|medium|high|xhigh|max` (check `thinkingLevelMap` in `models.json`; unsupported levels map to `null`).
- `--model` supports pattern/fuzzy matching; prefer split `--provider <provider> --model <model_id>` for custom providers or when `<model_id>` contains `/` (combined form splits on the first `/`).
- Bare `pi` works on Windows (`pi.cmd`). Default tools include `bash` and `powershell`, so restrict built-in tools for scouting with `--tools 'read,grep,find,ls'` plus `--no-session` and `--no-skills`. Extensions can still load. Require an OS sandbox when tool filtering is insufficient.
- Post-turn OSC 7501 state stays `done` until abort/reset (does not revert to `idle`); on `hc 0.1.23`, verify the prompt via `hc read <t>` and send follow-ups without `--if`.

### `opencode mini`
```powershell
hc run --bg --json --name <name> --cwd '<dir>' '<opencode.exe>' mini --standalone [-m <provider>/<model_id>[#<level>]] [--agent <name>] --prompt '<task>'
```
- First `/` separates `<provider>` from `<model_id>`; subsequent `/` stay in `<model_id>`.
- `--standalone` isolates the server; `--agent <name>` picks an agent (e.g. read-only/plan). `-p` aliases `--prompt` (not print mode), but write `--prompt`.
- On Windows, pass the real `opencode.exe` parsed from `opencode.cmd` wrapped in `'...'`; never embed `"` in `--prompt` (`Unexpected positional arguments`).
- Post-turn state defaults to `idle` (unread turns may report `done` with `terminal-results`). The status bar omits `#<level>`. Report the variant as requested in `hc get` argv and the observed outcome. Runtime confirmation needs separate evidence.

### `codex`
```powershell
hc run --bg --json --name <name> --cwd '<dir>' codex --no-daemon [-s read-only|workspace-write] [-c 'model_provider="<provider>"'] [-m <slug>] -c 'model_reasoning_effort="<level>"' '<task>'
```
- Levels: model-dependent (commonly `low|medium|high|xhigh|max`; some models add `ultra|persistent` — verify `supported_reasoning_levels` via `codex debug models`).
- `--no-daemon` keeps commands inside `hc`. Never prepend `<provider>/` to `-m` (even if `<slug>` contains `/`); single-quote `-c` in PowerShell. `--oss --local-provider <lmstudio|ollama>` selects local backends.
- Use `-s read-only` for strict OS-enforced read-only audits; do NOT pass Codex's `--worktree` when the parent already passes a worktree `--cwd`.

### `agy`
```powershell
hc run --bg --json --name <name> --cwd '<dir>' agy --no-server (--model <slug> | --model <family> --effort <level>) [--settings '<json-file>'] -i '<task>'
```
- Levels: `none|low|medium|high|xhigh|max`. Never mix an effort-suffixed `<slug>` with a conflicting `--effort` (`conflicts with --effort`). Use `-i` when supplying an authorized initial task. For pre-send verification see section 3. Avoid print mode (`-p`).
- Startup may briefly report `blocked, turn 0` (`auth`); fresh directories/worktrees may prompt folder trust — inspect via `hc read <t>` before confirming (`hc keys <t> enter`).
- `--mode plan` does not block writes. For soft read-only without changing global settings, pass a JSON file via `--settings '<json-file>'` (`{"permissions":{"deny":["write_file(*)","command(regex:git (commit|push)( .*)?)","command(regex:gh( .*)?)"]}}`; Windows shells require `regex:` for command prefixes; `edit_file(*)` is ignored) and verify `git status` afterward.
- Never stage non-worktree directories under `~/.gemini/antigravity-cli/brain/` (conversation-scoped writes are rejected).

## 3. Model Verification & `hc templates`

- **`pi`, `opencode mini`, `codex`**: After routing and approval checks, launch explicit choices directly if initial task delivery is authorized. If verification must precede delivery, start an authorized empty session and verify before sending. Inspect configs on error. Compare `hc get --json <t>` argv, the visible model and actual reply. Flag unverified tiers when the UI omits them. Stop on mismatches.
- **`agy` verification**: Pre-check explicit IDs against `agy models` (unless already checked this session). Keep pinned IDs fixed. Resolve family requests within the user's discretion and report the selected slug. Interactive launches can fall back silently. For a required pre-send check, omit `-i '<task>'` and launch interactively with the authorized slug alone. Confirm active model and effort in the `hc read <t>` status bar before sending. On mismatch stop, report and recheck authorization before any retry.
- **`hc templates`**: Inspect the selected template, defaults and initial task before launch. Check the effective CLI, provider, model, tier and tools against caller limits. Avoid automatic task delivery when a pre-send check is required. Verify the reply even with launch-task tracking. An idle turn 0 can still be startup.
