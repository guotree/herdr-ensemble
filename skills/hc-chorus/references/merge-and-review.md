# Review, integration and recovery

Respect the requested review timing and endpoint. Use baton for every dispatch, follow-up and release. For recorded work, the lead records evidence in the applicable `task.md` via `hc-score`.

## Accept a leaf

1. Compare the assignment, current decision, result and actual worktree when applicable. Verify BASE against the agreed target or prerequisite and check inherited work, worker changes and pending files via baton. Confirm ownership is `released` (writes) or `readonly` (read-only) per `hc-score` before acceptance. Check ownership, behavior and relevant tests; recover missing evidence.
2. Resolve open questions and requested shared changes using `hc-score`'s blocking-question rulings and dispatch/review state distinctions (routing host-private consent through `hc-voices` when installed; otherwise verify per host rules and pause if uncertain). For an oversized or contested file, pause overlapping edits, apply `hc-score`'s write-ownership rules (`released` to reuse paths; fresh isolated Git worktree or recorded user risk exception when `fenced`), and assign a single owner or a separately scoped split. Keep unrelated tasks running.
3. For a breaking change follow Score's decision and dependency rules and verify the acknowledgment against actual implementation. Repeat affected tests and reviews.

For **manual integration**, complete the agreed pre-delivery review and return the retained branches, worktrees, change ranges, checks, outstanding integration steps and risks. Preserve the user's copies and finish here.

## Default integrated delivery

- Order by prerequisites, then risk, with shared-file changes later when possible. The lead handles shared edits assigned to the lead in the plan. Confirm the target checkout and isolate unrelated local edits.
- Before each merge, inspect `git log --oneline <target-sha>..<accepted-sha>` and `git diff <target-sha>...<accepted-sha>` against the current target. Resolve unexpected commits or paths first. For a cherry-pick or patch inspect the exact selected change and its prerequisites. Integrate only the reviewed SHA or patch. Recheck if the target moves. Compare the resulting tree to the pre-integration target, including conflict resolutions, before accepting the result.
- If local changes block a merge, preserve the index and worktree. When authorized, integrate in a clean worktree pinned to the target SHA. After review and checks, verify the original target is still at that SHA and the change avoids protected work. Fast-forward with `git merge --ff-only <verified-sha>` when safe. If blocked, retain the result and report the integration gap. Recheck the original staged, unstaged and untracked contents and the actual target.
- Run the relevant build and tests after each integration. Record the target revision even if tests fail. Pause dependent work on failure and diagnose against the previous passing revision. Resume a failed check from the recorded integration instead of applying a change twice.
- Verify that the target actually contains the expected behavior. On recovery verify write ownership is `released` per `hc-score`, check ancestry for the specific accepted commit, inspect changes for squashes, cherry-picks or reverts, and account for any uncommitted work. An unchanged branch at BASE may appear merged while its only deliverable is still untracked.
- Run joint checks once all prerequisites hold. Repeat them on the final target after review fixes. Record unresolved findings and skipped tests with the delivery.

## Independent review and conflicts

Honor requested review gates, timing, independence and resource limits. Choose review depth by scope and consequence.

- **Low risk.** For bounded work with focused passing checks, lead review is sufficient by default.
- **Substantive or uncertain changes.** Use a fresh reviewer from a family distinct from the author where authorized. Group related leaves into one review when the evidence fits.
- **High risk.** For core modules, shared manifests, contested files or arbitration, use an independent reviewer (family distinct from the author) and a second blind reviewer from a family distinct from **both** the author and the first reviewer.
- Required substantive and high-risk reviews default to **pre-merge** unless the user explicitly asks for post-merge review; after merging, inspect the integrated tree for drift and rerun joint checks. Each review requires applicable authorization. Before ranking reviewers or arbiters, verify host-private contributor and prior-reviewer family provenance (keyed by accepted revision/report entry or terminal-only review ID) so independence exclusions are confirmed rather than assumed; if provenance is unavailable after recovery, pause required independent review/arbitration and report the gap. Supply the goal, current contract, actual changes and tests. Exclude author conversation. For a blind review withhold prior findings and author conclusions until the reviewer returns an independent assessment.

Classify findings as `must-fix` or `note`. Send fixes to the author with evidence and scope. Reuse reviewers for focused rechecks of corrections and affected dependencies. Reassess risk if scope changes. Preserve required independence, blind review and approval gates. The lead resolves disagreements and verifies closure.

Cap `must-fix` repair loops per leaf at **2 rounds** by default, regardless of reviewer. Recheck scope, authorization and remaining budget for each repair and re-review. Renaming a leaf or changing sessions never resets the count. If blockers persist, stop automatic retries. Escalate to lead ruling, rescoping or an authorized writer change under `hc-score`.

If authors conflict, give a neutral arbiter in a fresh context both deliverables, paths, effective decisions and the failing evidence. Select a family distinct from both parties (verified from host-private provenance). Default arbitration to a **read-only** ruling requesting the smallest resolution preserving both intents. Limit arbitration to one round, then resolve centrally or revisit the split. Implementing the ruling requires separate repair authorization and an explicit writable assignment in an isolated worktree. Surface unavailable independence requirements to the lead. Verify the fix and rerun affected checks.

## Stall triage

When `hc wait --timeout` expires without progress, classify the stall before taking action:

- **Blocked terminal prompt** (`status: blocked` or a permission/trust dialog): handle via `hc-score` authority domains (surface user-level approvals or give an in-scope alternative; never auto-approve).
- **Silent hang** (`working` with no new output or artifact progress): inspect with `hc read` first to distinguish active work, a stalled process, or an `unconfirmed` unsubmitted draft; never resend blindly.
- **Dependency stall** (downstream waiting on an upstream leaf or an unresolved `needs_context`/contract change): name the blocking leaf or decision, unblock it first, and keep unrelated leaves moving.
- **Rework ping-pong** (a leaf hits the 2-round `must-fix` cap): stop the loop and escalate to lead ruling, rescoping, or an authorized writer replacement.

## Project knowledge

Use `.field-guide/` when the project opts in or already follows that convention. Workers report surprises. The lead verifies reusable facts, exact paths, errors and failed approaches. Append to short topic files, split long topics and correct stale advice with dated additions. Retain the guide across runs. Otherwise follow the project's existing documentation practice.
