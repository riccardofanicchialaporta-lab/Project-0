# Market research — popular Roblox games vs Nightgarden

**Checked:** 2026-12-16. Player counts are one snapshot from a third-party tracker, so treat them as approximate. Game descriptions come mostly from guide sites and video summaries; nobody on this project played the games for this report.
**Status:** research and evidence only. What was approved from it is in `SUCCESS_PLAN.md` (D-078). Do not build from this file.
**Rule:** take the principle, never the content. No copied names, characters, art, maps, UI, music or distinctive mechanics. Roblox also reduces the reach of games that closely resemble existing ones (source 1).

## 1. What is popular now

| Live rank | Game | Playing (approx.) | Loop in one line |
|---|---|---|---|
| 1 | Anime Pixel Legends | 1.3M | summon a squad → it auto-fights waves → earn → summon and upgrade |
| 2 | Steal An Egg | 745K | steal an egg without being caught → hatch → pet earns cash → get faster → steal farther |
| 3 | Brookhaven | 431K | free role-play with friends |
| 4 | Adopt Me! | 423K | raise, collect and trade pets |
| 6 | Snipe For Animals | 221K | shoot an animal → it earns cash in your pen → more range → rarer animals |
| 10 | Steal a Brainrot | 141K | collect earners → steal other players' → protect yours |
| 17 | Throw An Egg Into Space | 90K | throw an egg with a timing tap → it hatches → pet earns cash → throw higher |
| 27 | The Strongest Battlegrounds | 60K | fight other players with short combos → charge an ultimate |
| 72 | Grow a Garden | 21K | plant → sell → buy rarer seeds; grows while you are away |

Source: statroblox.com/leaderboards/playing.

Notes:
- Grow a Garden still has about 36 billion visits but is far below its 2025 peak (reported in the millions). Farming on its own is proven, but it is no longer the new thing.
- MassivelyOP reported on 2026-08-29 that Steal An Egg had been removed by Roblox over a video-scrolling feature. The tracker shows it live now, so it returned or was re-released. How was not verified.
- "Shoot for an animal" was read as the Snipe / Shoot Arrows For Animals type, and "the greatest battlegrounds" as The Strongest Battlegrounds.

## 2. What Roblox itself rewards

Roblox's discovery guide (source 1) lists these as the **most important** signals for the Home page:
1. Play-through rate: people click the game when they see it.
2. First-play bounce rate: people leaving within 60 seconds, or within 61–180 seconds, counts against the game.
3. Days played per user: day 1, days 2–7 and days 8–28.
4. Playtime per user, counted up to 60 minutes a day.

Also important: coming back to play with friends, qualified play sessions, days with spending, and Robux spent.

## 3. What the hits share, and where Nightgarden stands

| What the hits do | Nightgarden today | Gap |
|---|---|---|
| The title says what you do | "Nightgarden" sets a mood only | **Large** |
| One loop, understood in seconds | Plant → harvest → sell → upgrade, with a next-step line and green beam | Small |
| First reward almost at once | First harvest about 70–80 s after joining, first Coins about 90–100 s (estimated from walk and boosted growth times) | **Large**: inside Roblox's bounce window |
| The main action is fun by itself (throw, shoot, sneak) | Hold E to plant and harvest | **Large** |
| A big, tense reveal | Eggs show odds; sizes and mutations exist, with little ceremony | Medium |
| Earn while away | Crops grow offline (8 h cap) | None for farming |
| The next goal is visible and tempting | Next expansion shown; only one crop and one egg so far | Medium (content) |
| A collection index with rewards | Pet list only | **Large** |
| Reasons to return: daily gift, codes, weekly updates, live events | None built or planned in the GDD or roadmap | **Large** |
| Other players create stories (stealing, showing off, trading) | Planned: raids in Stage 15 | **Large** until then |
| New players protected from strong ones | Planned raid protections; nothing built | Design it with Stage 13 |

## 4. Lessons from the four inspiration games

- **Snipe / Shoot For Animals:** one aimed action gives the prize, and one number (range) opens the next area. Lesson: a skilful moment inside the main action, plus one clear power number.
- **Grow a Garden:** very simple farming, offline growth, shop restocks, mutations, weather and live events. Lesson: the garden changes while you are away, and there is a reason to return at a set time.
- **Throw An Egg Into Space:** a one-tap timing meter, a suspenseful landing, and the pet walks home with you. Lesson: easy to do, satisfying to do well, and the reveal is the show.
- **The Strongest Battlegrounds:** a short readable combo, block, dash and one big ultimate. Lesson: few buttons with depth. Video comments complain of newcomers being bullied, so Nightgarden needs new-player protection.

## 5. Does Nightgarden have potential?

**Yes, as a smaller game than the one planned. Not yet as it stands.** This is a judgement, not a forecast; most Roblox games never find an audience.

- **For:** farming, pets and stealing from players are each proven. Growing something yourself and then having to defend it gives the theft more meaning. The server-side base is sound.
- **Against:** the first minute is slow, the main action is plain, and the part that makes the game different (raids) does not exist until Stage 15. The full plan is 26 stages plus final art, which is far bigger than any hit above, and trends move in weeks.
- **Main recommendation:** after the pending approvals, aim for a small playable test built around farm + pets + stealing crops, and let real players decide what comes next. Arena, Ranked and Animal Farm would follow if that is fun. This changes the approved stage order, so it needs the user's decision.

