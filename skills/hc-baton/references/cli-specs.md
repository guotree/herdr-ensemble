# Child CLI Launch Specs & Model Verification

Follow the [launch and verification procedure](../SKILL.md#2-launch-or-reuse). Read the selected CLI section, applicable host notes and relevant model verification or template rules below.

Placeholders: `<provider>` = provider key, `<model_id>` = provider-scoped ID, `<slug>` = exact catalog slug, `<level>` = effort tier.

## Windows hosts

- PowerShell: single-quote paths, prompts and comma lists. Expand home explicitly (`$env:USERPROFILE`), use full paths in `read_file`, and put complex prompts in files. Keep escalated `hc` and `powershell -NoProfile -File '<script>' -SpecJson '<file>' -Json` calls as single bare commands with **no** pipes (`|`), redirects (`>`, `2>&1`), or command chains (`;`, `&&`, `||`) so prefix rules match reliably.
- **`agy` lead sandbox:** pipe denial on `hc` (`os error 5`), blocked installed `hc-score/scripts/*.ps1` (`New-HcTask.ps1`, `Test-HcTaskState.ps1`, `Remove-HcTaskRecord.ps1` — `Access is denied` or pipeline error), and blocked reads of home config/shims (`opencode.cmd`, `~/.pi/agent/models.json`, `~/.config/opencode/opencode.jsonc`, `~/.codex/config.toml`, and personal policy files) should use the host permission flow or host-supplied verified values. Keep PATH and file checks separate; pause restricted dispatch if policy cannot be verified.
- **`codex` lead (`workspace-write`) sandbox:** `.ps1` execution can fail with `AuthorizationManager check failed` (`UnauthorizedAccess`), `.git/index.lock` can fail even in normal (non-worktree) repos, and fresh directories trigger folder-trust prompts. Route affected standalone script/git calls through host escalation, and never auto-approve trust prompts. Follow the entry's delivery checks before retrying.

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
hc run --bg --json --name <name> --cwd '<dir>' codex --no-daemon [-s read-only|workspace-write] [-c 'model_provider="<provider>"'] -m <slug> -c 'model_reasoning_effort="<level>"' '<task>'
```
- Lookup: `~/.codex/config.toml`, `-p <profile>`, `model_catalog_json` and `codex debug models`. Verify model-specific `supported_reasoning_levels` (commonly `low|medium|high|xhigh|max`, some add `ultra|persistent`).
- Always pass the exact policy-resolved `-m <slug>` in effective Codex argv (including expanded templates and retries); reject launch before attaching task text if `-m` is missing so default profiles cannot silently select another model.
- `--no-daemon` keeps commands inside `hc`. Never prepend `<provider>/` to `-m` (even if `<slug>` contains `/`); single-quote `-c` in PowerShell. `--oss --local-provider <lmstudio|ollama>` selects local backends.
- Use `-s read-only` for strict OS-enforced read-only audits; do NOT pass Codex's `--worktree` when the parent already passes a worktree `--cwd`. On Windows `workspace-write`, watch for folder-trust prompts (apply the trust-prompt rule in the `agy` section below), `.ps1` `AuthorizationManager` denials, and `.git/index.lock` failures (see [Windows hosts](#windows-hosts)).

### `agy`
```powershell
hc run --bg --json --name <name> --cwd '<dir>' agy --no-server (--model <slug> | --model <family> --effort <level>) [--settings '<json-file>'] -i '<task>'
```
- Levels: `none|low|medium|high|xhigh|max`. Never mix an effort-suffixed `<slug>` with a conflicting `--effort` (`conflicts with --effort`). Use `-i` for an authorized initial task. See model verification below for pre-send checks. Avoid print mode (`-p`).
- Startup may briefly report `blocked, turn 0` (`auth`); wait through normal `auth` handshakes. Fresh directories/worktrees may prompt folder trust — inspect the exact menu options via `hc read <t>`. Only the user may approve permission or trust prompts (never `--force`; send `hc keys <t> enter` to **approve** only after confirming the selected option matches explicit user authorization). Without verifiable user authorization, pause the affected action or select the deny/reject option (no prior approval needed to decline) and offer an in-scope alternative; recheck `hc get`/`hc read` afterward. When `hc-score`/`hc-voices` are installed, apply their full authority-domain and host-private consent rules.
- `--mode plan` does not block writes. For soft read-only without changing global settings, pass a JSON file via `--settings '<json-file>'` (`{"permissions":{"deny":["write_file(*)","command(regex:git (commit|push)( .*)?)","command(regex:gh( .*)?)"]}}`; Windows shells require `regex:` for command prefixes; `edit_file(*)` is ignored) and verify `git status` afterward.
- Never stage non-worktree directories under `~/.gemini/antigravity-cli/brain/` (conversation-scoped writes are rejected).

## 2. Model Verification & `hc templates`

- **Per-CLI live evidence**:
  - **`agy`**: Pre-check explicit IDs against `agy models` (reuse within the session while current). Keep pinned IDs fixed and resolve family requests within delegated discretion, reporting the selected slug. Interactive launches can fall back silently. When policy requires pre-send verification, always boot empty (omit `-i '<task>'`) before every first or resumed `agy` task send (including read-only, planning and template launches), confirm the exact active model and effort in the bottom status bar as **startup evidence**, then send the task and separately confirm a new turn or matching reply as **delivery evidence**.
  - **`pi` and `codex`**: For normal (unrestricted) pinned launches, exact `argv` (avoiding fuzzy `pi --model` patterns; explicit Codex `-m <slug>` and effort) plus observed bottom status-bar model/tier suffices without mandatory empty boot. For restricted models or unobservable tiers (`opencode mini` omits `#<level>` from its status bar), confirm via config/preflight evidence or pause before task delivery.
- **`hc templates`**: Inspect available definitions with `hc templates --json`; verify effective provider, model, tier, tools and initial task (including explicit Codex `-m` and `agy` empty-boot requirements) and delivery under the entry's rules even with launch-task tracking.
