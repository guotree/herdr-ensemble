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

**baton** works alone. **voices** can recommend configurations alone and uses baton for execution. **chorus requires baton**. Selection through voices is optional.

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
- **Personal selection.** Optionally copy the [roster template](skills/hc-voices/templates/voices.local.example.md) to `~/.config/herdr-ensemble/voices.local.md`. Start with Inventory or keep the R1–R4 table. Put hard limits and approval scopes in Policies and ranking criteria in Preferences. Older explicit limits still apply.
- **Shared work.** Track dependencies in a [run tree](skills/hc-chorus/templates/tree.md) under `.hc-chorus/<run-id>/`. Existing runs keep their paths. Confirm each worker can read inputs, write outputs and access Git metadata.

In a [Windows worktree exercise](skills/hc-baton/references/ops-and-recovery.md), pi and opencode mini committed directly. Codex and agy produced local files but encountered Git permission or visibility limits. The lead recovered the work. Check the active sandbox for each run. See the [roadmap](docs/roadmap.md) for coverage.

## Personal delegation rules

To apply personal policies to fixed assignments too, install `hc-voices` and add the following to the user instructions of each host that acts as lead.

> Before delegating agents through hc, use hc-voices to check applicable policies even for a named model, team or template. Carry the limits and approval scope into hc-chorus and hc-baton. Obtain required consent before dispatch. Check remaining scope for each retry, fallback or follow-up. Refresh after changes or recovery.

The lead can reuse the policy check within a run. Each decision still depends on the effective route and remaining authorization. These instructions guide the lead agent. Direct CLI calls outside that workflow follow the client's own controls.

## Maintainer checks

```powershell
powershell -NoProfile -File .\tests\smoke.ps1
powershell -NoProfile -File .\tests\smoke.ps1 -LiveHcTest
powershell -NoProfile -File .\tests\smoke.ps1 -CheckIndex
```

The default check verifies CLI help and options, the opencode shim, skill names and descriptions, local file links in both READMEs, documentation and skill packages, and size limits (5,200 bytes per entry and 7,500 per reference or template).
It checks that the sample roster covers all six sections and that baton and chorus omit the private roster path.

- `-LiveHcTest` checks output, exit codes 0 and 17, termination of a running process and cleanup in three temporary terminals.
- Run `-CheckIndex` after staging the release. It fails if the READMEs, Markdown under `docs/` or `skills/`, or the smoke script are missing from the Git index or differ from it. Both switches can be combined.

See the [verification record](docs/roadmap.md) and [acceptance scenarios](docs/refactoring-plan.md) for multi-turn recovery and integration.
