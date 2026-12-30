---
name: hc-voices
description: Check hc resource policies and consent for fixed assignments, teams and overrides or recommend a CLI, model and tier.
---

# Choose an execution configuration

The lead owns scope, permissions, sequence, review and delivery. Selection grants no permission. `hc-baton` verifies delivery, CLI state and draft recovery.

## Inputs

Read needed sections of `~/.config/herdr-ensemble/voices.local.md` if present. Prefer native file reads with an expanded absolute path or use an authorized read-only equivalent. Use only this private roster and verified local facts. Any subset of Policies, Inventory, Presets and Knowledge in the [example](templates/voices.local.example.md) is valid. Never write approvals, overrides, probes or ratings into the roster.

## Apply resource policies first

- Even for pins, check global Policies and explicit limits in applicable Presets notes. Reuse verified policies across a batch. Refresh on change or recovery. Missing optional sections need no setup. Pause affected dispatch on conflicts or unverifiable policy.
- Match effective CLI, provider, family, model ID, tier and tools. Resolve aliases, profiles, fallbacks and reused sessions. Inspect actual `hc templates` settings before use. Apply all matching restrictions together, including Normal rows. Exclude prohibited choices. Preserve pins and prefer eligible alternatives where allowed. Preferences and overrides cannot relax limits.
- Report required approval and scope. When approval is required, only explicit user consent covering this use counts. Single-use approval covers one task send for one worker. Empty boot consumes none. Reserve before sending, settle once on `confirmed`, release only on proven `not_delivered` for that action. Hold `unconfirmed` across recovery. Never release on generic exit 1 alone.
- Recheck scope and remaining consent per worker on follow-ups, retries, fallback, escalation, route changes and recovery. A replacement needs a new `A` and its own coverage. Honor explicit preauthorization covering that replacement. Never transfer a spent approval. Keep bindings, approvals and provenance private. Save family provenance before terminal removal.
- For uncertain delivery, settlement or remaining scope, reconcile host-private history using [consent rules](references/selection.md#consent-accounting-and-provenance) even for fixed choices. Pause restricted use while unresolved.

## Fixed assignments and joint checks

For a fully pinned CLI/provider/model/tier or resolved preset, template or session, check Policies, matched Presets notes, their cited Knowledge and effective settings. Inlined private hard Policies suffice when no other lookup is needed. Skip Inventory and ranking. Verify tier, tools, extensions, plugins, agent and isolation before sending. Stop on null, provisional or unverified tiers. Return choice, limits, approval status and unresolved conditions.

## Select missing fields

For open fields, unresolved or ambiguous team/preset bindings or escalation use [selection](references/selection.md). Match known needs only (edits, commands, OS read-only isolation, multimodal input, plugins, family independence, continuity, cost and latency). Leave target investigation to the worker. Return configuration, rationale, limits, approvals, pending checks and meaningful alternatives. Pass choice and applicable constraints to `hc-baton`.
