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
    Lead --> Maestro["Single-executor Maestro"]
    Lead --> Audition["Audition · races and councils"]
    Lead --> Chorus["Chorus coordination"]
    Lead --> Voices["Voices · resources and policy"]
    Lead --> Score["Score · context and recovery"]
    Lead --> Baton["Baton · terminals and worktrees"]
    Maestro --> Voices
    Maestro --> Score
    Maestro --> Baton
    Audition --> Voices
    Audition --> Score
    Audition --> Baton
    Audition -. Tier 3 or high risk .-> Chorus
    Chorus -. optional .-> Voices
    Chorus --> Score
    Chorus --> Baton
    Voices --> Private["Private user configuration"]
    Score --> Task["Minimal task.md + appended state and rulings"]
    Baton --> HC["hc terminals and events"]
    HC <--> Worker["Worker: investigate, plan, build, self-check"]
    Task --> Worker
    Worker --> Result["Reports and actual output"]
    Result --> Lead
```

The lead can dispatch independent checks directly. For coordinated work the orchestration skill determines sequencing, write ownership and review. Start only ready, authorized sessions within the concurrency and total call budget. Score keeps private routing and consent out of shared records. Use its task template for routine dispatch and return. Consult recovery on faults, interruption, reassignment, protected paths, split/rejoin or requested cleanup.

Baton verifies startup and each delivery separately. Reserve before sending, settle once when confirmed, release only on proof that this send was rejected without input or otherwise never delivered. Hold uncertain sends across recovery. A pending supplemental Enter with unknown result blocks resubmission. After interruption require independent evidence that no recovery key was pressed and no submission was accepted. With valid consent, log intent, recheck the live original idle draft, no new turn and no blocking gate, then press Enter once on the same reservation. Verify actual delivery separately.

## 3. Skill packages

| Skill | Responsibility | Supporting resources |
| --- | --- | --- |
| [hc-voices](../skills/hc-voices/SKILL.md) | Policy short path for fixed pins, capability-based selection and escalation consent | [Selection](../skills/hc-voices/references/selection.md), [roster template](../skills/hc-voices/templates/voices.local.example.md) |
| [hc-score](../skills/hc-score/SKILL.md) | Minimal initial task, progressive history, reports, acceptance and scoped cleanup | [Task](../skills/hc-score/templates/task.md), [report](../skills/hc-score/templates/report.md), [dependencies](../skills/hc-score/references/decisions.md), [recovery](../skills/hc-score/references/recovery.md) |
| [hc-baton](../skills/hc-baton/SKILL.md) | Dispatch-first launch, startup vs delivery evidence, wait, follow-up, takeover and release | [CLI specs](../skills/hc-baton/references/cli-specs.md), [worktrees and recovery](../skills/hc-baton/references/ops-and-recovery.md), [terminal handoff](../skills/hc-baton/references/task-delegation.md) |
| [hc-maestro](../skills/hc-maestro/SKILL.md) | Single executor investigates, plans, builds and self-checks; lead rules and verifies independently | [Continuation and replacement](../skills/hc-maestro/references/protocol.md) |
| [hc-audition](../skills/hc-audition/SKILL.md) | Same-base candidate races or read-only councils; lead gates, scores honestly and recommends Tier 1/2 landing | [Evaluation](../skills/hc-audition/references/evaluation.md), [landing and recovery](../skills/hc-audition/references/landing-and-recovery.md) |
| [hc-chorus](../skills/hc-chorus/SKILL.md) | Start ready independent work first, update dependencies, ownership and integration as reports arrive | [Decomposition](../skills/hc-chorus/references/decomposition.md), [review and integration](../skills/hc-chorus/references/merge-and-review.md) |

Distribute complete skill directories. Baton can dispatch repeatable read-only checks alone, including same-session in-scope follow-ups. Score can organize a handoff independently. Baton uses Score for edits, dependencies, cross-session handoffs and resumable work. Audition requires Baton, Score and Voices and hands Tier 3 fusion, write-conflict arbitration and high-risk pre-merge double review to Chorus. Chorus requires Baton and Score. Maestro requires Baton, Score and Voices. Use Voices for selection or personal delegation rules. [Installation matrix](../README.md#install)

## 4. Changing owners and splitting a task

Tasks use `<root>/<slot> A# R# #n` (for example `catalog/web A1 R1 #2`, where `catalog/web` lives at `tasks/web/task.md` under the timestamped root): `A` identifies the assignment (incremented on replacement, restarting at `#1`), `R` is the task revision read (bumped only when requirements, inputs or checks change), and `#n` continues across revisions within the same attempt. The lead deduplicates by full ID, attempt and entry, checks revisions/inputs/outputs, and records delivery, acceptance and integration separately. Verify current assignment, inputs and decisions. Release never restores eligibility to a replaced or revoked attempt. See the full walkthrough in [splitting and rejoining a task](../skills/hc-score/references/recovery.md#split-and-rejoin).

Before renewed writes, recheck consent and exclusive scope, reopen affected acceptance and joint checks, and record `active` with the verified report tail. Even at unchanged A/R only a later `done` closing this grant can support acceptance. Verify stop independently through process or access controls. Without a new hand-back after a crash, preserve edits and confirm termination and stop before releasing for recovery only. Freeze a one-use risk action with unknown outcome until non-execution is proved or the user authorizes another action.

## 5. Retention and recovery

The root preserves the source request, user corrections and delivery boundary; children carry only applicable constraints, decision meanings and inputs, linking larger artifacts by path and version. `hc-score` relies on host-native file tools for minimal `task.md`/`.hc/.gitignore` records, Git-native baselines and isolation (`rev-parse`, `status`, `diff`, `worktree`; [workspace baseline](../skills/hc-score/references/recovery.md#before-writes)), direct evidence-based acceptance, and retain-by-default local records (explicit non-recursive cleanup only on request; [release and cleanup](../skills/hc-score/references/recovery.md#release-and-cleanup)).

Use a writable external directory for read-only targets, keep private configuration and consent on the host, and never delete shared `.hc/` recursively. When a project opts in or already uses `.field-guide/`, the lead preserves verified reusable knowledge there; `handoffs/` is a private local archive. Canonical rules for `active`/`fenced`/`released`/`readonly` ownership, `confirmed`/`not_delivered`/`unconfirmed` delivery, report statuses (`working`/`checkpoint`/`needs_context`/`needs_replan`/`blocked`/`done`/`failed`), assignment and acceptance gates, consent accounting and authority domains live in `hc-score`, `hc-baton` and `hc-voices`.
