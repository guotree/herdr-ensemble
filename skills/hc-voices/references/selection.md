# Resolve a preset or execution choice

Use the [entry's policy rules](../SKILL.md#apply-resource-policies-first) throughout, including fixed assignments, fallbacks and escalations. A harness supplies tools and isolation. A preset maps a role or alias directly to a harness, model, tier and tool conditions (or a native template from `hc templates`).

For fully fixed assignments follow the entry's fast path; jump to [consent accounting and provenance](#consent-accounting-and-provenance) when settlement or remaining authorization is uncertain.

## Resolve bindings

- In `Presets`, rows without a `Team` column (or prefix) belong to `default`.
- Honor an explicit preset or team. Without an explicit choice, use `default` if present. Otherwise select directly. Other named teams require explicit selection. Flag missing or ambiguous explicit bindings.
- Even a partial selected team or default wins. Fill gaps using caller choices, `Inventory` and `Knowledge`. Keep notes and fallbacks scoped to their preset. Distinguish review from repair and scouting from implementation.

## Resolve one role at a time

1. Preserve the caller's fixed fields and **known required capabilities** (OS isolation, edits/commands, multimodal/rendering, plugins, cost ceilings, family independence). Do not inspect target internals to select a CLI, model or tier configuration. A family leaves the exact model ID open.
2. Fill gaps from the selected preset or matching role in the chosen team, including its fallback notes when needed. A one-time override affects only the requested field and dispatch. Preserve other roles when changing one role.
3. Source all resources, capability evidence, ranking preferences and presets from `voices.local.md` (`Inventory`, `Presets`, `Knowledge`) and the active environment (consult `hc-baton` when installed for CLI flags and sandbox verification); match risk/complexity from the prompt and known scope without pre-reading target internals (fast low-cost options for routine edits, stronger accuracy for subtle multi-file logic, verified sandbox behavior). Treat an unavailable mandatory capability as a selection conflict. For remote `--on <machine>` dispatch, verify model availability on the target machine rather than extrapolating local `Inventory` IDs, while still enforcing all matching `Policies`. With sparse, stale or missing `voices.local.md`, inspect installed local CLIs or ask the user instead of assuming built-in presets or inventing IDs, tiers or prices; flag every provisional or unverified field. Never borrow private bindings from another profile or example. Start at a lower supported tier when local evidence permits, escalate only on runtime evidence after rechecking policies and authorization, and record model behavior separately from harness or configuration issues.
4. Inspect effective `hc templates` settings before use. Recheck provider, model ID, tier, tools, template defaults and applicable policies together. Surface conflicts with pins and limits, give feasible alternatives and ask only about decisions outside delegated authority.
5. On **escalation** (upgrading tier, model or CLI after runtime failure or a newly discovered capability gap), preserve any user pins not released for replacement and re-evaluate all policies for the new configuration. Verify authorization specifically covering the upgrade before dispatch.

## Consent accounting and provenance

- **Reconciliation and retries:** Reconcile uncertain delivery or remaining scope through `hc-baton` (or host rules). Reuse a reservation only on `hc-baton`'s verified draft-submit continuation; recheck scope and reserve anew for each retry. Pause restricted use while delivery or remaining count is uncertain.
- **Host-private provenance:** Store model-family provenance outside shared `.hc/` (host-private session state or local private ledger), keyed by accepted deliverable/report entry or terminal review ID (including terminal-only replies). If lost on recovery and independence cannot be verified, pause the affected review or arbitration instead of assuming independence.
