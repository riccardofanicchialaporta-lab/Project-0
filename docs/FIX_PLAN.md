# Fix plan (user, 2026-12-24, night)

The user's prompt, word for word. It replaces older decisions where they conflict (see `DECISIONS.md` from D-136 on). Where the work stands: top of `PROJECT_STATUS.md`.

**Answers the user gave before sleeping:** the Mac stays on all night; up to 2 Opus helpers at once; "With you" is for the pets that fight (Guardians and Raiders), Workers and Harvesters stay on the farm; seeds are picked in the bag, and the last five sit in a small bar on keys 5 to 9 (tap on a phone).

---

Nightgarden can be a great game. The main thing is built, but a lot needs fixing. Make it the best version it can be, with a top-notch user experience.

I'm asleep, so don't wait for me. Decide small things yourself and record them as provisional. If something is blocked, note it and carry on with the rest. My wishes here replace older decisions where they conflict; record each change in docs/DECISIONS.md. Save this prompt as docs/FIX_PLAN.md first.

# 1. Clean up Roblox Studio
End the game that is running now. Then close the other three Roblox Studio windows and keep only the main Project 0 one. Make sure no unsaved work is lost: if a window has any, save it or leave that window open and tell me.

# 2. Pets
- Add one clear pets menu with sections: Guardians (they protect), Workers (farmers), Harvesters and Raiders (thieves). Each section shows the pets I own.
- The menu has two places: "Your farm", with at most 4 pets, and "With you", with at most 1. Both are free for everyone. The slot sold for Robux becomes a 5th farm spot, and anyone who owns it keeps it.
- Every Guardian and every Raider gets its own three attacks plus its ultimate, fitting that animal. Today they share one move from a small list. Rarer pets have better visuals, but never overstimulating.
- When the pet is with me, key 1 uses its first attack, 2 the second, 3 the third, and 4 the ultimate when it is charged. Show the four on screen with their cooldowns and the ultimate's charge. Add matching phone and controller buttons. Pet attacks and choosing seeds must never clash on the same keys.
- Keep fights fair, and check every attack on the server.

# 3. Farm
- A seed can be planted only while the player is holding it, picked from their inventory.
- The farm gets progressively bigger. Check that every step works, is easy to find and visibly adds land.
- There is only one place in the whole game to sell crops. Remove every other one, including the trader at the farm gate.

# 4. Map and Arena
- Put the plaza in the middle of the whole map, with a waterfall in its centre.
- Fix the spacing of everything. Move the Arena further away, so it feels like its own place, and make the walk there clear and pleasant.
- The shops cover the bots today. Nothing may hide them any more.
- Make the Arena bigger, with two 1v1 courts and one 2v2 court. The 2v2 is wanted now, not after launch.
- Each court has circles on the ground, one per player: two for a 1v1, four for the 2v2. Step into a circle and it turns green: that is your spot. Step out and it is free again. When all the circles are taken, a short countdown starts the match. Keep the bot fights working.

# 5. UI
Look at the three newest screenshots in references/ (24 December, 01.31 to 01.33). That UI looks bad: the big tiles, the heavy black outlines, the mix of loud colours, the full-blue More panel and the stack of bars.
- Redesign all of it to look like Snipe for an Animal, but cleaner and more visually appealing. Use my recordings in references/ and compare every screen side by side with them.
- Give it clear order: what matters most stands out, everything else is small and calm, and the screen is never crowded.
- A Shop button opens the things you can buy with Robux straight away.
- If you need more references, list exactly which ones, and I'll send them tomorrow.

# 6. Hatching and movement
- The hatch animations after the punches are underwhelming. Make them overwhelming: a much bigger build-up, break and reveal, and bigger again for rarer pets. Keep the "Fewer flashes" setting working.
- Make the punch animations better, in hatching and in fights: more weight, speed and impact.
- The ring when you jump looks silly. Replace it with something that looks good.

# 7. Tutorial
The tutorial is pretty bad. Rebuild it in two parts, after the changes above, so it matches the finished game.

Part 1, about 2 minutes: farming. Plant, pull, sell and buy.
- Players now get a random pet at the start for no reason, without hatching an egg. Stop that. The first pet comes from an egg they hatch themselves, with the full hatch.

Part 2, straight after: stealing and fighting, taught by a rival bot.
1. The rival has his own farm near yours, with really good crops for a beginner, including a special one, such as Gold or Rainbow.
2. The game lets you steal one. His Guardian pets try to stop you, which shows how Guardians work.
3. He chases you, and you fight while running. You make it home with the crop.
4. Then he comes to steal it back. The game shows that when you see someone stealing your crop, you can start a 1v1. You accept and fight him.
Any player must be able to get through it, also after losing, and the crop stays theirs at the end. New players need a way to fight here, even below Level 5. Use very few words, teach by doing, keep Skip visible, and make sure nobody gets stuck.

# 8. Everything else
Go through the whole game as a new player and as an experienced one. Fix every bug and everything that looks bad, feels bad, is confusing or makes the experience worse, even if I didn't mention it. Don't add big new features that aren't in this prompt or the design documents.

# How to work
- Do the sections in order. After each one, look at it in the running game at PC and phone sizes, run the related tests, save the place, commit and push, and update the top of docs/PROJECT_STATUS.md so a new chat can continue.
- Old saves must load with nothing lost.
- The repo is public, so never commit my videos or screenshots. Never spend money or buy credits, and don't publish the game.
- Keep only as many Studio windows open as a test needs, and close them afterwards. This Mac runs out of memory with four.

# Finished when
Everything above is in the running game, all the saved tests pass in one full run, 2 and 3 player tests work, and a new player can finish both tutorial parts without help and without errors.

In the morning I want a short summary in simple words: what changed, with before and after pictures, the choices you made for me, what is not finished or not tested, and the first five things I should try.

Make visuals look better.
