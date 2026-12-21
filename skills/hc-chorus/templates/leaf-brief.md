# Leaf Brief Template

Save each filled brief to `.hc-chorus/briefs/<leaf-name>.md`, then launch the worker with a short single-quoted pointer instruction (avoiding Windows double-quote issues), e.g.:
`'Read .hc-chorus/briefs/<leaf-name>.md and execute it exactly. Do not spawn subagents.'`

---

```markdown
# <leaf-name>

## Goal
<One sentence describing the verifiable outcome of this leaf.>

## Required Reading
- .hc-chorus/decisions.md
- .field-guide/<relevant-file.md>

## Ownership
You may create or modify only:
- <path-or-glob>

Do not touch:
- <shared manifests, captain-owned glue files, frozen paths>
- .hc-chorus/decisions.md
- .field-guide/
If one of these must change, stop short of editing it and list the exact needed change in your deliverable.

## Frozen Contract
<Exact names, signatures, schemas, or file formats this leaf exposes or consumes.
Do not alter this contract. If it appears broken, report the issue and stop.>

## Task
<Scoped work steps, detailed enough to execute cleanly without dictating trivia.>

## Constraints
- Work only inside your assigned directory/worktree.
- Do not spawn further subagents (`hc run` / nested delegation forbidden).
- Do not guess undecided design questions — stop and record them under Open Questions.

## Deliverable
Write your full report to `.hc-chorus/results/<leaf-name>.md` containing:
- Changed files and how you verified them (commands + exit status / key output)
- Open questions or needed decisions (and any requested edits to captain-owned files)
- Any file you consider bloated or conflict-prone
- ## Field guide additions: non-obvious surprises worth recording (exact paths/errors)

When finished or blocked, send a brief summary plus the deliverable path using:
`hc send <captain_terminal_id> <brief summary and path>`
(Do not embed double quotes in the summary text. Do not use any other tools after reporting.)
```
