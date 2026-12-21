# Nightgarden — Project Status

## START HERE — where we are and what is next (2026-12-20)

**The game in one line:** grow crops, sell them, upgrade your farm and pets, and steal from or defend against other players.

| | |
|---|---|
| **Built** | Stages 1–17 (one-player tested; Stages 15 and 17 with 3 test players), map v2.1, **9A** (first five minutes, Perfect Pull, reveals) and **9B** (four crops, Seed Shop panel with stock that changes every 5 minutes, seed bar, day/night, four weather types, Worker favourite crops, all 8 Meadow Egg Workers) |
| **Approved** | Stages 1, 3, 4, 5, 6, 7 |
| **Waiting for the user's approval** | Stages 2, 8, 9, map v2.1, **9A**, **9B**, and (S18) **9C, 9D, 10, 11, 12, 13, 16**, (S19) **14**, (S21) **15**, and (S22) **17** |
| **Designed and approved, not built** | Everything else in `SUCCESS_PLAN.md`, `COMBAT_DESIGN.md`, `PET_CATALOGUE.md` (120 pets) and `TUTORIAL.md` |
| **ForgeGUI credits spent** | 0 |

**STAGE 24 PART B BUILT (S26 helper, 2026-12-21, D-114).** In Studio (**not published**), place version 164.
- **Riccardo's task:** the shop items must be created from the owner's account. Instructions for his Claude: `docs/CREATE_SHOP_PRODUCTS_TASK.md` (1 game pass and 10 developer products; paste the ids into `Config.Shop`). Until then every shop item says "Not available yet".
- **What:** (i) Codes in the More list (MOONRISE, FIRSTSEEDS; Coins or seeds only). (ii) Weekly Harvest Moon, Saturday 18:00 and Sunday 02:00 UTC, 30 min: all night, more mutations, the new Moonlit look, countdown and banner. (iii) Analytics for onboarding, crops, hatches, steals, Levels, traits, codes, Harvest Moon and the shop steps. (iv) Robux shop in More: fifth pet slot, a fighter of your choice, Harvesters, "coming soon" looks, private server note. Safe receipts (each purchase granted once, saved first). Save version 11. (v) Lessons for codes, Harvest Moon and the shop.
- **Tests (test store, one player, fake receipts):** new stage24_shop_codes_server 77/77; stage24_settings_server 16/16; stage22_progression 108/108; hatch_variants 39/39; stage14_pets 76/76; stage16_harvester 61/61; stage24_ui_client 100/101 then fixed (Shop and Codes showed during the tutorial; now hidden, checked again by hand: only Settings in More).
- **Not tested:** real Robux purchases (impossible before the ids exist), a Studio test purchase window, the game pass check on join, 2+ players, a real phone or controller, a Harvest Moon on the real clock (tested with a forced moon and the schedule maths). No independent security review of the receipt code yet (the security rule asks for one).
- **Review fixes (after an independent review):** nothing is granted after the last save or while the server closes; one save per player at a time; codes server-only; paid picks never dropped. Tests: stage24_shop_codes_server 86/89, the 3 fails were one test mistake, fixed and rerun 4/4; stage24_settings 16/16, stage22 108/108, hatch_variants 39/39. Place version 166.
- **Next:** the user approves D-114 (or changes codes, times, prices). Riccardo's Claude runs `docs/CREATE_SHOP_PRODUCTS_TASK.md`.

**STAGE 24 PART A BUILT (S26 helper, 2026-12-21, D-113).** In Studio (**not published**), place version 159. Part B (codes, Harvest Moon, analytics, Robux shop) is not built yet.
- **What:** a compact menu row at the top left: Farm, Spawn, Market, Arena (teleports), Bag, Pets, Lv and More. More holds Daily gift, Field Guide, Friends, Top players, Settings and Help. It hides during fights. One panel at a time; close with X, Esc, B, a tap on the world or the tile again. New Settings panel (sound, music placeholder, easy pull, camera shake, fewer flashes, low effects, bigger text, key guide, 1v1 offers, farm invites), saved on the server (save stays version 10). New Help book with every lesson and "Show". Smaller key guide. Night and weather line at the top right. Lessons make their menu tile glow.
- **Tests:** new stage24_ui_client 91/91 (PC); layout at iPhone 7, Galaxy A06, 1280x720 and 1920x1080 42/42 each; new stage24_settings_server 16/16; farm invites off with 3 test players 5/5; stage23_friends (3 players) 72/72; stage22_progression 108/108; hatch_variants 39/39; movement_client 16/17 plus 7 skipped (the dash-jump fail is the known test issue).
- **Not tested:** a real phone, a real controller, real players (TUTORIAL section 8), music (the game has none yet).
- **Next:** the user looks at the new menu and approves D-113 (or changes the provisional choices). Then Stage 24 part B.

**STAGE 23 BUILT (S26, 2026-12-21, D-112).** In Studio (**not published**), waiting for the user's approval.
- **What:** friends on your farm. Owner plus up to 4 Helpers (Managers count too). Helpers plant with the owner's seeds and pulls go to the owner's bag. They cannot spend, sell, hatch, merge, invite or steal there. Managers can also invite and remove. New: Block invites, send away for 10 min and let back, leave a farm, a "What happened" list, invites that run out, owner leaving tells helpers. Farm panel redone with pictures. Two lessons.
- **Also fixed (D-111 gaps):** the free fighter offer waits for a hatch show; a Harvester's first wait uses its variant boost.
- **Tests (test store, 3 test players in one session):** new stage23_friends 72/72; stage9c_11 66/66; stage16_harvester 61/61 (with the new Rainbow first-wait check); hatch_variants 39/39; stage14_pets 76/76; stage22_progression 108/108.
- **Not tested:** phone, controller, real Roblox friends (test players only), the farm panel by eye with 3 players.
- **Next:** the user tries the farm panel with a friend and approves Stage 23 (or changes the D-112 choices). Then Stage 24.

**PET VARIANTS AND DICE HATCH BUILT (S26, 2026-12-21, D-111).** In Studio (**not published**), place version 148.
- **What:** pets can hatch Shiny, Silver, Gold, Diamond, Ruby, Disco or Rainbow, and Huge (bigger). Rarer is stronger: up to +100%, Huge +50% more. Full boost on the farm; at most +35% in fights. Dice roll before the egg opens (1 die, +1 every 10 Levels, max 6) and raise the luck. New hatch show: dice, shaking egg, burst, banner. Save version 10.
- **Tests (test store, one player):** new hatch_variants 38/39 (the one failure was a wrong test expectation; fixed, and that check rerun alone passes); stage14_pets 76/76; stage14_ultimates 160/160; stage16_harvester 60/60; stage22 egg and save sections 19/19; merge section of stage9c_11 25/25. Reveal seen live at 1 die and 6 dice.
- **Not tested:** 2 players, phone, controller, Duel and Arena boost (same code path as raids).
- **Next:** the user tries a few hatches and approves (or changes the D-111 provisional numbers).

