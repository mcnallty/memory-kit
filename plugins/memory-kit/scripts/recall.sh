#!/usr/bin/env bash
# UserPromptSubmit: find up to 3 saved memories whose name, description or
# keywords match words in the prompt, and add their text to the context.
# A wrong match only costs a little context; a miss costs nothing new.
set -u
input=$(cat)
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"

memdir=$(mk_memdir "$input") || exit 0
[ -d "$memdir" ] || exit 0

tmp=$(mktemp 2>/dev/null) || exit 0
trap 'rm -f "$tmp"' EXIT
printf '%s' "$input" > "$tmp"

# One awk pass: the first file is the hook input (prompt words), the rest are
# memory files scored from their frontmatter: keywords hit 2, name or
# description hit 1. Hook-JSON field words and filler words never count.
ranked=$(awk -v STOP="the and for you are but not can our its was has how why who get put any all out one two now see use way may let did own too yes prompt session transcript path users claude projects jsonl home library hook event name userpromptsubmit permission mode default true false that this with from have what when where which about would could should there their them they your yours into just like make need want please thanks also some more than then will been were does dont cant here help give tell show know over only very each other after before today tomorrow" '
  BEGIN { n = split(STOP, sw, " "); for (i = 1; i <= n; i++) stop[sw[i]] = 1 }
  function emit() { if (fname != "" && score >= 2) printf "%d\t%s\n", score, fname }
  FNR == 1 && NR != 1 { emit(); fname = FILENAME; score = 0; nfm = 0; infm = 0; split("", seen)
    b = FILENAME; sub(/.*\//, "", b); skip = (b == "MEMORY.md" || b ~ /^index-/); inkw = 0 }
  NR == FNR {
    line = tolower($0); gsub(/[^a-z0-9]+/, " ", line)
    k = split(line, ws, " ")
    for (i = 1; i <= k; i++) if (length(ws[i]) >= 3 && !(ws[i] in stop)) want[ws[i]] = 1
    next
  }
  skip { next }
  /^---[ \t\r]*$/ { nfm++; infm = (nfm == 1); if (nfm >= 2) nextfile; next }
  infm {
    line = tolower($0); weight = 0
    if (inkw && line ~ /^[ \t]*-[ \t]/) { weight = 2; sub(/^[ \t]*-/, "", line) }
    else {
      inkw = 0
      if (line ~ /^[ \t]*keywords[ \t]*:/) { weight = 2; inkw = (line ~ /:[ \t\r]*$/) }
      else if (line ~ /^[ \t]*(name|description)[ \t]*:/) weight = 1
      if (weight == 0) next
      sub(/^[ \t]*[a-z]+[ \t]*:/, "", line)
    }
    gsub(/[^a-z0-9]+/, " ", line)
    k = split(line, toks, " ")
    for (i = 1; i <= k; i++) { t = toks[i]
      if (length(t) >= 3 && (t in want) && !((t, weight) in seen)) { seen[t, weight] = 1; score += weight } }
  }
  END { emit() }
' "$tmp" "$memdir"/*.md 2>/dev/null | sort -t "$(printf '\t')" -k1,1nr | head -n 3)
[ -n "$ranked" ] || exit 0

echo "MEMORY KIT: saved memories that may apply to this request (apply them if relevant; ignore if not):"
budget=3000
mkdir -p "$memdir/.kit" 2>/dev/null || true
today=$(date +%Y-%m-%d)
printf '%s\n' "$ranked" | while IFS="$(printf '\t')" read -r _score f; do
  [ -f "$f" ] || continue
  [ "$budget" -gt 200 ] || break
  take=1000
  [ "$take" -gt "$budget" ] && take=$budget
  echo "--- $(basename "$f")"
  head -c "$take" "$f"
  echo
  budget=$((budget - take))
  printf '%s\t%s\n' "$today" "$(basename "$f")" >> "$memdir/.kit/recall-log.tsv" 2>/dev/null || true
done
exit 0
