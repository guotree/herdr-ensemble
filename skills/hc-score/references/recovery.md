# Workspace evidence and recovery

## Before writes

Record each writer's machine, actual workspace, allowed paths, protected work and rollback evidence in the [task](../templates/task.md). Keep sensitive backups outside shared records. Prefer isolation when the target already contains user work. Limit baseline capture to mechanical state snapshots and backups; do not diagnose target internals or generate trial outputs before dispatch.

- **Git** — capture repository root, branch, intended BASE, starting HEAD and `git status --porcelain=v1 --untracked-files=all`. Preserve staged and unstaged differences separately, e.g. `git diff --cached --binary` and `git diff --binary`. Include pre-existing deletions, renames and relevant ignored inputs. For protected dirty, untracked and relevant ignored paths record SHA-256 digests or private snapshots. Record absence and link targets separately. A status listing alone cannot detect overwritten content.
- **Other directories** — record absolute target paths, initial presence and SHA-256 or backups. Include siblings that could be affected by the operation.
- Before changing existing user edits, isolate or confirm the overlap and keep a restorable copy. Hashes detect changes but cannot restore contents. Preserve original evidence across attempts. At checkpoints record the exact additional changes retained and their owner.

## Resume or reassign

1. Start at the root request and follow the affected child links. Read the current assignment, relevant rulings, last handled entry and later reports. Reconcile any pending revision with [its consumers](decisions.md). Recover permissions and remaining consent from the host privately. Pause restricted work if scope is unknown.
2. Ask `hc-baton` to verify terminal identity, current directory, delivery and surviving processes. Compare actual files, commits, index, protected contents and artifacts with the recorded baseline and checkpoints. Detect missing, added and overwritten files. Investigate unexplained drift before writing or reverting anything.
3. Process complete entries in sequence within each attempt. Use full task ID + attempt + entry number to deduplicate. Check the recorded revision and inputs separately. Ignore already handled notifications. Preserve stale work as evidence and withhold acceptance until the current requirements are verified. Resolve gaps, partial entries and uncertain sends against the worker and disk before retrying. For each action record pending intent first, then the observed outcome and last handled entry. After interruption verify side effects before replay.
4. If the worker is live, wait, answer or steer it. For delivered work verify the actual output. For a crash, inspect exit details, partial work and any surviving writers. Reconstruct missing reports as lead observations with explicit unknowns.
5. Before replacement or a split, confirm the previous writer stopped or relinquished the affected paths. Collect reports, preserve verified work and record what was kept, reverted or ruled out. Restore only attributed edits with adequate evidence. Reserve a new attempt for a replacement. Give the successor the current task, remaining work and actual baseline. Recheck authorization before dispatch.
6. Compare the final state to the original baseline and all user corrections. Record check results and retained evidence before release. For integrated work verify the actual target contains the accepted changes and account for subsequent fixes or reverts.

## Split and rejoin

Here `catalog` abbreviates the timestamped root ID. The first worker on `catalog A1 R0` delivers an untracked `fixtures/product.json`. Verify the file and record its path, digest and accepted report entry. Confirm write access has been relinquished even if the terminal is retained.

- Record the scope change as root `R1`, with A1 released in history. Create `catalog/api` and `catalog/web` at their own `A1 R0`. Pin BASE for each. Copy the agreed fixture into each checkout and verify each copy against the original digest. Mark the copies as protected inputs and record their disposition before removal.
- Verify each delivery and its actual integration, preserving the target revisions and checks in root history. Recheck the fixture separately. Keep the original baseline alongside retained and integrated changes.
- Publish remaining work with the integrated input at root `R2`. Reserve `A2` for a new executor. Its first entry `A2 R2 #1` follows `A1 R0 #1` in the same root report. Mode changes alone consume neither an attempt nor a revision.

## Release and cleanup

1. **Never delete shared `.hc/` recursively.** Do not run recursive removal (such as `Remove-Item -Recurse .hc` or `rm -rf .hc`) against `.hc/` or any unowned parent directory.
2. **Verify release preconditions per task.** Clean only when final delivery and independent acceptance are complete, reports and requested artifacts have been collected, no live terminal or `--outlive-parent` takeover session depends on the record, write ownership is `released`, and no active sibling writer or downstream consumer still references it. On interruption, failure, pending acceptance or uncertain state, retain everything for recovery.
3. **Preserve unowned entries and reparse points.** Keep sibling tasks, unknown or user-created files, `.hc/.gitignore`, and legacy directories lacking explicit ownership by this run untouched. Never follow symlinks or Windows directory junctions into their target directory to delete files; leave unowned links intact, and unlink only disposable links explicitly created by this run without touching their target.
4. **Delete only listed owned files, then prune empty directories.** Remove disposable non-Git files one by one from the owned list recorded in the task. Afterward, remove only empty owned subdirectories bottom-up using non-recursive removal, stopping at the first non-empty directory. Leave `.hc/` in place whenever it contains `.gitignore`, other tasks or unknown entries.
