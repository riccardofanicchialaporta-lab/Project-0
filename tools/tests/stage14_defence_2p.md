# Stage 14 raid test with 2 players (about 10 minutes)

Needs two real players, or Studio: Test > Clients and Servers > 2 players. First set `ServerStorage.UseTestStore = true`.
Both players at Level 5 or higher (hook `SetLevel`), not on each other's friends or helper list. Player A owns a Guardian that is out and a ripe crop.

1. B holds Steal at A's crop. **Expect:** A sees the red card with B's name within a second, wherever A is. The Guardian runs to B and its bite breaks the grab.
2. A presses Roar, then Haste. **Expect:** B is slow for 2 s, then the Guardian is faster. Both buttons count down 30 s.
3. A presses Defend from the market. **Expect:** A stands on the farm at once. A and B can hit each other there, not outside it. A second press in the same raid is refused.
4. B beats the Guardian. **Expect:** it rests 20 s, and a second Guardian (if out) comes after 3 s.
5. B takes the crop and walks home. **Expect:** 30% slower (16.8 walking, 25.2 running); the crop arrives exactly once, or goes back to A when B is knocked down.
6. B leaves in the middle of a grab, then again while carrying. **Expect:** the crop is back with A, the card goes away.
7. A leaves while B is raiding. **Expect:** the raid ends, no pet body is left, no errors in the console.
8. A raises the Ward. **Expect:** B cannot start a raid.
9. A third player C hits B on A's farm. **Expect:** only the normal chase rules.

Count 20 thefts where A does nothing: a Level 1 Guardian should win about 1, a Level 15 one about 6 (D-135).
