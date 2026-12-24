# Decisions and dependencies

Keep a local ruling in the `Decisions and inputs` entry of the [task](../templates/task.md). For shared decisions keep one `decisions.md` at the root. Assign each ruling a stable ID within that root. Include its source, reason, required behavior, date, superseded IDs and direct consumers. Preserve prior rulings so the next worker can see why an approach failed.

## Rulings on blocking questions

Three authority domains apply to blocking questions and prompts, with no `Q#` pending-question ledger and no first-resolution-wins rule:

- **Worker scope and implementation questions** — the lead rules within user constraints and bounces routine choices back to the worker.
- **User-level constraint changes and CLI permission or trust prompts** — only the user approves. The lead may deny a prompt and give an in-scope alternative route.
- **Host-private resource consent** — handled only through `hc-voices`; never written to shared `.hc/` records and never recorded in the task.

Keep dispatch and review states separate: CLI `status: blocked` means a gate or prompt awaits resolution; Score `blocked` means an external prerequisite is missing; `needs_context` means missing information or a lead ruling; `checkpoint` is a review stop at a requested gate. Record each shareable ruling in the task or root `decisions.md`; ask one focused question at a time.

## Apply a change

1. Record the user's correction or the new evidence at the root. User constraints take priority over lead assumptions and worker proposals. Resolve conflicting sources with the lead. Only an explicit correction can relax a user requirement.
2. Mark affected work pending before issuing updates. Follow recorded consumers, including reviewers, generated outputs and joint tests. Compare the inputs behind each acceptance with what is now required. Reopen affected acceptance and dependent checks transitively, preserving prior merges and evidence. Keep independent work moving.
3. Update each changed assignment and bump its own revision once. Propagate the concrete requirement and input versions. While waiting for an exact input, mark the task blocked. Publish the changed assignment when its inputs are verified. A later change to a published input requires another revision. Notify active workers through `hc-baton`. Stop affected writes when scope is withdrawn. Require acknowledgment of both ID and behavior before continuing.
4. After each replacement output, recheck downstream inputs. Reuse work only with evidence of equivalence for the relevant requirement. Record the new basis and rerun affected checks. On interruption resume from pending decisions and compare all recorded consumers, including already delivered work.

## Example

D2 supersedes D1. The user requires older clients to keep working for one release. API returns `name` and `displayName` with the same value. Web prefers `displayName` even when empty and falls back only when absent.

API and a Web client using frozen D2 fixtures can work in parallel. A Web client built against a generated SDK waits for the verified SDK and its exact API schema. If the schema changes, reopen SDK and its consumers, even if a consuming branch was merged. Repeat joint checks against the final target.
