# herdr-ensemble architecture

English | [简体中文](architecture.zh.md)

See the [README](../README.md) for setup, [acceptance scenarios](refactoring-plan.md) for expected behavior and [verification records](roadmap.md) for tested coverage.

## 1. Runtime boundaries

The repository distributes Markdown skills, references and templates for host agents. The lead dispatches work, makes decisions and accepts results against the user's request. External [herdr-core](https://github.com/herdrdev/herdr-core) manages terminals and events. Each child CLI (pi, opencode mini, codex or agy) owns its session history. Leads and workers maintain project records to carry work across sessions.

Command guidance reflects Windows exercises with PowerShell 5.1+ or pwsh and `hc 0.1.23`. Parallel writers use Git worktrees. Verify actual file, Git metadata and remote access from each worker's environment.

## 2. Collaboration

```mermaid
flowchart TD
    User["User request and corrections"] --> Lead["Lead"]
    Lead --> Mode["Single-executor Maestro / Chorus coordination"]
    Lead --> Voices["Voices · resources and policy"]
    Lead --> Score["Score · context and recovery"]
    Lead --> Baton["Baton · terminals and worktrees"]
    Mode --> Voices
    Mode --> Score
    Mode --> Baton
    Voices --> Private["Private user configuration"]
    Score --> Task["Minimal task.md + appended state and rulings"]
    Baton --> HC["hc terminals and events"]
    HC <--> Worker["Worker: investigate, plan, build, self-check"]
    Task --> Worker
    Worker --> Result["Reports and actual output"]
    Result --> Lead
```

The lead can dispatch independent checks directly. For coordinated work the orchestration skill determines sequencing, write ownership and review. Score starts each task with minimal core fields and appends rulings, state and independent acceptance as events occur. Baton separates terminal startup evidence from task delivery evidence. Resource limits apply at launch, follow-up, escalation, replacement and recovery.

## 3. Skill packages

| Skill | Responsibility | Supporting resources |
| --- | --- | --- |
| [hc-voices](../skills/hc-voices/SKILL.md) | Policy short path for fixed pins, capability-based selection and escalation consent | [Selection](../skills/hc-voices/references/selection.md), [roster template](../skills/hc-voices/templates/voices.local.example.md) |
| [hc-score](../skills/hc-score/SKILL.md) | Minimal initial task, progressive history, reports, acceptance and scoped cleanup | [Task](../skills/hc-score/templates/task.md), [report](../skills/hc-score/templates/report.md), [dependencies](../skills/hc-score/references/decisions.md), [recovery](../skills/hc-score/references/recovery.md) |
| [hc-baton](../skills/hc-baton/SKILL.md) | Dispatch-first launch, startup vs delivery evidence, wait, follow-up and release | [CLI specs](../skills/hc-baton/references/cli-specs.md), [worktrees and recovery](../skills/hc-baton/references/ops-and-recovery.md), [terminal handoff](../skills/hc-baton/references/task-delegation.md) |
| [hc-maestro](../skills/hc-maestro/SKILL.md) | Single executor investigates, plans, builds and self-checks; lead rules and verifies independently | [Continuation and replacement](../skills/hc-maestro/references/protocol.md) |
| [hc-chorus](../skills/hc-chorus/SKILL.md) | Start ready work first, update dependencies and ownership as reports arrive | [Decomposition](../skills/hc-chorus/references/decomposition.md), [review and integration](../skills/hc-chorus/references/merge-and-review.md) |

Distribute complete skill directories. Baton can dispatch repeatable one-turn read-only checks alone. Score can organize a handoff independently. Baton uses Score for edits, follow-ups and resumable work. Chorus requires Baton and Score. Maestro requires Baton, Score and Voices. Use Voices for selection or personal delegation rules. [Installation matrix](../README.md#install)

## 4. Changing owners and splitting a task

Consider an API upgrade that supports older clients. Here `catalog` abbreviates a timestamped root ID. The task `catalog/web` lives at `tasks/web/task.md` under that root. [Example of splitting and rejoining a task](../skills/hc-score/references/recovery.md#split-and-rejoin)

| Stage | Records | Condition for proceeding |
| --- | --- | --- |
| One executor prepares a fixture | Minimal root `task.md` holds goal, scope and mechanical baseline. Worker appends `A1 R0 #1` to `report.md` | Lead independently verifies fixture contents, appends acceptance and confirms release of write ownership |
| Split into API and Web | Record the new scope and previous worker in the root. Start `tasks/api/task.md` and `tasks/web/task.md` at their own `A1 R0`. Keep shared rulings in the root `decisions.md` | Copy the untracked fixture and verify its contents in each worktree. Consumers of a generated SDK wait for that verified version and schema |
| User revises the contract | Record the superseding decision, reopen affected acceptance through dependencies and update changed assignments | Workers acknowledge behavior, lead verifies results and preserves prior integration history |
| One executor finishes | Reconcile the integrated target and retained work. Record remaining work in the root. Replacement appends reports under `A2` | Run joint checks against current user requirements and deliver at the requested boundary |

In `catalog/web A1 R1 #2`, `A1` identifies the first assignment, `R1` is the task revision the worker read and `#2` is the second report in that attempt. Update the affected task's `R` when requirements, input versions or checks change. Entry numbers continue across revisions in the same attempt. A replacement or reassignment increments `A` and restarts at `#1`.

The lead deduplicates by full task ID, attempt and entry number, then checks the revision, applicable decisions, inputs and actual results. Resolve gaps or partial reports against the terminal and workspace. A worker’s `done` requests verification. The lead records delivery, acceptance and integration separately.

## 5. Retention and recovery

The root preserves the source request, user corrections and delivery boundary. Children receive applicable constraints, decision meanings and necessary inputs. Reference larger evidence under `artifacts/` by path and version. When workers need local or remote copies, the lead verifies versions and collects reports before release. Read-only workers reply in the terminal and the lead records their replies when needed.

Git projects use a single `.hc/.gitignore` for scratch records. Before edits capture the starting commit, staged and unstaged differences, and digests or private snapshots of protected changes, untracked files and relevant ignored files. Keep restorable copies where recovery requires the original bytes. [Workspace baseline](../skills/hc-score/references/recovery.md#before-writes)

Use a writable external directory for records when the target is read-only. Never delete shared `.hc/` recursively: after final acceptance and collection, remove only disposable non-Git files owned by the current run and empty owned subdirectories, leaving sibling tasks, unknown files, `.hc/.gitignore`, link targets, active or interrupted records and legacy directories untouched ([release and cleanup](../skills/hc-score/references/recovery.md#release-and-cleanup)). In projects using `.field-guide/` the lead preserves verified reusable knowledge there. `handoffs/` is a private local archive.

Private configuration and consent stay with the host. After interruption the lead reconciles task records, terminals and actual workspaces and recovers authorization evidence privately. Pause affected invocations when remaining consent is uncertain. Write ownership is tracked as active, fenced or released: a fenced attempt (stop or release unproven, fenced != released) cannot be accepted and its workspace and paths stay protected, and send outcomes use confirmed, not_delivered or unconfirmed with unconfirmed sends inspected before any resend.
