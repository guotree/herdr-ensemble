# <full task ID> — <outcome>

- revision: R0
- attempt: A1

Lead-maintained. Fill applicable sections, omit unused fields and keep the worker instructions with each assignment. Omit the active attempt while coordinating without a worker.

## Request

- Goal and reason: <user wording or durable source>
- Requirements and corrections: <IDs, constraints, what changed, exclusions>
- Assumptions and open questions: <lead assumptions, who decides>
- Delivery requirements: <endpoint, review gates, Git policy, retention>

## Assignment

- Role and writable scope: <owner, exact paths, protected work>
- Inputs: <parent if any, requirement IDs, decision IDs and behavior, versioned sources and sections>
- Work: <ordered outcomes, remaining step, failed approaches and why>
- Stop and return: <specific conditions, unresolved choices>
- Checks: <requirement → command or observation → expected result>
- Return: <adjacent `report.md` or mapped path, report format, artifacts and reply route>

## Worker instructions

Read this task on entry and on every update. Match the full ID, attempt, revision, workspace and inputs before writing. Acknowledge the applicable decisions in your own words. On repeated instructions check your report and current files before repeating an action. Stop on mismatch, conflicting instructions, unexpected edits or work outside scope. Report the gap and wait for the lead. Delegate no further work.

Append a report entry at a checkpoint, question, blocker, failure or completion. Start at `#1` for each attempt and keep numbering across revisions. Include evidence, skipped checks, remaining work and whether you have stopped writing. Notify the lead with the full ID, attempt, revision, entry number, status and report location. For a read-only assignment send the entry in the terminal for the lead to record.

## Handoff

- Workspace: <machine, path, branch, intended BASE, starting HEAD or file baseline, protected state reference>
- Write ownership: <active / released, paths, last writer and attempt, outstanding processes, evidence>
- Session: <address, parent and lifetime, path mapping, reuse or takeover>
- Progress: <verified steps, blocker, next action and owner>
- Dispatch: <pending action or confirmed outcome, last handled attempt and entry>
- Delivery: <pending / delivered, exact output, location and evidence>
- Children: <task links, prerequisites and readiness evidence, shared exclusions, joint checks>
- History: <append dated handoffs, accepted outputs and integration results with their original versions>
- Acceptance: <pending / accepted / reopened, attempt, revision, decisions, input and output versions, checks>
- Integration: <pending / user-owned / merged, target revision, checks, fixes>
- Release: <retained artifacts, worktrees and sessions, cleanup>
