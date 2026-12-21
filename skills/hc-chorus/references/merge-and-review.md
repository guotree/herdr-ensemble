# Merge Queue, Arbitration, Review & Field Guide

## 1. Serialized Merge Queue

Never merge two worktrees concurrently, even if their paths are disjoint.

1. **Order**: Merge in dependency order first (contracts provided before consumed), then risk order (leaves adjacent to shared files go later).
2. **Pre-merge decisions**: Read the leaf deliverable first. Any open design question goes into `.hc-chorus/decisions.md` before merging so the merged code matches the recorded decision.
3. **Apply & captain-owned edits**: Merge, cherry-pick, or apply the leaf branch onto the main tree. Apply any requested changes to captain-owned files (root manifests, lockfiles, registries, glue code) now.
4. **Verify**: Run build/tests on the main tree after every single merge. Green -> mark `merged` in `.hc-chorus/tree.md`. Red -> run one neutral arbitration round (below).

## 2. Neutral Conflict Arbiter

When a merge fails or conflicts with an already-merged leaf, the captain does not ask either author to judge its own conflict:

- Dispatch a fresh arbiter in an isolated `git worktree` using a **different CLI/model family** than both conflicting authors.
- Inputs: both leaves' deliverables, relevant `.hc-chorus/decisions.md` entries, and the conflicting paths — **no author transcripts**.
- Objective: minimal, fair merge preserving both intents; no new features or unrelated refactors.
- **Limit**: One arbitration round. If arbitration still fails, stop spending tokens on it — the captain resolves manually or re-plans the split.

## 3. Bloat & Contract Changes

- **Oversized/conflict-prone files**: If a leaf flags a file as bloated or repeatedly contended, freeze that path (add to "Do not touch" in all active/upcoming briefs) and dispatch a dedicated splitter leaf against the frozen contract.
- **Breaking contract changes**: Contracts change only through `.hc-chorus/decisions.md`. When revising a contract mid-run, append a dated entry and notify every affected live leaf via `hc send --if idle <t> '<pointer to new decision>'`. Never let workers discover contract edits via merge failures.

## 4. Cross-Model & Stacked Review

- Dispatch one reviewer per merged leaf (or wave for small leaves) using a **different CLI/model family** than the author.
- Inputs: leaf goal, frozen contract, merged diff, and `.hc-chorus/decisions.md` — **no author transcript**.
- Output: findings list categorized as **`must-fix`** (blocks acceptance) or **`note`** (record only).
- **Fix loop limit**: Send `must-fix` items back to the author with one `hc send --if idle`. If a finding survives a second round, the captain takes it over instead of ping-ponging.
- **Stacked review (high risk only)**: Add a second independent reviewer (also a distinct model family, blind to the first reviewer's output) only when a merge touches core modules/captain-owned files, needed arbitration, or modified a bloated file. Treat the union of `must-fix` items as the blocklist. Cap at two reviewers.

## 5. `.field-guide/` Stigmergy Memory

Repository-level memory for surprises that future workers would not predict from the spec or code alone (environment quirks, non-obvious invariants, failed approaches that looked right).

- **Append-only**: Never rewrite or delete existing entries. Stale entries receive a dated one-line correction from the captain.
- **Short topic files**: One small file per topic (e.g. `windows-build.md`, `test-harness.md`). Split when a topic grows past ~30 lines.
- **Captain-curated**: Workers report surprises in their deliverable under `## Field guide additions`; the captain verifies and transcribes lasting facts (citing exact paths or error strings, no opinions).
- **Persist across runs**: Leave `.field-guide/` in place after the swarm ends so future `hc-baton` and `hc-chorus` tasks inherit it.
