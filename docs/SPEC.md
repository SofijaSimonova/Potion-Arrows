# Spec: arrows, bottles, fusion (draft 3, for review)

**The player solves:** which colors to create, which cells to empty, and how to group free arrows into exact amounts for the bottles in front of them.

## Board
- A grid. A cell is empty or holds one arrow with a color and a direction (up, down, left, right).
- An arrow is **free** when every cell between it and the edge it points to is empty.

## Bottles
- Sizes 1, 2, 3. Each has a set color, or is **blank** (the player picks the color by what they pour in). Never mixed within one bottle.
- Each level has a fixed queue. **3 slots** are active, and the **next** bottle is shown.
- A filled bottle leaves and the next one takes its slot.

## Moves
1. **Fill:** choose a slot and select exactly as many arrows as its size, all one color, all free **before** any of them leaves. They leave together.
2. **Fuse:** drag arrow A onto arrow B. They must be orthogonal neighbors, face the same direction, and be two *different primary* colors. A's cell empties; B's cell gets the mixed color and keeps the direction. Neither needs to be free.

| Red + Blue | Red + Yellow | Blue + Yellow |
|---|---|---|
| Purple | Orange | Green |

Mixed colors cannot fuse again.

## Fusions: how many, and mistakes
**How the player knows.** A level needs exactly *arrows on the board − space left in the bottles* fusions. There is no on-screen counter (removed by the builder, Session 3): the hints teach fusing, fusing is refused when none are left, and the loss popup says when more fusions were needed.

**At 0, fusing is blocked.** Dragging onto a neighbor bounces back with "No fusions left: every arrow is needed for a bottle."

**A fusion too early, or onto the wrong cell.** The counter can't catch this, so after **every move** the solver checks whether the level can still be won. If it can't, a popup says why, with **Try Again**. Undo (top button) works only while the level isn't announced as lost. Exception: a shortage for a bottle that is still in the queue is announced only once such a bottle is in a slot (or no move is left), so the queue isn't spoiled.

| Why it is lost | Message | Highlight |
|---|---|---|
| Two arrows point at each other and neither can be fused away | "These two block each other for good." | both arrows |
| Too few arrows left of a bottle's color | "Not enough red left for this bottle." | the bottle |
| Bottles full, arrows remain | "A fusion was still needed." | counter |
| Anything else | "The bottles can't be filled in this order anymore." | bottle queue |

The first three are exact reasons. The last one is honest but general. If the solver hits its search limit, the game shows nothing rather than guess.

## Undo
- **2 per level**, with the number left always on screen.
- Reverses the last move, fill or fuse: arrows, bottles, queue and fusion counter all return. Using it twice goes back two moves.
- Works after any move, not only a losing one. It is off before the first move, at 0 left and after winning.
- **Restart** resets the level and gives both undos back.
- Because moves stop as soon as a level is lost, one undo always returns a winnable board. With 0 undos left, the only option is Restart, and the message still says why.

## End of level
- **Win:** every bottle is filled and the board is empty.
- **Lost:** the check above (it includes having no legal move left). Restart is also always available.

## Controls (touch)
- **Fill:** tap arrows to select them, then tap a bottle.
- **Fuse:** drag arrow A onto neighbor B. A disappears, B survives in the new color.

## Levels
3 to 5 handmade levels, each proven winnable by the solver (`game/core/solver.gd`).

| Level | Stage | New idea |
|---|---|---|
| 1 | Escape | Only free arrows can leave; colored size-1 bottles. Blank bottles come later |
| 2 | Batches | Sizes 2 and 3; order matters |
| 3 | Fusion | Drag to fuse a purple arrow; the counter |
| 4 | Combined | A fusion that breaks a deadlock, where the surviving cell matters |
| 5 | Combined | Orange (takes 2), purple, green and "any" bottles, four fusions, only the next bottle shown, harder than Level 4, every loss has a clear reason |

## Out of scope
Shuffling, stacked arrows, fusing mixed colors, unlimited undo, endless mode.

## Open questions for the builder
1. **Counter wording:** "Fusions left" (current), or "Fusions needed" to make clear they must all be used?
