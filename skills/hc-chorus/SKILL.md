---
name: hc-chorus
description: Coordinate interdependent hc agents when work shares contracts, ownership, review or integration. Use for a new plan, user-assigned branches, resumed collaboration or staged delivery.
compatibility: Requires herdr-core (hc), hc-baton, and hc-score. Optional: hc-voices.
---

# Coordinate shared work

Load `hc-score` for task context and `hc-baton` for terminals and worktrees; if either is missing, pause and give `npx skills add guotree/herdr-ensemble --skill hc-chorus --skill hc-baton --skill hc-score -g`. The lead dispatches, rules on conflicts and accepts delivery. Workers never dispatch. Honor the user's assignments, order, review requirements and delivery endpoint.

Carry applicable resource limits and remaining authorization into each leaf, review, repair and arbitration. Use `hc-voices` when installed for policy checks and selection gaps (otherwise verify local policy constraints per host rules and pause affected work if policy cannot be verified). Recheck after handoffs or restarts. Pause affected work when independence and limits conflict and keep unrelated work moving.

## Establish the plan

- Use [decomposition](references/decomposition.md) to separate **immediately ready independent units** (or a scoped read-only discovery leaf) from deferred work. Do not pre-investigate target internals to build a static plan before dispatching; keep unmapped areas outside early writers' writable scopes until reports clarify them.
- For existing assignments preserve fixed choices. Validate overlapping writes, dependencies, cycles, resources and feasibility of the endpoint. Surface genuine conflicts.
- For a resumed task use Score recovery first. Preserve the root and prior work. Apply `hc-score`'s write-ownership rules before splitting work (`released` to reuse paths; fresh isolated Git worktree or recorded user risk exception when `fenced`). Independent read-only checks (including same-session in-scope clarifications and follow-ups) can go directly through Baton in the terminal without creating root/child `.hc/` records.

## Coordinate the tasks

1. When tasks share contracts, write files, have dependencies or need cross-session recovery, use Score's root `task.md` for the minimal user request, delivery boundary, child links and joint checks. Link shared rulings in the root `decisions.md`. Default to integrated delivery for a full implementation request. Add a minimal `tasks/<slot>/task.md` for each ready assignment and record prerequisites as specific input revisions, decisions or evidence. A short read-only reply may be recorded by the lead in the parent.
2. Give each write task an isolated worktree and disjoint scope. Keep shared manifests, locks, glue and unmapped areas protected or lead-owned by default. Pin BASE before creation. Verify starting HEAD, inherited work, protected paths and access from the worker's context.
3. **Start ready work first, update as reports arrive.** Launch each ready independent task or discovery leaf as soon as its prerequisites, workspace and authorization are verified. Use Baton's event waits. Workers own investigation, approach, implementation and self-checks inside their assigned scopes. On each report, question, failure or decision change, reconcile with Score, update dependencies, add or refine downstream tasks, reassign writable paths per `hc-score`'s write-ownership rules (`released` to reuse paths; fresh isolated Git worktree or recorded user risk exception when `fenced`), recompute readiness and dispatch newly unlocked work. Identify the missing condition and responsible party for any stall.
4. For changed contracts or dependencies use Score's decision and dependency rules through all consumers, including integrated work. Verify acknowledgments against behavior. Preserve integration history.
5. Follow [review and integration](references/merge-and-review.md) and `hc-score` ownership/authority/cleanup rules. On recovery verify actual target contents including squash, cherry-pick or revert. Skip confirmed integrations and resume pending checks. Keep unresolved blockers visible.

## Stop at the requested boundary

For manual integration deliver retained branches and worktrees, BASE and HEAD, diff locations, checks, dependencies and open items. For integrated delivery report merged revisions, review outcomes and final checks. Collect evidence and honor takeover or retention before release. To return to a single executor, reconcile the children and resume the root with the verified inputs and remaining work.
