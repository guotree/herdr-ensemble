# herdr-ensemble

English | [简体中文](README.zh.md)

A lightweight, Windows-first suite of multi-CLI agent skills built directly on [`herdr-core`](https://github.com/herdrdev/herdr-core) (`hc`) — **zero heavy wrappers, bare `hc` calls only.**

> **Why no Python / Unix dispatcher wrapper?**
> Many community orchestrators rely on Unix `fcntl` or `sleep` polling loops. This suite calls native `hc` directly so it:
> - works natively on Windows PowerShell and matches host sandbox rules (e.g. bare `hc` allow entries in Codex `~/.codex/rules/default.rules`);
> - uses event-driven `hc wait --children any|all` and child-initiated `hc send <parent>` reports instead of polling;
> - preserves cross-machine `--on <machine>` / WSL `--via` orchestration and non-blocking `--rm --no-notify` slow-command offloading.

## Included Skills

| Skill | Layer | Status | What it does |
| --- | --- | --- | --- |
| [**`hc-baton`**](skills/hc-baton/SKILL.md) | Primitive | Ready | Spawns, waits on, steers, recovers, and cleans up 5 interactive child CLIs (`pi`, `opencode mini`, `codex`, `agy`, `hermes`) via `hc`. Uses progressive disclosure via [cli-specs.md](skills/hc-baton/references/cli-specs.md) and [ops-and-recovery.md](skills/hc-baton/references/ops-and-recovery.md). |
| [**`hc-chorus`**](skills/hc-chorus/SKILL.md) | Coordination | Ready | Coordinates 3–8 parallel workers strictly on top of `hc-baton`: disjoint ownership task trees, frozen contracts, `.hc-chorus/decisions.md`, serial merge queues, cross-model / stacked reviews, neutral conflict arbitration, and append-only `.field-guide/` memory. |
| **`hc-voices`** | Casting | Planned | Maps `CLI × model × reasoning level → role` with cost/quality tiers. |

See [docs/roadmap.md](docs/roadmap.md) (in Chinese) for the full expansion plan and `git worktree` verification gate.

## Requirements

- [`herdr-core`](https://herdr.dev/core/) (verified baseline: `hc 0.1.23`)
- Windows PowerShell 5.1+ or `pwsh` (core rules also apply on Unix / WSL)
- Git (parallel write isolation uses `git worktree`)
- Any subset of installed & authenticated child CLIs: `pi`, `opencode`, `codex`, `agy`, `hermes`

## Installation

### Option 1: Vercel skills CLI

```bash
# Install all skills
npx skills add guotree/herdr-ensemble

# Install a single skill (add -g for global install)
npx skills add guotree/herdr-ensemble --skill hc-baton -g
npx skills add guotree/herdr-ensemble --skill hc-chorus -g
```

### Option 2: Manual copy or symlink

Copy or symlink `skills/hc-baton` and `skills/hc-chorus` into your agent's skills directory (for example, `~/.agents/skills/`).

## Repository Layout

```text
herdr-ensemble/
├── README.md
├── README.zh.md
├── docs/
│   └── roadmap.md                         # Suite roadmap and expansion plan (ZH)
├── skills/
│   ├── hc-baton/                          # Low-level hc dispatch primitive
│   │   ├── SKILL.md
│   │   └── references/
│   │       ├── cli-specs.md               # 5-CLI launch templates, model/effort matrix & verification
│   │       └── ops-and-recovery.md        # Worktrees, remote/WSL, offload, exit codes & recovery
│   └── hc-chorus/                         # 3-8 leaf parallel swarm protocol
│       ├── SKILL.md
│       ├── references/
│       │   └── merge-and-review.md        # Serial merge queue, arbiter, reviews & .field-guide/
│       └── templates/
│           └── leaf-brief.md              # Standard leaf brief template
└── tests/
    └── smoke.ps1                          # Maintainer regression check (PowerShell 5.1+)
```

## Verification

After upgrading `hc`, any child CLI, or editing skills, run the read-only smoke check from the repository root (touches no existing terminals):

```powershell
# Read-only static + flag checks
powershell -NoProfile -File .\tests\smoke.ps1

# Also run a temporary spawn / get / kill / rm check
powershell -NoProfile -File .\tests\smoke.ps1 -LiveHcTest
```

`tests/smoke.ps1` verifies:
- required flags for `hc` and all 5 child CLIs, plus `opencode.cmd` → `opencode.exe` shim resolution;
- every `skills/*/SKILL.md` size (`<= 5200 B`) and YAML frontmatter (`name`, `description`);
- every `references/*.md` and `templates/*.md` size (`<= 7500 B`);
- all relative Markdown links resolve to existing files;
- with `-LiveHcTest`, `hc get --json` includes `address`, `state`, and `argv`.
