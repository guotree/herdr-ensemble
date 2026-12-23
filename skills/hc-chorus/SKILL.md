---
name: hc-chorus
description: Coordinate interdependent agents through hc-baton when tasks share contracts, ownership, review or integration. Use for a new plan, user-assigned branches, a resumed collaboration or staged delivery with manual or automatic integration.
---

# Coordinate shared work

Install and load `hc-baton` by name for every terminal, worktree and task handoff. The lead owns dispatch, decisions and acceptance. Workers never dispatch other workers. Honor the user's assignments, order, review requirements and delivery endpoint.

Inherit the lead's resource limits and approval scope for every leaf, reviewer, repair and arbiter. Pass applicable constraints to baton even for fixed assignments. Use `hc-voices` when the lead requests a policy check or needs selection help. Recheck remaining approvals after a handoff or restart. If independence and limits conflict, pause that step, report the gap and keep unrelated work moving.

## Decide what needs coordination

Use chorus for shared contracts, dependencies or integration. Independent tasks can go straight to baton.

- **Goal only** — use [decomposition](references/decomposition.md) to identify verifiable units, dependencies, ownership and joint checks.
- **Existing assignments** — keep fixed choices and fill gaps only. Validate overlapping writes, prerequisites, cycles, resources and feasibility of the requested endpoint. Surface genuine conflicts before affected work. Continue independent tasks.
- **Resuming** — find the recorded directory and reconcile the actual state below before dispatching.

## Execute the agreed plan

1. Record the target, acceptance checks and stopping point. Default to integrated delivery for a full implementation request. Reuse suitable project records or a unique `.hc-chorus/<run-id>/`. The lead maintains the [tree](templates/tree.md) (or equivalent). Use `decisions.md` or a shared spec for contracts and revisions when needed. Link the authoritative decisions and affected leaves.
2. Assign each write leaf an isolated worktree and a disjoint scope. Keep shared manifests, locks and glue lead-owned by default. Read-only work may share a checkout. Pin the intended BASE before creation. Verify starting HEAD, inherited work and input and output access from the worker's context.
3. Preserve task scope, decisions, dependencies, results and recovery evidence for write or resumable leaves in existing records or brief/report under `tasks/<leaf>/`. Short read-only replies may use the tree alone. Use baton's handoff and relevant [coordination fields](templates/leaf-brief.md) once. Record the returned address and worker-visible paths in the tree or linked records.
4. Launch ready leaves concurrently within agreed limits. Use baton's event waits. On completion, question, failure or decision change, verify evidence, update the tree and recompute readiness. Continue independent work. If progress stalls, identify the missing condition and owner.
5. For a contract revision, date the decision, record what it replaces and notify affected workers through baton, updating their briefs or referenced spec. Require acknowledgment of ID and behavior. Reopen affected checks and retain integration history.
6. Verify each result. Follow [review and integration](references/merge-and-review.md), scaling review to risk and honoring requested gates. Record delivery, acceptance and integration separately using actual evidence.

## Resume safely

Read the existing tree, decisions and reports. Support legacy flat `.hc-chorus/tree.md`, `briefs/` and `results/`. Honor existing paths and in-flight return locations. Recover missing fields from actual worktrees, addresses and Git evidence. Check the target contains the expected work, including squash or cherry-pick equivalents. Skip confirmed merges, retain blockers and resume independent leaves. Apply baton recovery before replacing any writer.

## Stop at the requested boundary

For manual integration, deliver branch names, retained worktrees, BASE and HEAD, diff locations, checks, dependencies and unresolved items. Leave integration to the user. For integrated delivery report merged revisions, review outcomes and final checks. In either case collect artifacts, confirm recoverability and honor takeover or retention before baton releases temporary resources.
