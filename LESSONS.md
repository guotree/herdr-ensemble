# Lessons learned

Living error book for agents developing `herdr-ensemble`. Only keep rules that static checks cannot yet enforce automatically.

Format: **Rule** -> Why -> Evidence -> `Seen` (count of **separate days** hit; same-day repeats count as 1).

Graduation policy:
- Once a rule is enforced mechanically in `tests/smoke.ps1` + `tests/smoke.selftest.ps1`, remove it here.
- Once a rule hits `Seen >= 3` separate days, promote it to `AGENTS.md` as a permanent rule and remove it here.

## Windows sandbox and hc terminals

- **Keep every `hc` invocation a single bare command (no `;`, `&&`, `||`, `|`, `>`, `2>&1`, or `$VAR`).**
  - Why: Compound shell syntax breaks host prefix-allow rules and triggers repeated approval prompts on Windows sandboxes hitting `os error 5` on the named pipe.
  - Evidence: `skills/hc-baton/references/cli-specs.md` Windows hosts notes; 2026-12-25 and 2026-12-29 Windows runs.
  - Seen: 2 (2026-12-25, 2026-12-29)

- **Always pass `-s <mode> -a never -m <slug>` explicitly for background `codex` launches, and never auto-approve folder-trust prompts.**
  - Why: Omitting `-m` can fall back to a restricted default model; omitting `-a never` stalls on prompts or inherits host `auto_review`; new directories trigger persistent trust dialogs requiring user consent.
  - Evidence: Commit `cc9c96e`; 2026-12-29 `t1c6` folder-trust pause.
  - Seen: 2 (2026-12-25, 2026-12-29)

- **On Windows, invoke `opencode mini` via the real `opencode.exe` parsed from `opencode.cmd` and forbid double quotes `"` inside `--prompt`.**
  - Why: Embedded double quotes trigger `Unexpected positional arguments`; the status bar omits `#<level>`, so unverified tiers cannot be confirmed live.
  - Evidence: `skills/hc-baton/references/cli-specs.md`.
  - Seen: 1 (2026-12-22)

- **Never blindly resend on `started: false` or `first_message.sent: false`; inspect first, then press Enter once only on a verified intact idle draft.**
  - Why: The prompt text is often already pasted unsubmitted in the input box; resending pastes a duplicate task and double-charges single-use consent. Confirm no new turn, no blocking gate, and unchanged authorization before `hc keys <t> enter`.
  - Evidence: `docs/roadmap.md` `t19h` (2026-12-25) and `AU3` `t1cn` (2026-12-29).
  - Seen: 2 (2026-12-25, 2026-12-29)

- **Never assume Windows worktree workers can run `git commit`, and always `hc kill` -> confirm `finished` before `git worktree remove`.**
  - Why: `codex` can hit `.git/worktrees/.../index.lock` denials and `agy` can hit `invalid gitfile`; live terminals hold Windows directory handles and block worktree removal. Harvest uncommitted edits (excluding reports and protected inputs) before removing losing worktrees, and always skip `fenced`.
  - Evidence: `docs/roadmap.md` Windows worktree notes (2026-12-22) and `AU5` drill (2026-12-29).
  - Seen: 2 (2026-12-22, 2026-12-29)

## Skill authoring, assets and protocols

- **Budget top-level `SKILL.md` edits against the 4-skill entry stack `19000 B` warn ceiling, not only the `5200 B` single-file warn threshold.**
  - Why: `hc-score` + `hc-baton` + `hc-voices` already consume `14143 B`, leaving `4857 B` headroom for an orchestrator `SKILL.md` (`hc-audition/SKILL.md` sits at `4778 B` / `18921 B`).
  - Evidence: Commits `c470018`, `00f6ec2`, `2e0b27c`.
  - Seen: 1 (2026-12-29)

- **Never leak ephemeral `.hc/` design identifiers (such as `OD5`, `D2`, or task slugs) into shipped `skills/` docs.**
  - Why: Users install skills standalone without `.hc/` history, so internal IDs read as dangling references.
  - Evidence: Removed `(OD5)` in commit `2e0b27c`.
  - Seen: 1 (2026-12-29)

- **When editing protocol rules, double-check action ordering and condition nesting.**
  - Why: Review rework repeatedly catches checks placed after irreversible steps (checking dependencies/takeover after `hc kill`) or mandatory logging nested inside conditional clauses (recording round/SHA only "on changes to...").
  - Evidence: Pre-merge review `review-impl-r1` fixed in commit `2e0b27c`.
  - Seen: 1 (2026-12-29)

- **Keep writable test runners separate from read-only judges, never call lead `J=0` scoring blind, and reassess risk against actual candidate diffs before Stage 2 scoring.**
  - Why: Running builds/tests writes caches and artifacts incompatible with `readonly`; a lead who dispatched tasks already knows source identity; pre-dispatch risk labels miss "routine" tasks whose diff touches auth, lockfiles, or CI.
  - Evidence: `hc-audition` design dual review and `AU3` cross-examination; commit `8a199db`.
  - Seen: 1 (2026-12-29)

- **Balance lead-worker granularity in both directions: enforce mechanical-only preflight and warm-session rework once delegating, while handling trivial ~1–3-step local work directly or batching/reusing one warm worker for consecutive lightweight same-domain tasks instead of cold-spawning per micro-step.**
  - Why: Over-correcting lead sinking triggers micro-dispatching that pays repeated cold-start, consent, wait, and verification overhead; under-enforcing post-handback boundaries lets the lead silently patch worker-owned files. Never override explicit user delegation, capability/cost needs, or fresh-context review independence, and never skip `hc-voices` consent rechecks on warm reuse.
  - Evidence: 2026-12-30 multi-agent granularity audit (`hc-baton`, `hc-maestro`, `hc-chorus`, `D15`/`D16`); 2026-12-24 `4680e1d` pre-dispatch diagnosis baseline in `docs/refactoring-plan.md`.
  - Seen: 1 (2026-12-30)

- **Keep cross-layer rules in one canonical SSOT and keep the three base layers (`hc-voices`/`hc-score`/`hc-baton`) mode-neutral when refactoring skills.**
  - Why: Duplicating rules (such as high-risk trigger lists, `fenced` field schemas, or selection precedence) across skills causes silent drift when only one copy is updated, while sinking orchestrator-specific exceptions (such as `hc-chorus` shared glue or unconditional warm-session rework that conflicts with `hc-audition` frozen snapshots) into base skills leaks hidden assumptions into sibling orchestrators.
  - Evidence: 2026-12-31 SSOT refactor (`hc-audition` high-risk list drift between `evaluation.md` and `landing-and-recovery.md`; `hc-baton/references/task-delegation.md` post-handback mode-neutralization).
  - Seen: 1 (2026-12-31)

## Verification and negative tests

- **Verify every negative or fault-injection drill goes red for the intended reason before celebrating a green rerun.**
  - Why: Broken command quoting can make a fault injector exit early, producing a false-positive `EXIT=0` that hides an untested failure path.
  - Evidence: `AU2` port-collision drill initially exited early on inline quotes before switching to `hold-port.js` to verify real `EADDRINUSE` (`EXIT=1`) followed by serial `EXIT=0`.
  - Seen: 1 (2026-12-29)
