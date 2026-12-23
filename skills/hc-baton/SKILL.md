---
name: hc-baton
description: Delegate one or more tasks through herdr-core (hc) to interactive pi, opencode mini, codex or agy agents. Use for short checks, continuing a review, exchanging large reports, handing off work, recovering interrupted tasks or operating remote terminals.
---

# Delegate with hc

Honor the user's assignments, model, sequence, retention and delivery boundary. Fill gaps only. The lead owns goals and acceptance, hc owns terminals, and each CLI owns its session history.

## 1. Choose the handoff

- Short checks can use a prompt and terminal reply. Cite existing specs or commits. Request a file and short summary for long output.
- Use [task delegation](references/task-delegation.md) for follow-ups, ongoing records, interruptions, takeover or a change of writer. Reuse project records or a brief and report; record the actual address and worktree when using records.
- Give each child its scope, deliverable, stop condition and a ban on further delegation. Isolate concurrent writers in dedicated worktrees and verify access. See [operations](references/ops-and-recovery.md) for worktrees, WSL, remote tasks, background commands or failures.
- Reuse the caller's verified constraints. Use `hc-voices` for selection gaps or outstanding required policy checks, `hc-chorus` for shared contracts or dependencies. Review helper planners' proposals before dispatch.

## 2. Launch or reuse

Apply caller limits before each launch, retry, fallback and follow-up. Resolve the effective CLI, provider, model, tier and tools including profiles, templates and reused sessions. Ensure required consent covers the task, worker and turn. Pause affected work on ambiguity, conflict or missing approval. Reuse verified facts within their scope, rechecking changes and recovery.

Read the relevant [CLI spec](references/cli-specs.md) for launch flags, isolation and model verification. Reuse verified live sessions for continuity, fresh ones for independent review. Add `--outlive-parent` for planned takeover after parent exit.

- Run `hc run --bg --json --name <name> --cwd '<dir>' <interactive CLI and first task>` per child. Omit standalone `--` and one-shot modes. If verification must precede delivery, start an authorized empty session with no automatic template task, verify, then send at a ready prompt.
- Use the returned `tN` or `machine/tN` for later commands. Never stop or restart the core unless asked. On Windows use the [host notes](references/cli-specs.md#windows-hosts).
- Verify `hc get --json <t>` and `hc read <t>` for identity, argv, cwd, delivery and active model/tier. Confirm the actual worktree before writes. Flag unverified tiers and stop on mismatches. In `get`, `cwd` is the launch directory, `foreground.cwd` is current when available. Resolve missing or conflicting evidence before resuming writes.

## 3. Wait and steer

For a Windows agy lead with fresh, disposable local pi or opencode mini independent read-only short replies and explicit provider, model and tier, use [the short-check procedure](references/cli-specs.md#windows-agy-short-checks).

Normally use `hc wait <t>` and inspect the reply. Use `--children any` or `all` only when the attached set matches the intended batch. Check the event address. On timeout read the screen, wait if progressing or diagnose a stall. On `reason: message` return control for delivery. Even `ended: true` with `idle` at turn 0 can be startup. Read the screen and wait again if booting or thinking; inspect trust, login and errors otherwise.

Before following up, check `hc get <t>` for a live terminal and `status.state`, then inspect the prompt.

- `idle` at prompt → `hc send --if idle <t> '<message>'`.
- `done` at prompt → `hc send <t> '<message>'` on hc 0.1.23 (herdr-core#154). Confirm a new turn or the expected output.
- `working` → wait or deliberately steer with `hc interrupt <t>` and recheck. For a blocked dialog inspect the question. Never force input past user prompts.
- `status_mismatch` or blocked send typed nothing. Recheck readiness. For `started: null` or timeout, check get, read and artifacts, resolve delivery and recheck authorization before any resend or replacement. See [other failures](references/ops-and-recovery.md#4-failure--delivery-recovery-matrix).

## 4. Accept and release

Check deliverables, diffs and tests against current decisions. Honor session retention and [user takeover](references/task-delegation.md#hand-a-terminal-to-the-user). Save required terminal evidence and artifacts. For disposable terminals you created, run `hc kill <t>` if live and confirm finished before `hc rm <t>`. For temporary worktrees use [the release procedure](references/ops-and-recovery.md#1-git-worktree-lifecycle-parallel-write-children).
