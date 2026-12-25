# Personal voices

Copy the sections you use to `~/.config/herdr-ensemble/voices.local.md` (keeping it outside the skill directory protects it from skill upgrades). Prefer the host's native file-reading tool with an expanded absolute path; optionally inline a concise summary of hard `Policies` in your host-private user instructions for zero-read fixed assignments. Keep private account details local and credentials in the CLI's credential store. Replace placeholders with locally verified values. Use any subset of the four sections below.

**Enable fixed-assignment policy checks.** Add the instruction below to each lead host's user instructions so it checks these policies before every hc delegation, including pinned models:

> Before delegating through hc, use hc-voices to check local policies even for a named model, team, template or existing session (if unavailable, read `Policies` and applicable `Presets` notes in `~/.config/herdr-ensemble/voices.local.md`). Apply all matching limits, pause if unverifiable, resolve effective CLI/provider/model/tier/tools and obtain required consent. Single-use approval covers one task send for one worker; track remaining consent per worker, recheck on retries/fallbacks/escalations/follow-ups, reconcile remaining uses against explicit consent and private history after changes or recovery, pause restricted use if delivery or remaining count is uncertain, and keep private bindings and approvals on the host.

## Policies

Define hard limits here. Replace or remove the example rows. Rules apply to every matching route, including aliases, presets, native templates, direct requests and fallbacks.

| Resource | Usage | Approval | Scope |
| --- | --- | --- | --- |
| <CLI> / <model family> | Exceptional | Required | Per invocation |
| <model ID> on any CLI | Prohibited | — | All tasks |
| <CLI> / <provider> | Normal | None | Within the agreed task |

Policy intersection and approval scopes are enforced by `hc-voices`; add personal hard budget, isolation or routing rules below the table.

## Inventory

| CLI | Provider | Model ID | Family | Available tiers | Conditions and pricing |
| --- | --- | --- | --- | --- | --- |
| pi | <provider> | <id> | <family> | <supported tiers> | file reading; <subscription or usage> |
| codex | <provider> | <slug> | <family> | <supported tiers> | <sandbox tested>; <terms> |

Optional ranking preferences (soft defaults when several eligible choices qualify):

- Prefer <subscription or latency goal> for scouting; aim for <target cost> on review.
- Choose <quality or speed> when several candidates qualify.

## Presets

Map reusable roles or aliases directly to a verified configuration or a native template from `hc templates`. Add a `Team` column (or `team/role` prefix) only if you maintain multiple teams.

| Preset | Configuration or native template | Tools and conditions | Fallback or notes |
| --- | --- | --- | --- |
| scout | pi / <provider> / <id> / <tier> | read tools only | low-cost lookup or prompt drafting |
| reviewer | `hc templates`: <name> | <verified isolation> | <fallback preset or constraints> |

## Knowledge

Record local verification evidence, version quirks and dispatch guidance here.

| Date and environment | Configuration | Observation | Dispatch guidance |
| --- | --- | --- | --- |
| <date, CLI version> | <ID and tier> | <observed behavior> | <useful instruction or flags> |
