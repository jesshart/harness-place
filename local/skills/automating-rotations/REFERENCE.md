# Automating rotations: reference

Placeholders: `<TICKET>` is the ticket or topic the team is named after. `<WORKTREE>` is its git worktree. `<resume-handoff>` is whatever resumes a session from a handoff file, such as a `resume_handoff` slash command.

## Contents

1. Measure context
2. Launch one replacement
3. Open sessions in Rex
4. Replace the whole team
5. Standing permission
6. What a good handoff holds
7. Failure modes and fixes
8. Starter prompt for a new Boss

## 1. Measure context

```bash
cshealth scan --format json | python3 -c "
import json, sys
d = json.load(sys.stdin); d = d if isinstance(d, list) else d['sessions']
for r in d:
    if '<TICKET>' in (r.get('name') or ''):
        print(r['name'], r.get('status'), (r.get('turn') or {}).get('context_pct'))"
```

Use the same filter in the watch script. It should report a team session that reaches 70%, disappears, or is waiting on a person.

## 2. Launch one replacement

Run from `<WORKTREE>`:

```bash
claude-team dev "<TICKET>" --suffix "Handoff 7" --bg \
  --prompt '<resume-handoff> /full/path/to/YYYY-MM-DD-developer-handoff-7.md  Start straight away. Report to "Boss: <TICKET> Handoff 5".'
```

- It prints the new session's ID (for example `4212d125`).
- Use `qa` or `boss` in place of `dev` for the other roles. The Boss replaces itself this way.
- The suffix gives the session a unique name. Each role's numbering is independent.
- Add `--dry-run` to print the command without launching.

## 3. Open sessions in Rex

### Rotating one session: always use the script

After launching a replacement, swap it into the old session's pane with the bundled script. Run it from the ticket's worktree:

```bash
<skill dir>/scripts/rotate-pane.sh "<old session name>" "<new session name>" [rex session]
```

1. It finds the pane showing the old session, and stops unless there is exactly one.
2. It opens the new session next to it, unless it's already on screen.
3. It checks that the new pane is showing the right session.
4. It closes the old pane, and the new one takes its space.

- Closing a pane doesn't stop the session. The old one keeps running, and `claude attach <id>` brings it back.
- `DRY_RUN=1 rotate-pane.sh ...` closes nothing. It may still open the new pane.
- The Rex session defaults to the repo's name, which is what `claude-team space` uses. Pass a third argument to use another.
- Every `STOP:` means nothing was closed. Fix what it names (a duplicate pane, or a session name that doesn't match exactly) and rerun. Don't fall back to hand-built `rex run` panes.
- Old Boss pane: leave it until the person in charge says to close it. Then the new Boss runs the script with the old and new Boss names.

### Building a team window from scratch

Only when no team window exists yet (prefer `claude-team space`, section 4):

```bash
# a new window holding the Developer; prints its block ID
rex window new -s <SESSION> team --cwd <WORKTREE> --interactive --focus=false --json -- claude attach <DEV_ID>
# Boss to its left, QA below it
rex run -s <SESSION> -b <DEV_BLOCK> --split=left  --cwd <WORKTREE> --interactive --focus=false -- claude attach <BOSS_ID>
rex run -s <SESSION> -b <DEV_BLOCK> --split=below --cwd <WORKTREE> --interactive --focus=false -- claude attach <QA_ID>
```

## 4. Replace the whole team

When every role is due, this opens all three in one Rex window. Every role gets the same suffix, so pick a number none of them has used.

```bash
claude-team space "<TICKET>" --suffix "Handoff 8" --backend rex --cwd <WORKTREE> \
  --boss-prompt '<resume-handoff> /full/path/boss-handoff-8.md' \
  --dev-prompt  '<resume-handoff> /full/path/developer-handoff-8.md' \
  --qa-prompt   '<resume-handoff> /full/path/qa-handoff-8.md' \
  --dry-run
```

Run it with `--dry-run` first and read the output, then remove that flag to launch. In a git repo it uses a Rex session named after the repo and a window named after the worktree.

## 5. Standing permission

For a Boss to launch replacements while nobody is at the keyboard, the person in charge adds a rule like this to `~/.claude/settings.json` themself:

> "Launching a replacement Boss, Developer or QA session with claude-team, when cshealth scan shows the current one at 70% of its context used or more, is allowed"

A Boss must never add, edit or widen this rule. Below 70% it asks.

## 6. What a good handoff holds

- **Who and where:** the new session's exact name, who it reports to, the worktree and the branch.
- **State:** the current version, what's deployed, what's finished but held back, and anything still running.
- **The goal and the rules,** in the person's own words.
- **Next steps in order,** with what's approved and what isn't. Write "not approved yet" where it applies.
- **Open questions** and who has to answer them.
- **Tools and traps:** commands that work, known test failures, and mistakes already made once.

Aim for 50–100 lines. Link to longer files instead of copying them in. A new Boss reads the last 30–40 lines of `boss-state.md` first.

## 7. Failure modes and fixes

| What happens | Do this instead |
| --- | --- |
| The Boss waits for the 70% alert while everyone sits in the 60s, so the person has to ask for the rotation | Check at every natural break, and suggest rotating before being asked |
| The watch expires during a quiet spell and isn't restarted (it lasts 30 minutes at most) | Restart it while anyone is working. Check by hand when nobody is |
| The new team starts in the background, where nobody can see it | Open every new session in Rex |
| Hand-built panes pile up: old and new both on screen, or the new session in the wrong spot | Swap each pane with `scripts/rotate-pane.sh`, which verifies before it closes anything |
| A session asks to hand over below 70%, which the permission doesn't cover | Give it small self-contained pieces until it reaches 70%, or get a yes |
| Old sessions pile up | Once nobody needs their answers, close them with `claude stop <ID>` |

## 8. Starter prompt for a new Boss

Fill in the ticket, goal and folder:

```text
You are the Boss for <TICKET>. Goal: <GOAL>. Work and rotate as needed until it's done.

- Keep a running log in thoughts/shared/handoffs/<TICKET>/boss-state.md.
- At every natural break, check how full you, the Developer and QA are with
  `cshealth scan`. Never trust a session's own estimate.
- At about 60%, have that session write its handoff in the same folder.
  Draft your own at 60% too.
- If someone is in the 60s at a natural break, suggest rotating to me.
- At 70%, read the handoff, then start the replacement with
  `claude-team dev|qa|boss "<TICKET>" --suffix "Handoff N" --bg --prompt
  '<resume-handoff> PATH  Start straight away.'`
- Open every new session in Rex: Boss left, Developer top right, QA bottom right.
  After each launch, swap it into the old pane with the automating-rotations
  skill's scripts/rotate-pane.sh "<old name>" "<new name>". Never hand-build panes.
- Tell the team who took over. The old session answers questions only.
- Put these rules in every Boss handoff, so the next Boss does the same.
```

Starting sessions without asking also needs the permission rule in section 5, added by the person, not the Boss.
