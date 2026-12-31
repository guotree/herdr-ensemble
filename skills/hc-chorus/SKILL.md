---
name: hc-chorus
description: Coordinate interdependent hc agents sharing contracts, ownership, review or integration across plans, branches, recovery and staged delivery.
---

# Coordinate shared work

Load `hc-score` and `hc-baton`; if either is missing, pause and give `npx skills add guotree/herdr-ensemble --skill hc-chorus --skill hc-baton --skill hc-score -g`. Lead dispatches, rules conflicts and accepts; workers never dispatch. Honor user assignments, order, review requirements and delivery endpoint.

Carry only applicable constraints into each leaf, review, repair and arbitration; keep private bindings and consent on the host. Verify policy and remaining authorization via `hc-voices` when installed (else host rules; pause unverifiable or conflicting work) and recheck after handoffs or restarts.

## Establish the plan

- Use [decomposition](references/decomposition.md) to split **ready, cohesive, verifiable leaves** (or read-only discovery); coalesce light/coupled edits or downgrade single-writer work to `hc-maestro` (or direct if trivial, no gate). Don't pre-investigate; leave unmapped areas out pending reports.
- Preserve fixed choices. Validate overlaps, dependencies, cycles, resources and endpoint feasibility; surface conflicts.
- Resume via `hc-score` recovery. On send faults apply `hc-baton` delivery checks. Hold unresolved Enter intents without resubmitting. Preserve prior work and check ownership before splitting or reassigning paths. Independent repeatable read-only batches and scoped same-session follow-ups can stay in Baton terminals. Keep tracked continuations in Score.

## Coordinate the tasks

1. For shared contracts, files, dependencies or cross-session recovery, use minimal root `task.md` (request, delivery boundary, child links, joint checks) plus root `decisions.md`; default to integrated delivery for a full implementation request. Add minimal `tasks/<slot>/task.md` per ready assignment with prerequisite input revisions, decisions or evidence; lead logs short read-only replies.
2. Give each write task an isolated worktree, disjoint writable paths and a separate report path; keep shared manifests, locks, glue and unmapped areas protected or lead-owned. Pin BASE; verify starting HEAD, inherited work, protected paths and worker access.
3. **Start ready work first; update as reports arrive.** Dispatch each ready independent task or discovery leaf as soon as prerequisites, workspace and authorization verify; wait with Baton. Workers own investigation, implementation and self-checks. On reports, questions, failures or decision changes reconcile with Score, update dependencies, refine downstream tasks, apply Score ownership before reassigning paths, recompute readiness and dispatch newly unlocked work. Stalls: name the missing condition and responsible party; [stall triage](references/merge-and-review.md#stall-triage) covers blocked prompt, silent hang, dependency stall and rework ping-pong.
4. Propagate contract and dependency changes to all consumers including integrated work via Score rules; verify acknowledgments against behavior, preserve integration history and reopen affected acceptance and joint checks.
5. Apply [review and integration](references/merge-and-review.md) and Score ownership, authority and cleanup rules. Return minor in-scope fixes to the author's warm session, not lead patches (except planned lead glue). Honor requested risk depth and timing. High risk requires three-family independence. Default to pre-merge review and cap automatic repairs at two rounds per leaf. On recovery check actual target contents including squashes, cherry-picks and reverts. Skip confirmed integrations, resume pending checks and keep blockers visible.

## Stop at the requested boundary

For manual integration return retained branches/worktrees, BASE/HEAD, diff locations, checks, dependencies and open items. For integrated delivery report merged revisions, review outcomes and final checks. Collect evidence; honor takeover or retention before release. To return to a single executor, reconcile children and resume root with verified inputs and remaining work.
