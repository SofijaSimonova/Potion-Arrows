# Spec: arrows, bottles, fusion (draft 2, for review)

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
2. **Fuse:** tap arrow A, then arrow B. They must be orthogonal neighbors, face the same direction, and be two *different primary* colors. A's cell empties; B's cell gets the mixed color and keeps the direction. Neither needs to be free.

| Red + Blue | Red + Yellow | Blue + Yellow |
|---|---|---|
| Purple | Orange | Green |

Mixed colors cannot fuse again.

## End of level
- **Win:** every bottle in the queue is filled and the board is empty.
- **Stuck:** no legal fill (for the 3 active bottles) and no legal fuse. Show Restart.
- Restart is always available, because a level can become unwinnable while moves remain.

## Fusions: how many, and mistakes
**How the player knows.** A counter shows **Fusions left**. It equals *arrows on the board − space left in the bottles*, so it is exact: the level needs that many fusions, no more and no fewer. Filling never changes it; each fusion lowers it by one. The first fusion level says: "Use every fusion to clear the board."

**At 0, fusing is blocked.** Dragging onto a neighbor bounces back with "No fusions left: every arrow is needed for a bottle."

**A fusion too early, or onto the wrong cell.** The counter can't catch this, so after **every move** the solver checks whether the level can still be won. If it can't, the game says so at once, says why, and offers **Take back** (that one move) or **Restart**. Because the warning comes right after the move that caused it, taking it back always returns a winnable board.

| Why it is lost | Message | Highlight |
|---|---|---|
| Two arrows point at each other and neither can be fused away | "These two block each other for good." | both arrows |
| Too few arrows left of a bottle's color | "Not enough red left for this bottle." | the bottle |
| Bottles full, arrows remain | "A fusion was still needed." | counter |
| Anything else | "The bottles can't be filled in this order anymore." | bottle queue |

The first three are exact reasons. The last one is honest but general. If the solver hits its search limit, the game shows nothing rather than guess.

## End of level
- **Win:** every bottle is filled and the board is empty.
- **Lost:** the check above. Restart is also always available.

## Controls (touch)
- **Fill:** tap arrows to select them, then tap a bottle.
- **Fuse:** drag arrow A onto neighbor B. A disappears, B survives in the new color.

## Levels
3 to 5 handmade levels, each proven winnable by the solver (`game/core/solver.gd`).

| Level | Stage | New idea |
|---|---|---|
| 1 | Escape | Only free arrows can leave; size 1 bottles |
| 2 | Batches | Sizes 2 and 3; order matters |
| 3 | Fusion | Drag to fuse a purple arrow; the counter |
| 4 | Combined | A fusion that breaks a deadlock, where the surviving cell matters |
| 5 | Combined | Blank bottles, several fusions, tight order |

## Out of scope
Shuffling, stacked arrows, fusing mixed colors, multi-step undo, endless mode.

## Open questions for the builder
1. **Take back after a losing move:** keep it (suggested, but it makes trial and error easier), or only explain and Restart?
2. **Counter wording:** "Fusions left", or "Fusions needed" to make clear they must all be used?
