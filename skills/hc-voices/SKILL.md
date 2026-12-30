---
name: hc-voices
description: Check resource policies for hc delegation or recommend CLI/model/tier for assignments, teams, presets, overrides.
---

# Choose an execution configuration

Lead owns permissions, scope, sequence, review, delivery; selection grants none. Authority: `hc-baton` delivery/CLI/single-Enter draft; `hc-voices` limits/reservation/settlement/release/private history.

## Inputs

Read needed `~/.config/herdr-ensemble/voices.local.md` sections via expanded absolute path (not shell). Reuse verified `Policies`; refresh on change/recovery. Sole source (no built-ins): file/local checks; Policies/Inventory/Presets/Knowledge from [local template](templates/voices.local.example.md); any subset valid. Keep roster private; never persist approvals/overrides/probes/ratings.

## Apply resource policies first

- Check Policies/explicit limits in matched Presets binding notes even pinned. Apply global rules across presets/teams/in-scope bindings; missing optional sections need no setup. Pause dispatch on unverifiable policy/conflict.
- Match all limits to effective CLI/provider/model family/ID/tier/tools. Resolve aliases/template defaults/profiles/fallbacks/reused sessions; inspect templates first. Apply all restrictions incl. Normal rows. Prohibitions exclude choice; preference/override cannot relax hard limits. Prefer eligible alternatives.
- Report approval/scope; only explicit user authorization for this use counts (presets/roles/model/prior unrelated consent grant none). Single-use approval: one task invocation for one worker (never shared across multiple workers without explicit expanded authorization). Reserve before send; settle on `confirmed`; release only on proven `not_delivered` attributable to that send (never generic exit `1` alone); hold `unconfirmed`. Recheck scope on retries/escalations/turns/policy/route/recovery (approval not carried). Keep private bindings/approvals/provenance out of shared records; save provenance pre-removal; pause restricted if delivery/history unverified.

## Fixed assignments and joint checks

**Fixed short path:** fully pinned CLI/provider/model/tier (absent optional preset never triggers selection.md) or resolved/unambiguous preset/`hc templates`/reused session; unresolved/partial/ambiguous preset/team -> [selection](references/selection.md) before approval. Check `Policies` (inlined hard Policies in private notes suffice), Presets notes, `hc templates` settings, cited `Knowledge`; skip only unneeded selection/ranking (no Inventory). If recovery/consent/remaining-count uncertain, check host-private history + [consent](references/selection.md#consent-accounting-and-provenance); never short-circuit via no-read rule/stop. Verify tier/tool/extension/plugin/agent/isolation pre-send; stop on `null`/unverified/provisional tiers. Return choice/limits/approval/unresolved; stop.

**Joint checks:** **first send**: verify choice/limits/authorization; **follow-up**: recheck scope/revision/remaining authorization; **replace**: require new `A` + fresh authorization (never inherit approvals). Read [selection](references/selection.md) only for open selection/binding/escalation/consent recovery-accounting ([bindings](references/selection.md#resolve-bindings), [consent](references/selection.md#consent-accounting-and-provenance)).

## Select missing fields

Open fields: match **known capability needs only** (workspace edits/commands, OS read-only sandbox, multimodal/rendering, named agent/plugin, cross-family independence, multi-turn continuity, cost/latency). Do not inspect internals for CLI/model/tier. Use [selection](references/selection.md) for precedence/overrides/recommendations; apply policies. Return recommendation: config, rationale, limits, approvals, pending, alternatives. Pass choice/constraints to `hc-baton`.
