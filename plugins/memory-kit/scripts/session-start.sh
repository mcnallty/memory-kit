#!/usr/bin/env bash
# SessionStart: print the house rules, then one-line notices (first run,
# weekly tidy due). Stdout becomes session context. Never fails the session.
set -u
input=$(cat)
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/.." && pwd)
. "$here/lib.sh"

if [ -f "$root/house-rules.md" ]; then
  head -c 4000 "$root/house-rules.md"
  echo
fi
if [ -f "$root/house-pack.md" ]; then
  echo
  head -c 4000 "$root/house-pack.md"
  echo
fi

memdir=$(mk_memdir "$input") || exit 0
mkdir -p "$memdir/.kit" 2>/dev/null || exit 0
echo "MEMORY KIT: your memory folder is $memdir"

now=$(mk_now)
count=$(find "$memdir" -maxdepth 1 -name '*.md' ! -name 'MEMORY.md' 2>/dev/null | wc -l | tr -d ' ')

if [ ! -f "$memdir/.kit/welcomed" ]; then
  echo "MEMORY KIT: first session with the kit. End your first reply with one line: \"Memory is on: I'll remember your corrections and tell you when I do. Say undo to drop one, or ask for your memory report any time.\""
  printf '%s\n' "$now" > "$memdir/.kit/welcomed"
fi

last=$(cat "$memdir/.kit/last-tidy" 2>/dev/null || echo 0)
case "$last" in ''|*[!0-9]*) last=0 ;; esac
if [ "$count" -lt 5 ]; then
  # Nothing worth tidying yet; start the weekly clock from now.
  [ "$last" -eq 0 ] && printf '%s\n' "$now" > "$memdir/.kit/last-tidy"
elif [ $((now - last)) -ge 604800 ]; then
  echo "MEMORY KIT: the weekly memory tidy is due. After you finish the user's first request this session, run the memory-tidy skill, then tell them in one line what changed."
fi
exit 0
