# Model family notes

Use these qualitative starting points when local observations are sparse. Prefer evidence for the specific version, task, tools and tier. Check availability, cost and supported levels per provider. Keep provider IDs and personal experience in the private roster.

| Family | Tasks to consider | Risk to check | Assignment guidance |
| --- | --- | --- | --- |
| Gemini | Architecture, decomposition, multimodal or long-context synthesis | Over-planning a small change | Ask for the smallest useful output and a check for each assumption. |
| GPT | Spec review, debugging and edit-test iterations | Following a faulty premise literally or stalling on ambiguity | Link the actual files, ask for counterexamples and define acceptance. |
| DeepSeek | Broad scouting, mechanical changes, focused tests and implementation against a settled interface | Extending scope or guessing missing decisions | State exact boundaries, provide examples and ask for open questions. |
| Claude | Comparing competing plans, contract review and conflict analysis | Unrequested stylistic changes or disproportionate cost | Specify the decision criteria, ask for blocking issues separately from notes and supply independent evidence. |

Start from known task requirements using a lower supported tier when local evidence permits. Escalate to a deeper tier only on runtime evidence of ambiguity or shortfall after rechecking policies and authorization. Weigh available quota and observed gains. Match independence requirements from the caller even when a familiar preset is convenient.

Record model behavior separately from harness behavior. A missing tier, an unexpected active model, or a failed Git write calls for a configuration or access check before drawing conclusions about reasoning quality.
