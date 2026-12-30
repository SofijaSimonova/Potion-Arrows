# Potion Arrows

**Sofija Simonova** · Genre: **Escape** · Reference: **Arrows – Puzzle Escape** · Play: [itch.io](https://sofijasimonova.itch.io/potion-arrows)

<img src="media/hero.png" alt="Level 5 at the start" width="280">

## At a glance

| | |
|---|---|
| **One-line pitch** | Select matching arrows in batches, fuse colors and fill potion bottles to escape each puzzle in this magical escape game. |
| **What the player solves** | Before: Find a clear path for each arrow to escape. Now: Plan escapes, fuse colors and fill bottles in the correct combinations. |
| **Why it works** | Every move matters. A decision that frees one arrow can also change the colors and possibilities available later. |
| **The moment that would stop a scroll** | Drag two matching-direction arrows of different colors together and watch them fuse into a new color. |
| **Content** | 5 levels |
| **Time spent** | 8 hours |
| **My grade** | **75 / 100** · A distinctive mechanic and a complete game, with room for more levels and deeper difficulty progression. |

## 1 · Why this genre

- **What the reference game does brilliantly:** Its simple directional rules make the player inspect the board and think about the order in which arrows can escape.
- **What it leaves on the table:** I wanted to introduce another layer of decision-making, where clearing the board also involves managing colors and bottle requirements.

## 2 · The twist

| | Reference game | My game |
|---|---|---|
| **The decision** | Which arrow can escape next? | Which arrow should escape, and which different-colored arrows should be fused to create the colors needed for the bottles? |
| **Fail state** | Incorrect decisions cost hearts. Running out of hearts results in losing the level. | Running out of valid moves or making decisions that leave the remaining bottle requirements impossible to fulfill. |
| **The "wow" moment** | Finding a path through a blocked board. | Fusing two arrows into a new color and using that result to complete a bottle. |

<img src="media/twist.png" alt="Dragging a red potion onto a blue one to fuse them" width="280">

## 3 · What changed and why

| # | What I changed | Why (evidence) | Result |
|---|---|---|---|
| 1 | Fusion: from arrows facing each other to neighbors facing the same direction | Facing arrows always block each other, so fusing would be forced | Fusion became a choice: which color to create and which cell to free. |
| 2 | Animated hand demos for tap and drag | 4 testers did not read the text or find the controls | The next new player poured and fused without help |
| 3 | A blocked potion lunges and its blocker flashes | A tester said exit paths needed explaining | The next new player understood they had to clear the blocker |
| 4 | Level 5 rebuilt four times | My playthroughs revealed unclear losses, then a puzzle that was too predictable, then one that wasn't challenging enough. | Every way to lose now has a specific reason (checked by a test) |
| 5 | Artwork, filling and completion animations, sounds | A finished bottle was not obvious; I wanted the game to have its own visual identity. | A later tester found it clear and easy to understand |

**Dropped idea:** Shuffling and stacked arrows · I decided against adding more mechanics because they increased complexity, and shuffling could disrupt a plan or make a level unsolvable.

**Playtests:** 6 people across development, including earlier versions. One person tested the final art build. One interesting piece of feedback was that the most engaging part was having to think before making a move, rather than simply reacting to the board.

## 4 · How I used AI

**Tools:** Claude Code (code, tests, solver, level generator, sounds generated in code), ChatGPT (art)

**My process in one line:** I made the design decisions, used AI to help implement them, tested the game myself and with others, then used feedback to revise the mechanics and levels.

**My most useful prompt (condensed):**
```
Facing arrows always block each other, so fusing them would be forced; fuse same-direction neighbors instead, so it is a strategic choice.
```

**Where AI was wrong and what I did:**
- Its first Level 5 let players lose without knowing why. I rejected it ([4d7d809](https://github.com/SofijaSimonova/Potion-Arrows/commit/4d7d809), replaced in [0361435](https://github.com/SofijaSimonova/Potion-Arrows/commit/0361435)).
- It added an Undo button to the loss popup that I had not asked for. I had it removed ([ccd0983](https://github.com/SofijaSimonova/Potion-Arrows/commit/ccd0983)).

**What I decided or did myself:** I chose the same-direction fusion rule, the three bottle slots, two limited undo uses and the color combinations. I decided which mechanics to remove, designed the game's direction, reviewed the generated artwork and used playtesting feedback to guide changes.

## 5 · Self-assessment

| Category | Max | My score | One line why |
|---|---|---|---|
| Twist | 20 | 16 | Fusion adds a meaningful decision to the original escape mechanic. |
| AI orchestration | 20 | 15 | I used AI throughout development but reviewed and corrected its output. |
| Game value | 20 | 13 | The game is playable and has five levels, but could offer more content. |
| Iteration | 15 | 12 | I made several meaningful changes based on testing and feedback. |
| Gaming understanding | 10 | 7 | I considered progression, difficulty and player guidance. |
| Judgment + honesty | 10 | 8 | I rejected unsuitable AI suggestions and kept testing limitations visible. |
| Build quality | 5 | 4 | The final build and tests work, although broader final-build playtesting was limited. |
| **Total** | **100** | **75** | |

**The weakest part of my game is:** The limited number of levels and the possibility that the gameplay may become repetitive after extended play.

**With one more day I would:** Add more levels with greater variety in puzzle solutions and difficulty, and conduct more playtesting on the final build.

**Asset credits:** Artwork generated with ChatGPT. Font: Almendra (SIL Open Font License). Sounds generated in code. Engine: Godot 4.
