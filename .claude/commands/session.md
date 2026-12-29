---
description: Start or end a work session. Usage /session start N  or  /session end
argument-hint: start <number> | end
---
Argument: $ARGUMENTS

**If starting a session:** read `CLAUDE.md` (the 4-session table), `submission/iterations.md` and the last commits. Tell me in 3 lines where we are, the goal of this session from the table, and propose a plan of 3 to 5 steps that fits the time in the table. Wait for my OK.

**If ending a session:**
1. Commit any uncommitted work with a clear message.
2. Append one row to `submission/iterations.md` (version, what changed, why with evidence, result). Ask me for the "why" if you don't know it.
3. Append this session to `submission/ai_log.md`: my key prompts, what you produced, where you were wrong and how I corrected you, commit hashes.
4. Check that no keys, private information or testers' names ended up in the logs.
5. Tell me in 2 lines what the next session should start with.
