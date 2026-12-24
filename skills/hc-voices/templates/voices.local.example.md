# Personal voices

Copy the sections you use to `~/.config/herdr-ensemble/voices.local.md`. Keep private account details local and credentials in the CLI's credential store. Replace placeholders with locally verified values. Use any subset of the four sections below.

**Enable fixed-assignment policy checks.** Add the host instruction from the README's Personal delegation rules to each lead host so it checks these policies before every hc delegation, including pinned models.

## Policies

Define hard limits here. Replace or remove the example rows. Rules apply to every matching route, including aliases, presets, native templates, direct requests and fallbacks.

| Resource | Usage | Approval | Scope |
| --- | --- | --- | --- |
| <CLI> / <model family> | Exceptional | Required | Per invocation |
| <model ID> on any CLI | Prohibited | — | All tasks |
| <CLI> / <provider> | Normal | None | Within the agreed task |

Apply all matching restrictions together. A Normal row leaves other matching limits in force. Any prohibition excludes the choice, and all required approvals must be satisfied. A single-use approval covers one invocation for one worker. Add personal hard budget, isolation or routing rules below the table.

## Inventory

| CLI | Provider | Model ID | Family | Available tiers | Conditions and pricing |
| --- | --- | --- | --- | --- | --- |
| pi | <provider> | <id> | <family> | <supported tiers> | file reading; <subscription or usage> |
| codex | <provider> | <slug> | <family> | <supported tiers> | <sandbox tested>; <terms> |

Optional ranking preferences (soft defaults when several eligible choices qualify):

- Prefer <subscription or latency goal> for scouting; aim for <target cost> on review.
- Choose <quality or speed> when several candidates qualify.

## Presets

Map reusable roles or aliases directly to a verified configuration or `hc template <name>`. Add a `Team` column (or `team/role` prefix) only if you maintain multiple teams.

| Preset | Configuration or native template | Tools and conditions | Fallback or notes |
| --- | --- | --- | --- |
| scout | pi / <provider> / <id> / <tier> | read tools only | low-cost lookup or prompt drafting |
| reviewer | hc template <name> | <verified isolation> | <fallback preset or constraints> |

## Knowledge

Record local verification evidence, version quirks and dispatch guidance here.

| Date and environment | Configuration | Observation | Dispatch guidance |
| --- | --- | --- | --- |
| <date, CLI version> | <ID and tier> | <observed behavior> | <useful instruction or flags> |
