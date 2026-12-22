---
name: hc-voices
description: Recommend a CLI, model and reasoning tier for a task or team using personal resources, model traits, presets and preferences. Use for standalone selection, lightweight planning, custom roles or one-time overrides before delegation.
---

# Choose an execution configuration

Answer a selection request directly. For execution, pass the selected configuration and constraints to `hc-baton` for launch and verification. The caller owns task boundaries, writing rights, sequence, independent review requirements and delivery. A selection grants no permissions.

## Inputs

- A **harness** supplies tools and isolation. A **model** has a specific ID and supported tiers. A named **Voice** combines a harness, model, tier and tools. A **role** describes the job. A **team** supplies default role-to-Voice bindings. The same Voice can scout files and draft a plan.
- Read the relevant sections of `~/.config/herdr-ensemble/voices.local.md` if present (Windows PowerShell: `Join-Path $env:USERPROFILE '.config/herdr-ensemble/voices.local.md'`). Treat personal data as private. In L1 the user maintains this file. Never persist a temporary override, probe result or rating during selection.
- The [optional local template](templates/voices.local.example.md) supports any subset of Inventory, Preferences, Knowledge, Voices and Teams. Use available sections independently. Missing sections require no setup.

## Select one team

- An explicit team wins. Treat the old Role / Family / CLI Harness / Default Binding table as `legacy` (R1 Planner, R2 Gatekeeper, R3 Worker, R4 Arbitrator). If a new team is also named `legacy`, clarify an ambiguous selection.
- Without a team request, use the Teams section's `default` if defined, otherwise the old table if present. With neither, select directly from available resources. Other named teams require selection.
- A partial `default` still takes precedence. Resolve missing roles and fields from explicit choices and the active roster's inventory, preferences and knowledge. Import an old binding only when requested or explicitly referenced, e.g. `legacy/R3`. Keep fallback tiers, mode-specific choices and notes scoped to the selected binding. Match review vs repair and scouting vs implementation. Apply global guardrails across teams.

## Resolve one role at a time

1. Fix the user's explicit fields and required capabilities first. A model family leaves the exact ID open. Record requirements such as OS read-only, plugins, cost ceilings or a family different from the author. Carry over the caller's assignments.
2. Fill gaps from an explicitly selected Voice, then the requested or default team's matching role and preset. A current override affects only that field and that dispatch. Recheck compatibility of dependent fields such as provider, model ID, tier, tools and template defaults after an override.
3. Use Inventory to find feasible combinations. Apply Preferences for cost, speed, quota and quality, and relevant Knowledge for observed behavior. Consult [harness traits](references/harness-traits.md) and [model cards](references/model-cards.md) as needed. Prefer applicable local evidence. If the roster is absent, stale or incomplete, identify provisional candidates and what needs verification. Use only the active roster. Never carry over private IDs, overrides or availability from another profile or example. With no roster, suggest a family and mark unknown IDs, tiers and prices for verification.
4. A native `hc templates` reference can supply launch settings. Check its effective model, tools and overrides before use. If it conflicts with a pinned field, choose a compatible launch within the user's discretion or explain the conflict. Never silently replace pinned choices.
5. If no combination satisfies the requirements, identify the incompatible fields and feasible changes. Ask for a decision only when a necessary tradeoff lies outside delegated authority. Mark unresolved requirements explicitly.

## Return

Give one recommendation per task with CLI, provider if relevant, model ID or family, tier, tool restrictions, short rationale and any verification still needed. Include alternatives for substantive tradeoffs or conflicts. For a delegated run, compare the actual configuration with the selection through `hc-baton`. Keep private bindings local.

Example: “Use my usual team, but use family X for implementation today.” Keep the team's other roles, constrain the worker to X, then resolve a compatible harness and supported tier. For “find a cheap planner to draft prompts,” select by reading ability, cost and context needs. The lead reviews the returned prompts and chooses what to dispatch.
