# From a goal to a runnable plan

Start with the required outcome, target checkout and delivery point. Reuse user-provided roles, preselected models, branches, order and review gates. For partial assignments, apply these steps to the gaps. When asking a helper to propose a split, use baton and review the returned plan yourself.

1. Identify independently verifiable results. Each leaf should have a bounded change, a clear owner and a check it can run. Keep tightly coupled edits together when a split would require repeated negotiation.
2. List shared interfaces and the smallest decisions needed to start. Record names, types, compatibility behavior, example input/output and tests in the project spec or lead's decisions file. Give each decision a stable ID and a list of consumers.
3. Allocate writable paths, including generated files, migrations and lockfiles. Resolve overlaps by separating modules, assigning shared edits to one owner or ordering the writers with an explicit handoff. Check the second writer starts from the required revision.
4. Write dependencies as observable conditions. Record which commit, decision or accepted artifact satisfies each one. If a leaf depends on an unmerged branch, supply its actual prerequisite revision or accessible artifact. A frozen schema can unblock parallel implementation while integration tests still wait.
5. Walk prerequisites before launch. Flag unknown dependencies and cycles. Break a cycle by freezing an interface, sharing a fixture or combining inseparable work if the user permits. A plan ending at independent branches needs a separate validation strategy for tests requiring merged code.
6. Decide review timing and ownership, model independence, resource budget and cleanup. Use the caller's settings first. Follow the [review defaults](merge-and-review.md) for unspecified integration steps.

## Example

D2 keeps `name` for one release and adds `displayName`. Both fields carry the same value. The reader prefers `displayName` when present, including an empty string.

| Leaf | Owner writes | Ready when | Evidence for acceptance |
| --- | --- | --- | --- |
| API | api.py | D2 frozen | both keys equal for the fixture |
| Web | web.py | D2 frozen | legacy fallback and present empty value pass |
| Joint check | lead, read-only | both revisions integrated in the target | producer output works with both readers |

Launch API and Web together. When API finishes, verify its tests and update the tree. The joint check stays pending until the target contains both accepted revisions. A blocked unrelated audit can proceed later. For manual integration, deliver individual checks and identify the joint check as pending unless the user requested a separate test integration.
