---
name: hc-voices
description: Check personal resource policies for hc delegation or recommend a CLI, model and tier. Use for fixed assignments, teams, presets, temporary overrides, planning or approval checks before dispatch.
---

# Choose an execution configuration

The lead owns permissions, scope, sequence, review and delivery. Selection alone grants no permission.

## Inputs

Read the relevant parts of `~/.config/herdr-ensemble/voices.local.md` if present (PowerShell: `Join-Path $env:USERPROFILE '.config/herdr-ensemble/voices.local.md'`). The [local template](templates/voices.local.example.md) supports any subset of Inventory, Policies, Preferences, Knowledge, Voices and Teams. Keep the roster private and user-maintained. Never persist approvals, overrides, probes or ratings during selection.

## Apply resource policies first

- Check Policies and any explicit limits in older Preferences or binding notes, even for a pinned model. Apply global rules across teams and binding-specific ones within their scope. Missing optional sections require no setup. For team or Voice binding resolution use [selection](references/selection.md#resolve-bindings). Flag an inaccessible expected policy or unresolved conflict before the affected dispatch.
- Match all applicable limits to the effective CLI, provider, model family, ID, tier and tools. Resolve aliases, template defaults, profile settings, fallbacks and reused sessions. Inspect actual template settings before use. A narrower preference or override cannot relax a hard limit. Exclude prohibited choices. Prefer eligible alternatives for exceptional resources when the user allows substitution.
- Report required approval and its scope. Only explicit user authorization covering this use satisfies it. A preset, role, model choice or prior unrelated consent grants none. The lead obtains approval before dispatch, tracks remaining uses across parallel work and rechecks scope for retries and further turns. Re-evaluate after a policy, profile, route or scope change and on recovery.
- Reuse current global rules in a batch. Resolve each applicable binding's limits and remaining consent per worker. Preserve fixed assignments and pass applicable constraints to the lead. Keep private bindings and approvals out of shared briefs.

## Policy-only or fixed assignments

For policy checks or fixed dispatches, once the effective choice, applicable bindings, required capabilities and policy scope are resolved, return the choice, limits, approval status and unresolved conditions. Stop selection here. Consult further guidance for unresolved bindings, fields or capabilities and for requested recommendations.

## Select missing fields

Use [selection](references/selection.md) for team precedence, field overrides, compatibility and recommendations. Apply the policies above to the resolved choice. Return one recommendation per task with configuration, rationale, limits, approval needs and pending verification. Include alternatives for substantive tradeoffs. The lead passes the effective choice and applicable constraints to `hc-baton`.
