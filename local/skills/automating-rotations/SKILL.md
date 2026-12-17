---
name: automating-rotations
description: Keeps a Boss / Developer / QA team of Claude Code sessions working past one session's context limit. Each session writes a handoff before it fills up, a replacement is launched from that handoff, and the old session steps back. Uses cshealth to measure context, claude-team to launch replacements, and Rex to keep them visible. Use when running a multi-session team on a long ticket, when asked to "rotate", "hand off", "replace" or "relieve" a Boss, Developer or QA session, when a session is near 60–70% context, or when setting up a Boss that should rotate itself and its team until a goal is done.
allowed-tools: Bash(cshealth:*) Bash(claude-team:*) Bash(rex:*) Bash(claude:*) Read Write Edit SendMessage AskUserQuestion
---

# Automating rotations

The Boss session keeps a team going indefinitely. It measures how full every session is, has each one write a handoff at about 60%, and launches a replacement at 70%. Files carry the knowledge across, not memory.

**Commands, handoff contents, failure modes and starter prompt**: [REFERENCE.md](REFERENCE.md)

## Roles and files

- **Boss** runs the loop, for itself and for the team. **Developer** and **QA** write their own handoffs when told to.
- Everything for one ticket lives in `thoughts/shared/handoffs/<TICKET>/`:
  - `YYYY-MM-DD-<role>-handoff-<N>.md`: one per rotation.
  - `boss-state.md`: the Boss's running log, newest last. Each decision, version and result goes in as it happens.

## The loop (Boss)

1. **Measure.** At every natural break, run `cshealth scan` for every team session, the Boss included. Use the measured `context_pct`. Never use a session's own estimate.
2. **Handoff early.** At about 60%, tell that session to write its handoff while it still remembers the work. The Boss drafts its own at 60% too.
3. **Stop cleanly.** Between 60% and 70%, finish the current piece and commit it. Leave nothing half done, and don't start a large piece. If someone is in the 60s at a natural break, suggest rotating to the person in charge before they ask.
4. **Check the handoff.** Read it before using it. It must name the current version, what's approved, what isn't, and who to report to. The replacement knows only what's in the file.
5. **Launch the replacement.** At 70%, or earlier with a yes from the person in charge, run `claude-team <dev|qa|boss> "<TICKET>" --suffix "Handoff N" --bg --prompt '<resume-handoff> <abs path>  Start straight away. Report to "<Boss name>".'` from the ticket's worktree. The Boss replaces itself the same way, using `boss`.
6. **Swap the pane.** Run [`scripts/rotate-pane.sh`](scripts/rotate-pane.sh) `"<old session name>" "<new session name>"` from the ticket's worktree. It puts the new session in the old one's Rex pane and closes the old pane only once the new one is verified on screen. Keep one pane per role (Boss left, Developer top right, QA bottom right). Don't build panes by hand with `rex run`: that is what kept leaving extra or wrong panes. A background session nobody can see doesn't count.
7. **Hand over ownership.** Send each teammate one message naming the new session. The new session owns all edits or tests for its role. The old one answers questions only, so two sessions never change the same files.
8. **Log and re-watch.** Add a line to `boss-state.md`, put the new names in the watch script, and go back to step 1.

When every role is due at once, use `claude-team space` to replace the whole team in one Rex window (see REFERENCE.md).

## Rules

- **Measured numbers only.** `cshealth scan` decides who rotates, not self-reports.
- **60% writes, 70% rotates.** A handoff written after 70% is written from a degraded memory.
- **The session that did the work writes its handoff.** The Boss reviews it; it doesn't write it for them.
- **Ask below 70%.** Standing permission covers launches at 70% or more. Below that, get a yes, or give the session small self-contained pieces until it reaches 70%.
- **Never edit your own permissions.** Launching replacements unattended needs a settings rule that the person in charge adds themself (wording in REFERENCE.md). A Boss must not add or widen it.
- **One owner per role.** After a hand-over, the old session is read-only.
- **One pane per role, swapped by the script.** Rotate Developer and QA panes with `rotate-pane.sh` right after launch. Leave the old Boss's pane open until the person in charge says to close it, then the new Boss runs the script for it. Closing a pane doesn't stop the session (`claude attach <id>` brings it back).
- **The loop lives in the handoff.** Every Boss handoff carries the goal in the person's words ("work and rotate as needed to complete this list", with a link to the list and what done means), the 60/70 marks, the launch command and the watch script, so the next Boss can create the one after it.
- **Keep the watch alive.** A watch lasts 30 minutes at most. Restart it while anyone is working, and check by hand when nobody is.
- **Close finished sessions.** Once nobody needs an old session's answers, stop it with `claude stop <ID>`.
