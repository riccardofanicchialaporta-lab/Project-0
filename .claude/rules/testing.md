# Testing and critical-change verification

Never report code or a system as working merely because it was written. Report only tests actually run and their real outcomes.

For every meaningful implementation change:
1. Identify acceptance criteria and unchanged behavior before editing.
2. Add/update appropriate tests where a test harness exists. Do not weaken or remove tests just to get a pass.
3. Run focused tests for the changed component.
4. Run adjacent integration/regression tests.
5. Inspect actual diffs and confirm only intended files/behaviors changed.
6. Verify behavior in the Roblox authoring/runtime environment when available; distinguish static inspection from live Studio testing.
7. Record exact commands, test counts/results, failures, and anything not tested.

For high-impact work—map/layout, player data, DataStores, currency, inventory, ownership/raids, permissions, combat, movement, progression, purchases, or integration boundaries—perform a second verification pass. Re-read relevant approved design/decision documents, inspect the full diff, test important edge cases, and use a read-only Sonnet High reviewer where useful. The main Opus conversation must independently inspect the evidence before claiming success.

For Stage 1 map work, verify the full map against `docs/MAP_SPEC.md`: zone presence, connectivity, dimensions/scale assumptions, collision, spawn, navigation/camera, plot access, expansion footprints, safe/service areas, multiplayer spacing, and labelled views. If a live test cannot be run, mark it untested and explain why.

After verification, update the single root `CLAUDE_WORK_LOG.md`, `docs/PROJECT_STATUS.md`, `docs/ACTIVE_WORK.md`, and relevant approved documentation. Never invent test results.
