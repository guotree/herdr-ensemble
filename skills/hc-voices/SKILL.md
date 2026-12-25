---
name: hc-voices
description: Check personal resource policies for hc delegation or recommend a CLI, model and tier. Use for fixed assignments, teams, presets, temporary overrides, planning or approval checks before dispatch.
---

# Choose an execution configuration

The lead owns permissions, scope, sequence, review and delivery. Selection alone grants no permission.

## Inputs

Read only the sections needed from `~/.config/herdr-ensemble/voices.local.md` if present (PowerShell: `Join-Path $env:USERPROFILE '.config/herdr-ensemble/voices.local.md'`). That file and verified local environment checks are the sole source of resources, presets and policies; this skill carries no built-in model presets or stereotypes. Use only Policies, Inventory, Presets and Knowledge as defined in the [local template](templates/voices.local.example.md). Any subset is valid. Keep the roster private and user-maintained. Never persist approvals, overrides, probes or ratings during selection.

## Apply resource policies first

- Check Policies and any explicit limits in matched Presets binding notes, even for a pinned model. Apply global rules across presets and teams, and binding-specific rules within their scope. Missing optional sections require no setup. For preset or team binding resolution use [selection](references/selection.md#resolve-bindings). Pause affected dispatch if a required policy cannot be verified or a conflict remains unresolved.
- Match all applicable limits to the effective CLI, provider, model family, ID, tier and tools. Resolve aliases, template defaults, profile settings, fallbacks and reused sessions. Inspect actual template settings before use. Apply every matching restriction together, including when a Normal row also matches. Any prohibition excludes the choice. All other limits and approval requirements must be satisfied. A preference or override cannot relax a hard limit. Prefer eligible alternatives for exceptional resources when the user allows substitution.
- Report required approval and its scope. Only explicit user authorization covering this use satisfies it. A preset, role, model choice or prior unrelated consent grants none. A single-use approval covers one invocation for one worker. The lead obtains approval before dispatch, tracks remaining uses across parallel work and rechecks scope for retries, escalations and further turns. On **escalation** (higher tier, stronger model or new CLI), prior approval for the lower or previous configuration does **not** carry over; re-match all limits and obtain required consent before launching the replacement. Re-evaluate after a policy, profile, route or scope change and on recovery.
- Reuse current global rules in a batch. Resolve each applicable binding's limits and remaining consent per worker. Preserve fixed assignments and pass applicable constraints to the lead. Keep private bindings and approvals out of shared records; record host-private family provenance (keyed by accepted revision/report entry) before removing disposable terminals so later reviews and arbitration can verify independence. After interruption reconcile remaining uses against explicit user authorization and the host's private invocation history. If a send or remaining count is uncertain, pause that restricted use until resolved.

## Policy-only or fixed assignments

**Short path for fixed assignments:** When the caller already specifies the CLI, provider/profile, model and tier (or an explicit preset, `hc template` or reused session), read Policies and the matched Presets binding notes (plus actual template settings when using `hc template`) and always follow any `Knowledge` references cited by matched Presets. Skip Inventory and candidate ranking. Verify tier, tool, extension, plugin, agent and isolation constraints before sending — stop on `null`, unverified or provisional tiers. Return the effective choice, applicable limits, approval status and unresolved conditions, and stop selection here.

## Select missing fields

When fields are open, match **known capability needs only** (workspace edits and commands, OS read-only sandbox, multimodal/rendering, named agent/plugin, cross-family independence, multi-turn continuity, cost/latency). Do not inspect target internals to select a CLI, model or tier configuration. Use [selection](references/selection.md) for team precedence, field overrides and recommendations, then apply the policies above. Return one recommendation per task with configuration, rationale, limits, approval needs and pending verification. Include alternatives for substantive tradeoffs. The lead passes the effective choice and applicable constraints to `hc-baton`.
