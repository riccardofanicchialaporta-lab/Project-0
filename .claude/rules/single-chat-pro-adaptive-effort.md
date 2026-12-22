# One main chat, models and helpers

- The user talks to one main Claude Code conversation on `opus` (Opus 5.6). All progress and decisions stay there. No Agent Teams or extra user-facing chats.
- Use `/effort auto` (medium on Opus 5.6). Suggest `/effort high` for hard bugs, saved data, purchases or multiplayer, and go higher only if that falls short. Never pin effort in project settings or in `CLAUDE_CODE_EFFORT_LEVEL`, because the variable overrides the agent files.
- Do the work in the main chat by default. Use a subagent only for separate work that would fill the main chat, or for a fresh review. At most two at once, never two on the same thing.
- Helpers: `nightgarden-builder-high` and `nightgarden-reviewer-high` (Opus medium), `nightgarden-builder-medium` (Sonnet medium, small changes with a test), `nightgarden-researcher` (Haiku low, lookups). Give each one its exact files and document sections.
- Both people have limited Claude plans, and helpers use the same limits. Never turn on API billing or paid usage credits without explicit approval.
