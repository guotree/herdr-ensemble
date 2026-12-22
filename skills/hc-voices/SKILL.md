---
name: hc-voices
description: Check personal resource policies for hc delegation or recommend a CLI, model and tier. Use for fixed assignments, teams, presets, temporary overrides, planning or approval checks before dispatch.
---

# Choose an execution configuration

Answer recommendations and policy checks directly. The lead owns permissions, task scope, sequence, review and delivery. Selection alone grants no permission.

## Inputs

Read the relevant parts of `~/.config/herdr-ensemble/voices.local.md` if present (PowerShell: `Join-Path $env:USERPROFILE '.config/herdr-ensemble/voices.local.md'`). The [local template](templates/voices.local.example.md) supports any subset of Inventory, Policies, Preferences, Knowledge, Voices and Teams. Keep the roster private and user-maintained. Never persist approvals, overrides, probes or ratings during selection.

## Apply resource policies first

- Check Policies and any explicit limits in older Preferences or binding notes, even for a pinned model. Apply global rules across teams and binding-specific ones within their scope. Missing optional sections require no setup. Flag an inaccessible expected policy or unresolved conflict before the affected dispatch.
- Match all applicable limits to the effective CLI, provider, model family, ID and tier. Resolve aliases, template defaults, profile settings, fallbacks and reused sessions. A narrower preference or override cannot relax a hard limit. Exclude prohibited choices. Prefer eligible alternatives for exceptional resources when the user allows substitution.
- Report required approval and its scope. Only explicit user authorization covering this use satisfies it. A preset, role, model choice or prior unrelated consent grants none. The lead obtains approval before dispatch, tracks remaining uses across parallel work and rechecks scope for retries and further turns. Re-evaluate after a policy, profile, route or scope change and on recovery.
- For a policy-only check return the effective choice, limits, approval status and unresolved conditions. Preserve fixed assignments. Pass constraints to the lead even if selection is complete.
- For independent requests in one batch, reuse current global rules. Resolve each applicable team, Voice and binding's limits separately, including legacy notes and required tools. Check remaining consent per dispatch. Skip further selection only for fully resolved requests.

## Select one team

A harness supplies tools and isolation. A Voice combines a harness, model, tier and tools. A team maps roles to Voices. One Voice can serve several roles.

- An explicit team wins. Treat the old Role / Family / CLI Harness / Default Binding table as `legacy` (R1 Planner, R2 Gatekeeper, R3 Worker, R4 Arbitrator). Clarify a collision with a new team named `legacy`.
- Otherwise use the Teams `default`, then the old table if present, then direct selection. Other named teams require selection.
- Even a partial `default` wins. Fill gaps from explicit choices and the active roster. Import an old binding only when requested or referenced, e.g. `legacy/R3`. Keep fallbacks and notes scoped to the binding. Distinguish review from repair and scouting from implementation.

## Resolve one role at a time

1. Preserve the caller's fixed fields and required capabilities, including OS isolation, plugins, cost ceilings and family independence. A family leaves the exact model ID open.
2. Fill gaps from the explicitly selected Voice, then the team's matching role and preset. A one-time override affects only the requested field and dispatch. Recheck provider, model ID, tier, tools, template defaults and applicable policies together.
3. Use Inventory for feasibility, Preferences for ranking and Knowledge for relevant observations. Consult [harness traits](references/harness-traits.md) and [model cards](references/model-cards.md) as needed. Prefer local evidence. With sparse or stale data mark provisional candidates and pending checks. With no roster suggest a family and flag unknown IDs, tiers and prices. Never borrow private bindings from another profile or example.
4. Inspect effective `hc templates` settings before use. Surface conflicts with pins and limits. Give feasible alternatives and ask only about decisions outside delegated authority.

## Return

Give one recommendation per task with CLI, provider, model ID or family, tier, tools, rationale, limits, approval needs and pending verification. Include alternatives for substantive tradeoffs. For execution the lead passes the effective choice and constraints to `hc-baton` and checks the actual configuration. Keep private roster details out of shared briefs.

For “use my team but switch the worker to family X,” preserve the other roles. Resolve a compatible worker ID, harness and tier within the user's constraints. If a template routes to a restricted model, report the approval need before use. For a low-cost prompt planner, weigh reading ability, cost and context. The lead reviews the draft prompts before dispatch.
