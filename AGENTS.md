# Repository guide for agents

Read `LESSONS.md` before modifying code, skills, docs, assets, or tests. Read `docs/architecture.md` (or `docs/architecture.zh.md`) and `docs/orchestration-evolution.md` before changing structure, routing, or protocols.

## Hard boundaries

- Zero global persistent hooks in user CLI configs.
- Zero always-on daemon or background broker process.
- Zero bundled runtime scripts (`.ps1`/`.sh`) inside `skills/`.
- Preserve four-layer decoupling: `hc-voices` (policy and selection), `hc-score` (records and recovery), `hc-baton` (terminals and worktrees), and top-level orchestrators (`hc-maestro`, `hc-chorus`, `hc-audition`).

## Skill add or change checklist

- `skills/hc-*/`: keep concise imperative English; frontmatter keys must stay within `name`, `description`, `license`, `allowed-tools`, `metadata` (no `compatibility`, no unquoted `: ` or trailing `:`); reference sibling skills in backticks only (never `../hc-*/` relative links); never duplicate `task.md` or `report.md` templates (owned solely by `hc-score`); keep the personal roster filename out of every skill except `hc-voices`; watch the 4-skill entry stack `19000 B` warn ceiling, not just single-file `5200 B`.
- `tests/smoke.ps1`: update the required-skill list, the policy-boundary roster-ban list, and `$entryStacks`.
- `tests/smoke.selftest.ps1`: keep bilingual install-matrix fixtures aligned and add a negative test for any new skill's policy-boundary ban.
- Bilingual docs: keep `README.md` / `README.zh.md`, `docs/architecture.md` / `docs/architecture.zh.md` normalized relative links and install matrices identical; update `docs/refactoring-plan.md` skill count and acceptance scenarios, and `docs/roadmap.md`.
- Overview SVGs: after any skill addition or major change (skills, orchestration topology, install matrix, protocol/smoke summary, or roadmap milestones), update both `assets/herdr-ensemble-overview-hero.svg` (ZH) and `assets/herdr-ensemble-overview-hero-en.svg` (EN) and visually inspect rendered PNGs before merging (`tests/smoke.ps1` does not auto-check diagram completeness).

## Privacy and working-tree hygiene

- Keep Git-tracked files and shared `.hc/` records free of local usernames/paths, local gateway URLs/ports, private model slugs, approval counts, family provenance, blind label mappings, and personal roster contents.
- Never overwrite, stage, or commit unrelated uncommitted user changes. Keep personal troubleshooting notes in ignored `handoffs/` or `.hc/`.
- All tracked Markdown, root config files, and PowerShell scripts use UTF-8 LF-only line endings.

## Required checks

- After editing skills, docs, assets, or tests:
  - `powershell -NoProfile -ExecutionPolicy Bypass -File tests/smoke.ps1`
  - `powershell -NoProfile -ExecutionPolicy Bypass -File tests/smoke.selftest.ps1`
- Before release or after syncing local installed skills:
  - `powershell -NoProfile -ExecutionPolicy Bypass -File tests/smoke.ps1 -CheckIndex -CheckInstalled -LiveHcTest`
  - Confirm `pi` loads all installed `hc-*` skills with zero YAML/frontmatter warnings.
