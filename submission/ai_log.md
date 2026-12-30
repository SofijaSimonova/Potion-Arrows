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
**Key prompts (condensed from the builder's words)**
- "Please revise the comparison... Do not present my earlier interpretation as a confirmed observation."
- "Work step by step, test the core mechanics, and let me review before moving on."
- "The bottles should not be Any, they should be a specific color."
- Filled bottles should visibly fill, animate off the screen and be replaced by the next one.
- Idea: replace the arrows with mini bottles with arrows on them, so it looks like pouring into the potions.
- Level 2 with batch selection; then fusion and Level 3 with Undo and Restart.
- After 4 testers: show the controls with a visual pointer instead of relying on text; add a demo for Level 2 too.
- Add bump-and-flash for blocked potions before new testers try it.

**What the AI produced**
- Grey-box view and Level 1 (`20341be`, `8221c9d`), bottle swap animation (`04935bc`), potion look and pour (`d9eebd4`).
- Level 2 (`e2b8aa0`); fusion, Undo, Restart, loss reasons and Level 3 (`d8b199a`).
- Hand demos (`8dbb298`, `17fca7b`), per-tester comments logged (`fc5c3e3`), bump-and-flash (`a7c1119`, `11d7386`).
- Level layouts were proposed by the AI and checked by the solver; the builder reviewed them by playing.

**Where the AI was wrong**
- It gave Level 1 blank "Any" bottles. The builder played it and asked for specific colors (`8221c9d`).
- The first bottle swap was instant, so a completed bottle was not visible. The builder reported it (`04935bc`).
- It taught the controls with text only. Four testers did not read it, and the builder asked for visual demos (`8dbb298`). Level 2 got a demo only when the builder asked (`17fca7b`).
- Caught by the AI's own checks before or just after committing: a type error that stopped the view script loading; bottles drawn off center; an edit script with a syntax error whose following test run had only tested the old code; the blocked flash being faintest at the moment of impact (`a7c1119`, fixed in `11d7386`).

## Session 3: playtest and feel
**Where the AI was wrong**
- Its first Level 5 (`4d7d809`) was tuned for difficulty using random play. It only ranked candidates by how often losses had a clear reason instead of requiring it, and showed just 4 of 8 bottles. The builder rejected it: players could lose without knowing why. Replaced with a level where every loss has a specific reason, enforced by a test.
- Its second Level 5 (`0361435`) removed the confusion but went too far: only one color combination, so the builder found it predictable. The AI had optimized for the last complaint and dropped the choice.
- While searching for the third, one file write was rejected and the AI ran the old search for 8 minutes before noticing; an earlier edit script also stopped halfway and its passing tests were for the old level. Both were caught from the output and redone.
- After the builder asked for an orange bottle and more potions, the AI started another long search for its own reading of the request (adding a second purple too). The builder stopped it and stated the requirement: orange, purple, green and "any" bottles, harder than Level 4.

**Art (branch `art`)**
- The builder generated the background and bottle images with ChatGPT and asked for inspection and a plan before any change. The AI sliced them with `art_source/prepare.py` and drew the liquid, labels and arrow in Godot.
- The AI had committed the builder's new art files without noticing them (`78323bd`) and reported it.
- Its first version drew the liquid behind the glass, which washed out the colors; caught in its own screenshots and fixed before commit.
- The second attempt at the edge preview narrowed and shifted its label, which the builder found badly cut. Asked for a fix, the AI began rewrapping all four labels; the builder interrupted: only the upcoming label should change. The redone version (`01af89a`) was still not visually appealing and was reverted (`61746f9`).
- The request that worked was precise: keep the three bottles where they are, make them as large as the grid allows, fade the next one in the corner and cut its label at the same edge (`2eafa34`). At 9:16 the bottles could not grow without moving, and the AI said so.
- Godot's mirror setting had no effect on the background; the AI saw it in its own screenshot and mirrored the image file instead.
- The AI added an "Undo" button to the loss popup that the builder had not asked for; the builder had it removed (`ccd0983`). Removing it, the AI's edit deleted most of the drawing code; the tests failed, nothing was committed, and it was redone.
- The AI corrected the builder once: the Level 5 move they described was in different cells (red in row 4 fused with blue below it). The solver confirmed their point about the green bottle.

**Key prompts from the builder (art and interface)**
- "I want to start integrating the new artwork ... inspect the assets first ... explain how you plan to integrate them. I'd like to review the approach first."
- "For the empty bottles, let's use a coloured label ... I want empty bottles to look visibly empty."
- "Instead of text showing which bottle is coming next, I want an actual bottle preview on the right side of the screen."
- "Proceed with stage 2, the filling and bottle completion animations."
- "Yes, generate the pour, cork pop and chime sounds in code, also mirror the background image."
- "Change the buttons UI ... Change the font ... a pop up ... When fusing two colors add an appropriate sound, also remove the text that says 'fusions left' ... DO NOT change the losing condition, just change when the player finds out the level is lost."

**What the AI produced, with commits**
- Playtest follow-ups and Levels 4 and 5 with the level generator: `8dbb298` to `78323bd`.
- Art stages (sprites, next-bottle preview, filling and completion animations): `98232cc`, `03b770b`, `d6252a4`, `92bebf3`.
- Sounds generated in code and mirrored background: `29e7677`.
- Themed buttons and font (Almendra, Open Font License), popups, fusion sound, delayed loss announcement: `9756aa5`; popup undo removed: `ccd0983`; `art` merged into `master`.

## Session 4: ship

**Key prompts from the builder**
- "Let's stick to the plan and prioritize getting everything ready for submission. No new features unless we discover a critical blocker."
- Tester F's feedback, then the itch.io and GitHub links.
- The report text and self-grade, written out in full.
- A correction to the reference game's fail state (hearts), and keeping the prompt labelled "(condensed)".

**What the AI produced, with commits**
- Tests run, web build exported and zipped; the builder uploaded it and tested it on a phone.
- Playtest 3 logged (`f66728f`, `0fdb0cc`), repo pushed and checked from a clean clone.
- Report: a draft with facts from the logs, then the builder's text, edits and screenshots (see the `Report` commits).

**Checks the AI raised**
- The builder's first fail state for Arrows said the player gets stuck, which the Session 1 log did not support. The builder corrected it to losing hearts.
- The "most useful prompt" was the AI log's condensed wording, not the original message; it is now labelled so.