**STAGE 22 BUILT (S26, 2026-12-21, D-110).** In Studio (**not published**), waiting for the user's approval.
- **What:** trait cards at Levels 10, 20, 30, 40, 50 (three cards, pick one, 3 ranks, 10 traits; first reset free, then 10,000 Coins); all 8 launch crops (Moonpepper L15, Glassmelon L20, Wyrmvine L28, Voidbloom L35, ripens only at night); all 12 eggs and all 120 pets; a Level panel (K) with the next Level's unlocks, the cards, owned traits and the reset; lessons for levels, traits and locked things; save version 9.
- **Tests (test store, one player):** new stage22_progression 108/108; stage14_ultimates 160/160 (all 60 fighters); stage14_pets 76/76; stage16_harvester 60/60; travel_speed 15/15; stage9a 15/15; stage13_combat 78/79 (the one failure is in the 2 s helpless limit, not touched by Stage 22). A real click on a card picked it through the remote. Studio digest equal (74 scripts), place version 146.
- **Not built yet:** the Legendary and Mythic pet surprises and special Worker powers; the "New seed!" lesson. **Not tested:** 2 players, phone, controller.
- **Next:** the user tries the Level panel and approves Stage 22 (or changes the D-110 choices). Then Stage 23.

**DONE 2026-12-21 (Flo's task):** the 16 animation clips are published from Riccardo's account and their ids are in the game (`docs/PUBLISH_ANIMATIONS_TASK.md`). They now play in live servers too. Walking now uses our own clips too (D-109): the new movement's walk graph gets our Idle/Walk/Run/Jump/Climb/Swim ids.

**NEW MOVE SET FROM THE USER'S OWN FILMED MOVES (S25, 2026-12-21, D-108).** In Studio (**not published**).
- **Moves:** left jab, right cross, left hook, low right body shot, left palm strike, then the air ball. About 0.3 s per hit, a whole combo about 1.8 s. Smaller effects on ordinary hits.
- **How:** Roblox's video-to-animation tool refused the clips (its upload-folder permission never took effect, even after approving the folder and restarting Studio), so the poses were built in code following the user's videos.
- **Tests (test store, one player):** fight checks 15/15 on the new timing (air ball, uppercut, down slam, Full Bloom window, mashing, 0.31 s between hits); after the air ball the next combo waits ~1.0 s for all four classes (stun 0.8 s). Filmed from the side. Studio digest equal (73 scripts).
- **Not tested:** 2 players, phone, controller; full stage13 and stage20 files not rerun as a whole.
- **Next:** the user tries it and says which moves still feel off.

, 2026-12-20, D-107).** In Studio (**not published**). Built with two Opus 5.5 helpers.
- **What changed:** about 0.5 s per hit with a quick whole-body swing and a slow follow-through into the next hit (no robot stops); feet stay planted, hips and head follow; every body that is hit is thrown back and eases back; contact slows down instead of freezing; curved light ribbons and rings; calmer camera. Helpless limit 2 s -> 3.3 s (user's choice). Damage unchanged, so fights last longer.
- **Tests (test store, one player):** stage20 41/41; air-ball recovery check 4/4 classes (the next combo never lands on a stunned body); all six moves and the hit reactions play on the client with no errors; Studio digest equal (73 scripts).
- **Filmed and tuned (2026-12-21):** filmed from the side, standing and walking in. Hits no longer turn the target white (a light glint now), the air-ball glow and the hit rings are smaller, so the target stays visible.
- **Not tested yet:** 2 players, phone, controller, real people online. Full stage13 not rerun after the last small change (its one real failure is now fixed and checked).
- **Next:** the user tries it; I film and tune with the screen unlocked. Then approvals for Stages 15 and 17, then Stage 22.

**THE SIX FIGHTING MOVES FROM THE USER'S VIDEO (S24, 2026-12-20, D-105).** In Studio (place version 128, **not published**), ready to try in the Training Yard or anywhere by clicking.
- **Moves:** right overhand, left overhand, high right kick, left roundhouse, jump kick, air ball that stuns. The combo is now 6 hits, not 4. Full Bloom, uppercut and down slam come on hit 6.
- **No fighting stance (D-106):** players stand and walk normally in a fight and attack from that. Filmed standing and walking (one player).
- **Tests (test store):** stage20 41/41; stage13 77/79, the 2 failures were the 2 s helpless limit shortening the stun after the longer combo; both checks now measure that limit and passed when rerun alone (5/5). Two test players: 4,4,4,5,5,12 on a real player, 0.72 s stun, and the other player sees all six moves. Filmed from two sides.
- **Not tested:** phone, controller, real people online, weak devices. Not rerun: raid duel, Arena, stealing, travel, Stage 14, 16.
- **To watch:** Heavy's stun after a whole combo is only 0.45 s. Damage numbers are provisional.
- **Next:** the user tries it, then approves Stages 15 and 17, then Stage 22.

**MOVEMENT AND PUNCHES FROM THE USER'S VIDEOS (S23, 2026-12-20, D-104).** In Studio (place version 123, **not published**), ready to try.
- **Movement:** running leans into the way you go; jump with ring, foot streaks and raised arms; double jump from the user's own clip (arms up, knees wide) with rings of air; A twice / D twice = side flip on the ground and in the air; dash back = backflip; forward dash as before; sliding removed.
- **Fighting:** click punches everywhere, also with nobody there (in the hub it hits nobody); the last hit pushes both palms, an air ball flies out and stuns 0.8 s. Full Bloom keeps the big launch.
- **Tests (test store):** stage20 41/41, stage13 79/79 (one player); raid duel 58/58 and the air ball on a real player (2 test players); another player sees the tuck, both side flips and the backflip.
- **Not tested:** phone, controller, real people online, weak devices. Not rerun: stage17 Arena, stage9d stealing, stage14, stage16. `movement_client.luau` was updated (no slide) but not run.
- Done 2026-12-21: the 16 clips are published for the game's owner (Punch1-3, Finisher are not used and stay unpublished).

**STAGE 17 IS BUILT: THE ARENA, CASUAL 1v1 (S22, 2026-12-20, D-103).** In Studio (place version 119, **not published**), waiting for the user's approval.
- **How it works:** board at the Arena: Find a fight, or challenge a player there (Level 5+). Both say yes, best of three on one of two courts on the Arena floor; others can watch. Rematch or Leave, then back to where you were. Nothing to lose, no rating, small prizes.
- **Tests (3 test players in Studio, test store):** stage17_arena 53/53; raid duel test again 65/65; old saves (version 7, nonsense values) fine; board, challenge, win card, waiting bar and the Y key checked live on the screens.
- **Not tested:** two courts busy at once (needs 4 players), real people online, phone, controller, weak devices. Not rerun: stage13 combat, stage20, stealing, travel, Stage 14 and 16 tests.
- **Known gaps:** nobody to fight on an empty server (no straw opponent yet); no sounds of its own; no win milestones.
- **Next:** the user approves Stages 15 and 17 or lists the fight fixes. After that, Stage 22 (traits and the rest of the launch content).

**STAGE 15 IS BUILT: THE RAID DUEL (S21, 2026-12-20, D-102).** In Studio (place version 112, **not published**), waiting for the user's approval.
- **Thief:** 30% slower with a crop, walking (16.8) and running (25.2).
- **Duel:** the robbed owner gets "Fight 1v1" for 8 s [Y / U, or the buttons]. Both go to a closed ground (three layouts), 3-second countdown, 75 s, then the walls close in. The winner gets the crop. After it: both home, farm safe 5 minutes, a beaten thief cannot steal for 5 minutes, a Raider pet rests 5 minutes. Can be switched off in settings.
- **Tests (2 and 3 real test players in Studio, test store):** duel test 62/64 (the 2 failures were one mistake in the test; that part, the thief quitting, was then checked separately and passed). Also rerun: combat 74/74, fight feel 34/34, stealing 26/26, travel 15/15, Guardian and old saves 28/28. Guardian win chance by the numbers: 8% at Level 1, 14% at Level 15.
- **Not tested:** real people over the internet, phone, controller, weak devices, 8 duels at once. Not rerun: Stage 14 pets, moves, ultimates and Stage 16 Harvesters.
- **Next:** the user tries a duel with Flo, then says which fight fixes come first. Open question: carrying your own Giant crop by hand (see DECISIONS).

**THE FIGHTING IS REBUILT AND THE MOVEMENT IS FIXED (S20, 2026-12-20, D-100 and D-101).** In Studio (place version 103, **not published**), ready for the user to try in the Training Yard beside the Arena.
- **Fighting:** three combo endings (launch; hold Jump = uppercut with one air hit; in the air = down slam), Full Bloom timing, wall hits, limp bodies, own hits shown at once, hit freeze, camera, new effects, clean fight screen. Lessons in `TUTORIAL.md`.
- **Movement:** walk 24 (32 in safe zones), run with W twice (36 / 44), Dash on Q any way you hold, key guide on screen, no more falling on your back.
- **Tests (one player, test store):** stage20 34/34, travel and speed 15/15, the combat points the last changes touch rechecked. Before those last changes: stage13 74/74, Stage 14 tests, stealing 26/26. `movement_client.luau` gives 26/35: the other 9 are the test's own tricks that no longer work (see its header); jump, double jump and dash-jump were rechecked with real keys.
- **Not tested:** 2 players, phone, controller, performance on weak devices.
- **Later:** fight sounds (postponed by the user), own textures, better pet bodies and ultimates (plan parts D and E).
- **Decided (D-102):** a thief is 30% slower. The user has some fight fixes for later and has not listed them yet.

**STAGE 14 IS BUILT (S19, 2026-12-19 night, D-099).** 27 new pets (16 fight), three new eggs, 10 new pet moves, 16 new ultimates, one free fighter at Level 5, and Guardians that fight thieves. A raided owner gets a red card with Defend, Roar and Haste. In Studio (checksums equal, saved, **not published**).
- **Tests (one player, test store):** pets 60 (4 checks fixed in the test and rechecked by hand), moves 14, ultimates 54, Guardian 23 plus win chance; older tests rerun: stealing 26, combat 74, Harvesters 60, 9C-11 66. Not rerun: movement 35, 9A, 9B, travel.
- **Not tested:** a real raid with **2 players** (steps in `tools/tests/stage14_defence_2p.md`), phone, controller, jumping over Pack of Stone, Tidal Pincers and Rootquake.
- **Known gaps:** no 5-second demo before the free-fighter pick; Moonpepper is not in the game, so Lagoon Koi has no favourite crop; pets are still placeholder blocks.
- **Saving in Studio is real** (`ServerStorage.UseTestStore` is off). Set it to true before running any saved test.
- **Next:** the 2-player raid test, then Stage 15 (raid duel) once the user approves Stage 14.

**2026-12-19 evening (D-098, user's request):** a five-slot move bar at the bottom during fights (Dodge, Slide, Block, Pet, Moon) and 22 new AI-made animations (walking about and all fighting moves). In Studio (place version 82, not published) and checked live with one player: the combo plays punch 1, 2, 3 then the kick; block, dodge, slide, getting hit, knocked down and getting up all play. **Blocker:** the animations only play in Studio for now (a preview), because Roblox lets an animation play only in a game with the same owner. **Next step for the user:** Riccardo moves the game into Flo's group (Creator Dashboard > game > Publish Settings > Initiate ownership transfer; his role needs the publish permission). Then publish the 22 clips in ServerStorage.NightgardenAnimations to the group and put the ids in `src/shared/Gameplay/AnimationIds.luau`. Not tested: 2 players (others seeing your animations), phone, controller.

**2026-12-19 midday (D-097, user's request):** walk 32 in safe zones and 16 elsewhere, thief 10; teleport buttons My Farm / Spawn / Market (safe rules); Shift = shift lock; Ctrl or C = slide; Crops bag on I. In Studio and tested (travel_speed 15/15, combat 74/74, walking out of the hub: no pull-back, keys checked live). Not tested: 2 players (real thief at 10), phone, controller.

**MORNING SUMMARY (session S18, 2026-12-19, built overnight). Stages 9C, 9D, 9E tracking, 10, 11, 12, 13 and 16 are BUILT, IN STUDIO and TESTED with one player.** Place version 72, not published. `ServerStorage.UseTestStore = true` in Studio (tests use memory, never real saves; set it false to play on your real save).
- **Tests (saved in tools/tests, all passing):** 9C-11 66, stealing 26, combat 74, Harvesters 60, movement 35, carry 8, regression 9A 15 and 9B 25.
- **Not tested:** anything needing 2+ players (real steal and chase, helpers, player vs player), phone, controller. People tests: 9E closed test (10-20 people) and the Stage 13 fun test. Only you can run these.
- **For you to decide:** Claude's choices in D-093, D-095 (movement, stealing, combat rules) and D-096 (Harvesters; Robux route not built). Approve Stages 2, 8, 9, 9A, 9B, map v2.1 and now 9C-13 and 16.
- **Next:** play the Stage 13 fight in the test yard beside the Arena (fun test, COMBAT_DESIGN section 10). Stage 14 is planned in docs/STAGE14_PLAN.md and waits for that test. Max Players still needs to be set to 16.
- **Old handoff list below is DONE** (kept as history).

**MOVEMENT (2026-12-18, session S17, D-094): the new Roblox movement is ON** (Avatar Settings > Movement > Classic Movement, the Character Controller Library). Sprint (Shift) and Crouch (Ctrl) are switched off by `server/Gameplay/Movement.luau` until Stage 12 designs them. The steal knockback now goes through `Net.Knockback`, because a push set on the server does nothing with this library. Both collaborators need File > Beta Features > "AvatarAbilities Character Controller Library" ticked in their own Studio. `StarterPlayer.LuaCharacterController` still reads Default; check the character for a `ControllerManager` instead.

**REAL SAVING IS NOW ON in Studio** (data access confirmed with a harmless key). The saved server tests now stop by themselves on a real save. To run them, the user must switch Studio API access off first.

**Studio now = Stage 9B + this movement change** (23 scripts, checked; place version 45, not published). For the next sync: `GameplayService`, `Net`, `Movement` and `GameplayClient` already equal the repo; `Config.luau` in Studio has the Movement block but not the 9C-11 blocks, so replace that one file whole; patch everything else with `--base b8e7e9f`.

**HANDOFF (2026-12-18, session S16 stopped to save credits). Stages 9C, 9D, 10 and 11 are HALF BUILT: server code written, NOT wired up, NOT in Studio, NOT tested.**

Already written (in the repo, not in Studio):
- `server/Gameplay/Social/Social.luau` (9C): daily gift, 3 daily tasks, Field Guide + rewards, stats, friend boost, Farm Worth, return card, leaderboards (OrderedDataStore, fails safely). Hooked into Economy (AddCrop, SellAll), Crops (plant/harvest tasks), Pull (Perfect task), Pets (hatch/gift).
- `server/Gameplay/Social/FarmRoles.luau` (11): invite/answer/revoke, Visitor/Helper/Manager, audit notes. Crops.TryPlant and Pull already check roles.
- `server/Gameplay/Stealing/Steal.luau` (9D): steal hold (server-timed), carry, deliver, one-hit drop, Ward, protection, cooldowns, leave handling.
- Pets.luau (10): `Pets.Merge`, `Pets.Choose`, merge info in the snapshot; WorkerEffects uses pet levels and `WorkerEffects.Perks`; all 15 Level 15 Worker powers applied in Crops/Economy (Steal uses size2).
- Data: Schema v4 (social section, seeded from old inventory/pets), farming.roles, pet.choice. Config: DailyGifts, DailyTasks, FieldGuide, FriendBoost, Leaderboards, PetMerge, PetChoices, Steal, new rate limits.

**Still to do, in this order (next Claude):**
1. **GameplayService wiring:** `Social.GrantPet = Pets.GrantGift`; on join `task.spawn(Social.LoadFriends)` and send `Social.ReturnCard` (away time = now - farming.lastSeenAt, read before it changes); snapshot adds `social = Social.Snapshot`, `roles = FarmRoles.Snapshot`, `ward = Steal.PlotInfo(plot)`, `carrying`; tick calls `Steal.Tick()`, `FarmRoles.FlushNotes()` every 30 s, `Social.Publish` / `Social.RefreshTops` in a spawned loop, Farm Worth + shield on the owner sign (add a FarmPlots function to set the sign text); `FarmRoles.RefreshAttributes()` on join/leave; in PlayerRemoving call `Steal.Forget` and `Social.Publish(player, true)` **before** `Bridge.Release`, plus `Social.Forget`, `FarmRoles.Forget`; refuse Sell/Buy/OpenShop while `Steal.IsCarrying`.
2. **Net remotes:** Claim(kind, id) -> Social.ClaimDaily/ClaimTask/ClaimGuide; PetAction "merge"/"choose" -> Pets.Merge/Choose; RoleInvite (server->client), RoleAction(invite/revoke), RoleAnswer; Ward; Strike; Comeback (server->client); Leaders (server->client, `Social.Tops()`).
3. **FarmPlots:** add a "StealPrompt" on each tile (hold `Config.Steal.holdSeconds`); in GameplayService, PromptButtonHoldBegan -> `Steal.HoldBegan`, Triggered -> `Steal.Try`. Plant prompt seed for helpers: `Economy.SeedToPlant(owner)`.
4. **Client:** one Panels module: Daily (gift + tasks), Field Guide, Leaderboards, Farm (roles: invite/revoke + accept dialog), Ward button, Strike button (click / big phone button / RT, only near a carrier), merge + Level 15 choice in the pet list, return card, beam from owner to thief (attribute `CarryingFrom`), revenge marker (`RevengePlot`/`RevengeUntil`); enable Plant/Pull/Steal prompts using the `FarmRoles` player attribute.
5. **9E tracking:** AnalyticsService onboarding funnel steps for the tutorial, custom events for steals, merges, daily claims (pcall).
6. **Decision D-093** in DECISIONS.md: all 9C/9D/10/11 numbers above are Claude's placeholders; Level 15 "growth 2" was read as "once a day, your next planting ripens at once".
7. Sync to Studio (skill `studio-sync`), write saved tests in `tools/tests/` (claims once only incl. rejoin; merge uses up nothing when invalid; steal/return/leave never copies or loses a crop; roles revoke at once), test with 2+ players if possible.
8. **Stage 12:** the Character Controller Library is on (D-094), so build the dash and dodge as its custom abilities. Still ask the user about the Input Action System (Workspace.PlayerScriptsUseInputActionSystem) before building.

Also still for the user: approve Stages 2, 8, 9, 9A, 9B and map v2.1.

How to work cheaply: skill `.claude/skills/studio-sync` (send only changes), saved tests in `tools/tests/` (`stage9a_server.luau`, `stage9b_server.luau`, `checksums.luau`).

**Known gaps in what is built:** never tested with 2 or more players; 9A not yet tried by new people; Low effects, rain/snow and phone layout only checked in code (not on a device); mutation chances from night and weather are checked in code, not measured; the test-only Rejoin hook can be kicked by an autosave race (no data lost); real saving untested; Max Players must be set to 16 by the user; an older server would drop seeds or crops of a crop it doesn't know (only matters if servers of two versions run at once); only one egg exists.

**Still open for the user:** the public name of the game; any pet names they want changed (`PET_CATALOGUE.md`); the Worker, Harvester and Mythic numbers (D-089) and the 9B numbers (D-092), all Claude's proposals.

Everything below is history, oldest parts first. If it disagrees with this section, this section wins.

---

**Last consolidated:** 2026-12-14 (brick-by-brick production roadmap and final ForgeGUI-after-core workflow added; Stage 1 map remains the only authorized implementation task).  
**Implementation status (2026-12-14T17:40:35+01:00, session S1-main-opus):** Stage 1 greybox map BUILT in Roblox Studio place "Project 0" (placeId 112854852280222, universeId 10787548627) as `Workspace.NightgardenMap` (685 anchored parts, 0 scripts), generated by `tools/stage1_greybox/build_greybox.luau` v1.2. Layout and provisional dimensions: `docs/MAP_SPEC.md` §8. Views: `docs/stage1_views/`. No gameplay systems exist.  
**v1.3 revision (session S1-fixes-opus, same day):** Fixed the concerns from the first presentation. The Selling Market moved to a Market Square north of the crop district, so every farm→market path crosses a contested approach and none passes through the safe plaza (verified for all 8 plots), and trips fell from 29–38 s to 12–18 s. Ground labels were enlarged, and the shared and personal merge areas are now labelled. Tests on v1.3: 18/18 reachability, locked Animal Farm NoPath, no overlaps among tall parts, 0 unanchored/0 scripts/0 parts below ground, spawns min 24.5. A single-client playtest walked from Crop Plot 08 to the market counter. Place saved as version 9 (not published). 713 parts.

**v1.4 revision (session S1-props-opus, 2026-12-14):** Added the user-requested Wilds combat belt around the whole map (boundary wall plus 104 placeholder fight props: cover walls, ramps, low platforms, trees) and fight props in the clearings and open field. Ranked is now marked as a separate-server handoff (D-059); Casual/Team/Custom stay in the in-world Arena. Tests: 24/24 targets reachable including all four belt sides; worst farm→market path unchanged at 289 studs; locked Animal Farm and outside-boundary both NoPath; no props on roads/lanes; the only overlapping tall parts are the existing building walls meeting at corners (intended); 0 unanchored, 0 scripts. 919 parts. Saved as place version 11 (not published). Not tested: multi-client and mobile camera in the belt. Awaiting user approval of Stage 1.

**Stage 1 APPROVED by the user on 2026-12-14 as a working prototype (D-062).** Walk speed raised to 24 (D-061); a client playtest measured WalkSpeed 24 (about 21 studs/s over a 60-stud run, including acceleration). Place saved as version 12 (not published).
**User action needed:** `Players.MaxPlayers` is read-only to scripts (still 60). Set Max Players to 8 in Studio → File → Game Settings → Places to match the 8-plot layout.
**Still not tested:** multi-client playtest; mobile/console camera.
**Current stage at that time:** Stage 1 — rough map only.  
**Approval state:** Implemented and tested (single client) — **AWAITING USER APPROVAL**. Stage 2 not started. ForgeGUI credits spent: 0.

**Preflight findings:** Git repo on `main` (1 prior commit); `git fetch` fails (no GitHub credentials in the Claude shell), so remote work by another Claude cannot be checked from here. No other active session in `docs/ACTIVE_WORK.md`. Roblox Studio MCP connected (Edit mode, cloud place). `CLAUDE_CODE_EFFORT_LEVEL` unset.

**Stage 1 test results (actual):** Edit-mode pathfinding from spawn reached 30/30 targets in the original run and 17/17 after the final v1.2 rebuild (plots incl. T2 strips, every service stall, market, queues, arena floor, spectators, clearings, Market Road, Animal Farm gate). Negative test: a path into the locked Animal Farm returns NoPath (correct). Tall-part overlap scan: only intended overlaps (locked gate vs. spine road ends). 8 spawns, min spacing 24.5 studs, none obstructed. 0 unanchored, 0 scripts, 0 parts below ground. Single-client playtest: spawned facing outward, walked to Crop Plot 08 and the Arena match floor; found and fixed camera-blocking billboard labels (v1.1) and rotated ground text (v1.2). **Not tested:** multi-client playtest (only geometric spacing check); mobile/console camera; final readability at all angles.

## Old task: Stage 1 map (finished, kept as history)

Build a rough/greybox Roblox map only. Reserve the planned complete layout:
- Central spawn/social plaza.
- Individual Crop Farm plots.
- Future Animal Farm zone or locked entrance/plot area.
- Seed and egg/pet shop locations.
- Animal shop location (placeholder/locked is acceptable).
- Selling area.
- Pet area.
- Merge station area.
- Battle arena/team queue area.
- Roads and navigation between areas.

Use simple placeholder geometry. Do not build crop planting, animal production, pets, raiding, defense, battles, progression, trait cards, classes, friend permissions, monetization, or production UI during Stage 1.

Do not generate/import ForgeGUI assets or spend any ForgeGUI credits during Stage 1.

See `docs/MAP_SPEC.md` for the complete zone-by-zone layout, exclusions, and map acceptance checklist.

## Stage 1 completion checklist

- [x] Greybox map exists in Roblox Studio.
- [x] Spawn flow works (single client).
- [x] Crop Farm plots are laid out and reachable.
- [x] Future Animal Farm footprint/entrance is reserved.
- [x] Shops, selling, pet, merge, and battle areas are reserved.
- [x] Distances and paths are readable (walk times in MAP_SPEC §8).
- [x] Player collision and camera/navigation tested (single client).
- [~] Multiplayer spacing/access — geometric check only; multi-client playtest NOT run.
- [x] Map screenshots presented to user (`docs/stage1_views/`); no video.
- [ ] User explicitly approves rough map.
- [ ] After Stage 1 approval, proceed to Stage 2 functional technical foundation.
- [ ] Do not use ForgeGUI yet. ForgeGUI presentation production is deferred until the entire functional core passes QA and the user approves Core Complete.

## Product mission — guide for all future work

Nightgarden is a **farming-and-collection world where combat naturally emerges from what players are doing**. It is not a farming simulator with a disconnected Arena attached. Farming, crop/animal production, collection, pets, property expansion, social play, raiding, defense, exposed-resource encounters, and progression are the living-world foundation. The Arena is the deliberate venue for formal Casual and Ranked competition and must share the same underlying combat language as the rest of the world. Every feature must fit this cohesive experience or be reconsidered.

Claude is expected to be candid and proactive: surface disagreements, suggestions, risks, limitations, and better alternatives with reasons and trade-offs. Do not silently change approved decisions. See root `CLAUDE.md` and `.claude/rules/product-vision-and-candid-advice.md`.

## Design status (not implementation status)

The complete planned game is documented in `GAME_DESIGN.md`. Major planned systems include Crop Farm, Animal Farm, four pet specializations, anytime raiding, owner-controlled defense, optional outside defenders, friend invitations/permissions, open-world non-ranked skirmishes around exposed cargo/active raids, Arena-only Casual/Ranked matches, solo/team and uneven challenge battles, opponent-relative rank progression, frequent victory milestones, persistent player/pet health with out-of-combat regeneration, activity-specific pet cooldowns, permanent Player Levels, milestone trait cards, Harvester pets, and a deferred post-launch Farmer/Raider/Battler player-class update, Welcome Boost, genuinely rare defeat drops, a shared player-and-pet combat model, and objective-based raid fighting. Combat now explicitly uses Roblox [STOCKFISH] Chess Battlegrounds as a feel and seamless-integration reference: concise actions, responsive state transitions, evasive recovery/counterplay, cross-device accessibility, and fights that flow naturally from ordinary world activity. Nightgarden must create its own player-and-pet combat identity and must not copy the reference game's protected creative elements. Field/raid fights resolve in-place; the deliberate physical Arena reuses the same core combat system and remains part of the connected world where practical. A charged ultimate/recovery action and the proposed Pet Link coordinated assist remain prototype candidates, not approved production requirements.

None of these should be reported as implemented merely because the GDD describes them.

## Launch-scope clarification

Selectable player classes (Farmer/Raider/Battler) are deferred to a future post-launch update and must not appear in the initial release. This does not defer the four pet specializations (Worker, Guardian, Raider, Harvester). The earlier Level 10 class-unlock idea is provisional and must be revisited only when planning Post-launch Update U1.

## Open decisions to resolve before implementation (old list)

**Settled on 2026-12-16 by D-078 to D-082.** What is still open is in `GAME_DESIGN.md` section 18.

See `DECISIONS.md` and Section 18 of `GAME_DESIGN.md`. Most important:
- Final map dimensions/server capacity.
- Whether Robux-purchased animals are exempt from permanent animal theft.
- Exact raid/protection cooldowns and loss caps.
- Guardian defense probability/effect model and external helper rules.
- Harvester slot behaviour (base slot rule settled by D-073) and Harvester's effect on Animal Farm collection.
- Exact combat controls and battle pet/avatar interaction.
- Exact health regeneration delay/rates and Ranked queue health requirement.
- Exact Battle Recovery and Raid Recovery cooldown durations.
- Exact safe-zone boundaries and open-world attack eligibility for players not carrying exposed resources.
- Exact avatar attack string, Battle Pet assist AI, signature ability input, and whether the proposed Pet Link prototype is worth adopting.
- Exact objective/timer rules for raid capture, interruption, extraction, and open-world cargo encounters.
- Ranked team formats, uneven challenge reward/rating treatment.
- Exact rank formula, leagues, seasonal structure, and crate reward tables.
- Player XP curve, launch level milestones, trait card milestones/catalog/caps. Player-class unlock level, bonuses, and switching rules are deferred to post-launch Update U1 and are not launch blockers.
- Animal merge recipe and offline production cap.
- Co-op farm scope beyond invited access to an existing farm.

## Resource assumptions

- Current main-operator usage assumption: one $20/month Claude Pro subscription. Earlier D-027 subscription note is historical; do not assume pooled or additional paid usage.
- Two ForgeGUI accounts and 30,000 total credits reported by user. Verify per-account balances before spending.
- Stage 1 ForgeGUI spending: 0 credits.

## Mandatory brick-by-brick roadmap

The full ordered build sequence, dependencies, deliverables, tests, acceptance criteria, approval gates, and final ForgeGUI production phase are in `docs/DEVELOPMENT_ROADMAP.md`. Claude must follow it in order. The map zones and layout requirements are in `docs/MAP_SPEC.md`.

**Functional-core phase:** Claude builds and tests each system with placeholders; the user approves each stage. **Final presentation phase:** after the entire functional core is complete and approved, ForgeGUI leads the visual/audio production pass. Do not spend credits before then.

## Session report template

For each actual work session, append to the relevant changelog and report:
- Completed work.
- Tests performed and actual results.
- Files created/modified.
- Bugs/incomplete work.
- Documentation updated.
- ForgeGUI credits spent.
- Current stage and approval status.
- Single next permitted task.

## Claude Code operating setup

- One main Opus conversation; ordinary subagents only when useful. No Agent Teams/separate teammate chats by default.
- Main effort: `/effort auto` so supported models use adaptive reasoning; verify with `/effort status`.
- Sonnet is the implementation worker; Haiku is the lightweight researcher. Agent definitions are under `.claude/agents/`.
- Every meaningful change is recorded with an exact timestamp in the single root `CLAUDE_WORK_LOG.md`. Do not create one new CLAUDE/log file per change.
- Before each task and commit, check `docs/ACTIVE_WORK.md`, the work log, Git state, and shared remote updates for work by the other Claude.
- High-impact work requires independent double-checking and evidence; see `.claude/rules/testing.md`.


## Stage 3 — crop plots, seed, planting (2026-12-14T18:44:21+01:00, session S3-planting-opus) — implemented and tested, awaiting user approval

Built in parallel with Stage 2, which is being done by the other collaborator (D-063).
- **Plots:** each joining player gets a free Crop Plot lot (lowest number first). An owner sign shows "<name>'s Farm".
- **Tiles:** 6 planting tiles (12×12, 3×2) inside each starter area, with a "Plant Carrot" ProximityPrompt.
- **Seeds:** one crop, Emberroot (renamed from Carrot, D-065), with a one-time starter grant of 3 seeds.
- **Server checks:** owner, data loaded, distance, tile free, seeds available, rate limit, type/bounds/NaN on every input.
- **Saving:** planted state is saved per player and tile through `FarmingDataAdapter` (temporary storage until Stage 2's profile system).
- **Feedback:** notices for every outcome. Prompts are hidden on other players' farms and on occupied tiles.
- **Code:** `src/server|shared|client/Farming/`. Installed in Studio with matching checksums for all 6 files. Place version 14 (not published).

**Tests (Studio playtest, server-side test hook plus a real client prompt):**
- 11/11 cases pass: too far, bad index (0, 7, 1.5, string, NaN, inf), bad crop, nil plot, someone else's plot, plant ok (seeds 3→2, sprout shown), occupied, rapid repeat rate-limited, plant until 0 seeds, no seeds, leave-and-rejoin.
- After rejoin: same plot, same 3 crops, 0 seeds, starter seeds not granted again.
- Client: own empty tiles prompt-enabled, own planted tiles disabled, 0 prompts enabled on other lots.
- A real prompt hold reached the server and returned the no-seeds notice.

**Not tested:**
- Real DataStore persistence across a true rejoin. Studio API access is off (error 7), so data stayed in memory. The user must enable Game Settings → Security → "Enable Studio Access to API Services".
- Two players at once.
- Mobile/console prompts.

**Known limits:**
- Temporary storage has no session locking. Stage 2 provides that.
- The sprout text shows "planted" only; growth is Stage 4.

## Stages 4–7 — growth, harvest/sell/shop, Player Level and Welcome Boost, Crop Farm expansion (2026-12-14T21:45:21+01:00, session S47-gameplay-opus) — implemented and tested, awaiting user approval

Approved to build with placeholder numbers (D-066). Every number is in `src/shared/Gameplay/Config.luau`. The Stage 3 code moved from `src/*/Farming` into one Gameplay area: `src/server/Gameplay/{Data,Farming,Economy,Progression}`, `src/shared/Gameplay`, `src/client/Gameplay`.

**What a player can do now:** join, get a farm with 3 Emberroot seeds and a 10-minute Welcome Boost, plant, watch crops grow, harvest, sell at the Market Square, buy seeds at the Seed Shop, level up, and buy the Tier 1 expansion at Level 5.

- **Stage 4, growth:**
  - Uses server timestamps (`plantedAt`/`readyAt`), so client clocks can't speed it up.
  - Visual stages: Seed, Sprout, Growing, Mature, with a timer label.
  - Size (Small–Colossal) and mutation (Golden/Rainbow/Electric/Frozen) are rolled once at planting; the mutation shows only when mature.
  - Offline growth is capped at 8 h. A clock running backwards is ignored.
  - A crop matures and is harvested exactly once.
- **Stage 5, economy:**
  - Harvest by prompt: 2 per crop, 3 with the boost.
  - The crop inventory stacks by crop, size and mutation, with favourites.
  - "Sell all" at either Market Square counter keeps favourites. Seed Shop: buy 1 or 5 for 10 Coins each.
  - Native placeholder HUD: Coins, seeds, crop list with favourite stars.
- **Stage 6, progression:**
  - Permanent Player Level and XP (plant 5, harvest 10, mutation +25), capped at 400 XP per minute.
  - Curve `60 + 40×(L−1)`: Level 5 at 480 XP, Level 10 at 1,980.
  - Level rewards are granted once (L2/3/4/5/7/10), and unlock flags come from level.
  - Welcome Boost: once, new profiles only. Counts down only online and is saved. Gives 2× growth, 2× XP, +50% harvest and +50% sales.
  - HUD shows level, XP bar, next reward and boost time.
- **Stage 7, expansion:**
  - Tier 1: +4 side tiles, Level 5 and 500 Coins. Tier 2: +6 back tiles, Level 10 and 2,000 Coins.
  - Bought at the Farm Expansion stall through a server-issued, single-use, 30 s offer and a Buy/Cancel dialog. Everything is checked again on Buy.
  - New tiles appear, and the "LOCKED" ground labels for owned tiers hide. Existing crops are kept.

**Tests (Studio playtests, server test hook plus real client prompts):**
- Stage 4 (12): boost halves growth; Seed→Sprout→Growing→Mature at the right times; Ready label; mutation shown only when mature; harvest refused before ready and allowed only once; offline cap (10 h away pushes ready time by exactly 2 h); a 30 s absence changes nothing.
- Stage 5 (16): sell math (3 × 25 × 1.5 = 112); nothing-to-sell; favourite kept on sell; Golden Giant valued at 375; buy rejects bad amounts, bad seed, low Coins and rapid repeats; Coins and seeds update correctly. Real prompts: harvest +2 crops, sell +50 Coins, buy −10 Coins/+1 seed.
- Validation (9): string or NaN plot/tile, tile 0/1.5/99, unknown crop, someone else's plot, locked expansion tile, too far, occupied.
- Stage 6 (9): unboosted XP and growth after the boost ends; Level 4 rewards granted once (+3 seeds, +75 Coins, `rewardsGrantedThrough` = 4); per-minute XP cap; rejoin keeps everything and doesn't re-grant the boost or starter seeds.
- Stage 7 (13): blocked below Level 5 and below 500 Coins; forged offer id and wrong types rejected; real prompt → dialog "Buy Tier 1: side fields for 500 Coins?" → Buy → charged once (600→100), 4 tiles unlocked with working prompts, labels hidden; crops kept; plant on a new tile; Tier 2 blocked at Level 5; rejoin keeps the tier; other lots unaffected.
- Client: harvest prompt only on ripe own crops, plant prompt only on own empty unlocked tiles, nothing on other farms.
- **Independent review** (read-only reviewer): no Coin or crop duplication path and no client validation gap. It found weak spots in the temporary save layer, now fixed:
  - Memory fallback is limited to Studio; live errors make the player read-only.
  - A rejoin waits for the pending leave-save, which is retried 3 times.
  - The dirty flag is no longer cleared during a save.
  - The boost is set before the first save, and idle players are saved every 5 minutes.
  - The expansion level gate reads the tier's own level.
  A regression run after the fixes passed 11 of 11 with no script errors.
- Code installed in Studio with matching length and hash for all 11 files. Place saved as version 20 (not published). View: `docs/stage1_views/14_s47_farm_hud.jpg`.

**Not tested:**
- Real DataStore saving: Studio API access is still off. The user must enable Game Settings → Security → "Enable Studio Access to API Services".
- Two or more players on one server.
- Mobile/console UI and prompts.
- Balance and feel: all numbers are placeholders.

**Known limits:**
- Temporary storage has no session lock across servers (Stage 2's job, per the contract). It is test-only and must not ship.
- XP-cap windows reset on rejoin (minor).
- Placeholder native UI; no ForgeGUI.
- Max Players is still 60; players 9 and up get no farm (they see a notice).

**Approval state:** Stages 3–7 implemented and tested — **awaiting user approval.** Stage 2 is still with the other collaborator. ForgeGUI credits spent: 0.

## Map v2.1 and review fixes (2026-12-14T22:46:27+01:00, session S2-8-9-map-opus) — tested, awaiting user approval

**Map v2.1 (D-072):**
- 16 crop lots behind an open PvP field, an outer road, and the Wilds belt at 560–630. No Animal Farm district. Walk speed 32.
- Built in Studio from the generator, which is now also kept as `ServerStorage.DevTools.BuildGreybox` (server-only, never sent to players; source hash matches the repo).
- Result: 981 parts, 16 lots, no AnimalFarmDistrict. Playtest: walk speed 32, lot 1 assigned at (-252, -455) on the outer ring, planting works there.
- **User action:** set Max Players to 16 in Game Settings (scripts can't set it).

**Independent review (Sonnet, read-only) of Stages 2/8/9:** no Critical or High findings, and no way for a client to gain Coins, pets or effects. Fixed:
- Pets of a species this server doesn't know (from a newer update) are kept in `pets.unknown` and saved back, instead of being deleted.
- Lock takeover waits about 2 minutes (24 tries) instead of 30 s, so the old server's final save can land.
- A final save that fails 3 times is now logged as an ERROR.
- A shutdown save that already released the lock is not repeated, so there is no false "session lost" warning. The shutdown save is wrapped in pcall.
- The Welcome Boost is granted on the saved "granted" flag, not on "new profile", so a crash before the first save can't lose it.
- Guard added for a load that returns no record.
- The pet panel only rebuilds when the pets change, so clicks aren't swallowed by the every-second boost update.

Tests (Studio, mock store): 21 checks, all pass. They cover:
- walk speed and planting on the new map;
- hatch and equip;
- unknown pets kept, written back and still there after a rejoin;
- the failed final save logged as ERROR;
- the boost granted from the flag;
- a clean rejoin with no error and no "lost" message.

All 17 Studio scripts match the repo. Place saved as version 26.

**Open, needs the user's decision:**
- **Slot swapping (review finding 1):** growth, size and mutation are fixed at planting, yield at harvest and sell at sale. A player can swap pets between those moments and get all five effects from 3 slots. **Resolved 2026-12-15 (D-073):** the user chose free swapping with no cooldown; slots are now 4 shared plus a Robux 5th.
- Not fixed (low risk, noted): there is no per-profile save lock, so overlapping saves can land out of order (autosave corrects it within 60 s). Pets over the cap are dropped in arbitrary order; that can't happen until merging or rewards exist.

## Stage 2 finish, map v2.0, Stages 8–9 (2026-12-14T22:37:46+01:00, session S2-8-9-map-opus) — implemented and tested, awaiting user approval

**Stage 2 (D-068), player data foundation:**
- `Data/ProfileStore.luau`: one record per player in `Nightgarden_PlayerData_v1`, key `u_<UserId>`. Records carry a schema version and a session lock.
  - If another server holds a lock, Load waits and retries, then takes the lock over after about 2 minutes (at once if the lock is older than 5 minutes).
  - A save that finds another server's lock stops saving and kicks the player, so there are never two live copies.
  - Load errors, data from a newer version, and corrupt records all open read-only and are never overwritten.
  - Autosave runs every 60 s and refreshes the lock; leaving and server shutdown save and release it.
- `Data/Schema.luau`: version 2; the v1→v2 migration adds pets.
- `Data/MockDataStore.luau`: in-memory store used only in Studio with API access off, so the same code runs in tests.
- `Log.luau`: server diagnostics.
- `PlayerDataBridge`: still the only data API for gameplay. It sits on top of ProfileStore and cleans every section on load (including the new pets section).
- Catalogue placeholders for later stages (`Animals`, `TraitCards`, `Items`) are in Config.

**Map v2.0 (D-069):** the plaza, shops, Selling Market and Arena are one central hub, ringed by a road and the 8 crop lots. The Animal Farm district and Wilds belt are unchanged in role. Generator: `tools/stage1_greybox/build_greybox.luau` (903 parts).

**Stage 8 (eggs and pets):**
- The Meadow Egg costs 150 Coins and is bought and hatched with a prompt at the Egg / Pet Shop. An odds board sits above the counter.
- Pet panel (Pets button, or the prompt at Pet Collection): list, Equip/Unequip, Lock.
- 4 slots shared by every role, plus 1 slot that can be bought with Robux later (saved field `pets.extraSlots`; purchase in Stage 24), max 100 pets (D-073). Equipped pets follow the player as labelled placeholder balls.
- Five placeholder pets (D-071).

**Stage 9 (Worker effects):**
- Bonuses: growth, size, +1-crop chance, mutation chance and sale value.
- Same-effect pets stack with diminishing returns, with a cap per effect.
- Each bonus is fixed when it applies (at planting, harvest or sale). The HUD shows the active bonuses.

**Tests (Studio, one player, in-memory store because API access is off):**
- Pets: 33/33 (hatch, odds boundaries, rate limit, slots, bad input, effects, stacking/caps, followers, UI state).
- Farming loop with pets on a rotated lot: 13/14. The one failure was the test calling SessionId without a player; it passed when rerun correctly.
- Data safety: 23/24. Covered:
  - lost session (no overwrite);
  - locked → wait → takeover;
  - v1 migration;
  - stale lock;
  - newer schema;
  - corrupt record;
  - 3 load errors → read-only;
  - recovery;
  - save failure then retry;
  - junk pet data cleaned.
  The one failure was the 60 s autosave taking the injected save error during the suite; 3/3 passes in isolation.
- Stages 3–7 regression on the new map: all pass, including the expansion bought through the real client remote. Earlier failures were test setup (XP per-minute cap and an expired boost), not code.
- Client panel checked by reading the UI and by a screenshot (`docs/stage1_views/16_stage8_9_pets_ui.jpg`).
- Two bugs found and fixed while testing:
  - a type-cast parse error in Pets;
  - the Studio "API access off" error text didn't match, so the in-memory store never took over.

**Not tested:** real DataStore (API access off), two servers at once (the lock was tested with simulated foreign records), 2+ players, mobile/console, balance.
**Studio:** all 17 scripts match the repo (length and hash). Place saved as version 24.
**Next permitted task:** user review/approval of Stages 2, 8, 9 and map v2.0. Stage 10 is not authorized.

## 2026-12-15 — Best-possible-version pass (D-075, D-076)

- New standing rule: every stage must pass `.claude/rules/best-possible-version.md` before it is reported.
- An audit of Stages 2–9 and map v2.1 found no Critical or High issues. Weak areas were feel, onboarding, cross-device and tuning; they were fixed and playtested:
  - next-step HUD and a green beam to your farm;
  - tutorial board;
  - +Coins/+XP popups and sounds;
  - clearer pet and expansion info;
  - 44 px buttons and UI scaling;
  - rescue seeds;
  - retuned placeholder prices (D-076).
- Studio API access is on, but DataStore calls return HTTP 401, so Studio uses the in-memory store. Real saving is still untested.
- Open: no 2+ player test, no committed test script, Max Players 16 (user setting).

## 2026-12-16 — Core loop and market research (D-077)

- **Core loop:** now written as one loop in GDD §2.0, with rules in `CLAUDE.md` §1a and the best-possible-version checklist. By reading the code, the in-game next-step line and tutorial board already teach the same loop. It has not been tested on a real new player.
- **Market research:** `docs/MARKET_RESEARCH.md`. Biggest gaps: slow first minute, plain main action, no collection index, no reasons to return, and no stealing until Stage 15. The user decides what to build.
- **Studio data access (HTTP 401): NOT FIXED.** Studio was not connected in this session. Real saving is still untested.
- **Approval state:** unchanged. Stages 2, 8, 9 and map v2.1 await approval. Stage 10 not started. ForgeGUI credits: 0.

## 2026-12-16 — Success Plan written, awaiting approval (D-078)

- `docs/SUCCESS_PLAN.md` proposes everything the market comparison found missing, values for the open decisions, and a new build order. **Nothing in it is approved or built.**
- The user decides five questions (section 1 of the plan). Approved parts then move into the GDD, roadmap and decision log.
- Still open: Studio data access (HTTP 401); approval of Stages 2, 8, 9 and map v2.1.
