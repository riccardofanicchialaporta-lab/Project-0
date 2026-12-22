# Best-possible-version checklist (D-075)

The user's standing instruction: **every stage is finished as the best possible version it can be.** Run this checklist before calling a stage done and before presenting it for approval. Fix every gap that is inside the stage's scope. Name every gap that belongs to a later stage. Report the result honestly.

Placeholder art (simple parts, native UI, no ForgeGUI) is allowed during the functional core. Low quality is not.

## 1. Fun and feel
- Is the core action satisfying to repeat? Is there clear feedback the moment the player acts: a sound or visual cue, a number popping up, a state change?
- Is the pacing right? No dead waiting without something to do; no grind with no goal in sight.
- Does the player always know what to do next and why it is worth doing?

## 2. Clarity and onboarding
- Can a brand-new player understand the stage with no explanation from us? Prompts, labels, signs and HUD text say what something does, what it costs and why an action failed.
- Every refusal gives a plain reason and, where possible, what to do about it.
- Does every new feature have its lesson from `docs/TUTORIAL.md`, clear to someone who has never played Roblox (pictures first, at most 7 words)? See D-088.
- Does the stage keep the one core loop (Plant → Harvest → Sell → Upgrade) clear within a minute, and feed one of its steps? See GDD §2.0 (D-077).

## 3. Fits the connected world (mission check)
- Does it make the farming-and-collection world richer, more social or more meaningful, and does it link to the economy, risk, pets or progression rather than standing alone?

## 4. Correctness and edge cases
- Every acceptance item in docs/DEVELOPMENT_ROADMAP.md for the stage is met.
- Bad input, spam, disconnecting mid-action, rejoining, full inventory or slots, zero Coins, max level, and old or missing save data are all handled.

## 5. Security and data safety
- Server-authoritative; nothing valuable is trusted from the client; rate limits; atomic grants; saved data is versioned and cleaned on load (.claude/rules/roblox-security.md).

## 6. Multiplayer and performance
- Works with several players at once (16-player servers): no shared-state bugs, no per-frame waste, no unbounded growth in parts, connections or remote traffic.
- Test with more than one player whenever Studio allows (Team Test or a local server with 2+ players). If it was not tested, say so.

## 7. Cross-device
- Usable on PC, phone and tablet, and with a controller: prompt distances, button sizes, readable text.

## 8. Tuning
- Placeholder numbers are sensible, consistent with each other, and kept in one config place; the intended pacing is written down.

## 9. Evidence
- Real tests run (focused and regression), real results recorded, the diff inspected, an independent review for high-impact work, and views or screenshots for anything visual.

Stage report line: `Best-possible check: 1 ✓ 2 ✓ 3 ✓ 4 ✓ 5 ✓ 6 (one player only) 7 ✓ 8 ✓ 9 ✓; open gaps: …`
