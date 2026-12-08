#!/usr/bin/env bash
# SessionStart: one-line notices first (first run, weekly tidy due), then the
# house rules and pack. Stdout becomes session context. Never fails the session.
set -u
input=$(cat)
case "$0" in */*) here=${0%/*} ;; *) here=. ;; esac
root="$here/.."
. "$here/lib.sh"

rules() {
  if [ -f "$root/house-rules.md" ]; then
    head -c 4000 "$root/house-rules.md"
    echo
  fi
  if [ -f "$root/house-pack.md" ]; then
    echo
    head -c 4000 "$root/house-pack.md"
    echo
  fi
}

# Notices go first, above about 5 KB of rules, so they are not skimmed past.
mk_memdir "$input" || { rules; exit 0; }
memdir=$MK_MEMDIR
mkdir -p "$memdir/.kit" 2>/dev/null || { rules; exit 0; }

now=$(mk_now)
count=0
for f in "$memdir"/*.md; do
  [ -f "$f" ] || continue
  [ "${f##*/}" = MEMORY.md ] || count=$((count + 1))
done

welcome=0
if [ ! -f "$memdir/.kit/welcomed" ]; then
  welcome=1
  echo "MEMORY KIT: first session with the kit. End your first reply with one line: \"Memory is on: I'll remember your corrections and tell you when I do. Say undo to drop one, or ask for your memory report any time.\""
fi

last=0
[ -f "$memdir/.kit/last-tidy" ] && { IFS= read -r last < "$memdir/.kit/last-tidy" || true; }
case "$last" in ''|*[!0-9]*) last=0 ;; esac
if [ "$count" -lt 5 ]; then
  # Nothing worth tidying yet; start the weekly clock from now.
  [ "$last" -eq 0 ] && printf '%s\n' "$now" > "$memdir/.kit/last-tidy"
elif [ $((now - last)) -ge 604800 ]; then
  echo "MEMORY KIT: the weekly memory tidy is due. After you finish the user's first request this session, run the memory-tidy skill, then tell them in one line what changed."
fi
echo
rules
echo "MEMORY KIT: your memory folder is $memdir"
# Marked only after everything printed: a hook killed at its timeout loses its
# output, and the welcome must then show in the next session.
[ "$welcome" -eq 1 ] && printf '%s\n' "$now" > "$memdir/.kit/welcomed"
exit 0
