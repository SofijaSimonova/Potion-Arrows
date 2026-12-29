# AI log

Raw and honest. One block per session. No API keys, private information or other people's names.

## Session 1

**Key prompts (condensed from the builder's words)**
- `/kickoff`: check the tools, create the project, get a web build onto the phone.
- "Explain each step before you perform it" (web export).
- The idea: Escape/Unblock with colored arrows, exact-size batches to fill potion bottles of 1, 2 or 3, shuffling, stacked arrows, and fusing arrows that face each other into a new color.
- Rule answers, plus a change to fusion: facing arrows always block each other, so fusing them would be forced; fuse same-direction neighbors instead, so it is a strategic choice.
- "Let's go ahead with the specification and solver first, and review those before starting implementation."
- Drag to fuse, show fusions left, levels that build up gradually, and "I don't want the players to have a feeling they have made an irreversible mistake without understanding why."
- 2 undos per level instead of my take-back proposal.

**What the AI produced**
- Tool check, git repo, touch-test Godot project, Web preset, export and zip (`10f8457`, `60ad00b`, `31378c5`). The builder installed the export templates, uploaded the build and tested it on the phone.
- Twist test: called bottle filling familiar (close to Screwdom / Bus Escape, from memory, not searched), fusion the strong part, and five systems too many for 7 hours.
- Spec (`docs/SPEC.md`), rules model, solver and tests (`0ffa3d1`, `4ddabc5`, `f7a1f34`, `2a8c522`).

**Decisions the builder made**
- Same-direction fusion; the second (dropped-on) arrow survives; horizontal and vertical; mixed colors do not fuse again.
- 3 bottle slots (the AI had suggested 2).
- Dropped shuffling and stacking.
- 2 undos per level, replacing the AI's one-move take back.

**Where the AI was wrong**
- It praised the original facing-arrows fusion as the strongest part and did not see that fusing would be forced, so never a real choice. The builder caught this and redesigned it (corrected before the first twist commit, `0ffa3d1`).
- One of its tests claimed a winnable level was unwinnable. The test run caught it, and the AI fixed the test before committing (`0ffa3d1`).
- Editing the spec, it left two "End of level" sections and the old tap-to-fuse wording (`4ddabc5`). It noticed on reading the file back and fixed it (`f7a1f34`).

**After closing the session:** the builder added their Arrows – Puzzle Escape observations; the AI recorded them in `iterations.md`.
- Correction: the AI first recorded an unverified claim (that a wrong removal order can make an Arrows level impossible) as an observation, and only then questioned it. The builder had it removed: removing an arrow only creates space.

## Session 2
**Key prompts (condensed)**
- Fix the reference-game note: it must not present an unverified claim as observed.
- Bottles need specific colors; filled bottles should visibly fill, leave and be replaced.
- Idea: arrows as mini potion bottles that pour into the big ones.
- Level 2 with batch selection; then fusion, Level 3, Undo and Restart.
- After 4 playtesters: replace reliance on text with a visual pointer showing tap-then-bottle and drag-to-fuse.

**What the AI produced**
- Grey-box view, Levels 1-3, pour and bottle animations, fusion, Undo/Restart, loss messages, hand demos (from `20341be` on).

**Where the AI was wrong**
- It taught both controls with text only and asked whether that was clear instead of showing the gesture. Playtest 1 showed four players did not read it; the builder asked for visual demos.
- The bottle swap in its first version was instant, so players could not see a bottle being completed (fixed in `04935bc` after the builder reported it).

