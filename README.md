# herdr-ensemble

English | [简体中文](README.zh.md)

Windows-first skills for delegating work across interactive CLIs with [herdr-core](https://github.com/herdrdev/herdr-core). The lead agent fills gaps in your plan, respects your assignments and verifies the result. Native `hc` commands handle terminals, event-driven waits and communication.

## Choose a skill

| Request | Skill and delivery |
| --- | --- |
| “Run five independent read-only checks and summarize.” | [hc-baton](skills/hc-baton/SKILL.md) dispatches directly and verifies the replies. |
| “Start a reviewer for two rounds and let me take over after the lead exits.” | **hc-baton** launches with `--outlive-parent` and returns the verified `hc attach` command. |
| “Recommend a low-cost scout. Use my usual team but switch the implementation model for this run.” | [hc-voices](skills/hc-voices/SKILL.md) resolves only the requested fields and explains capability conflicts. |
| “The API and UI share a schema. Use my two branches and let me merge them.” | [hc-chorus](skills/hc-chorus/SKILL.md) coordinates through baton and delivers separate branches, worktrees and evidence. |
| “Implement and integrate both sides.” | **hc-chorus** coordinates dependencies, serial integration, independent review and joint tests. |

## Install

**baton** works alone. **voices** can check policies or recommend configurations independently and uses baton for execution. **chorus requires baton**. Fixed assignments can skip selection. Leads configured to apply personal policies still check authorization before dispatch.

For this checkout, copy or symlink each required directory under `skills/` into your host's skill directory (e.g. `~/.agents/skills/`). Include its references and templates. For chorus install both `skills/hc-baton` and `skills/hc-chorus`. Check the loaded path if another copy exists.

For the published repository use the skills CLI to install the suite.

```bash
npx skills add guotree/herdr-ensemble
```

For individual global installs run the lines you need, including baton for chorus.

```bash
npx skills add guotree/herdr-ensemble --skill hc-baton -g
npx skills add guotree/herdr-ensemble --skill hc-voices -g
npx skills add guotree/herdr-ensemble --skill hc-chorus -g
```

## Use

For delegation install [herdr-core](https://herdr.dev/core/) (tested with `hc 0.1.23`) and authenticate the [child CLIs](skills/hc-baton/references/cli-specs.md) you use. The Windows workflow uses PowerShell 5.1+ or pwsh, plus Git for parallel write worktrees.

- **Task records.** Point to existing specs. For longer exchanges use a [brief and report](skills/hc-baton/references/task-delegation.md) under `.hc/<task-id>/` or an agreed location. The lead checks current work before reassigning an interrupted task.
- **Late takeover.** A child tied to its parent exits with it, even when attached. Keep the parent open for immediate access or [arrange a handoff](skills/hc-baton/references/task-delegation.md#hand-a-terminal-to-the-user) to a new session.
- **Background commands.** When exit status matters, keep the terminal. Use `hc wait --json <t>` and `hc get --json <t>` to confirm termination and the child’s numeric `exit_code`. Save logs before removal. With `--rm`, a fast exit can erase the result.
- **Shared work.** Track delivery, acceptance and integration separately in the [run tree](skills/hc-chorus/templates/tree.md) and contract changes in `decisions.md` under `.hc-chorus/<run-id>/`. Existing runs keep their paths. For manual integration, hand over retained branches and worktrees, BASE, HEAD, checks and open items.

In a [Windows worktree exercise](skills/hc-baton/references/ops-and-recovery.md), pi and opencode mini committed directly. Codex and agy produced local files but encountered Git permission or visibility limits. The lead recovered the work. Check the active sandbox for each run. See the [roadmap](docs/roadmap.md) for coverage.

### Short checks from a Windows agy lead

The [short-check procedure](skills/hc-baton/SKILL.md#3-wait-and-steer) applies only to a Windows agy lead requesting independent, short, read-only replies from fresh, disposable local pi or opencode mini sessions with explicit provider, model and tier.

- After checking policy, tools, isolation and routing, skip routine `hc ls` and redundant path probes. Where supported, launch in parallel, then batch status and screen reads. Keep commands separate. For pipe access denials, use the [host permission flow](skills/hc-baton/references/cli-specs.md#windows-hosts) for affected calls.
- Check each returned address. Skip `hc wait` only for a completed first turn with the expected reply and a settled prompt. Reject prompt echoes and startup `idle + turn 0`. Otherwise wait by address. Use `--children` only when the attached set matches the intended batch.
- For opencode mini, `argv` shows the requested `#tier`. The status bar omits it, so runtime confirmation needs additional evidence. Batch cleanup only for accepted disposable sessions you created. Use `kill` if live and `rm` once finished.

## Personal delegation rules

To use personal policies, install `hc-voices` and copy the sections you need from the [roster template](skills/hc-voices/templates/voices.local.example.md) to `~/.config/herdr-ensemble/voices.local.md`. Replace or remove the sample rows. All six sections are optional.

- Inventory lists available resources, Policies sets hard limits and approval scopes, Preferences ranks choices and Knowledge records observations. Explicit limits in legacy preferences and role notes still apply.
- Voices names configurations and Teams maps roles to them. Use the explicitly selected team, then `default`, then the old R1–R4 table (`legacy`), then direct selection. Even a partial `default` imports an old binding only by explicit reference, e.g. `legacy/R3`.

Add the following to each lead host’s user instructions to cover fixed assignments too.

> Before delegating through hc, use hc-voices to check local policies even for a named model, team, template or existing session. If the skill is unavailable, read the policies directly in `~/.config/herdr-ensemble/voices.local.md`. Pause affected work if verification fails. Resolve the effective CLI, provider, model and tier and obtain required consent before dispatch. Pass only applicable constraints to hc-chorus and hc-baton. Reuse global rules within a run and track remaining authorization per worker. Recheck scope before retries, fallbacks and follow-ups. Refresh after changes or recovery. Keep private bindings and approvals local.

A single-use approval covers one invocation for one worker. Broader approval requires explicit user authorization. These instructions guide the lead agent. Direct calls outside this workflow follow the client’s own controls.

## Maintainer checks

```powershell
powershell -NoProfile -File .\tests\smoke.ps1
powershell -NoProfile -File .\tests\smoke.ps1 -LiveHcTest
powershell -NoProfile -File .\tests\smoke.ps1 -CheckIndex
```

The default check covers hc and optional child CLI help and options, the opencode shim, skill names and descriptions, relative file links across both READMEs, docs and skill packages, and size limits (5,200 bytes per entry and 7,500 per reference or template). It checks all six sample roster sections and that baton and chorus omit the private roster path. Missing optional CLIs produce warnings. A failed check sets exit code 1.

- `-LiveHcTest` checks output, exit codes 0 and 17, termination of a running process and cleanup in three temporary terminals.
- Run `-CheckIndex` after staging the release. It fails if the READMEs, Markdown under `docs/` or `skills/`, or the smoke script are missing from the Git index or differ from it. Both switches can be combined.

Verify agent dispatch, multi-turn recovery and integration separately using the [acceptance scenarios](docs/refactoring-plan.md#7-验收场景). See the [verification record](docs/roadmap.md#5-验证记录) for environments, results and coverage gaps.
