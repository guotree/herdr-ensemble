# Personal voices

Copy the sections you use to `~/.config/herdr-ensemble/voices.local.md`. Keep private account details local and credentials in the CLI's credential store. Replace placeholders with locally verified values. An inventory alone is a valid start.

## Inventory

| CLI | Provider | Model ID | Family | Available tiers | Tools and conditions | Pricing |
| --- | --- | --- | --- | --- | --- | --- |
| pi | <provider> | <id> | <family> | <supported tiers> | file reading | <subscription or usage> |
| codex | <provider> | <slug> | <family> | <supported tiers> | <sandbox tested> | <terms> |

## Policies

Define hard limits here. Replace or remove the example rows. Each rule applies to every matching route, including aliases, direct requests, templates and fallbacks.

| Resource | Usage | Approval | Scope |
| --- | --- | --- | --- |
| <CLI> / <model family> | Exceptional | Required | Per invocation |
| <model ID> on any CLI | Prohibited | — | All tasks |
| <CLI> / <provider> | Normal | None | Within the agreed task |

Prefer eligible alternatives to exceptional resources. Exclude prohibited choices. A normal row leaves other applicable restrictions in force. Specify any hard budget, isolation or routing requirements below the table. A single-use approval covers one dispatch to one worker. A retry or follow-up needs fresh consent unless the user explicitly approved a broader scope. Track consent in the active conversation.

## Preferences

- Prefer <subscription or latency goal> for scouting. Aim for <target cost> on review.
- Choose <quality or speed> when several candidates qualify.

## Knowledge

| Date and environment | Configuration | Observation | Brief guidance |
| --- | --- | --- | --- |
| <date, CLI version> | <ID and tier> | <observed behavior> | <useful instruction> |

## Voices

| Name | Configuration or native template | Tools and conditions | Verification |
| --- | --- | --- | --- |
| scout | pi / <provider> / <id> / <tier> | read tools only | <date, version, task evidence> |
| reviewer | hc template <name> | <verified isolation> | <date, active model and tier, evidence> |

Use a native template reference for startup settings it already owns. Record conditions and validation here. Mark untested presets as provisional.

## Teams

| Team | Role | Default Voice | Optional fallback or notes |
| --- | --- | --- | --- |
| default | Researcher | scout | <budget> |
| default | Prompt planner | scout | drafts prompts for lead review |
| default | Reviewer | reviewer | <constraints> |

An existing R1 Planner, R2 Gatekeeper, R3 Worker and R4 Arbitrator table is the `legacy` team. Keep it in place with its notes and alternate tiers. It serves as the default until you define `default` here. Avoid reusing the name `legacy` for a new team.

An explicit team selection wins. Even a partial `default` uses the active inventory, preferences and knowledge for gaps. To reuse the old Worker, add a row with team `default`, role `Worker` and binding `legacy/R3`. A one-run reassignment belongs in the request.
