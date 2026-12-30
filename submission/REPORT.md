<!--
Facts are filled in from the logs: check them. Every [bracket] is yours to write.
One scroll. If a section needs more than 5 lines, cut it. Delete these comments before sending.
-->

# Potion Arrows

**Sofija Simonova** · Genre: **Escape** · Reference: **Arrows – Puzzle Escape** · Play: [itch.io](https://sofijasimonova.itch.io/potion-arrows)

![hero](media/hero.png)

## At a glance

| | |
|---|---|
| **One-line pitch** | [A sentence a player would understand] |
| **What the player solves** | Before: [Arrows]. Now: [Potion Arrows] |
| **Why it works** | [The feeling it creates] |
| **The moment that would stop a scroll** | [3 seconds of gameplay you would put in an ad] |
| **Content** | 5 levels |
| **Time spent** | [hours, honestly] |
| **My grade** | **[1-100] / 100** · [one-line reason] |

## 1 · Why this genre

- **What the reference game does brilliantly:** [one thing]
- **What it leaves on the table:** [the gap your twist uses]

## 2 · The twist

| | Reference game | My game |
|---|---|---|
| **The decision** | [...] | [...] |
| **Fail state** | [...] | [...] |
| **The "wow" moment** | [...] | [...] |

![twist](media/twist.png)

## 3 · What changed and why

| # | What I changed | Why (evidence) | Result |
|---|---|---|---|
| 1 | Fusion: from arrows facing each other to neighbors facing the same direction | Facing arrows always block each other, so fusing would be forced | Fusion became a choice: which color, and which cell to empty |
| 2 | Animated hand demos for tap and drag | 4 testers did not read the text or find the controls | The next new player poured and fused without help |
| 3 | A blocked potion lunges and its blocker flashes | A tester said exit paths needed explaining | The next new player understood they had to clear the blocker |
| 4 | Level 5 rebuilt four times | My playthroughs: unclear losses, then too predictable, then not hard enough | Every way to lose now has a specific reason (checked by a test) |
| 5 | Artwork, filling and completion animations, sounds | A finished bottle was not obvious; I wanted real art | A later tester found it clear and easy to understand |

**Dropped idea:** shuffling and stacked arrows · too many mechanics, and shuffling could break a plan or make a level unsolvable

**Playtests:** 6 people · [the most surprising thing a tester did]

## 4 · How I used AI

**Tools:** Claude Code (code, tests, solver, level generator, sounds generated in code), ChatGPT (art)

**My process in one line:** [your words]

**My most useful prompt:**
```
[paste]
```

**Where AI was wrong and what I did:**
- Its first Level 5 let players lose without knowing why. I rejected it ([4d7d809](https://github.com/SofijaSimonova/Potion-Arrows/commit/4d7d809), replaced in [0361435](https://github.com/SofijaSimonova/Potion-Arrows/commit/0361435)).
- It added an Undo button to the loss popup that I had not asked for. I had it removed ([ccd0983](https://github.com/SofijaSimonova/Potion-Arrows/commit/ccd0983)).

**What I decided or did myself:** [be specific, e.g. same-direction fusion, 3 bottle slots, 2 undos, what you cut, the art, the playtests]

## 5 · Self-assessment

| Category | Max | My score | One line why |
|---|---|---|---|
| Twist | 20 | [ ] | [ ] |
| AI orchestration | 20 | [ ] | [ ] |
| Game value | 20 | [ ] | [ ] |
| Iteration | 15 | [ ] | [ ] |
| Gaming understanding | 10 | [ ] | [ ] |
| Judgment + honesty | 10 | [ ] | [ ] |
| Build quality | 5 | [ ] | [ ] |
| **Total** | **100** | **[ ]** | |

**The weakest part of my game is:** [be honest, this helps your score]

**With one more day I would:** [one line]

**Asset credits:** Art generated with ChatGPT. Font: Almendra (SIL Open Font License). Sounds generated in code. Engine: Godot 4.
