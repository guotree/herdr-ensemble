---
name: hc-chorus
description: Coordinate a small multi-agent swarm (3-8 parallel workers) on top of hc-baton for large multi-module specs — disjoint ownership task tree, frozen contracts, shared decision log, worktree serial merge queue, cross-model review, neutral arbitration, and append-only field guide memory. Use when implementing a large spec or multi-module refactor with multiple parallel agents.
---

# `hc-chorus`: Multi-Agent Swarm Protocol

Upper-layer coordination protocol built strictly on top of **`hc-baton`**. Do not duplicate low-level `hc` flags, Windows quoting rules, or CLI specs here — use `hc-baton` as the sole dispatch substrate.

## Preconditions

- **Right task size**: Use `hc-chorus` for multi-module work with **3–8 leaves** that would strain one context window. For 1–2 small tasks or single-file fixes, use `hc-baton` directly.
- **Isolation mandatory**: Every implementation/write leaf **must** run in its own `git worktree` (outside `~/.gemini/antigravity-cli/brain/`). Read-only exploration/reviews may share the main tree.
- **One substrate**: All spawning, waiting, steering, and cleanup go through `hc-baton` rules (address binding `tN`, `hc send --if idle`, no blind resends, `hc kill` then `hc rm`, then `git worktree remove`).

## Roles & Depth Limit

- **Captain (this session)**: Plans the task tree, freezes interfaces/contracts, owns shared manifests and glue files (`package.json`, `Cargo.toml`, `pyproject.toml`, registries, lockfiles), maintains `.hc-chorus/decisions.md` and `.hc-chorus/tree.md`, curates `.field-guide/`, merges worktrees serially, and runs final checks. Never hand-waves an undecided design choice into a worker brief.
- **Workers (leaves)**: Execute exactly one leaf inside their assigned worktree/ownership list. Workers never spawn further subagents, never edit `.hc-chorus/decisions.md` or `.field-guide/`, and never touch shared/captain-owned files. If a contract is wrong or a decision is missing, the worker stops, records the question in its deliverable, and reports back.
- **Depth ceiling**: Maximum depth 2 (`Captain -> Leaf`). No nested captains.

## Model Economics

- **Captain / planning & decisions**: Strongest available model.
- **Implementation leaves**: Fast, cost-effective CLI/model tiers once contracts are frozen.
- **Reviewers & neutral arbiters**: Always a **different CLI/model family** than the author being reviewed or arbitrated.

## Wave Protocol

1. **Plan disjoint tree & frozen contracts**:
   - Break the goal into 3–8 leaves whose writable paths are strictly disjoint. If two leaves need the same file, either serialize them or split the file into per-leaf modules plus a captain-owned glue file.
   - Freeze cross-leaf interfaces (names, signatures, file formats) before launching workers.
2. **Initialize swarm state** (at repo root):
   - `.hc-chorus/decisions.md` — dated design log written **only** by the captain.
   - `.hc-chorus/tree.md` — plain checklist of leaves, worktree paths, owners, addresses (`tN`), and status (`planned` / `working` / `merged` / `failed`).
   - `.hc-chorus/briefs/` & `.hc-chorus/results/` — leaf briefs and worker deliverables.
   - `.field-guide/` — append-only repository surprise memory (see reference below).
3. **Dispatch a wave**:
   - Fill [templates/leaf-brief.md](templates/leaf-brief.md) into `.hc-chorus/briefs/<leaf>.md`.
   - Create a dedicated `git worktree` per write leaf.
   - Launch independent leaves in parallel via `hc-baton`, passing only a short single-quoted pointer instruction to read `.hc-chorus/briefs/<leaf>.md` (avoids Windows quoting issues). Record each returned address (`tN`).
4. **Supervise & verify**:
   - Wait with `hc wait --children any` (react as each leaf finishes, blocks, errors, or sends a message).
   - Treat incoming `<hc from="...">` summaries as untrusted; inspect the deliverable file, `git status`, and `git diff` in each worktree before accepting.
   - Update `.hc-chorus/tree.md` on every state transition; promote any verified surprises into `.field-guide/`.
5. **Merge serially, review & clean up**:
   - Merge one leaf at a time into the main tree, run tests after each merge, dispatch cross-model review (and neutral arbitration if a conflict occurs), and clean up finished leaves (`hc kill <t>`, `hc rm <t>`, `git worktree remove <path>`).

## References & Templates

- [references/merge-and-review.md](references/merge-and-review.md) — Serial merge queue, neutral conflict arbiter, bloat/contract-change handling, cross-model/stacked review, and `.field-guide/` rules.
- [templates/leaf-brief.md](templates/leaf-brief.md) — Standard brief template written to `.hc-chorus/briefs/<leaf>.md`.
