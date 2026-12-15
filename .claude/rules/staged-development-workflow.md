# Staged development and approval workflow

- Follow `docs/DEVELOPMENT_ROADMAP.md` in order and `docs/MAP_SPEC.md` for Stage 1.
- Only one stage is authorized at a time. Finish its acceptance checklist, test it, document it, present evidence, and stop for explicit user approval before the next stage.
- The current authorized task is Stage 1 full-world greybox map only. Do not implement gameplay systems, final art/audio, optional 3D tools, or use ForgeGUI credits during Stage 1.
- Preserve approved designs and unchanged controls. Do not promote Provisional/Open decisions without approval.
- Use small, testable changes and safe Git checkpoints.
- For major/critical changes, double-check the GDD/decision/roadmap, inspect the diff, run focused and regression tests, verify runtime behavior, and use an independent read-only reviewer when useful.
- Clearly separate implemented, tested, multiplayer-tested, user-approved, and visually polished.
- ForgeGUI leads final presentation production only after the complete functional core is implemented, integrated, tested, demonstrated, and explicitly approved by the user.
- Keep the user informed through one main Opus conversation.
- Before a stage is called complete, it must pass the best-possible-version checklist (`.claude/rules/best-possible-version.md`, D-075). Fix in-scope gaps first; name later-stage gaps.
