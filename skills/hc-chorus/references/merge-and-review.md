# Review, integration and recovery

Respect the requested review timing and endpoint. Use baton for every dispatch, follow-up and release. The lead records evidence in the [tree](../templates/tree.md).

## Accept a leaf

1. Compare the brief, current decision, report and actual worktree. Verify the intended BASE against the target or prerequisite. Compare starting HEAD to delivery HEAD to identify the worker's changes. Inspect `git log --oneline <BASE>..HEAD` and `git diff <BASE>...HEAD` for inherited work as well, then staged, unstaged and untracked files. Check ownership and run the relevant checks. Recover missing evidence before accepting.
2. Resolve open questions and requested shared changes. For an oversized or contested file, pause overlapping edits and assign a single owner or a separately scoped split. Keep unrelated tasks running.
3. A breaking change needs a dated entry in `decisions.md` with the superseded ID, replacement behavior and affected leaves. Notify via baton's state-aware procedure. Verify each acknowledgment against the actual implementation, then repeat affected tests and reviews. Track already merged revisions and any follow-up separately.

For **manual integration**, complete the agreed pre-delivery review and return the retained branches, worktrees, change ranges, checks, outstanding integration steps and risks. Preserve the user's copies and finish here.

## Default integrated delivery

- Order by prerequisites, then risk, with shared-file changes later when possible. The lead handles shared edits. Confirm the target checkout and isolate unrelated local edits.
- Before each merge, inspect `git log --oneline <target-sha>..<accepted-sha>` and `git diff <target-sha>...<accepted-sha>` against the current target. Resolve unexpected commits or paths first. For a cherry-pick or patch inspect the exact selected change and its prerequisites. Integrate only the reviewed SHA or patch. Recheck if the target moves. Compare the resulting tree to the pre-integration target, including conflict resolutions, before accepting the result.
- Run the relevant build and tests after each integration. Record the target revision even if tests fail. Pause dependent work on failure and diagnose against the previous passing revision. Resume a failed check from the recorded integration instead of applying a change twice.
- Verify that the target actually contains the expected behavior. On recovery check ancestry for the specific accepted commit, inspect changes for squashes, cherry-picks or reverts, and account for any uncommitted work. An unchanged branch at BASE may appear merged while its only deliverable is still untracked.
- Run joint checks once all prerequisites hold. Repeat them on the final target after review fixes. Record unresolved findings and skipped tests with the delivery.

## Independent review and conflicts

Choose reviewers and arbiters within the lead's resource and approval limits. A mandatory review grants no additional authorization. Default to a fresh reviewer from a different model family for each integrated leaf or small related group. For a pre-merge gate, review the proposed range and check the integrated result for drift. Supply the goal, current contract, reports, actual changes and tests. Keep author conversation out of the independent context.

Classify findings as `must-fix` or `note`. Send required fixes to the author once through baton with evidence and scope. Re-review the corrected result. The lead takes over persistent findings. For high-risk work on core modules, shared manifests, arbitrated changes or contested files, add one independent second reviewer from a distinct family, blind to the first verdict. Resolve blocking findings from either review.

If authors conflict, give a neutral arbiter in an isolated worktree both deliverables, paths, effective decisions and the failing evidence. Select a family distinct from both parties. Request the smallest resolution preserving both intents. Limit arbitration to one round, then resolve centrally or revisit the split. Surface unavailable independence requirements to the lead. Verify the fix and rerun affected checks.

## Project knowledge

Use `.field-guide/` when the project opts in or already follows that convention. Workers report surprises. The lead verifies reusable facts, exact paths, errors and failed approaches. Append to short topic files, split long topics and correct stale advice with dated additions. Retain the guide across runs. Otherwise follow the project's existing documentation practice.
