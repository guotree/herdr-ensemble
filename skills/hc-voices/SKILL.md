---
name: hc-voices
description: Check personal resource policies for hc delegation or recommend a CLI, model and tier. Use for fixed assignments, teams, presets, temporary overrides, planning or approval checks before dispatch.
compatibility: Standalone; reads ~/.config/herdr-ensemble/voices.local.md.
---

# Choose an execution configuration

The lead owns permissions, scope, sequence, review and delivery. Selection alone grants no permission.

## Inputs

Read only the sections needed from `~/.config/herdr-ensemble/voices.local.md` if present. Prefer the host's native file-reading tool (e.g. `read_file`) with an expanded absolute path instead of invoking a shell/PowerShell command, and reuse verified global `Policies` within the session (refreshing only on config changes or recovery). That file and verified local environment checks are the sole source of resources, presets and policies; this skill carries no built-in model presets or stereotypes. Use only Policies, Inventory, Presets and Knowledge as defined in the [local template](templates/voices.local.example.md). Any subset is valid. Keep the roster private and user-maintained. Never persist approvals, overrides, probes or ratings during selection.

## Apply resource policies first

- Check Policies and any explicit limits in matched Presets binding notes, even for a pinned model. Apply global rules across presets and teams, and binding-specific rules within their scope. Missing optional sections require no setup. For preset or team binding resolution use [selection](references/selection.md#resolve-bindings). Pause affected dispatch if a required policy cannot be verified or a conflict remains unresolved.
- Match all applicable limits to the effective CLI, provider, model family, ID, tier and tools. Resolve aliases, template defaults, profile settings, fallbacks and reused sessions. Inspect actual template settings before use. Apply every matching restriction together, including when a Normal row also matches. Any prohibition excludes the choice. All other limits and approval requirements must be satisfied. A preference or override cannot relax a hard limit. Prefer eligible alternatives for exceptional resources when the user allows substitution.
- Report required approval and its scope. Only explicit user authorization covering this use satisfies it; presets, roles, model choices or prior unrelated consent grant none. Single-use approval covers one task send for one worker ([consent and provenance](references/selection.md#consent-accounting-and-provenance)). Recheck scope on retries, escalations (prior approval does **not** carry over), further turns, policy/route changes and recovery.
- Reuse global rules in a batch; resolve each binding's limits and remaining consent per worker. Keep private bindings, approvals and provenance out of shared records; record host-private family provenance before removing disposable terminals. If delivery or remaining count is uncertain after interruption, pause that restricted use.

## Policy-only or fixed assignments

**Short path for fixed assignments:** When the caller specifies the CLI, provider/profile, model and tier (or an explicit preset, `hc templates` entry or reused session), check `Policies` (a concise copy of hard `Policies` inlined in host-private user instructions satisfies this without a disk read when no `Inventory`/`Presets`/`Knowledge` lookup is needed), matched Presets notes (plus actual `hc templates` settings) and cited `Knowledge` entries; skip Inventory and ranking. Verify tier, tool, extension, plugin, agent and isolation constraints before sending — stop on `null`, unverified or provisional tiers. Return the effective choice, limits, approval status and unresolved conditions, and stop here.

## Select missing fields

When fields are open, match **known capability needs only** (workspace edits and commands, OS read-only sandbox, multimodal/rendering, named agent/plugin, cross-family independence, multi-turn continuity, cost/latency). Do not inspect target internals to select a CLI, model or tier configuration. Use [selection](references/selection.md) for team precedence, field overrides and recommendations, then apply the policies above. Return one recommendation per task with configuration, rationale, limits, approval needs and pending verification. Include alternatives for substantive tradeoffs. The lead passes the effective choice and applicable constraints to `hc-baton`.
