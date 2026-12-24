# Child CLI Launch Specs & Model Verification

Follow the [launch and verification procedure](../SKILL.md#2-launch-or-reuse). Read the selected CLI section, applicable host notes and relevant model verification or template rules below.

Placeholders: `<provider>` = provider key, `<model_id>` = provider-scoped ID, `<slug>` = exact catalog slug, `<level>` = effort tier.

## Windows hosts

- PowerShell: single-quote paths, prompts and comma lists. Expand home explicitly (`$env:USERPROFILE`), use full paths in `read_file`, and put complex prompts in files. Under Codex prefix rules use separate bare `hc` calls without pipes or redirects.
- Under an agy lead, use the host permission flow for affected standalone hc calls on pipe denial (OS error 5). Keep PATH and file checks separate. Follow the entry's delivery checks before retrying.

### Windows agy short checks

Only for fresh disposable local pi or opencode mini sessions giving independent read-only short replies under a Windows agy lead, with explicit provider, model and tier. After policy, tool, isolation and routing checks, skip routine `hc ls` and unrelated lookups. Use bare `pi`; resolve opencode via `where.exe opencode` and its shim. Reuse the verified exe within the run and environment, refreshing on change, ambiguity or failure. Where supported, launch concurrently, then batch get/read in separate calls. Skip wait per address only for a completed first turn with matching actual reply and settled prompt. Reject prompt echoes and conflicting snapshots. Batch release only accepted disposable sessions you created, confirming termination before removal.

## 1. Launch Templates & CLI-Specific Gotchas

### `pi`
```powershell
hc run --bg --json --name <name> --cwd '<dir>' pi [--provider <provider>] --model <model_id> --thinking <level> [--tools 'read,grep,find,ls'] [--no-session] [--no-skills] '<task>'
```
- Lookup: `pi --list-models`, `~/.pi/agent/models.json` and `settings.json`. Levels: `off|minimal|low|medium|high|xhigh|max` (unsupported levels map to `null` in `thinkingLevelMap`). The model accepts a provider prefix and optional `:<level>` suffix.
- `--model` supports pattern/fuzzy matching; prefer split `--provider <provider> --model <model_id>` for custom providers or when `<model_id>` contains `/` (combined form splits on the first `/`).
- Bare `pi` works on Windows (`pi.cmd`). Default tools include `bash` and `powershell`, so restrict built-in tools for scouting with `--tools 'read,grep,find,ls'` plus `--no-session` and `--no-skills`. Extensions can still load. Require an OS sandbox when tool filtering is insufficient.
- Post-turn OSC 7501 state stays `done` until abort/reset. Follow the entry's state-aware send rule.

### `opencode mini`
```powershell
hc run --bg --json --name <name> --cwd '<dir>' '<opencode.exe>' mini --standalone [-m <provider>/<model_id>[#<level>]] [--agent <name>] --prompt '<task>'
```
- First `/` separates `<provider>` from `<model_id>`; subsequent `/` stay in `<model_id>`.
- Lookup: `~/.config/opencode/opencode.jsonc`. `opencode models` is a slower fallback (~10–15s) and omits `#<level>`.
- `--standalone` isolates the server; `--agent <name>` picks an agent (e.g. read-only/plan). `-p` aliases `--prompt` (not print mode), but write `--prompt`.
- On Windows, pass the real `opencode.exe` parsed from `opencode.cmd` wrapped in `'...'`; never embed `"` in `--prompt` (`Unexpected positional arguments`).
- Post-turn state defaults to `idle` (unread turns may report `done` with `terminal-results`). The status bar omits `#<level>`. Report the variant as requested in `hc get` argv and the observed outcome. Runtime confirmation needs separate evidence.

### `codex`
```powershell
hc run --bg --json --name <name> --cwd '<dir>' codex --no-daemon [-s read-only|workspace-write] [-c 'model_provider="<provider>"'] [-m <slug>] -c 'model_reasoning_effort="<level>"' '<task>'
```
- Lookup: `~/.codex/config.toml`, `-p <profile>`, `model_catalog_json` and `codex debug models`. Verify model-specific `supported_reasoning_levels` (commonly `low|medium|high|xhigh|max`, some add `ultra|persistent`).
- `--no-daemon` keeps commands inside `hc`. Never prepend `<provider>/` to `-m` (even if `<slug>` contains `/`); single-quote `-c` in PowerShell. `--oss --local-provider <lmstudio|ollama>` selects local backends.
- Use `-s read-only` for strict OS-enforced read-only audits; do NOT pass Codex's `--worktree` when the parent already passes a worktree `--cwd`.

### `agy`
```powershell
hc run --bg --json --name <name> --cwd '<dir>' agy --no-server (--model <slug> | --model <family> --effort <level>) [--settings '<json-file>'] -i '<task>'
```
- Levels: `none|low|medium|high|xhigh|max`. Never mix an effort-suffixed `<slug>` with a conflicting `--effort` (`conflicts with --effort`). Use `-i` for an authorized initial task. See model verification below for pre-send checks. Avoid print mode (`-p`).
- Startup may briefly report `blocked, turn 0` (`auth`); wait through normal `auth` handshakes. Fresh directories/worktrees may prompt folder trust — inspect via `hc read <t>`; confirm routine folder trust (`hc keys <t> enter`) only when within explicit user authorization, otherwise escalate to the user or deny the prompt and give an in-scope alternative route. User-level constraint changes and CLI permission or trust prompts are user-approved only; never `--force` past user prompts. Host-private resource consent goes through `hc-voices` only.
- `--mode plan` does not block writes. For soft read-only without changing global settings, pass a JSON file via `--settings '<json-file>'` (`{"permissions":{"deny":["write_file(*)","command(regex:git (commit|push)( .*)?)","command(regex:gh( .*)?)"]}}`; Windows shells require `regex:` for command prefixes; `edit_file(*)` is ignored) and verify `git status` afterward.
- Never stage non-worktree directories under `~/.gemini/antigravity-cli/brain/` (conversation-scoped writes are rejected).

## 2. Model Verification & `hc templates`

- **`agy` verification**: Pre-check explicit IDs against `agy models` (reuse within the session while current). Keep pinned IDs fixed and resolve family requests within delegated discretion, reporting the selected slug. Interactive launches can fall back silently. On pre-send checks omit `-i '<task>'`; confirm active model and effort in the status bar as **startup evidence**, then send the task and separately confirm a new turn or matching reply as **delivery evidence**.
- **`hc templates`**: Inspect the selected template, defaults, tools and initial task before launch; verify effective configuration and delivery under the entry's rules even with launch-task tracking.
