# herdr-ensemble architecture

English | [简体中文](architecture.zh.md)

This document describes what the repository actually contains, where the runtime boundaries lie, and how task and collaboration state is stored. For installation and usage, see the [English README](../README.md) or [Chinese README](../README.zh.md); for the normative design and acceptance criteria, see [current design](refactoring-plan.md); for tested coverage and open verification items, see the [roadmap](roadmap.md).

## 1. Positioning and boundaries

`herdr-ensemble` is a collection of skills for host agents, not a standalone service or orchestration engine. The repository contains Markdown skills, references, templates and related design records. The actual terminal lifecycle is managed by the external [herdr-core](https://github.com/herdrdev/herdr-core) `hc` command, tasks run in child CLI sessions launched by the host, and each CLI maintains its own session history.

After reading a skill, the lead agent checks policies and authorization, fills in assignment gaps, dispatches tasks, verifies deliverables and delivers the agreed result. All three skills in this repository are instruction sets that the lead agent reads and follows; none of them runs on its own in the background.

| Layer | Location | Responsibility |
|---|---|---|
| Distribution and entry | `skills/*/SKILL.md` | Required entry point for each skill, declaring triggers, core constraints and on-demand reading paths |
| On-demand references | `skills/*/references/` | CLI launch, recovery procedures, collaboration decomposition and review, policy selection and other details, read only when needed |
| Artifact templates | `skills/*/templates/` | brief, report, tree, leaf brief and personal configuration examples |
| External runtime | `hc` and child CLIs | Launch or reuse terminals, wait for events, read screens, send follow-ups, terminate and clean up; maintain interactive sessions |
| State layer | User config and project directories | Store personal policies, task briefs/reports, collaboration records and optional project knowledge |
| Documentation and verification records | `README.md`, `README.zh.md`, `docs/` | Usage guides, normative design, acceptance scenarios and tested coverage |

External dependencies:

| Dependency | Role | Notes |
|---|---|---|
| [herdr-core](https://github.com/herdrdev/herdr-core) `hc` | Terminal and event management | Tested version `0.1.23`; command usage in the skills is maintained around this version |
| `pi`, `opencode mini`, `codex`, `agy` | Interactive child CLI sessions | Install and sign in as tasks require |
| PowerShell 5.1+ or `pwsh`, Git | Windows environments and parallel worktrees | Windows operations and isolation conventions in the skills rely on Git worktrees |

## 2. Overall architecture

```mermaid
flowchart TB
    User["User / host user instructions"]
    Lead["Lead agent (host)"]

    subgraph Skills["skills/ skill packages (Markdown instructions)"]
        Voices["hc-voices<br/>policy checks, selection and approval scope"]
        Chorus["hc-chorus<br/>contracts, dependencies, review and integration"]
        Baton["hc-baton<br/>dispatch, terminal interaction, recovery and cleanup"]
    end

    subgraph Runtime["External runtime (outside this repository)"]
        HC["herdr-core / hc CLI"]
        Child["pi / opencode mini / codex / agy<br/>interactive child sessions"]
    end

    subgraph Local["Local state and artifacts"]
        Roster["~/.config/herdr-ensemble/voices.local.md<br/>private resources and policies"]
        Task[".hc/task-id/<br/>brief.md, report.md, artifacts/"]
        ChorusDir[".hc-chorus/run-id/<br/>tree.md, decisions.md, tasks/"]
        FieldGuide[".field-guide/<br/>optional project knowledge"]
    end

    User --> Lead
    Lead --> Voices
    Lead --> Chorus
    Lead --> Baton
    Chorus -->|"terminal operations through baton"| Baton
    Voices -->|"read-only"| Roster
    Baton --> HC
    HC --> Child
    Lead --> Task
    Lead --> ChorusDir
    Child -->|"write reports and artifacts"| Task
    Child --> ChorusDir
    Child -.-> FieldGuide
```

The lead agent is the sole dispatcher and acceptor. `hc-voices` independently returns policy check results or selection advice; `hc-baton` owns all terminal operations; `hc-chorus` is used only when tasks share contracts, dependencies, review or integration needs, and every terminal, worktree and task handoff goes through `hc-baton`.

## 3. The three skill packages

| Skill | Responsibility | Dependencies | Main files |
|---|---|---|---|
| [hc-baton](../skills/hc-baton/SKILL.md) | Launch or reuse across CLIs, verify status, handle multi-turn interaction, recover tasks, accept delivery and clean up | Can be installed alone; uses external `hc` at runtime | [CLI specs](../skills/hc-baton/references/cli-specs.md), [operations and recovery](../skills/hc-baton/references/ops-and-recovery.md), [task handoff](../skills/hc-baton/references/task-delegation.md), [brief](../skills/hc-baton/templates/brief.md), [report](../skills/hc-baton/templates/report.md) |
| [hc-voices](../skills/hc-voices/SKILL.md) | Check personal resource policies and approval scope, fill team, model, tier and tool fields, or recommend a configuration | Can be used alone; does not dispatch work | [selection reference](../skills/hc-voices/references/selection.md), [harness traits](../skills/hc-voices/references/harness-traits.md), [model cards](../skills/hc-voices/references/model-cards.md), [configuration example](../skills/hc-voices/templates/voices.local.example.md) |
| [hc-chorus](../skills/hc-chorus/SKILL.md) | Coordinate shared contracts, write scopes, task dependencies, review, integration and recovery | Depends on `hc-baton`; may use `hc-voices` for selection | [decomposition](../skills/hc-chorus/references/decomposition.md), [review and integration](../skills/hc-chorus/references/merge-and-review.md), [task tree template](../skills/hc-chorus/templates/tree.md), [leaf brief fields](../skills/hc-chorus/templates/leaf-brief.md) |

Skills use progressive disclosure: the `SKILL.md` entry keeps only triggers, required constraints and paths; details live in `references/`, and artifact formats live in `templates/`. When any skill is installed alone, documents linked from its entry ship with the package so it does not depend on another skill's private material.

## 4. Collaboration and task execution flow

```mermaid
sequenceDiagram
    actor User as User
    participant Lead as Lead agent
    participant Voices as hc-voices
    participant Chorus as hc-chorus
    participant Baton as hc-baton
    participant HC as hc CLI
    participant Worker as Child agent session

    User->>Lead: Goal, assignments, order and delivery boundary
    Lead->>Voices: Check policies, authorization and missing fields
    Voices-->>Lead: Effective configuration, limits and approval status
    alt Shared contracts, dependencies, review or integration
        Lead->>Chorus: Create task tree, contracts and delivery agreement
        Chorus->>Baton: Dispatch, follow up and collect via task tree
    else Independent task
        Lead->>Baton: Delegate directly and verify results
    end
    Baton->>HC: hc run / get / wait / read / send
    HC->>Worker: Launch or reuse session and send task
    Worker->>Worker: Work in assigned workspace and write artifacts
    Worker-->>HC: Terminal output, reports and commits
    HC-->>Baton: Events, screen and exit status
    Baton-->>Lead: Deliverables and verification evidence
    Lead->>Lead: Verify against current contract and acceptance criteria
    Lead->>Baton: Collect artifacts, release or retain resources
    Lead-->>User: Deliver results and open items as agreed
```

Responsibility boundaries in the flow:

- When personal delegation rules are enabled, the lead agent checks applicable policies, actual configuration and remaining authorization before the first dispatch and on every launch, retry, fallback, follow-up and recovery; the same applies to fixed assignments.
- `hc-voices` only checks and selects; it grants no permission. Private bindings and approval records stay local and are not written to shared briefs.
- `hc-chorus` owns shared contracts, ownership, dependencies, review and integration; write tasks are isolated in dedicated worktrees, and merges and joint tests follow risk and the delivery boundary specified by the user.
- `hc-baton` owns terminals and handoffs; temporary terminals and worktrees are cleaned up only after required artifacts are verified and collected and retention or takeover requirements are honored.

## 5. State and artifact conventions

| Path | Owner | Contents and conventions |
|---|---|---|
| `~/.config/herdr-ensemble/voices.local.md` | User | Six optional sections: Inventory, Policies, Preferences, Knowledge, Voices, Teams. Maintained statically; approvals, overrides and probe results are not written back during selection |
| `.hc/<task-id>/` | Lead agent and current worker | The lead writes `brief.md`, the current worker writes `report.md`, and long material goes in `artifacts/`. May reuse existing project records or a caller-specified location |
| `.hc-chorus/<run-id>/` | Lead agent | `tree.md` records the goal, subtasks, ownership, dependencies, terminal and worktree addresses, acceptance and integration state; shared decisions use `decisions.md` or an existing spec; leaves may reuse task briefs/reports under `tasks/<leaf>/` |
| `.field-guide/` | Lead agent | Used only when the project has adopted or explicitly selected it; records verified reusable knowledge, exact paths and failed approaches |
| `handoffs/` | Local private archive | Ignored by `.gitignore` and not published with the repository; stores local handoffs, snapshots or verification material |

Compatibility conventions: `hc-chorus` still reads the flat `tree.md`, `briefs/` and `results/` from the legacy layout, recovering missing fields from the actual workspace; in-progress collaborations keep their existing return locations. `hc-baton` and `hc-chorus` do not directly reference the private roster path; personal policies are read only by `hc-voices` or host instructions.

## 6. Distribution

Skills are distributed as complete directories: copy or link the required skill directories under `skills/` into the host's skill directory, or install through `npx skills add`. Each skill package includes its own entries, references and templates; using `hc-chorus` requires installing `hc-baton` as well. `handoffs/` is a local private archive ignored by `.gitignore` and is not published with the repository.

## 7. Architecture constraints

- **Instructions, not code enforcement**: policies, authorization, isolation and acceptance are carried out by the lead agent following the skills and host user instructions; selecting a skill grants no permission by itself.
- **Single source of truth**: CLI launch and model verification details belong to `hc-baton`; resource policies and selection belong to `hc-voices`; shared contracts, ownership, review and integration belong to `hc-chorus`, avoiding drift from duplicated rules.
- **Progressive disclosure**: entries stay compact and extended details live in references and templates read on demand, reducing unnecessary context usage.
- **Private information isolation**: personal rosters and approvals are read and stored only locally, never enter shared briefs, and are not referenced directly by baton/chorus.
- **Windows-first with explicit tested boundaries**: parallel write tasks rely on Git worktrees, and actual CLI read/write and Git permissions depend on the host sandbox; combinations without tested coverage must be verified against the acceptance scenarios.
