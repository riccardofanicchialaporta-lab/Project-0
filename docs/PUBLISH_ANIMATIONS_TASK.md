# Task for Riccardo's Claude: publish 16 animation clips (**DONE**, 2026-12-21)

**Done 2026-12-21 04:00 by Riccardo's Claude:** all 16 published from Riccardo's account as "Nightgarden <name>" (each checked: type Animation, creator = the owner's account), ids in `src/shared/Gameplay/AnimationIds.luau`, synced to Studio (digest 73 1524258234), playtest: all 16 load, no permission errors, KnockedDown and GetUp seen playing in a fight, the Animate script holds the new ids. Note: with Classic Movement (D-094) walking/jumping are drawn by Roblox's own walk set, so our Walk/Run/Jump clips are not what players see while walking.

**Why:** Roblox plays an animation only in a game owned by the same account (or group) that published it. Flo made our 22 AI clips on his own account (D-098), so in the live game they fail with "Requester does not have permission for Asset" and players see Roblox's default animations. Riccardo owns the game, so the clips must be published from **Riccardo's account**. In Studio they only work through a Studio-only preview (`server/Gameplay/CharacterAnimations.luau` registers the saved clip when an id is "").

**Where the clips are:** in the place "Project 0" (112854852280222), `ServerStorage.NightgardenAnimations`. Each one is a KeyframeSequence named as below. Do not change or rename them.

## The 16 to publish

| Group | Names |
|---|---|
| Walking around (7) | Idle, Walk, Run, Jump, Climb, Swim, SwimIdle |
| Fighting (9) | Block, PerfectGuard, GetHit, KnockedDown, GetUp, Dodge, Slam, DashStrike, Ultimate |

**Do not publish:** Punch1, Punch2, Punch3, Finisher (the combo is drawn in code since D-105/D-108), Fall (uses Roblox's own clip, D-101), Slide (removed, D-104). Uppercut, Downslam, HitLeft and HitBody already have owner ids.

## Steps

1. `git pull --ff-only`, add a row in `docs/ACTIVE_WORK.md` and a START line in `CLAUDE_WORK_LOG.md` as usual.
2. **Publishing needs Riccardo's clicks** (a script cannot publish an animation). Riccardo must be signed in to Studio as himself. Ask him to do this for each of the 16 clips:
   - In the Explorer, open ServerStorage > NightgardenAnimations, right-click the clip, choose **Save to Roblox** (the menu may say "Publish to Roblox").
   - Creator: **Riccardo's own account** (the game's owner). If the game has been moved to a group by then, choose that group instead.
   - Name it "Nightgarden <clip name>". Copy the number Roblox gives.
   - If that menu item is missing: put the clip into a rig's `AnimSaves`, open the Animation Editor on that rig, load the clip, then use the editor's **Publish to Roblox**.
   - Claude may prepare things with `execute_luau` (for example a rig with every clip already in its AnimSaves) to save him clicks, but not publish.
3. Put each number into `src/shared/Gameplay/AnimationIds.luau` as `"rbxassetid://<number>"`, next to the same name. Keep the file's comments and the ids already there.
4. Sync to Studio with the `studio-sync` skill (only this one file changed) and check the digest.
5. **Test in Studio (one player is fine):** the console shows no "Requester does not have permission" or failed-to-load lines. Walk, run, jump, swim if water is near, then in the training yard: block, dash forward, get hit by the swinging dummy, get knocked down and get up. The client's Animate script must show the new `rbxassetid://` ids (not the temporary preview ids). Report what really played.
6. Update the top of `docs/PROJECT_STATUS.md` (remove the "clips play only in Studio" open item), add a line to `docs/DECISIONS.md` D-098 notes only if something was decided, log COMPLETE, mark this file **done** at the top, commit and push.

**Not needed:** ForgeGUI credits (0), any code change other than `AnimationIds.luau`.
