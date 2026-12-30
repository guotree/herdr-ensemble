# Workspace evidence and recovery

## Before writes

Capture the original baseline with native tools and retain it across attempts. Record checkpoints and owners.

- Git: branch, `HEAD`/BASE SHA, `git status --short --untracked-files=all`, staged and unstaged diffs. Prefer separate worktrees for parallel or risky writes.
- Non-Git or uncommitted/untracked/ignored inputs: list writable and protected paths. Save digests and restorable copies before overwrite. Keep backups and diffs outside `.hc/`. Share only necessary metadata and digests.

Leave diagnosis and trial outputs to the worker.

## Resume or reassign

Start at the root request. Follow affected child links. Verify assignment, rulings, input versions, send history and report cursor. Reconcile [changed inputs](decisions.md). Recover private consent from the host. Pause restricted work if uncertain.

| Object | Linking evidence | Update |
| --- | --- | --- |
| Assignment | Full ID, `A`, session, machine, workspace and real paths | Start `A1`. Log scope before dispatch and map returned address. Keep `A` only for verified live continuation. Increment on replacement/restart. |
| Revision | Full ID, `R`, rulings and inputs | Start `R0`. Bump for changed requirements, constraints, inputs or checks. Keep for planned next steps. Reopen affected consumers and checks. Preserve merge history. |
| Send | Terminal, A/R, action, baseline and outcome | Append separately. Reports and sends may correspond many-to-many. Require attribution per action. |
| Report | Full ID + A + #n, plus actual R and inputs | Number from #1 across revisions per A. Advance through verified consecutive entries only. |
| Acceptance | Eligible assignment, revision, current output, checks and target | Track delivery, `pending/accepted/reopened` and integration separately. Reopen even merged work when affected. |

Legacy records: reconstruct only provable facts. Mark gaps. Never invent `A1/R0`, guess consent, assume `readonly` or infer delivery from old output. Fence possible writers until proven stopped. Continue unrelated work.

### Write ownership

One writer per actual writable scope; compare machine, workspace, real resources (path aliases/mappings/shared mounts/protected inputs).

| State | Evidence | Allowed | Forbidden | Next |
| --- | --- | --- | --- | --- |
| `active` | Exclusive grant still held | Wait, guide | Overlap, seizure, acceptance, cleanup | Verify hand-back or investigate loss |
| `fenced` | Stop uncertain on loss or hand-back, writer survives, evidence conflicts | Protect, inspect read-only, replace in isolation | Acceptance, unauthorized takeover, staging, killing or removal | Gather stop proof |
| `released` | Stop proved below | Check eligibility for reuse, acceptance or cleanup | Acceptance by release alone | Recheck scope and output |
| `readonly` | Verified read-only scope/isolation | Terminal reply, verify output | Writing target/report | Verify/release; recheck authorization/protection before write |

Verify assignment, inputs, consent and exclusivity. Reopen affected acceptance and joint checks before renewed writes. Before each grant record `active` and the verified report tail (0 for a fresh A). Even at unchanged A/R, only a new entry after that tail tied to this grant can close it.

**Stop proof:** Record time, A, terminal, protected paths, diff and independent evidence excluding surviving writers. Check relevant processes including detached jobs, or verify enforced loss of write access. Idle, exit, stable files and worker claims alone are insufficient. If coverage is unknown, writes unexplained or evidence conflicting, keep `fenced`.

- Normal: current-interval stopped-writing report plus settled prompt or finished terminal. Accept writes only if that closing entry is a matching `done`. Example: A1 R0 #1 done, reopen after #1, crash during correction. Preserve #1 as history. It cannot close the new interval.
- Crash without current hand-back, including before #1 or after a prior checkpoint: confirm abnormal termination, check residual writers, preserve attributed edits, log missing hand-back and unknowns. With stop proof release for recovery only. Never manufacture `done`.

Stop proof never restores eligibility of a replaced/revoked A. Its late reports are history only. Recheck a still-current assignment normally. Preserve old results for dependents and retention.

