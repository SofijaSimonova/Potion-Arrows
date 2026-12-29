# Iterations

One row per meaningful change. Claude appends here at the end of each session (`/session end`).

## Reference game: Arrows – Puzzle Escape (Session 1)
Builder's observations, recorded after the twist was chosen.

- **First 10 seconds:** The objective was fairly easy to understand because the arrows show which way they need to move. I could quickly figure out that I needed to select arrows with a clear path to the edge. The controls were simple and I didn't need much explanation.
- **Aha moment:** I couldn't just select any arrow I wanted. Some were blocked by others, so I had to remove them in a specific order. I started looking at the whole board instead of individual arrows.
- **Fail state / planning:** Some arrows are blocked by others, so they have to be removed in a valid order.
- **Liked / didn't like:** I liked the simple main mechanic and that difficulty comes from planning the order, not from complicated controls. After understanding it, some levels started feeling repetitive. Another mechanic that changes how players approach the board could make it more interesting.

## Playtest 1 (Session 2): four testers, Testers A-D, on the build with Levels 1-3
Before the hand demos were added. Builder's observations for the group:

- **Where they got stuck:** they did not intuitively understand that you tap a potion and then tap the bottle, or that you drag one potion onto another to fuse.
- **What surprised the builder:** none of the four really paid attention to the written instructions. The main problem was understanding the controls, not the mechanics.
- **Builder's own phone test:** dragging, fusion, bottle filling, Undo, Restart and losing all worked without issues.

**Comments per tester** (lightly reworded by the builder for clarity, feedback unchanged):

- **Tester A:** "The instructions were technically there, but they weren't noticeable enough. I liked the batch-selection mechanic because it requires you to inspect the arrows and their directions before deciding which ones to select. I also liked that color mixing is only possible when the arrows are pointing in the same direction. It adds another layer of planning to the game."
- **Tester B:** "The instructions weren't clear enough, particularly when it came to selecting the arrows and the bottle they should go into. I also think the game should explain that players need to pay attention to the paths the arrows can take when leaving the board. On the positive side, I found the color-mixing mechanic quite unique and interesting."
- **Tester C:** "It took me some time to notice the instructions on the screen, so I wasn't always sure what I was supposed to do next. I really liked the color-mixing concept. I also think combining two different puzzle mechanics, the block/unblock mechanic and filling potion bottles, makes the game more interesting and gives it more depth."
- **Tester D:** "I wasn't sure about the correct order for filling a bottle when a batch required multiple arrows. Potion–bottle–potion–bottle, or potion–potion–bottle? This wasn't immediately clear to me. One thing I really enjoyed, though, was the satisfying feeling of completing a level."

## Playtest 2 (Session 3): Tester E, a new player, after the hand demos and bump-and-flash
Builder's notes.

- **Controls:** understood pouring and fusion without any help, and completed the Level 2 batches, including the bottle that takes three.
- **Blocked potions:** after the visual feedback, understood they had to find and remove the potion in the way.
- **Interest:** wanted to continue after Level 3, but said the game might start to feel repetitive after about 15-20 minutes. Suggested gradually increasing the difficulty, which was already the plan.
- **Builder's takeaway:** the visual tutorials seem to have addressed the confusion around the controls. Next priority: enough variety and harder puzzles in the later levels.

