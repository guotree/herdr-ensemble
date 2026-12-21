# Child CLI Launch Specs & Model Verification

Common `hc run --bg --json --name <name> --cwd '<dir>'` and Windows quoting/path rules live in `SKILL.md` §2. Paths shown with `~` below require `$env:USERPROFILE\...` (full path) in `read_file` and PowerShell single-quoted strings.

Placeholders: `<provider>` = provider key; `<model_id>` = provider-scoped ID (may contain `/`); `<slug>` = exact catalog slug; `<level>` = thinking/reasoning/effort tier.

## 1. Provider / Model / Lookup Matrix

| CLI | Provider | Model | Thinking / Effort | Config / Fast Lookup |
|---|---|---|---|---|
| `pi` | `--provider <provider>` or `<provider>/` prefix | `--model <model_id>` or `--model <provider>/<model_id>[:<level>]` | `--thinking <level>` or `:<level>` | `pi --list-models` + `~/.pi/agent/models.json` (`thinkingLevelMap`) + `settings.json` |
| `opencode mini` | Embedded in `-m` (first `/` splits) | `-m <provider>/<model_id>[#<level>]` | `#<level>` suffix | `~/.config/opencode/opencode.jsonc` (`opencode models` last resort: ~10–15s, omits `#<level>`) |
| `codex` | `-c 'model_provider="<provider>"'` / `-p <profile>` (or `config.toml`) | `-m <slug>` (no provider prefix) | `-c 'model_reasoning_effort="<level>"'` | `codex debug models` + `~/.codex/config.toml` (+ `model_catalog_json`) |
| `agy` | Account catalog (Gemini + Claude) | `--model <slug>` or `--model <family>` | Encoded in `<slug>` OR `--effort <level>` | `agy models` |
| `hermes` | `--provider <provider>` (default `auto`, `providers:` key, or `custom` + `--base-url`) | `-m <model_id>` (no custom provider prefix) | `--reasoning <level>` | `~/AppData/Local/hermes/config.yaml` (never `hermes model` non-interactively) |

## 2. Launch Templates & CLI-Specific Gotchas

### `pi`
```powershell
hc run --bg --json --name <name> --cwd '<dir>' pi [--provider <provider>] --model <model_id> --thinking <level> [--tools read,grep,find,ls] [--no-session] [--no-skills] '<task>'
```
- Levels: `off|minimal|low|medium|high|xhigh|max` (check `thinkingLevelMap` in `models.json`; unsupported levels map to `null`).
- `--model` supports pattern/fuzzy matching; prefer split `--provider <provider> --model <model_id>` for custom providers or when `<model_id>` contains `/` (combined form splits on the first `/`).
- Bare `pi` works on Windows (`pi.cmd`). Default tools include `bash` and `powershell`, so strict read-only checks need `--tools read,grep,find,ls` plus `--no-session` and `--no-skills`.

### `opencode mini`
```powershell
hc run --bg --json --name <name> --cwd '<dir>' '<opencode.exe>' mini --standalone [-m <provider>/<model_id>[#<level>]] [--agent <name>] --prompt '<task>'
```
- First `/` separates `<provider>` from `<model_id>`; subsequent `/` stay in `<model_id>`.
- `--standalone` isolates the server; `--agent <name>` picks an agent (e.g. read-only/plan). `-p` aliases `--prompt` (not print mode), but write `--prompt`.
- On Windows, pass the real `opencode.exe` parsed from `opencode.cmd` wrapped in `'...'`; never embed `"` in `--prompt` (`Unexpected positional arguments`).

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
- Levels: `none|low|medium|high|xhigh|max`. Never mix an effort-suffixed `<slug>` with a conflicting `--effort` (`conflicts with --effort`). Always use `-i`, never `-p`.
- Startup may briefly report `blocked, turn 0` (`auth`); fresh directories/worktrees may prompt folder trust — inspect via `hc read <t>` before confirming (`hc keys <t> enter`).
- `--mode plan` does not block writes. For soft read-only without changing global settings, pass a JSON file via `--settings '<json-file>'` (`{"permissions":{"deny":["write_file(*)","command(regex:git (commit|push)( .*)?)","command(regex:gh( .*)?)"]}}`; Windows shells require `regex:` for command prefixes; `edit_file(*)` is ignored) and verify `git status` afterward.
- Never stage non-worktree directories under `~/.gemini/antigravity-cli/brain/` (conversation-scoped writes are rejected).

### `hermes`
```powershell
hc run --bg --json --name <name> --cwd '<dir>' hermes chat --cli [--provider <provider> -m <model_id>] --reasoning <level> [--max-turns <N>] [--run-budget <seconds>] [--source tool] (-q '<task>' | --query-file '<path>')
```
- Levels: `none|minimal|low|medium|high|xhigh|max|ultra`. `--cli` forces classic REPL and OSC 7501 status.
- Prefer `--query-file '<path>'` (mutually exclusive with `-q`) for complex/quoted/multiline tasks — zero shell interpretation on Windows.
- Omit `-m`/`--provider` for default. Use `--max-turns`/`--run-budget` as runaway guards and `--source tool` to keep runs out of personal session lists.
- Ignores `hc interrupt` — stop a turn with `hc keys <t> ctrl+c` (stays live, reports `idle`). Mid-turn `hc send` (without `--if idle`) redirects (`display.busy_input_mode: interrupt`).

## 3. Model Verification & `hc templates`

- **Fail-fast (`pi`, `opencode mini`, `codex`, `hermes`)**: When the user gave explicit provider/model/level, launch directly and inspect configs only on error (`Model unavailable`/`Variant unavailable`). Verify via `hc get <t>` `argv` + error-free completion (visible screen mismatch = failure).
- **`agy` verification**: Pre-check explicit IDs against `agy models` (unless already checked this session). Map only unambiguous same-family naming mismatches and report the deviation; else ask the user. Newer `-p` paths reject unknown IDs, but interactive `-i` / older paths can still fall back silently — always confirm active model/effort in `hc read <t>` bottom status bar (`kill`/`rm` by address and rerun on mismatch).
- **`hc templates`**: Check `hc templates` (`~/.config/herdr-core/templates/*.md`) for recurring fixed roles (e.g. `reviewer`). Template launches manage 60s readiness retry and launch-task tracking natively, avoiding `turn: 0` immediate-idle false-finishes.
