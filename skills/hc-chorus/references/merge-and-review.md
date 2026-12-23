# Review, integration and recovery

Respect the requested review timing and endpoint. Use baton for every dispatch, follow-up and release. The lead records evidence in the [tree](../templates/tree.md).

## Accept a leaf

1. Compare the assignment, current decision, result and actual worktree when applicable. Verify the recorded BASE against the agreed target or prerequisite. Use baton's worktree verification for inherited work, worker's changes and pending files. Check ownership, behavior and relevant tests before accepting; recover missing evidence.
2. Resolve open questions and requested shared changes. For an oversized or contested file, pause overlapping edits and assign a single owner or a separately scoped split. Keep unrelated tasks running.
3. For a breaking change follow the entry's contract revision procedure and verify the acknowledgment against actual implementation. Repeat affected tests and reviews.

For **manual integration**, complete the agreed pre-delivery review and return the retained branches, worktrees, change ranges, checks, outstanding integration steps and risks. Preserve the user's copies and finish here.

## Default integrated delivery

- Order by prerequisites, then risk, with shared-file changes later when possible. The lead handles shared edits. Confirm the target checkout and isolate unrelated local edits.
- Before each merge, inspect `git log --oneline <target-sha>..<accepted-sha>` and `git diff <target-sha>...<accepted-sha>` against the current target. Resolve unexpected commits or paths first. For a cherry-pick or patch inspect the exact selected change and its prerequisites. Integrate only the reviewed SHA or patch. Recheck if the target moves. Compare the resulting tree to the pre-integration target, including conflict resolutions, before accepting the result.
- Run the relevant build and tests after each integration. Record the target revision even if tests fail. Pause dependent work on failure and diagnose against the previous passing revision. Resume a failed check from the recorded integration instead of applying a change twice.
- Verify that the target actually contains the expected behavior. On recovery check ancestry for the specific accepted commit, inspect changes for squashes, cherry-picks or reverts, and account for any uncommitted work. An unchanged branch at BASE may appear merged while its only deliverable is still untracked.
- Run joint checks once all prerequisites hold. Repeat them on the final target after review fixes. Record unresolved findings and skipped tests with the delivery.

## Independent review and conflicts

Honor requested review gates, timing, independence and resource limits. Choose review depth by scope and consequence. For bounded, low-risk work with focused passing checks, lead review is sufficient by default. For substantive or uncertain changes, use a fresh reviewer from a different model family where authorized; group related leaves into one review when the evidence fits. For high-risk work on core modules, shared manifests, contested files or arbitration, use independent review and a second blind reviewer from a distinct family. An intended review grants no additional authorization. Report unavailable independent review and observe required gates. For a pre-merge gate, review the proposed range and check the integrated result for drift. Supply the goal, current contract, reports, actual changes and tests; keep author conversation out of the independent context.

Classify findings as `must-fix` or `note`. Send required fixes to the author once through baton with evidence and scope. Re-review corrections. The lead takes over persistent findings and resolves blocking findings from all reviewers.

If authors conflict, give a neutral arbiter in an isolated worktree both deliverables, paths, effective decisions and the failing evidence. Select a family distinct from both parties. Request the smallest resolution preserving both intents. Limit arbitration to one round, then resolve centrally or revisit the split. Surface unavailable independence requirements to the lead. Verify the fix and rerun affected checks.

## Project knowledge

Use `.field-guide/` when the project opts in or already follows that convention. Workers report surprises. The lead verifies reusable facts, exact paths, errors and failed approaches. Append to short topic files, split long topics and correct stale advice with dated additions. Retain the guide across runs. Otherwise follow the project's existing documentation practice.