| # | Session | Version | What changed | Why (evidence) | Result |
|---|---|---|---|---|---|
| 1 | 1 | twist v1 (paper) | Escape genre + exact-size batches into potion bottles. Facing arrows (→ ←) fuse into a new color. Also: shuffling and stacked arrows. | Builder's first idea. | Changed after twist test. |
| 2 | 1 | twist v2 (chosen) | Adjacent arrows of different primary colors facing the **same** direction fuse; the player picks which cell survives. 3 bottle slots. | Builder saw that → ← always blocks, so fusing would be forced, not a choice. | Fusion is now a decision: which color, and which cell to empty. |
| 3 | 1 | twist v2 | Dropped shuffling and stacked arrows. | Builder: too many mechanics would complicate the game; better to make fusion and the core work well. Twist test also flagged that shuffling could break plans or make levels unsolvable. | Smaller scope. |
| 4 | 1 | spec draft 2 | Fusions-left counter, drag to fuse, fusing blocked at 0, solver check after each move with a reason and a one-move take back (proposed). Levels go escape, batches, fusion, combined. | Builder: players should not feel they made an irreversible mistake without understanding why. | In review. |
| 5 | 1 | spec draft 3 | 2 undos per level, any move, counter shown. Moves stop once a level is lost. Replaces the proposed take back after a losing move. | Builder: keeps the game challenging while still letting players recover from mistakes. | In review. |
| 6 | 1 | v0.0 (end of Session 1) | Touch-test web build, twist chosen, spec draft 3, rules model, solver and game state. No game visuals yet. | Test the web export on a phone first, and review the spec and solver before building screens (builder's call). | Test build works on the builder's phone: each tap leaves a dot. 36 headless checks pass. No playtests yet. |
| 7 | 1 | reference comparison | No design change. Compared the chosen twist with Arrows: there the player works out a valid removal order for blocked arrows; here also which colors to make, which cells to empty and how to batch for the bottles. | Builder played Arrows: clear in 10 seconds, but some levels felt repetitive. | Supports adding a mechanic that changes how the board is read. To be checked in playtests. |
| 8 | 2 | v0.1 grey box | Level 1 bottles changed from blank ("Any") to specific colors. Blank bottles move to a later level. | Builder played Level 1 and wanted colored bottles, with "any" introduced later. | Level 1 now teaches clear paths and color match. |
| 9 | 2 | v0.1 grey box | A filled bottle now fills with color, shows a tick, slides off the screen and the next one slides in. | Builder played Level 1: bottles never visibly changed or got replaced, so completion was not clear. | To be confirmed by the builder on the new build. |
| 10 | 2 | v0.1 grey box | Trial: arrows drawn as mini potion bottles with a direction arrow; on a pour they leave the board, fly to the bottle and pour in. | Builder's idea: it should look like pouring liquid into the potions. | To be judged by the builder on the new build. |
| 11 | 2 | v0.1 grey box | Level 2: bottles of 2 and 3, batches pour together; winning leads to the next level. Laid out so no move order can get stuck. | Spec level plan (batches before fusion); builder approved moving on. Stuck-proof because Restart and Undo are not on screen yet. | To be playtested by the builder. |
| 12 | 2 | v0.2 grey box | Drag to fuse, Fusions left counter, Undo (2), Restart, loss message with highlight, Level 3 (first fusion). Loss reason now says when a mixed color can no longer be made. | Builder approved fusion with undo and restart. The AI laid Level 3 out so one natural mistake (pouring the needed red) loses, to teach the counter and undo. | To be playtested by the builder. |
| 13 | 2 | v0.3 grey box | Animated hand demos: tap potion then bottle (Level 1), drag to fuse (Level 3). Hint text shortened. | Playtest 1: none of 4 testers read the instructions; they did not discover tap-then-bottle or drag-to-fuse. | To be retested with a new player. |
| 14 | 2 | v0.3 grey box | Hand demo for Level 2: taps two potions (they light up), then the bottle. Selection message now points to the bottle's dots. | Builder wants batch selection shown visually before more testers try it, following Playtest 1. | To be tested with new players. |
| 15 | 2 | v0.3 grey box | Tapping a blocked potion now makes it lunge and shake, and the potion in its way flashes red. | Tester B: the game should explain that players must watch the exit paths. Testers did not notice text. | To be tested with new players. |
| 16 | 2 | v0.3 (end of Session 2) | Levels 1-3 playable with pouring, fusion, Undo, Restart, loss reasons, hand demos and blocked-potion feedback. Levels 4-5, art and sound not built. | Playtest 1 (4 testers): color mixing was liked, but the controls and written instructions were not clear. | All headless tests pass. Builder confirmed the Level 1-3 build works on their phone; the hand demos and bump-and-flash are not yet tested on a phone or with new players. |
| 17 | 3 | v0.3 | No change to the controls. Priority set for Levels 4-5: more variety and rising difficulty. | Playtest 2: Tester E needed no help with pouring, fusion or batches, but expects repetition after 15-20 minutes. | Visual tutorials worked for 1 new player. Levels 4-5 to be built. |
| 18 | 3 | v0.4 | Level 4: 5x5, two fusions, two deadlocks, a green mix, and one blue that can be wasted on the wrong color. | Playtest 2: later levels need more variety and difficulty. Solver measure: random play wins 85% on Level 3 and 6% on Level 4; 5 of 7 opening moves lose. | To be played and approved by the builder. |
| 19 | 3 | v0.4 | Mixed-color bottles show their recipe as two color dots. | AI noticed nothing on screen said blue + yellow = green; earlier playtests showed text goes unread. | To be playtested. |
| 20 | 3 | v0.4 | Level 5: three fusions, all three mixed colors, two "any" bottles. Found with a level generator (game/tools/generate_level.gd) filtered by the solver. Deferred: a more noticeable losing animation. | Builder: Level 4 is about right and its losses are understandable; the losing animation is not worth time now. Solver measure for Level 5: random play wins 1%, 6 of 10 opening moves lose. | To be played by the builder. |
| 21 | 3 | v0.4 | Dropped the first Level 5 (8 bottles, two "any"). New Level 5: whole queue visible (4 bottles), three fusions into orange, one "any" bottle; a test checks that every possible loss has a specific reason. | Builder: too big a jump; you could lose without understanding why, and unexpected deadlocks should not be the difficulty. In the old level about a third of random-game losses got only a vague message. | New level: no vague losses, 5 of 12 opening moves lose, random play wins 4%. To be played by the builder. |
| 22 | 3 | v0.4 | Third Level 5: purple twice and green once, 5 possible fusions of which 3 are right, a blue and a yellow each wanted by two fusions; whole queue visible. Generator now improves near-misses step by step. | Builder: the second Level 5 was too easy and predictable with one color combination; wants a middle ground with real choices and understandable losses. | No vague losses, 6 of 11 opening moves lose, random play wins about 4%. Only one winning set of fusions. To be played by the builder. |
| 23 | 3 | v0.4 | Fourth Level 5: orange, purple, green, "any" and one red bottle; three fusions; all waiting bottles listed. Dropped the rule that the "any" bottle needs two winning colors. | Builder: Level 5 should have orange, purple and green bottles to make, plus an "any" bottle, and be harder than Level 4. | No vague losses. Random play wins 2-4% (Level 4: 6%); 21 of 31 opening moves lose. To be played by the builder. |
