---
name: studio-sync
description: Put Nightgarden code changes from the repo into Roblox Studio cheaply, check they match, and reuse saved test scripts. Use whenever src/**/Gameplay files changed and must reach Studio, or before a playtest.
---

# Studio sync (cheap and safe)

The repo is the source of truth. Studio gets the same code. Sending whole files costs a lot of credits, so send **only the changes**.

## Steps
1. `list_roblox_studios` → take the id of "Project 0" (placeId 112854852280222). Studio must be in **Edit** mode (stop a playtest first).
2. **Check Studio still matches the base commit** before patching: run `python3 tools/sync_gameplay_to_studio.py --checksums` against the base (`git stash` is NOT needed: compare with `git show BASE:file` hashes if unsure) and the Luau checksum snippet in `tools/tests/checksums.luau` (Edit datamodel). If they differ, someone changed Studio by hand: stop and ask.
3. Build the patch: `python3 tools/studio_patch.py --lines --base <last synced commit> > $SCRATCH/patch.luau` (smallest: line numbers and new text only, hash checked before and after). Usually the base is `HEAD` (uncommitted work).
4. Run each part with `execute_luau` (datamodel `Edit`). A hunk that is "not found" means Studio differs: stop, don't force it.
5. Verify: `python3 tools/sync_gameplay_to_studio.py --checksums` must equal `tools/tests/checksums.luau` output line for line.
6. Small one-line fixes: use `multi_edit` on the Studio script **and** the same edit in the repo.

## Testing
- Saved, reusable test scripts are in `tools/tests/`. Run them with `execute_luau` (datamodel named in each file's first line) during a playtest. Add new ones there instead of writing throwaway tests.
- The test hook is `ServerStorage.GameplayTestHook` (Studio only). `ResetProfile` gives a brand-new player; never touch real player data.
- Drive real prompts from the **Client** datamodel with `prompt:InputHoldBegin()` / `InputHoldEnd()`: this tests the real path.
- **Real tests with 2 or 3 players:** from Edit run `task.spawn(function() game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "name") end)` (`UseTestStore` must be true). After about 40 s `list_roblox_studios` shows extra instances with no name: one answers on datamodel `Server`, the others on `Client`. End it with `game:GetService("StudioTestService"):EndTest("done")` on the server. Example: `tools/tests/stage15_duel_2p_server.luau`.
- Lines starting with `(` after a statement cause Luau "ambiguous syntax" errors: use a local variable instead.

## Save
`save_place` once at the end of a stage (not after every edit). It never publishes.
