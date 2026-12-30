# herdr-ensemble

English | [简体中文](README.zh.md)

![herdr-ensemble — Multi-CLI Agent Orchestration](assets/hero.svg)

Windows-first skills for delegating work across interactive CLIs with [herdr-core](https://github.com/herdrdev/herdr-core). The lead agent respects your assignments, sequencing and delivery scope, fills remaining decisions and verifies the result. Native `hc` commands handle terminals, event-driven waits and communication.

See the [architecture note](docs/architecture.md) for repository layers, runtime boundaries and state conventions.

## Choose a skill

| Request | Skill and delivery |
| --- | --- |
| “Run five independent read-only checks and summarize.” | [hc-baton](skills/hc-baton/SKILL.md) dispatches directly and verifies the replies. |
| “Delegate a bounded edit to one worker with a recoverable handoff record, and verify the diff.” | **hc-baton** with **hc-score** records the task and baseline, tracks delivery and verifies the result. |
| “Resume this task with another executor.” | [hc-score](skills/hc-score/SKILL.md) recovers the request, evidence and remaining work and checks current eligibility. **hc-baton** verifies the previous terminal state and dispatches a replacement attempt after rechecking inputs and consent. |
| “Start a reviewer for two rounds and let me take over after the lead exits.” | **hc-baton** uses **hc-score** for continuity, launches with `--outlive-parent` and returns the verified `hc attach` command. |
| “Recommend a low-cost scout. Use my usual team but switch the implementation model for this run.” | [hc-voices](skills/hc-voices/SKILL.md) resolves only the requested fields and explains capability conflicts. |
| “Use maestro so a cheaper executor investigates, plans and edits this checkout, and verify the result.” | [hc-maestro](skills/hc-maestro/SKILL.md) lets one executor investigate, plan, implement and self-check while the lead sets boundaries, rules on checkpoints and verifies independently. |
| “Race two implementations on the same base, or convene a read-only council, and compare the evidence.” | [hc-audition](skills/hc-audition/SKILL.md) runs same-base candidates or read-only panels, applies clean-checkout gates, scores honestly and recommends Tier 1/2 landing. |
| “The API and UI share a schema. Use my two branches and let me merge them.” | [hc-chorus](skills/hc-chorus/SKILL.md) coordinates through baton and delivers separate branches, worktrees and evidence. |
| “Implement and integrate both sides.” | **hc-chorus** coordinates dependencies, serial integration, risk-based review and joint tests. |

## Overview

[![herdr-ensemble repository overview](assets/herdr-ensemble-overview-hero-en.svg)](assets/herdr-ensemble-overview-hero-en.svg)

*Click to view full-size SVG. See the [architecture note](docs/architecture.md) for layers, runtime boundaries and state conventions.*

## Install

| Use case | Skills to install |
| --- | --- |
| Standalone read-only checks (incl. same-session follow-ups) | `hc-baton` |
| Read task records or prepare a handoff | `hc-score` |
| Check personal policies or select a configuration | `hc-voices` |
| Delegate edits, follow up on a task or replace a worker | `hc-baton`, `hc-score` |
| Coordinate interdependent tasks | `hc-chorus`, `hc-baton`, `hc-score` |
| Delegate investigation, planning and edits to one executor with independent review | `hc-maestro`, `hc-baton`, `hc-score`, `hc-voices` |
| Run a same-base code race or read-only council | `hc-audition`, `hc-baton`, `hc-score`, `hc-voices` |

Include `hc-voices` when selecting resources or enabling [personal delegation rules](#personal-delegation-rules). Check applicable consent even for fixed assignments.

For this checkout, copy or symlink the complete skill directories you need from `skills/` into your host's skill directory (e.g. `~/.agents/skills/`). Include references and templates. Check the loaded path if multiple copies exist.

The commands below install from the remote repository. Skill installers do not auto-resolve inter-skill dependencies, so installing the full bundle is recommended (uninvoked skills only add short index entries). To use local changes before publication, copy or link the skill directories from this checkout as described above.

```bash
# Recommended: install the full bundle globally (omit -g for project-local install)
npx skills add guotree/herdr-ensemble -g
```

For selective global installs, pass the full dependency bundle for your scenario with repeated `--skill` flags (never install `hc-audition`, `hc-chorus` or `hc-maestro` alone):

```bash
# Standalone read-only checks
npx skills add guotree/herdr-ensemble --skill hc-baton -g

# Personal policies or execution selection
npx skills add guotree/herdr-ensemble --skill hc-voices -g

# Scoped edits, follow-ups or recovery (add --skill hc-voices for personal policies)
npx skills add guotree/herdr-ensemble --skill hc-baton --skill hc-score -g

# Multi-task coordination (add --skill hc-voices for personal policies or selection)
npx skills add guotree/herdr-ensemble --skill hc-chorus --skill hc-baton --skill hc-score -g

# Single-executor maestro loop
npx skills add guotree/herdr-ensemble --skill hc-maestro --skill hc-baton --skill hc-score --skill hc-voices -g

# Candidate races and read-only councils (add --skill hc-chorus for Tier 3, arbitration or high-risk pre-merge review)
npx skills add guotree/herdr-ensemble --skill hc-audition --skill hc-baton --skill hc-score --skill hc-voices -g
```

## Use

For delegation install [herdr-core](https://herdr.dev/core/) (tested with `hc 0.1.23`) and authenticate the [child CLIs](skills/hc-baton/references/cli-specs.md) you use. The Windows workflow uses PowerShell 5.1+ or pwsh, plus Git for parallel write worktrees.

- **Dispatch first.** Check only the goal, scope, mechanical pre-write baseline and consent before dispatch; never pre-diagnose internals, pre-build outputs or pre-write acceptance scripts. Delegate investigation, implementation and self-checks end-to-end (if the user asks to review the plan first, the executor still investigates and drafts it). Verify terminal startup separately from task delivery, and run independent acceptance after hand-back.
- **When to record.** Repeatable read-only checks—including independent batches and same-session in-scope follow-ups—can finish in the terminal. Before escalating a terminal-only check into persistent or multi-worker tracked work, capture the request, reply and evidence. For writes, dependencies, cross-session handoffs or resumable work, create the record before dispatch. Use a writable external directory for a read-only target. Load the recovery reference only for faults or interruption, reassignment, `fenced` paths, split/rejoin or explicit `.hc/` cleanup; normal dispatch and hand-back follow the task template directly.
- **Task handoff.** Create [the assignment](skills/hc-score/templates/task.md) at `.hc/<id>/task.md` with host-native file tools and a Git baseline (`rev-parse`, `status`, `diff`), capturing only the minimal core; append rulings, state and acceptance as events occur. Workers append [reports](skills/hc-score/templates/report.md) to the adjacent `report.md`; the lead records replies from read-only workers. Keep shared rulings in the root `decisions.md` and child assignments in `tasks/<slot>/task.md` across modes. Retain `.hc/<id>/` locally by default (ignored via `.hc/.gitignore`); never delete shared `.hc/` recursively—clean only owned disposable files non-recursively without following links when explicitly requested. [Example of splitting and rejoining a task](skills/hc-score/references/recovery.md#split-and-rejoin)
- **Ownership and acceptance gates.** Advance report handling only through verified consecutive entries: process same-key same-content once, preserve both versions and pause acceptance on same-key different content, and inspect the scene before crossing a missing number or incomplete tail. Accept writes only with a current eligible `A/R`, matching inputs and decisions, confirmed result-relevant sends, `released` ownership and a matching `done` entry; read-only work requires `readonly` and matching terminal evidence. Never accept `fenced` or `unconfirmed` work. Before an original session resumes writing after release, verify valid assignment, inputs, consent and exclusive scope and record a new `active` interval; replaced or revoked attempts leave current acceptance permanently.
- **Late takeover.** A child tied to its parent exits with it, even when attached. Keep the parent open for immediate access or [arrange a handoff](skills/hc-baton/references/task-delegation.md#hand-a-terminal-to-the-user) to a new session.
- **Background commands.** When exit status matters, keep the terminal. Use `hc wait --json <t>` and `hc get --json <t>` to confirm termination and the child’s numeric `exit_code`. Save logs before removal. With `--rm`, a fast exit can erase the result.
- **Windows sandboxes & prefix allow.** Normal orchestration uses zero runtime `.ps1` scripts. Keep every `hc` call as a single bare command (no pipes `|`, redirects `>`, variable expansions or command chains `;`, `&&`, `||`) so `agy` and `codex` prefix allow rules match once across dispatch, follow-up and release. Personal policy files read directly via native file tools (`agy`) and sandbox reads (`codex`), while both sandboxes block `hc` named pipes (`os error 5`) and Codex `workspace-write` blocks `.git/index.lock` writes even in normal repos (escalate lead-side Git writes or keep workers file-edit-only).
- **Shared work.** Track delivery, acceptance and integration separately. Review depth follows risk and requested gates. For manual integration return retained branches and worktrees, BASE, HEAD, checks and open items.

In a [Windows worktree exercise](docs/roadmap.md#windows-工作树实测), pi and opencode mini committed directly. Codex and agy produced local files but encountered Git permission or visibility limits. The lead recovered the work. Check the active sandbox for each run.

## Personal delegation rules

To use personal policies, install `hc-voices` and copy the sections you need from the [roster template](skills/hc-voices/templates/voices.local.example.md) to `~/.config/herdr-ensemble/voices.local.md` (keeping it outside the skill directory prevents upgrades from overwriting it). Prefer the host's native file-reading tool with an expanded absolute path; optionally inline a concise summary of hard `Policies` in your host user instructions for zero-read fixed assignments. Replace or remove the sample rows. All four sections are optional.

- `Policies` sets hard limits and approval scopes, `Inventory` lists available resources (with optional ranking preferences), `Presets` maps roles or aliases directly to verified configurations or native templates from `hc templates`, and `Knowledge` records local observations and dispatch guidance.
- See the [selection guide](skills/hc-voices/references/selection.md) for preset and team selection, missing fields and recommendations based on known capability needs.
- For a fully resolved assignment, voices takes the short path, checks `Policies`, matched `Presets` notes and any `Knowledge` references they cite, verifies tier, tool and isolation constraints before sending, and returns constraints and authorization status.

**To apply personal policies to fixed assignments as well, add the following to each lead host’s user instructions.**

> Before delegating through hc, use hc-voices to check local policies even for a named model, team, template or existing session. If the skill is unavailable, read Policies and applicable Presets notes directly in `~/.config/herdr-ensemble/voices.local.md`. Apply all matching restrictions. Pause affected work if verification fails. Resolve the effective CLI, provider, model, tier and tools and obtain required consent before dispatch. Reserve before each send, settle once on `confirmed` delivery, release only on proven `not_delivered` for that specific send, and hold `unconfirmed` sends across recovery without double-charging the same action; only with positive proof the submission was unaccepted, the exact intact original draft still at the idle prompt, no new turn, no blocking gate including trust/auth/permission, still valid consent, and no prior supplemental Enter may the held reservation be reused once after recording intent before the key, pressing Enter once, and waiting for attributable evidence, pausing if uncertain. A single-use approval covers one invocation for one worker. Broader scope requires explicit user authorization, and replacement attempts require fresh authorization. Pass only applicable constraints to hc-baton and any upper orchestration skill (such as hc-chorus, hc-maestro or hc-audition). Reuse global rules within a run and track remaining authorization per worker. Recheck scope before retries, fallbacks, escalations and follow-ups. After changes or recovery, reconcile remaining uses against explicit consent and the host’s private invocation history. Pause the affected restricted use if delivery or remaining consent is uncertain. Keep private bindings and approvals on the host.

These instructions guide the lead agent. Direct calls outside this workflow follow the client’s own controls.

## Maintainer checks

```powershell
powershell -NoProfile -File .\tests\smoke.ps1
powershell -NoProfile -File .\tests\smoke.ps1 -StaticOnly
powershell -NoProfile -File .\tests\smoke.ps1 -LiveHcTest
powershell -NoProfile -File .\tests\smoke.ps1 -CheckIndex
powershell -NoProfile -File .\tests\smoke.ps1 -CheckInstalled
powershell -NoProfile -File .\tests\smoke.selftest.ps1
powershell -NoProfile -File .\tests\smoke.selftest.ps1 -StaticOnly
```

The Windows PowerShell 5.1+ [smoke script](tests/smoke.ps1) (uses Windows `where.exe` and `%USERPROFILE%`) is the source of truth for static checks, size budgets and exit-code results (missing optional CLIs warn; any `FAIL` exits `1`). Switches can be combined:

- `-LiveHcTest` exercises live terminal output, exit codes, kill and cleanup.
- `-StaticOnly` skips `hc` and child-CLI probes plus live terminal tests, so static checks pass without `hc`; combining it with `-LiveHcTest` fails immediately. The static CI workflow runs both scripts with `-StaticOnly` on pull requests and pushes to `main` with read-only repository permissions, while local defaults keep probing the environment.
- `-CheckIndex` verifies release docs, skills, `assets/` and test scripts match the Git index.
- `-CheckInstalled` compares repo `skills/` against installed copies (default `~/.agents/skills`; override with `-InstalledSkillsDir`) by SHA-256; pass `-Skills hc-baton,hc-score` to verify an intentional subset install.
- The [negative self-tests](tests/smoke.selftest.ps1) cover CRLF, broken/edge-case anchors, bilingual link/matrix parity, frontmatter YAML structure checks (whitelist, case sensitivity, duplicates, illegal `: `, indented lines and unclosed flow collections), the `hc-audition` policy-boundary rule, `-StaticOnly` option-conflict and stripped-PATH behavior (propagated to isolated copies), and `-CheckInstalled` / `-Skills` drift (including hidden files) in an isolated temp copy.

Verify agent dispatch, multi-turn recovery and integration separately using the [acceptance scenarios](docs/refactoring-plan.md#验收场景). See the [verification record](docs/roadmap.md#5-验证记录) for environments, results and coverage gaps.
