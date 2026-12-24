# From a goal to a runnable plan

Start with the required outcome, target checkout and delivery point. Reuse user-provided roles, preselected models, branches, order and review gates. For partial assignments, apply these steps to the gaps. When asking a helper to propose a split, use baton and review the returned plan yourself.

1. Separate **ready independent units** from deferred work. Each ready leaf needs a bounded scope, clear owner and self-check; send unknowns as a scoped read-only discovery leaf instead of pre-investigating target internals yourself. Keep tightly coupled edits together when a split would force repeated negotiation.
2. List only the shared interfaces and smallest decisions needed to start ready units. Record names, types, compatibility behavior, example input/output and acceptance criteria in the versioned project spec or Score's shared `decisions.md`. Give each decision a stable ID and consumer list.
3. Allocate disjoint writable paths for ready writers, including generated files, migrations and lockfiles. Keep unmapped or shared areas protected and excluded until discovery or an upstream report clarifies ownership. Before reassigning any path, verify the previous writer stopped and released it (`released`); if unproven, record write ownership `fenced` (`fenced != released`), do not accept that attempt, and keep its workspace and paths protected from reuse, takeover and cleanup. For Git targets, escape via a fresh isolated worktree from the verified BASE SHA with a new attempt; non-Git same-path work stays paused pending Score's recorded user-authorized risk exception. New paths assigned to a replacement go to a new attempt.
4. Write dependencies as observable conditions: which commit, decision or accepted artifact unlocks each deferred leaf. If a leaf depends on an unmerged branch, supply its exact prerequisite revision or accessible artifact. A frozen schema can unblock parallel implementation while integration tests still wait.
5. Walk prerequisites before each wave of launches. Flag unknown dependencies and cycles. Break a cycle by freezing an interface, sharing a fixture or combining inseparable work if the user permits. Update dependencies and readiness as reports arrive. A plan ending at independent branches needs a separate validation strategy for tests requiring merged code.
6. Decide review timing and ownership, model independence, resource budget and cleanup. Use the caller's settings first. Follow the [review defaults](merge-and-review.md) for unspecified integration steps.

## Example

D2 keeps `name` for one release and adds `displayName`. Both fields carry the same value. The reader prefers `displayName` when present, including an empty string.

| Leaf | Owner writes | Ready when | Evidence for acceptance |
| --- | --- | --- | --- |
| API | api.py | D2 and fixture verified | both keys equal for the fixture |
| Web | web.py | same verified fixture, or exact SDK and schema if required | fallback on absence and preservation of empty values pass |
| Joint check | lead, read-only | both revisions integrated in the target | producer output works with both readers |

Launch both tasks together when the frozen fixture satisfies both. When Web consumes a generated SDK, wait for the verified SDK and schema first. Record the accepted API output in its task and recompute readiness. The joint check stays pending until the target contains both accepted revisions. A blocked unrelated audit can proceed later. For manual integration, deliver individual checks and identify the joint check as pending unless the user requested a separate test integration.
