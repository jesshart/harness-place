#!/bin/zsh
# Put a replacement Claude session in the old session's Rex pane. One pane per role.
#
#   rotate-pane.sh "<old session name>" "<new session name>" [rex session]
#
# Run from the ticket's worktree, after the new session has been launched.
# The Rex session defaults to the repo's name (the one `claude-team space` uses).
#
# 1. Finds the pane that shows the old session (never guesses: stops unless exactly one matches).
# 2. Opens the new session beside it, unless a pane already shows it.
# 3. Checks that the new pane really shows the new session.
# 4. Closes the old pane, and the new one takes its space.
# Closing a pane only detaches it. The old session keeps running: reopen it with `claude attach <id>`.
# DRY_RUN=1 does steps 1-3 (it may open the new pane) and closes nothing.
set -eu
[ $# -ge 2 ] || { echo "usage: rotate-pane.sh <old session name> <new session name> [rex session]"; exit 2; }
OLD=$1; NEW=$2
repo=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) && repo=${repo:h:t} || repo=
S=${3:-$repo}
[ -n "$S" ] || { echo "STOP: not in a git repo; pass the Rex session name as the third argument"; exit 2; }
CWD=${CWD:-$PWD}

blocks() { rex block list -s "$S" | awk 'NR>1{print $2}'; }
# A pane's title line reads "──── <session name> ─". The trailing " ─" stops "Dev" matching "Dev Handoff 1".
panes_showing() { for b in $(blocks); do rex capture -s "$S" -b "$b" 2>/dev/null | grep -qF -- "─ $1 ─" && echo "$b"; done; true; }
only() { local n; n=$(print -r -- "$1" | grep -c . || true); [ "$n" -eq 1 ]; }

old=$(panes_showing "$OLD"); only "$old" || { echo "STOP: need exactly 1 pane showing \"$OLD\" in Rex session \"$S\", found: ${old:-none}"; exit 1; }
new=$(panes_showing "$NEW")
if [ -z "$new" ]; then
  id=$(claude agents --json | python3 -I -c 'import json,sys
m=[r["id"] for r in json.load(sys.stdin) if r.get("name")==sys.argv[1] and r.get("id")]
print(m[0] if len(m)==1 else "")' "$NEW")
  [ -n "$id" ] || { echo "STOP: no single background session named \"$NEW\""; exit 1; }
  rex run -s "$S" -b "$old" --split=below --cwd "$CWD" --interactive --focus=false -- claude attach "$id" >/dev/null
  for i in {1..20}; do sleep 1; new=$(panes_showing "$NEW"); [ -n "$new" ] && break; done
fi
only "$new" || { echo "STOP: the new pane isn't showing \"$NEW\" (found: ${new:-none}). Nothing was closed."; exit 1; }
[ "$old" != "$new" ] || { echo "STOP: old and new are the same pane"; exit 1; }
[ -z "${DRY_RUN:-}" ] || { echo "DRY RUN: would close $old (\"$OLD\") and keep $new (\"$NEW\")"; exit 0; }
rex block close -s "$S" "$old"
echo "Pane $new now shows \"$NEW\". Closed $old (\"$OLD\" is still running)."
