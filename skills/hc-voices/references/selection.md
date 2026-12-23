# Resolve a team or execution choice

Use the [entry's policy rules](../SKILL.md#apply-resource-policies-first) throughout, including fixed assignments and fallbacks. A harness supplies tools and isolation. A Voice combines a harness, model, tier and tools. A team maps roles to reusable Voices.

## Resolve bindings

- An explicit team wins. Treat the old Role / Family / CLI Harness / Default Binding table as `legacy` (R1 Planner, R2 Gatekeeper, R3 Worker, R4 Arbitrator). Clarify a collision with a new team named `legacy`.
- Otherwise use the Teams `default`, then the old table if present, then direct selection. Other named teams require selection.
- Even a partial `default` wins. Fill gaps from explicit choices and the active roster. Import an old binding only when requested or referenced, e.g. `legacy/R3`. Keep fallbacks and notes scoped to the binding. Distinguish review from repair and scouting from implementation.

## Resolve one role at a time

1. Preserve the caller's fixed fields and required capabilities, including OS isolation, plugins, cost ceilings and family independence. A family leaves the exact model ID open.
2. Fill gaps from the explicitly selected Voice, then the team's matching role and preset. A one-time override affects only the requested field and dispatch. Preserve other roles when changing one role.
3. Use Inventory for feasibility, Preferences for ranking and Knowledge for relevant observations. Consult [harness traits](harness-traits.md) and [model cards](model-cards.md) as needed. Prefer local evidence. With sparse or stale data mark provisional candidates and pending checks. With no roster suggest a family and flag unknown IDs, tiers and prices. Never borrow private bindings from another profile or example. For a low-cost prompt planner, weigh reading ability, cost and context.
4. Inspect effective `hc templates` settings before use. Recheck provider, model ID, tier, tools, template defaults and applicable policies together. Surface conflicts with pins and limits, give feasible alternatives and ask only about decisions outside delegated authority.
