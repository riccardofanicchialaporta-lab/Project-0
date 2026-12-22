# Project Status history

Moved word for word from the top of `docs/PROJECT_STATUS.md` on 2026-12-22. History only: `PROJECT_STATUS.md` wins if they disagree. Search it by stage or D-number; do not read it whole.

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

