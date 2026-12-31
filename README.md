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

- **Choose the scope of delegation.** Keep trivial ~1–3-step local work with the current agent unless delegation, a separate capability/cost tier, sandbox isolation or independent review is needed. Bundle consecutive lightweight same-domain tasks into one checklist assignment or reuse a verified warm session instead of cold-spawning per micro-step. Open fresh sessions only for true parallelism, independent reviews/races, replacement or isolation, and before opening another, check readiness, authorization, concurrency and total budget.
- **Dispatch first.** Check only the goal, scope, path existence, mechanical pre-write baseline and consent before dispatch; never pre-diagnose internals, pre-build outputs or pre-write acceptance scripts. Delegate investigation, implementation and self-checks end-to-end (if the user asks to review the plan first, the executor still investigates and drafts it). Verify terminal startup separately from task delivery. After hand-back, verify independently and return in-scope fixes to the same warm session (rechecking consent and write reactivation) rather than silently patching worker-owned files (distinct from lead-owned shared glue, sandbox Git recovery or explicit takeover).
- **When to record.** Repeatable read-only checks—including independent batches and same-session in-scope follow-ups—can finish in the terminal. Before escalating a terminal-only check into persistent or multi-worker tracked work, capture the request, reply and evidence. For writes, dependencies, cross-session handoffs or resumable work, create the record before dispatch. Use a writable external directory for a read-only target. Load the recovery reference only for faults or interruption, reassignment, `fenced` paths, split/rejoin or explicit `.hc/` cleanup; normal dispatch and hand-back follow the task template directly.
- **Task handoff.** Create [the assignment](skills/hc-score/templates/task.md) at `.hc/<id>/task.md` with host-native file tools and a Git baseline (`rev-parse`, `status`, `diff`), capturing only the minimal core; append rulings, state and acceptance as events occur. Workers append [reports](skills/hc-score/templates/report.md) to the adjacent `report.md`; the lead records replies from read-only workers. Keep shared rulings in the root `decisions.md` and child assignments in `tasks/<slot>/task.md` across modes. Retain `.hc/<id>/` locally by default (ignored via `.hc/.gitignore`); never delete shared `.hc/` recursively—clean only owned disposable files non-recursively without following links when explicitly requested. [Example of splitting and rejoining a task](skills/hc-score/references/recovery.md#split-and-rejoin)
- **Ownership and acceptance.** Process consecutive verified reports once. Preserve conflicting versions and pause on gaps, conflicts or incomplete entries. Check ID, A/R, inputs, decisions, delivery and actual results. Read-only work needs `readonly` and matching terminal evidence. A writer needs `released` and a matching `done` closing its latest write grant. Verify stopped writers independently, including background jobs. Keep uncertain paths `fenced`. Replaced or revoked attempts stay ineligible.
- **Resuming edits.** Recheck the assignment, inputs, consent and exclusive scope. Reopen affected acceptance and joint checks. Before granting writes again, log `active` and the previous report number even at unchanged A/R. After a crash without a new hand-back, preserve partial work and verify termination and stop evidence before reusing paths. A one-use risk action with unknown outcome stays on hold.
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

> Before delegating through hc, check local rules via hc-voices even for pins, templates and reused sessions. If unavailable, read Policies and applicable Presets notes in `~/.config/herdr-ensemble/voices.local.md`. Verify effective CLI, provider, model, tier, tools and all matching limits. Keep bindings, approvals and counts private. Pass only applicable constraints to other skills. Recheck consent per worker and send, including retries, follow-ups, fallback and escalation. A single-use approval covers one send to one worker. Verify separate coverage for replacements, honoring explicit preauthorization. Reserve before sending. Settle once on `confirmed`, release only on proof of `not_delivered` for that send and hold `unconfirmed` across recovery. Reconcile private history after changes or interruption. Pause restricted use when uncertain. Never resubmit an unresolved Enter intent. Follow hc-baton's draft checks before using a held reservation for a single supplemental Enter.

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
