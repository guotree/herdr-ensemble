---
name: hc-chorus
description: Coordinate interdependent agents through hc-baton when tasks share contracts, ownership, review or integration. Use for a new plan, user-assigned branches, a resumed collaboration or staged delivery with manual or automatic integration.
---

# Coordinate shared work

Install and load `hc-baton` by name for every terminal, worktree and task handoff. The lead owns dispatch, decisions and acceptance. Workers never dispatch other workers. Honor the user's assignments, order, review requirements and delivery endpoint.

Inherit the lead's resource limits and approval scope for every leaf, reviewer, repair and arbiter. Pass applicable constraints to baton even for fixed assignments. Use `hc-voices` when the lead requests a policy check or needs selection help. Recheck remaining approvals after a handoff or restart. If independence and limits conflict, pause that step, report the gap and keep unrelated work moving.

## Decide what needs coordination

Two implementations sharing a schema can need chorus. Five independent lookups can go straight to baton. Three to eight leaves is a sizing example.

- **Goal only** — use [decomposition](references/decomposition.md) to identify verifiable units, dependencies, ownership and joint checks.
- **Existing assignments** — keep fixed choices and fill gaps only. Validate overlapping writes, prerequisites, cycles, resources and feasibility of the requested endpoint. Surface genuine conflicts before affected work. Continue independent tasks.
- **Resuming** — find the recorded directory and reconcile the actual state below before dispatching.

## Execute the agreed plan

1. Record the target branch, acceptance checks and stopping point. Default to integrated delivery for a full implementation request. Use a unique `.hc-chorus/<run-id>/` or a caller-specified directory. The lead maintains [tree.md](templates/tree.md) and `decisions.md` there. Freeze required contracts with IDs and list affected leaves.
2. Assign each write leaf an isolated worktree and a disjoint scope. Keep shared manifests, locks and glue lead-owned by default. Read-only work may share a checkout. Pin the intended BASE before creation. Verify starting HEAD, inherited work and input and output access from the worker's context.
3. For each ready leaf use baton's brief and report under `tasks/<leaf>/` or agreed accessible paths. Add the [leaf-specific fields](templates/leaf-brief.md) to that brief. Give exact locations and record the returned terminal address. Never rely on a main-tree relative path resolving inside a sibling worktree.
4. Launch ready leaves concurrently within the agreed limits. Use baton's event waits. On completion, question, failure or decision change, verify the evidence, update the tree and recompute readiness. Keep independent work moving. If unfinished work has no ready or running leaf, identify the missing condition and who can resolve it.
5. For a contract revision, record what it replaces, update affected briefs and notify each worker through baton. Require acknowledgment of both ID and behavior. Reopen affected checks, including for accepted or integrated work. Keep the actual integration history.
6. Check each report, implementation and test result. Follow [review and integration](references/merge-and-review.md) at the agreed point. Record delivered, accepted and integrated states separately. A terminal event alone advances none of them.

## Resume safely

Read the existing tree, decisions and reports. Support legacy flat `.hc-chorus/tree.md`, `briefs/` and `results/`. Honor existing paths and in-flight return locations. Recover missing fields from actual worktrees, addresses and Git evidence. Check the target contains the expected work, including squash or cherry-pick equivalents. Skip confirmed merges, retain blockers and resume independent leaves. Apply baton recovery before replacing any writer.

## Stop at the requested boundary

For manual integration, deliver branch names, retained worktrees, BASE and HEAD, diff locations, checks, dependencies and unresolved items. Leave integration to the user. For integrated delivery report merged revisions, review outcomes and final checks. In either case collect artifacts, confirm recoverability and honor takeover or retention before baton releases temporary resources.
