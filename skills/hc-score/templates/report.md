# <full task ID>

Append one complete entry per hand-back. Start at `#1` for each attempt and continue numbering across revisions. Use the revision actually read. Keep earlier entries intact. For a terminal-only worker the lead records the reply.

## A1 R0 #1 — <time>

- Status: <working | checkpoint | needs_context | needs_replan | blocked | done | failed>
- Read: <decision IDs and required behavior, exact input commits or artifact versions>
- Result: <findings, proposed plan or completed changes, files, branch, HEAD, pending edits or artifact digest>
- Evidence: <self-checks, commands, outcomes, skipped checks, concerns, paths and sections>
- Next: <question, failed approach and reason, remaining work or acceptance request>
- Ownership: <still writing or stopped/handed back, protected paths checked, check time, outstanding writer/background processes>

`checkpoint` requests review of partial progress. Use `needs_context` for missing information or a ruling, `needs_replan` for a broken plan and `blocked` for an external obstacle. `done` requests lead verification.
