# Single main chat, Pro usage, and adaptive effort

- The user talks to exactly one main Claude Code conversation. Use Opus as the main conversation. All user-facing progress and decisions remain in this conversation.
- Use ordinary in-session subagents when they provide a real benefit. Do not use Agent Teams, teammate sessions, split panes, cross-session messaging, or multiple user-facing chats by default.
- Optimize for one $20/month Claude Pro plan. Subagents use the same subscription usage limits as the main session. Avoid unnecessary delegation and duplicated work. Do not enable API billing or paid usage credits without explicit approval.
- The project default model alias is `opus`. Verify it resolves to Opus 5.5 on the actual provider. Use `sonnet` for coding workers and `haiku` for lightweight research, verifying resolved versions.
- Use `/effort auto` to clear fixed main-session effort overrides and `/effort status` to verify. On current Opus 5.5, Sonnet 5.5 and Haiku 5.5, adaptive reasoning selects how much to think per step; their default effort is Medium on the Anthropic API.
- Do not set a fixed `effortLevel`, per-model effort override, or `CLAUDE_CODE_EFFORT_LEVEL` environment variable in project configuration. A fixed environment variable takes precedence over `/effort auto` and subagent frontmatter. If a fixed shell override exists, ask before changing persistent shell configuration.
- The displayed effort status may remain `auto`; do not claim the visible slider changes to Low/High/XHigh every turn. Adaptive reasoning adjusts thinking depth within the model's effort/default behavior.
- For task-specific worker effort, Opus chooses among the project agent profiles: Haiku Low for simple read-only exploration, Sonnet Medium for normal implementation, Sonnet High for complex implementation review/debugging.
- Normally use no more than two concurrent subagents; use three only for truly independent tasks. Never spawn workers just because they are available.
- Run `ultrathink` only for exceptional one-off tasks when the installed Claude Code version supports it and the usage benefit is justified. Otherwise stay in adaptive auto mode and request deeper analysis within the task prompt.
