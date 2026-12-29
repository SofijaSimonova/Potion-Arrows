# Iterations

One row per meaningful change. Claude appends here at the end of each session (`/session end`).

| # | Session | Version | What changed | Why (evidence) | Result |
|---|---|---|---|---|---|
| 1 | 1 | twist v1 (paper) | Escape genre + exact-size batches into potion bottles. Facing arrows (→ ←) fuse into a new color. Also: shuffling and stacked arrows. | Builder's first idea. | Changed after twist test. |
| 2 | 1 | twist v2 (chosen) | Adjacent arrows of different primary colors facing the **same** direction fuse; the player picks which cell survives. 3 bottle slots. | Builder saw that → ← always blocks, so fusing would be forced, not a choice. | Fusion is now a decision: which color, and which cell to empty. |
| 3 | 1 | twist v2 | Dropped shuffling and stacked arrows. | Builder: too many mechanics would complicate the game; better to make fusion and the core work well. Twist test also flagged that shuffling could break plans or make levels unsolvable. | Smaller scope. |
| 4 | 1 | spec draft 2 | Fusions-left counter, drag to fuse, fusing blocked at 0, solver check after each move with a reason and a one-move take back (proposed). Levels go escape, batches, fusion, combined. | Builder: players should not feel they made an irreversible mistake without understanding why. | In review. |
| 5 | 1 | spec draft 3 | 2 undos per level, any move, counter shown. Moves stop once a level is lost. Replaces the proposed take back after a losing move. | Builder: keeps the game challenging while still letting players recover from mistakes. | In review. |
| 6 | 1 | v0.0 (end of Session 1) | Touch-test web build, twist chosen, spec draft 3, rules model, solver and game state. No game visuals yet. | Test the web export on a phone first, and review the spec and solver before building screens (builder's call). | Test build works on the builder's phone: each tap leaves a dot. 36 headless checks pass. No playtests yet. |
