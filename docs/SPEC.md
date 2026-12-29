# Spec: arrows, bottles, fusion (draft for review)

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

## A consequence to know: the fusion budget
Bottles hold a fixed number of arrows, and each fusion removes one arrow from that total. So to clear the board:

> **fusions = arrows on the board − total bottle capacity**

Each level therefore allows an exact number of fusions. One too many makes it unwinnable.

## Controls (touch)
- Tap arrows to select, then tap a bottle to pour. The selection must match its size.
- Fusing needs its own gesture so it isn't confused with selecting. **Open question, see below.**

## Levels
3 to 5 handmade levels, each proven winnable by the solver (`game/core/solver.gd`).

| Level | Teaches |
|---|---|
| 1 | Free arrows, bottle sizes 1 and 2 |
| 2 | Same-color batches and order |
| 3 | First fusion (a purple bottle) |
| 4 | Fusion to break a deadlock |
| 5 | Blank bottles and the fusion budget |

## Out of scope
Shuffling, stacked arrows, fusing mixed colors, undo, endless mode.

## Open questions for the builder
1. **Fuse gesture:** drag A onto B (suggested: the drag direction shows which cell survives), or a "Fuse" toggle and two taps?
2. **Fusion budget:** show it on screen ("Fusions left: 1") or let the player work it out?
3. **Level plan** above: keep, or change what each level teaches?