## 6. First idea list (replaced by `SUCCESS_PLAN.md`)

1. **Faster first minute:** the first crop is ready in about 15 seconds and a first pet comes within 2 minutes.
2. **A fun harvest:** a timing pull; a perfect pull gives a bonus.
3. **A big reveal** for eggs, giant crops and mutations, seen by nearby players.
4. **Crop and pet index** with rewards for filling it.
5. **Reasons to return:** daily gift, night and weather events, shop restocks, codes.
6. **Crop stealing earlier** in the build order, with new-player protection.
7. **A title or subtitle that says the action**, for example "Nightgarden: Grow and Steal".

Suggested first picks: 1, 2 and 6.

## 7. Second research pass (2026-12-16, later the same day)

- **Roblox's own charts agree with the tracker** at a second check: Anime Pixel Legends 1.32M, Steal An Egg 715K (so it is live), Snipe For Animals 219K, Steal a Brainrot 143K, Throw An Egg Into Space 87K. Throw An Egg Into Space is also #2 on Roblox's Top Trending chart.
- **Next-day return:** GameAnalytics gives a median of 10.3% for large, established Roblox games (source 9).
- **First session:** Roblox advises a brief tutorial, a joyful moment after the first loop, a preview of progress, and reaching the fun within 5 minutes (source 10). It prefers arrows and highlights to text (source 11).
- **Updates:** Roblox describes small updates every 2–4 weeks and bigger ones every 2–3 months as common (source 10).
- **Stealing:** in Steal a Brainrot the base locks for 60 s at a time, the thief is slowed, the owner is alerted, and attacking the thief sends the item home (source 12). Grow a Garden sells theft for Robux.
- **Return hooks:** Grow a Garden's seed shop restocks every 5 minutes (source 13) and every server shares the same weather. Steal An Egg's eggs reset every 5 minutes.
- **Eggs and Robux:** random items bought with a currency that can be bought with Robux count as paid random items, with extra rules (source 14). Nightgarden avoids this by never selling Coins.

The approved plan built from this research is `SUCCESS_PLAN.md`.

## 3. Pets and ultimates in viral games (checked 2026-12-18)

- **Steal An Egg:** pet names join an animal with a place or sky word (for example Cosmic Gorilla, Glacier Elk, Luminous Abyss Shark). Rarities climb past Mythic to Secret, Divine and Eternal. Sources 16, 17.
- **Grow a Garden:** the most wanted pets each do one surprising thing: Dragonfly turns a fruit gold, Raccoon copies a fruit from another player's plot, Queen Bee refreshes another pet's ability. Source 18.
- **Pet Simulator 99:** chase pets are huge or extremely rare, around 1 in 5,000,000. Source 19.
- **The Strongest Battlegrounds:** loved ultimates fill the screen, and Death Counter punishes whoever attacks at the wrong moment. Source 20.
- Little written detail was found on rare animals in Throw An Egg Into Space and Snipe For Animals.

How this was used: `PET_CATALOGUE.md` section 7. Ideas only; none of these names, pets or moves is copied.

## Sources

1. Roblox discovery guide: https://create.roblox.com/docs/discovery
2. Live chart: https://statroblox.com/leaderboards/playing
3. Throw An Egg Into Space: https://allthings.how/throw-an-egg-into-space-starter-guide-roblox/
4. Shoot Arrows For Animals: https://allthings.how/roblox-shoot-arrows-for-animals-starter-guide-shot-power-and-bows/
5. Snipe For Animals: https://snipeforanimalsdb.wiki/beginner-guide
6. Steal An Egg (YouTube guide): https://www.youtube.com/watch?v=MR0eKKh6W6o
7. Steal An Egg removal report: https://massivelyop.com/2026/08/29/roblox-clamps-down-on-gen-ai-brainrot-scrolling-games-after-steal-an-egg-goes-viral/
8. Anime Pixel Legends: https://allthings.how/anime-pixel-legends-units-and-upgrades-guide-roblox/
9. GameAnalytics 2026 Roblox report: https://www.gameanalytics.com/reports/2026-roblox-report
10. Roblox retention guide: https://create.roblox.com/docs/production/analytics/retention
11. Roblox onboarding techniques: https://create.roblox.com/docs/production/game-design/onboarding-techniques
12. Steal a Brainrot wiki page: https://roblox.fandom.com/wiki/BRAZILIAN_SPYDER/Steal_a_Brainrot
13. Grow a Garden seed shop: https://growagarden.fandom.com/wiki/Seed_Shop
14. Roblox paid random items policy: https://create.roblox.com/docs/production/monetization/paid-random-items
15. Roblox charts: https://www.roblox.com/charts
16. Steal An Egg pets: https://stealanegg.fandom.com/wiki/Pets
17. Steal An Egg pet list: https://www.stealanegg.pet/
18. Grow a Garden pets: https://growagarden.fandom.com/wiki/Pets
19. Pet Simulator 99 Mystical Kitsune: https://pet-simulator.fandom.com/wiki/Mystical_Kitsune_(Pet_Simulator_99)
20. The Strongest Battlegrounds: https://the-strongest-battlegrounds-rblx.fandom.com/wiki/The_Strongest_Hero