For protected Git paths replace at verified BASE in a fresh isolated worktree with new A and separate report. Verify input digests. Pause non-Git same-path reuse without a user risk exception.

**Risk exception:** Log source, time, A, paths, action, protection and evidence in Review and release. Keep `fenced`. Only the specified user-authorized action is allowed. Invalidate affected evidence before mutation and recheck afterwards. Log intent before acting and outcome after. For one-use permission with unknown outcome, freeze it across re-entry. Retry only with proof of non-execution or new explicit authorization. Missing results or a recreated path prove nothing.

### Report status

| Status | Evidence | Allowed | Forbidden | Next |
| --- | --- | --- | --- | --- |
| `working` | Verifiable progress | Wait, observe | Duplicate dispatch | Wait/inspect stall |
| `checkpoint` | Review point | Review, correct | Bypass confirmation | Continue after confirm |
| `needs_context` | Missing info/ruling | Answer in permission | Expand scope | Verify understanding |
| `needs_replan` | Approach failed | Save usable output, replan | Repeat failure | Continue/replace |
| `blocked` | Missing prerequisite | Locate dependency/owner | Unlock early | Verify prerequisite |
| `done` | Output, self-checks/gaps | Independent verify | Auto-accept | Accept or return |
| `failed` | Failure history/scene | Inspect side effects | Blind retry | Recover/replace/gap |

Same-key same-content once. **Same-key different-content MUST preserve both versions, pause acceptance, investigate source.** Missing number/incomplete tail/conflict blocks advancing `last_handled`; inspect scene first. Cross-`R` numbering continues per `A`; restart starts new `A`. Recheck report tail/output on resume.

### Recovery checks

Verify identity, cwd, delivery and writers via `hc-baton`. Compare files, index, commits, protected inputs and artifacts to baseline. Investigate drift before writing or reverting.

Check reports in order per attempt. Resolve gaps, partial tails and `unconfirmed` sends against the worker, disk and Baton matrix before retry. Log intent first, outcome and cursor after. On re-entry check effects first. Retire an unused grant only after proving rejection, no effects and no other pending write instructions.

Wait, answer or guide a confirmed worker. On crash distinguish lead observations from worker reports.

Record kept/reverted/excluded work. Restore only attributed edits. Give successors current inputs, baseline and remaining work. Recheck consent. Verify corrections and actual target contents. Reverts reopen affected acceptance and dependencies. Keep integration history.

## Split and rejoin

`catalog` timestamped root ID. Worker on `catalog A1 R0` delivers untracked `fixtures/product.json`: verify file/path/digest and accepted entry; verify `released` (else `fenced`) even if terminal retained.

- Record scope change as root `R1`, A1 released in history. Create `catalog/api`/`catalog/web` at own `A1 R0`; pin BASE; copy agreed fixture to each, verify digest, mark protected, record disposition pre-removal.
- Verify each delivery/integration, preserving target revisions/checks in root history; recheck fixture separately; keep baseline with retained/integrated changes.
- Publish remaining work with integrated input at root `R2`, reserve `A2` for new executor. First entry `A2 R2 #1` follows `A1 R0 #1` in same root report; mode changes consume neither attempt nor revision.

## Release and cleanup

Retain `.hc/<id>/` locally by default (clean only on explicit user request; ignored via `.hc/.gitignore`) for audit/recovery/dependents/takeover.

Terminals require `released`/`readonly` and no dependents or takeover. Worktree removal also needs finished terminals, clean status and recoverable commits. Preserve deliverables and backups until collected and recoverable. Check ownership and retention for each resource.

For explicit `.hc/` cleanup require `released`/`readonly`, acceptance, collected artifacts and no live terminal, dependents or takeover. Recheck ownership, type, real location, parent, protection and dependents immediately per path. Keep siblings, unknown/legacy files, protected or unaccepted work and `.hc/.gitignore`. Never recurse or follow symlinks/junctions. Unlink only owned disposable links. Remove owned disposable files and empty owned directories bottom-up. Outside the deletion scope log pending intent before each removal, then `deleted`/`skipped`/`retained` and reason. Risk exceptions never expand to other actions.
