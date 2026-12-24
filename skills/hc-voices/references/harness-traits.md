# Choose a harness by required capability

Check the actual environment and enabled tools based on known task needs. A model family alone says little about file access. For execution consult `hc-baton` for CLI syntax and verification.

| Harness | Useful when | Check before selection |
| --- | --- | --- |
| codex | A review needs an OS-enforced read-only sandbox, or edits must stay inside a workspace. | Confirm the active sandbox. Git metadata for a linked worktree can fall outside the writable roots. |
| pi | A small reading task, prompt draft or focused change benefits from a short startup and an explicit built-in tool list. | Inspect enabled extensions. Restricting built-in tools alone provides a narrower guarantee than OS isolation. |
| opencode mini | A named agent, plugin or configured service is needed. | Verify the agent's permissions, variant and ability to handle interactive questions. A separate server isolates server state. Filesystem access depends on the active policy. |
| agy | The account offers the requested model or multimodal capability. | Check the active model and tier. Plan mode can allow writes. Tool denials need separate checks for shell commands. |

For a strict read-only assignment use a verified sandbox that enforces it and return the result in the terminal. The lead records the reply for resumable work. For a plugin requirement, confirm availability on the chosen profile. An unavailable mandatory capability is a selection conflict. For an independent review apply the caller's family and fresh-context constraints separately.
