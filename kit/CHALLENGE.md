# The Magic Build Challenge

**CrazyLabs Skopje · AI-native builder role · Candidate exercise**

> One small puzzle game with a twist that is not a clone of anything.
> Built by you with AI, playable from a link.

CrazyLabs makes and publishes mobile games. Our builders take a game from idea to playable on their own, with AI doing much of the production work. This exercise is a small version of that job, so we can see how you think, build and decide.

**Time:** about 7 hours, any time within 7 days of getting this. Please don't spend more: we score it as 7 hours of work.

---

## The mission

Pick one of the 4 puzzle genres in `01_GENRE_MENU.md`.
Build a small playable game in **Godot** that takes that genre and adds **one twist that creates new game value and is not a clone of anything**.
Use AI as your team, and make the decisions yourself.

You send:

- **A game:** 3 to 5 levels or an endless mode, playable in a phone browser from a link
- **A short report:** your twist, why it works, what you changed and why, and your own grade
- **An honest AI log:** key prompts, what AI made, where it was wrong and what you did about it

We play your game on a phone before we read anything.

---

## The rules

1. **Solo.** Your game, your decisions. Friends can playtest, but they don't build.
2. **Godot 4** (latest stable). **GDScript recommended**: C# web export may not be supported in your Godot version.
3. **AI is mandatory.** Any coding agent or assistant is allowed (Claude, Gemini, Cursor, Copilot, etc).
4. **Free tools are enough.** Simple shapes, generated art or free assets all work. Paid tools earn no extra points.
5. **No reskins, no clones.** A new theme, colors or characters is *not* a twist, and neither is copying another game's twist. Your twist must change **what the player is solving** or **how they solve it**.
6. **Know your build.** AI can write all the code, but you should understand it and be able to explain your choices in the report.
7. **No copyrighted assets.** Nothing ripped from other games. Free assets are fine if the license allows it and you credit them.
8. **Git from hour one.** Commit as you go, in every session. Your history shows how the game changed.
9. **No API keys anywhere:** not in the repo, the build or the log. Generate assets offline and ship the files.

---

## The plan: 4 sessions, about 7 hours

A suggestion, not a schedule. Fit the sessions around your week.

| Session | Focus | Do |
|---|---|---|
| **1** (2 h) | Setup + twist | Install Godot and put a test web build on your phone. Play 1 or 2 reference games. Choose your twist. |
| **2** (2 h) | Core loop | Your twist playable. Ugly is fine. |
| **3** (2 h) | Playtest + feel | 1 or 2 people play it. Fix what confused them, drop what doesn't work, then add levels, art and sound. |
| **4** (1 h) | Ship | Web link live, report and AI log finished, email sent. |

If you run out of time, stop, send what you have and tell us what you would do next.

---

## What you send

Reply to your invitation email with two links:

- **Web link** to the playable game (itch.io, GitHub Pages or similar)
- **Repo link** with full git history. If the repo is private, attach it as a zip that includes the `.git` folder.

Inside the repo:

```
game/               # Godot project
submission/
├── REPORT.md       # your report
├── ai_log.md       # key prompts, mistakes and fixes
├── iterations.md   # what changed and why
└── media/          # images used in the report
```

**Before you send**

- [ ] The link plays in a phone browser (portrait, touch works)
- [ ] Runs 3+ minutes without a crash
- [ ] A new player gets it in under 10 seconds, with no help from you
- [ ] 3 to 5 levels, or an endless mode
- [ ] Report fits one scroll and has your self-grade (1-100)
- [ ] Project runs from a **clean clone** of your repo
- [ ] No API keys or private information in the repo or logs

---

## How you'll be scored (100)

| Category | Points |
|---|---|
| **Twist**: original, changes what the player solves | 20 |
| **AI orchestration**: your pipeline, what you directed and what AI did | 20 |
| **Game value**: is it fun, does it hold attention | 20 |
| **Iteration**: changes driven by evidence, ideas you dropped and why | 15 |
| **Gaming understanding**: why this genre, why it works | 10 |
| **Judgment + honesty**: clear report, realistic self-grade | 10 |
| **Build quality**: loads, runs, clear first experience | 5 |

- **A perfect game with no real twist will not score high.** A rough game with a strong twist can.
- **Your self-grade is compared with ours.** A big gap in either direction says something about your judgment.
- An Android build is welcome but adds no points.

---

## After you send it

We play and review your game, then get back to you by email.

---

Kit files: `01` 4 genres · `02` Godot setup · `03` report template

Questions? Reply to your invitation email.

Have fun. Make something we have not seen.
