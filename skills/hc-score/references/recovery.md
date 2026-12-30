# Workspace evidence and recovery

## Before writes

Capture baseline with native tools before edits:

- **Git:** branch, `HEAD`/BASE SHA, `git status --short --untracked-files=all`, staged/unstaged diffs; prefer isolated `git worktree` for parallel/risky writes.
- **Outside Git or over uncommitted/untracked/ignored files:** list allowed/protected paths (`git status` omits ignored), digests, restorable backups **outside** `.hc/` pre-overwrite (hashes detect, cannot restore); sensitive backups/diffs stay outside `.hc/<id>/`, share metadata/digests only.

Never diagnose target internals/draft outputs pre-dispatch. Preserve baseline across attempts; record checkpoints/owner.

## Resume or reassign

Start at root request, follow links. Read assignment/rulings/input versions/last handled report; reconcile pending revisions with [consumers](decisions.md). Recover permissions/consent privately; pause restricted work if scope unknown.

| Object | Linking evidence | Update |
| --- | --- | --- |
| Assignment (`A`) | full task ID, `A`, executor session, machine, workspace, path scope | Start `A1`; increment on replacement/restart; keep `A` for verified live session. Record scope pre-dispatch; map returned address. |
| Revision (`R`) | full task ID, `R`, effective decisions/inputs | Start `R0`; bump on requirement/constraint/input/check change; plan advancement keeps `R`. Propagate to consumers, reopen affected acceptance/joint checks, retain integration history. |
| Send | terminal, `A`, current `R`, action, pre-send baseline, outcome evidence | Append each action separately; one send may trigger multiple reports, one report may answer multiple actions. Each action needs attributable evidence. |
| Report | full task ID + `A` + `#n`, plus `R` and inputs actually read | Start `#1` per `A`; continue across `R` within one `A`. Advance only through verified contiguous handled entries. |
| Acceptance/integration | valid assignment, revision, output, execution/check evidence, actual target | Track delivery, `pending/accepted/reopened`, integration separately; merged output may reopen acceptance. |

Legacy missing fields: reconstruct only provable facts from records/terminals/disk; mark gaps. Never invent `A1/R0`, guess authorization, assume `readonly`, retroactively attribute delivery. Possible surviving writers with unproven stop enter `fenced`; unrelated work continues.

### Write ownership

One writer per actual writable scope; compare machine, workspace, real resources (path aliases/mappings/shared mounts/protected inputs).

| State | Evidence | Allowed | Forbidden | Next |
| --- | --- | --- | --- | --- |
| `active` | Assigned to original executor | Wait, guide | Overlap, seizure, acceptance, cleanup | Verify hand-back; stop proof on loss |
| `fenced` | Stop unproven or write/evidence conflict after hand-back | Protect scene, read-only inquiry, isolated replacement | Acceptance, takeover, staging, killing, removal | Gather stop proof; isolated replacement if needed |
| `released` | Either stop-write path verified | Check successor, acceptance/cleanup | Acceptance from release | Recheck eligibility/paths |
| `readonly` | Verified read-only scope/isolation | Terminal reply, verify output | Writing target/report | Verify/release; recheck authorization/protection before write |

Stop-write paths record time, `A`, terminal identity, protected paths, diff, no-surviving-writer basis:
- **Normal hand-back:** matched report entry plus settled prompt or finished terminal.
- **Before first report crash:** lead logs missing report, abnormal termination, residual-process check, saved attributed partial edits, unknowns; never substitutes for worker `done`; release only after confirmed termination and no surviving writers.

Unobservable processes, unexplained writes or conflicts keep protection.

Release and eligibility independent. Briefly unreachable current executor regains eligibility after stop proof. Replaced/revoked `A` permanently exits current acceptance; late reports history-only even after stop proof. After release handle old scene only after verifying output/dependents/retention. Before same-session resumed writing after release, verify valid assignment/inputs/consent/exclusive scope; record new `active` interval before allowing normal-path work. Output-mutating risk actions invalidate old evidence pre-change; re-verify.

Protected-path Git replacement: new isolated worktree from verified BASE under new `A`, own report path; verify inputs/digests. Non-Git same-path pauses unless user risk exception recorded in `Review and release` (source, time, `A`, paths, action, protection, evidence); only listed action authorized, ownership stays `fenced`, no acceptance.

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

Have `hc-baton` verify terminal identity, cwd, delivery, writers; compare files/commits/index/protected contents/artifacts to baseline; investigate drift before writing/reverting.

Process entries per attempt in order: check revision/inputs, pause conflicts, withhold unverified acceptance. Resolve gaps/partial tails/`unconfirmed` sends with worker/disk before retry (`hc-baton` delivery recovery). Pending intent before action; outcome/last handled entry after; verify side effects before replay.

Wait/answer/steer confirmed worker; reconcile `unconfirmed` first; verify output. Crash: inspect exit/partial work/writers; reconstruct missing reports as lead observations with unknowns.

Preserve verified work (kept/reverted/ruled out); restore attributed edits with evidence. Reserve successor with current task/remaining work/baseline; recheck authorization pre-dispatch. Compare final state to baseline/corrections; record checks/evidence before release. Verify target accepted changes; reverted integration reopens affected acceptance/dependents retaining history.

## Split and rejoin

`catalog` timestamped root ID. Worker on `catalog A1 R0` delivers untracked `fixtures/product.json`: verify file/path/digest and accepted entry; verify `released` (else `fenced`) even if terminal retained.

- Record scope change as root `R1`, A1 released in history. Create `catalog/api`/`catalog/web` at own `A1 R0`; pin BASE; copy agreed fixture to each, verify digest, mark protected, record disposition pre-removal.
- Verify each delivery/integration, preserving target revisions/checks in root history; recheck fixture separately; keep baseline with retained/integrated changes.
- Publish remaining work with integrated input at root `R2`, reserve `A2` for new executor. First entry `A2 R2 #1` follows `A1 R0 #1` in same root report; mode changes consume neither attempt nor revision.

## Release and cleanup

Retain `.hc/<id>/` locally by default (clean only on explicit user request; ignored via `.hc/.gitignore`) for audit/recovery/dependents/takeover.

Separate gates: terminals (`released`/`readonly`, no live dependents/takeover); worktrees (clean/recoverable tree/commit, finished); deliverables/backups (collected/recoverable; dependents/takeover/retention/ownership before disposal); shared `.hc/` (`released`/`readonly`, acceptance, artifacts collected, no live terminal/dependents/takeover, per-path checks).

Clean `.hc/` only on explicit user request; never delete shared `.hc/` recursively. Immediately before each deletion verify ownership, file/link type, real location, parent, dependents, protection. Skip siblings, unknown/legacy, protected, unaccepted or surviving-writer. Remove only owned disposable files and bottom-up empty owned subdirs **without following symlinks/NTFS junctions**; unlink only owned releasable links; leave `.hc/.gitignore`. Keep record **outside deleted scope**; log pending intent before deleting + per-path outcomes (`deleted`/`skipped`/`retained`+reason). User risk exceptions: only listed action/resource, keep `fenced`, no expansion to cleanup/acceptance/takeover; never falsify `released`.
