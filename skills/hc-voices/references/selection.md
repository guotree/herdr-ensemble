# Resolve a preset or execution choice

Use the [entry's policy rules](../SKILL.md#apply-resource-policies-first) throughout, including fixed assignments, fallbacks and escalations. A harness supplies tools and isolation. A preset maps a role or alias directly to a harness, model, tier and tool conditions (or an `hc template`).

For a fully fixed assignment, stop after verifying Policies and matched Presets notes (plus actual `hc template` settings if used); skip Inventory, Knowledge and candidate cards.

## Resolve bindings

- In `Presets`, rows without a `Team` column (or prefix) belong to `default`.
- Honor an explicit preset or team. Without an explicit choice, use `default` if present. Otherwise select directly. Other named teams require explicit selection. Flag missing or ambiguous explicit bindings.
- Even a partial selected team or default wins. Fill gaps using caller choices, `Inventory` and `Knowledge`. Keep notes and fallbacks scoped to their preset. Distinguish review from repair and scouting from implementation.

## Resolve one role at a time

1. Preserve the caller's fixed fields and **known required capabilities** (OS isolation, edits/commands, multimodal/rendering, plugins, cost ceilings, family independence). Do not inspect target internals to select a CLI, model or tier configuration. A family leaves the exact model ID open.
2. Fill gaps from the selected preset or matching role in the chosen team, including its fallback notes when needed. A one-time override affects only the requested field and dispatch. Preserve other roles when changing one role.
3. Use `Inventory` for feasibility and soft ranking preferences, and `Knowledge` for verified local evidence and dispatch guidance. Consult [harness traits](harness-traits.md) and [model cards](model-cards.md) as needed. Prefer local evidence. With sparse or stale data mark provisional candidates and pending checks. With no roster suggest a family and flag unknown IDs, tiers and prices. Never borrow private bindings from another profile or example. For a low-cost prompt planner, weigh reading ability, cost and context.
4. Inspect effective `hc templates` settings before use. Recheck provider, model ID, tier, tools, template defaults and applicable policies together. Surface conflicts with pins and limits, give feasible alternatives and ask only about decisions outside delegated authority.
5. On **escalation** (upgrading tier, model or CLI after runtime failure or a newly discovered capability gap), preserve any user pins not released for replacement, re-evaluate all policies against the new configuration and obtain fresh consent before dispatch.
