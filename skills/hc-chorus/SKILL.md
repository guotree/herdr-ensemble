---
name: hc-chorus
description: Coordinate interdependent hc agents when work shares contracts, ownership, review or integration. Use for a new plan, user-assigned branches, resumed collaboration or staged delivery.
---

# Coordinate shared work

Load `hc-score` for task context and `hc-baton` for terminals and worktrees. The lead dispatches, rules on conflicts and accepts delivery. Workers never dispatch. Honor the user's assignments, order, review requirements and delivery endpoint.

Carry applicable resource limits and remaining authorization into each leaf, review, repair and arbitration. Use `hc-voices` for policy checks and selection gaps. Recheck after handoffs or restarts. Pause affected work when independence and limits conflict and keep unrelated work moving.

## Establish the plan

- For a goal use [decomposition](references/decomposition.md) to identify the first verifiable units, prerequisites, ownership and joint checks. If further discovery is needed, give it to a worker as a scoped assignment.
- For existing assignments preserve fixed choices. Validate overlapping writes, dependencies, cycles, resources and feasibility of the endpoint. Surface genuine conflicts.
- For a resumed task use Score recovery first. Preserve the root and any prior work. Confirm previous writers released the affected paths before splitting work. Independent checks can go directly through Baton.

## Coordinate the tasks

1. Use Score's root `task.md` for the user request, delivery boundary, child links and joint checks. Link shared rulings in the root `decisions.md`. Default to integrated delivery for a full implementation request. Add `tasks/<slot>/task.md` for each independently owned assignment. Record prerequisites as specific input revisions, decisions or evidence. A short read-only reply may be recorded by the lead in the parent.
2. Give each write task an isolated worktree and disjoint scope. Keep shared manifests, locks and glue lead-owned by default. Pin BASE before creation. Verify starting HEAD, inherited work, protected paths and access from the worker's context.
3. Launch each ready task as soon as its prerequisites, workspace and authorization are verified. Use Baton's event waits. Workers own investigation and implementation in their assigned scopes. The lead handles shared decisions, work assigned to the lead, and integration. Follow Baton's ownership rule for any takeover. On delivery, question, failure or decision change, reconcile the report with Score, update the owning task and recompute readiness. Identify the missing condition and responsible party for any stall.
4. For changed contracts or dependencies use Score's decision and dependency rules through all consumers, including integrated work. Verify acknowledgments against behavior. Preserve integration history.
5. Follow [review and integration](references/merge-and-review.md). On recovery verify actual target contents including squash, cherry-pick or revert. Skip confirmed integrations and resume pending checks. Keep unresolved blockers visible.

## Stop at the requested boundary

For manual integration deliver retained branches and worktrees, BASE and HEAD, diff locations, checks, dependencies and open items. For integrated delivery report merged revisions, review outcomes and final checks. Collect evidence and honor takeover or retention before release. To return to a single executor, reconcile the children and resume the root with the verified inputs and remaining work.
