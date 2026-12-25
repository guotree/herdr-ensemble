# Workspace evidence and recovery

## Before writes

Capture mechanical state snapshots with [New-HcTask.ps1](../scripts/New-HcTask.ps1) (Git: `baseline.json`, branch/HEAD/BASE, porcelain status, binary cached/unstaged patches, SHA-256 of dirty/untracked/protected paths; non-Git: SHA-256 of allowed and protected paths).

1. **Select protected inputs explicitly.** `git status` omits ignored files, so the lead must pass relevant Git-ignored inputs, protected paths and affected non-Git siblings via `-ProtectedPaths` / `-AllowedPaths` and verify recorded missing paths (`exists: false`) and link targets (`link_target`) in `baseline.json`.
2. **Require backups & control sharing.** Before changing existing user edits or unversioned files whose original bytes must remain restorable, isolate or confirm overlap and **require** `-BackupDir` outside `.hc/` (hashes detect overwrites but cannot restore bytes). Keep sensitive backups and patches containing sensitive user diffs out of worker-shared `.hc/<id>/` records (pass `-PrivatePatches` with `-BackupDir`); share only task-relevant baseline metadata and digests.

Do not diagnose target internals or generate trial outputs before dispatch. Preserve original baseline evidence across attempts and record retained checkpoint changes and their owner.

## Resume or reassign

1. Start at the root request and follow the affected child links. Read the current assignment, relevant rulings, last handled entry and later reports. Reconcile any pending revision with [its consumers](decisions.md). Recover permissions and remaining consent from the host privately. Pause restricted work if scope is unknown.
2. Ask `hc-baton` to verify terminal identity, current directory, delivery and surviving processes. Compare actual files, commits, index, protected contents and artifacts with the recorded baseline and checkpoints. Detect missing, added and overwritten files. Investigate unexplained drift before writing or reverting anything.
3. Process complete entries in sequence per attempt. Deduplicate by full task ID + attempt + entry, and check revision and inputs. Ignore handled notifications; preserve stale work and withhold acceptance until requirements are verified. Resolve gaps, partial entries and `unconfirmed` sends against worker and disk before retrying (follow `hc-baton`'s delivery recovery rules; keep conflicting evidence paused). Record pending intent before action, then outcome and last handled entry; verify side effects before replay after interruption.
4. If the worker is live with confirmed delivery, wait, answer or steer it; on `unconfirmed`, diagnose and reconcile first. Verify delivered output. After a crash inspect exit details, partial work and surviving writers; reconstruct missing reports as lead observations with explicit unknowns.
5. Track ownership as `active`, `fenced`, `released` or `readonly` (`readonly` holds no writable scope; `fenced != released`; record `fenced` whenever prior stop/release cannot be proven). A `fenced` attempt is **never accepted** and its workspace and paths stay protected:
   - **Reuse old paths, accept, or clean up:** requires verified `released` (writes) or `readonly` (read-only); reusing writable paths always requires `released`.
   - **Replace on an isolated Git path while prior stays `fenced`:** allowed in a fresh isolated worktree from the verified BASE SHA under a new attempt (rechecking inputs and consent); assign the replacement its own writer-owned report path (e.g., `reports/A2.md`, validated via `Test-HcTaskState.ps1 -ReportPath`) so the `fenced` writer cannot race writes, while the lead reconciles into history. The `fenced` attempt remains unaccepted and its workspace and paths stay protected.
   - **User-authorized risk exception on a `fenced` path:** non-Git same-path continuation or any specific takeover/removal action on a `fenced` workspace/path stays paused unless an explicit user-authorized risk decision is recorded in `Review and release` (source, time, attempt, exact paths, permitted action, protection conditions, evidence location). That exception authorizes **only** the listed action; `Session and dispatch` keeps actual ownership `fenced` (still never accepted).
   Collect reports; preserve verified work (kept, reverted or ruled out); restore only attributed edits with adequate evidence. Reserve a new attempt; give the successor current task, remaining work and baseline; recheck authorization before dispatch.
6. Compare final state to the original baseline and all user corrections. Record check results and retained evidence before release. For integrated work verify the target contains the accepted changes and account for later fixes or reverts.

## Split and rejoin

Here `catalog` abbreviates the timestamped root ID. The first worker on `catalog A1 R0` delivers untracked `fixtures/product.json`. Verify the file and record its path, digest and accepted report entry. Verify write ownership is `released` (else `fenced` per step 5 above) even if the terminal is retained.

- Record the scope change as root `R1`, with A1 released in history. Create `catalog/api` and `catalog/web` at their own `A1 R0`. Pin BASE for each. Copy the agreed fixture into each checkout and verify each copy against the original digest. Mark the copies as protected inputs and record their disposition before removal.
- Verify each delivery and its actual integration, preserving the target revisions and checks in root history. Recheck the fixture separately. Keep the original baseline alongside retained and integrated changes.
- Publish remaining work with the integrated input at root `R2`. Reserve `A2` for a new executor. Its first entry `A2 R2 #1` follows `A1 R0 #1` in the same root report. Mode changes alone consume neither an attempt nor a revision.

## Release and cleanup

Never delete shared `.hc/` recursively. Run [Remove-HcTaskRecord.ps1](../scripts/Remove-HcTaskRecord.ps1) with `-TaskDir`, `-WriteOwnership`, `-Acceptance`, `-ArtifactsCollected`, `-RecordOutputPath` (a retained review/delivery log **outside** `-TaskDir`), and any active flags (`-HasLiveTerminal`, `-HasActiveDependents`, `-UserTakeover`, `-Interrupted`); pass `-ExtraOwnedPaths` for additional run-created disposable entries such as `report.md` and `-WhatIfRun` to preview.

The script enforces release preconditions, ownership `manifest.json`, non-recursive deletion without following symlinks/junctions (unlinking owned reparse points only, leaving unowned entries/empty dirs, `.gitignore`, siblings and legacy directories untouched), bottom-up pruning of owned empty dirs, and per-path logging to `-RecordOutputPath`. Exit codes: `0` completed (dry-run reports `would-delete`), `1` refused (invalid invocation, nothing deleted — fix arguments and retry), `2` blocked/retained (keep records intact for recovery or takeover). Never falsify `-WriteOwnership released` to force cleanup under a `fenced` risk exception (execute only the user-listed removal action manually while keeping ownership `fenced`).
