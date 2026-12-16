#!/usr/bin/env bash
# Runs every check and prints every failure in one pass. Exit 1 if any failed.
set -u
repo=$(cd "$(dirname "$0")/.." && pwd)
s="$repo/plugins/memory-kit/scripts"
fails=0
pass=0
check() { if eval "$2"; then pass=$((pass + 1)); else fails=$((fails + 1)); echo "FAIL: $1"; fi; }

unset MEMORY_KIT_DIR CLAUDE_CONFIG_DIR
work=$(mktemp -d) || exit 1
if [ -z "$work" ] || [ ! -d "$work" ]; then echo "no temp folder; stopping"; exit 1; fi
trap 'rm -rf "$work"' EXIT
export HOME="$work/home"
unset CLAUDE_CONFIG_DIR CLAUDE_CODE_PLUGIN_CACHE_DIR
mkdir -p "$HOME/.claude/projects/-notes/memory"
mem="$HOME/.claude/projects/-notes/memory"
tp="$HOME/.claude/projects/-notes/abc123.jsonl"
json() { printf '{"session_id":"abc123","transcript_path":"%s","cwd":"/notes","hook_event_name":"%s","prompt":"%s"}' "$tp" "$1" "$2"; }

cat > "$mem/feedback-renewal-brief-length.md" <<'EOF'
---
name: renewal-brief-one-page
description: Renewal briefs are one page maximum
keywords: [renewal, brief, length, page]
metadata:
  type: feedback
---
Keep renewal briefs to one page. Lead with ARR at risk.
EOF
cat > "$mem/feedback-board-deck-order.md" <<'EOF'
---
name: board-deck-order
description: Board deck opens with the retention slide
keywords: [board, deck, retention]
metadata:
  type: feedback
---
Board decks open with GRR and NRR before pipeline.
EOF
cat > "$mem/user-role.md" <<'EOF'
---
name: user-role
description: Chief financial officer, owns forecast
metadata:
  type: user
---
They are the CFO.
EOF
printf -- '- [renewal brief](feedback-renewal-brief-length.md)\n' > "$mem/MEMORY.md"

# --- recall
out=$(json UserPromptSubmit "Draft the Acme renewal brief for Thursday" | bash "$s/recall.sh")
check "recall finds the renewal memory" '[[ "$out" == *"Keep renewal briefs to one page"* ]]'
check "recall skips the unrelated board memory" '[[ "$out" != *"Board decks open"* ]]'
check "recall logs the hit" 'grep -q "feedback-renewal-brief-length.md" "$mem/.kit/recall-log.tsv"'

out=$(json UserPromptSubmit "what is the weather" | bash "$s/recall.sh")
check "recall is silent on no match" '[ -z "$out" ]'

out=$(json UserPromptSubmit "board deck and renewal brief and retention" | bash "$s/recall.sh")
check "recall returns several matches" '[[ "$out" == *"Board decks open"* && "$out" == *"renewal briefs"* ]]'

out=$(printf 'not json at all' | bash "$s/recall.sh"); rc=$?
check "recall exits 0 on bad input" '[ "$rc" -eq 0 ]'

wpath='C:\\Users\\exec\\.claude\\projects\\-notes\\x.jsonl'
d=$(. "$s/lib.sh"; mk_memdir "{\"transcript_path\":\"$wpath\"}"; printf '%s' "$MK_MEMDIR")
check "Windows transcript path maps to memory folder" '[ "$d" = "C:/Users/exec/.claude/projects/-notes/memory" ]'

d=$(MEMORY_KIT_DIR=/x/y bash -c ". '$s/lib.sh'; mk_memdir '{}'; printf '%s' \"\$MK_MEMDIR\"")
check "MEMORY_KIT_DIR overrides" '[ "$d" = "/x/y" ]'

printf '{"autoMemoryDirectory": "~/mem"}' > "$HOME/.claude/settings.json"
d=$(. "$s/lib.sh"; mk_memdir '{}'; printf '%s' "$MK_MEMDIR")
check "autoMemoryDirectory with ~ expands" '[ "$d" = "$HOME/mem" ]'
cat > "$HOME/.claude/settings.json" <<'EOF'
{"autoMemoryDirectory": "D:\\Claude\\memory"}
EOF
d=$(. "$s/lib.sh"; mk_memdir '{}'; printf '%s' "$MK_MEMDIR")
check "Windows path in settings is decoded" '[ "$d" = "D:/Claude/memory" ]'
rm -f "$HOME/.claude/settings.json"

cat > "$mem/feedback-qbr-arr.md" <<'EOF'
---
name: qbr-prep
description: QBR prep format
metadata:
  keywords:
    - qbr
    - arr
    - prep
  type: feedback
---
QBR prep: ARR trend first.
EOF
out=$(json UserPromptSubmit "Prep me for the Acme QBR, show ARR" | bash "$s/recall.sh")
check "recall reads a multi-line keyword list and 3-letter terms" '[[ "$out" == *"ARR trend first"* ]]'
out=$(json UserPromptSubmit "the and for you are" | bash "$s/recall.sh")
check "3-letter filler words never match" '[ -z "$out" ]'
rm -f "$mem/feedback-qbr-arr.md"

cat > "$mem/project-acme.md" <<'EOF'
---
name: acme-account
description: Acme account context
keywords: [acme, account]
---
Acme: champion left in November.
EOF
out=$(printf '{"transcript_path":"%s","cwd":"/Users/x/Acme Account Notes","prompt":"what is on my calendar"}' "$tp" | bash "$s/recall.sh")
check "folder name in the payload does not trigger recall" '[ -z "$out" ]'
out=$(printf '{"transcript_path":"%s","prompt":"first line\nacme account status","cwd":"/n"}' "$tp" | bash "$s/recall.sh")
check "escaped newline in the prompt still splits words" '[[ "$out" == *"champion left"* ]]'
out=$(printf '{"transcript_path":"%s","prompt":"say \\"acme\\" account please","cwd":"/n"}' "$tp" | bash "$s/recall.sh")
check "escaped quotes inside the prompt are handled" '[[ "$out" == *"champion left"* ]]'
rm -f "$mem/project-acme.md"

# --- session start
out=$(json SessionStart "" | bash "$s/session-start.sh")
check "start prints house rules" '[[ "$out" == *"HOUSE RULES"* ]]'
check "house rules say not to save figures that change" '[[ "$out" == *"Do not save numbers, dates or status that change"* ]]'
check "start prints the memory folder" '[[ "$out" == *"your memory folder is $mem"* ]]'
check "first start prints the welcome" '[[ "$out" == *"Memory is on"* ]]'
check "welcome comes before the house rules" '[ "${out%%HOUSE RULES*}" != "$out" ] && [[ "${out%%HOUSE RULES*}" == *"Memory is on"* ]]'
check "under 5 memories: no tidy notice" '[[ "$out" != *"tidy is due"* ]]'
out=$(json SessionStart "" | bash "$s/session-start.sh")
check "welcome only once" '[[ "$out" != *"Memory is on"* ]]'

for i in 1 2 3; do printf -- '---\nname: m%s\n---\nx\n' "$i" > "$mem/m$i.md"; done
echo 100 > "$mem/.kit/last-tidy"
out=$(json SessionStart "" | bash "$s/session-start.sh")
check "tidy due after 7 days" '[[ "$out" == *"tidy is due"* ]]'
date +%s > "$mem/.kit/last-tidy"
out=$(json SessionStart "" | bash "$s/session-start.sh")
check "tidy not due right after a tidy" '[[ "$out" != *"tidy is due"* ]]'
check "house rules under 4,000 characters" '[ "$(wc -c < "$repo/plugins/memory-kit/house-rules.md")" -le 4000 ]'
check "house pack under 4,000 characters" '[ "$(wc -c < "$repo/plugins/memory-kit/house-pack.md")" -le 4000 ]'
check "start prints the house pack to its last rule" '[[ "$out" == *"Check a number against what you already know before showing it."* ]]'
check "start prints the last house rule before the pack" '[[ "$out" == *"Never answer \"I couldn'"'"'t find that\" when the tool failed."* ]]'

# --- memory folder when the notes folder sits in a git repository
san() { printf '%s' "$1" | sed 's/[^A-Za-z0-9]/-/g'; }
abs() { (cd "$1" && { pwd -W 2>/dev/null || pwd; }); }
proj="$HOME/.claude/projects"
mkdir -p "$work/vault/.git" "$work/vault/sub"
d=$(. "$s/lib.sh"; mk_memdir "{\"transcript_path\":\"$tp\",\"cwd\":\"$work/vault/sub\"}"; printf '%s' "$MK_MEMDIR")
check "inside a repo: memory keyed on the repo folder" '[ "$d" = "$proj/$(san "$work/vault")/memory" ]'
mkdir -p "$work/bare.git/worktrees/wt" "$work/wt"
printf '../..\n' > "$work/bare.git/worktrees/wt/commondir"
printf 'gitdir: %s/bare.git/worktrees/wt\n' "$work" > "$work/wt/.git"
d=$(. "$s/lib.sh"; mk_memdir "{\"transcript_path\":\"$tp\",\"cwd\":\"$work/wt\"}"; printf '%s' "$MK_MEMDIR")
check "worktree of a bare repo: keyed on the bare repo" '[ "$d" = "$proj/$(san "$(abs "$work/bare.git")")/memory" ]'
mkdir -p "$work/vault/.git/worktrees/wt2" "$work/wt2"
printf '../..\n' > "$work/vault/.git/worktrees/wt2/commondir"
printf 'gitdir: %s/vault/.git/worktrees/wt2\n' "$work" > "$work/wt2/.git"
d=$(. "$s/lib.sh"; mk_memdir "{\"transcript_path\":\"$tp\",\"cwd\":\"$work/wt2\"}"; printf '%s' "$MK_MEMDIR")
check "worktree of an ordinary repo: keyed on the main folder" '[ "$d" = "$proj/$(san "$(abs "$work/vault")")/memory" ]'
d=$(. "$s/lib.sh"; mk_memdir "{\"transcript_path\":\"$tp\",\"cwd\":\"$work/novault\"}"; printf '%s' "$MK_MEMDIR")
check "outside a repo: folder beside the transcript" '[ "$d" = "$mem" ]'
d=$(. "$s/lib.sh"; PATH=/no-such-dir; mk_memdir "{\"transcript_path\":\"$tp\",\"cwd\":\"$work/wt\"}"; printf '%s' "$MK_MEMDIR")
check "memory folder resolves with no outside programs (no slow process starts)" '[ "$d" = "$proj/$(san "$(abs "$work/bare.git")")/memory" ]'
d=$(. "$s/lib.sh"; mk_memdir "{\"transcript_path\":\"$tp\",\"cwd\":\"$work/vault//sub/\"}"; printf '%s' "$MK_MEMDIR")
check "doubled and trailing slashes in the folder path are ignored" '[ "$d" = "$proj/$(san "$work/vault")/memory" ]'

# --- kit check (read-only)
ck="$s/check.sh"
km="$work/check/memory"
plist="$HOME/.claude/plugins/installed_plugins.json"
mkdir -p "$km"
out=$(bash "$ck" "$km")
check "check: plugin missing fails" '[[ "$out" == *"FAIL: memory-kit is not in the installed plugins list"* ]]'
check "check: plugin missing ends Kit not working" '[[ "$out" == *"Kit not working: the plugin is not installed."* ]]'
printf '{"enabledPlugins": {"memory-kit@memory-kit": true}}\n' > "$HOME/.claude/settings.json"
out=$(bash "$ck" "$km")
check "check: on in settings but not installed says quit and reopen" '[[ "$out" == *"turned on in settings but not installed"* && "$out" == *"quit the app fully"* ]]'
rm -f "$HOME/.claude/settings.json"
mkdir -p "$HOME/.claude/plugins"
cat > "$plist" <<'EOF'
{
  "version": 2,
  "plugins": {
    "other@market": [
      { "scope": "user", "version": "9.9.9" }
    ],
    "memory-kit@memory-kit": [
      {
        "scope": "user",
        "installPath": "INSTALLPATH",
        "version": "0.1.4",
        "installedAt": "2026-12-08T18:00:00.000Z"
      }
    ]
  }
}
EOF
ipath="$work/plugins-cache/memory-kit/0.1.4"
mkdir -p "$ipath"
mkdir -p "$ipath/.claude-plugin"
printf '{"name":"memory-kit","version":"0.1.4"}\n' > "$ipath/.claude-plugin/plugin.json"
mk_plist() { printf '{"plugins":{"memory-kit@memory-kit":[{"scope":"user","installPath":"%s","version":"0.1.4"}]}}\n' "$1" > "$plist"; }
mk_plist "$ipath"
out=$(bash "$ck" "$km")
check "check: plugin present passes with its version" '[[ "$out" == *"PASS: memory-kit is installed (0.1.4)"* ]]'
check "check: plugin present but no .kit folder fails" '[[ "$out" == *"FAIL: the memory folder has no .kit folder"* && "$out" == *"Kit not working: the kit'"'"'s start hook has not run"* ]]'
check "check: no memory files is not a failure" '[[ "$out" == *"PASS: no memory files yet"* ]]'
check "check: last tidy not recorded" '[[ "$out" == *"INFO: last tidy: not recorded"* ]]'
check "check: lesson count with no lessons" '[[ "$out" == *"INFO: 0 lessons saved"* ]]'
mkdir -p "$km/.kit"
printf 'x\n' > "$km/.kit/welcomed"
printf -- '- [a](a.md)\n' > "$km/MEMORY.md"
printf -- '---\nname: a\ndescription: x\n---\nbody keywords: not frontmatter\n' > "$km/a.md"
printf -- '---\nname: b\n---\nb\n' > "$km/b.md"
printf -- 'keywords: [no, frontmatter]\n' > "$km/c.md"
out=$(bash "$ck" "$km")
check "check: zero keyword files fails" '[[ "$out" == *"FAIL: none of 3 memory files has a keywords line"* && "$out" == *"Kit not working: no memory has recall keywords"* ]]'
echo 1765000000 > "$km/.kit/last-tidy"
out=$(bash "$ck" "$km")
check "check: weekly clock start shown when no tidy ran" '[[ "$out" == *"INFO: no tidy has run yet; the weekly clock started 2025-12-06"* ]]'
printf -- '---\r\nname: d\r\nkeywords: [renewal, brief]\r\n---\r\nd\r\n' > "$km/d.md"
printf -- '---\nname: e\nmetadata:\n  keywords:\n    - qbr\n---\ne\n' > "$km/e.md"
printf -- '- [more](index-archive.md)\n' > "$km/index-archive.md"
printf '{"date":"2026-12-01","memories":4,"merged":0}\n{"date":"2026-12-08","memories":5,"merged":1}\n' > "$km/.kit/counts.jsonl"
before=$( (cd "$work" && find . | sort && find . -type f -exec cksum {} + | sort) )
out=$(bash "$ck" "$km")
after=$( (cd "$work" && find . | sort && find . -type f -exec cksum {} + | sort) )
check "check: healthy keyword count (CRLF and nested keywords count, index and MEMORY.md skipped)" '[[ "$out" == *"PASS: 2 of 5 memory files have a keywords line"* ]]'
check "check: healthy .kit line names the folder" '[[ "$out" == *"PASS: the memory folder has a .kit folder ($km)"* ]]'
check "check: last tidy from the newest counts line" '[[ "$out" == *"INFO: last tidy 2026-12-08"* ]]'
check "check: lesson count with the count at the last tidy" '[[ "$out" == *"INFO: 5 lessons saved (5 at the last tidy)"* ]]'
check "check: healthy ends Kit working" '[ "$(printf "%s\n" "$out" | tail -n 1)" = "Kit working: it is installed and its start hook has run for this project." ]'
check "check: every line starts PASS, FAIL, INFO or Kit" '! printf "%s\n" "$out" | grep -vqE "^(PASS|FAIL|INFO): |^Kit (not working: |working: |installed; )"'
check "check: changes no file or folder" '[ "$before" = "$after" ]'
# 1: .kit made by the recall hook alone is not proof the start hook ran
rm -f "$km/.kit/welcomed"
out=$(bash "$ck" "$km")
check "check: .kit without the start hook's mark is not Kit working" '[[ "$out" != *"Kit working"* && "$(printf "%s\n" "$out" | tail -n 1)" == "Kit installed; startup hook not yet proven (start a new session and re-check)." ]]'
printf 'x\n' > "$km/.kit/welcomed"
# 1: a registry entry with an empty list or a missing install folder is not installed
cp "$plist" "$work/plist.good"
printf '{"plugins":{"memory-kit@memory-kit":[]}}\n' > "$plist"
out=$(bash "$ck" "$km")
check "check: empty registry entry does not pass" '[[ "$out" != *"PASS: memory-kit is installed"* && "$out" == *"FAIL: "* ]]'
printf '{"plugins":{"memory-kit@memory-kit":[{"version":"0.1.4","installPath":"%s/gone"}]}}\n' "$work" > "$plist"
out=$(bash "$ck" "$km")
check "check: registry entry with a missing install folder does not pass" '[[ "$out" != *"PASS: memory-kit is installed"* && "$out" == *"install folder is missing"* && "$out" == *"Kit not working"* ]]'
# B: an install folder with no (or an empty) plugin.json does not pass
mkdir -p "$work/empty-install"
mk_plist "$work/empty-install"
out=$(bash "$ck" "$km")
check "check: empty install folder fails" '[[ "$out" == *"install folder is missing or has no plugin.json"* && "$out" == *"Kit not working"* && "$out" != *"Kit working"* ]]'
mkdir -p "$work/empty-install/.claude-plugin"; : > "$work/empty-install/.claude-plugin/plugin.json"
out=$(bash "$ck" "$km")
check "check: empty plugin.json fails" '[[ "$out" == *"Kit not working"* ]]'
cp "$work/plist.good" "$plist"
# 2: symlinks are skipped, never read
if ln -s "$work/secret-target" "$work/probe-link" 2>/dev/null && [ -L "$work/probe-link" ]; then
  rm -f "$work/probe-link"
  printf 'keywords: [leaked]\nSECRETVALUE\n' > "$work/secret-target"
  ln -s "$work/secret-target" "$km/s-link.md"
  ln -s "$work/secret-target" "$km/.kit/counts.jsonl.link"
  out=$(bash "$ck" "$km")
  check "check: a symlinked memory file is skipped and reported" '[[ "$out" == *"s-link.md skipped (symlink)"* && "$out" == *"PASS: 2 of 5 memory files"* ]]'
  rm -f "$km/s-link.md" "$km/.kit/counts.jsonl.link" "$km/.kit/counts.jsonl"
  ln -s "$work/secret-target" "$km/.kit/counts.jsonl"
  out=$(bash "$ck" "$km")
  check "check: a symlinked bookkeeping file is skipped" '[[ "$out" == *"counts.jsonl skipped (symlink)"* ]]'
  rm -f "$km/.kit/counts.jsonl"
  printf '{"date":"2026-12-01","memories":4,"merged":0}\n{"date":"2026-12-08","memories":5,"merged":1}\n' > "$km/.kit/counts.jsonl"
else
  echo "(symlinks unavailable here; symlink tests skipped)"
fi
# 2: the settings file is never echoed
printf '{"apiKey": "sk-SECRET-123",\n "enabledPlugins": {"memory-kit@memory-kit": true}}\n' > "$HOME/.claude/settings.json"
mv "$plist" "$work/plist.hold"
out=$(bash "$ck" "$km")
check "check: settings secret is never echoed" '[[ "$out" != *"SECRET"* && "$out" == *"turned on in settings but not installed"* ]]'
mv "$work/plist.hold" "$plist"
rm -f "$HOME/.claude/settings.json"
# 3: network paths are reported, not read
out=$(bash "$ck" "//no-such-server/share/memory")
check "check: a UNC folder argument is reported, not read" '[[ "$out" == *"network path in use (folder argument)"* && "$out" != *"FAIL"* ]]'
out=$(bash "$ck" '\\\\no-such-server\\share\\memory')
check "check: a backslash UNC folder argument is reported, not read" '[[ "$out" == *"network path in use (folder argument)"* ]]'
mkdir -p "$work/unc-wt"
printf 'gitdir: //no-such-server/share/repo/.git/worktrees/w\n' > "$work/unc-wt/.git"
d=$(. "$s/lib.sh"; mk_memdir "{\"transcript_path\":\"$tp\",\"cwd\":\"$work/unc-wt\"}"; printf '%s' "$MK_MEMDIR")
check "UNC gitdir pointer is not followed" '[ "$d" = "$mem" ]'
d=$(. "$s/lib.sh"; mk_memdir "{\"transcript_path\":\"$tp\",\"cwd\":\"//no-such-server/share/vault\"}"; printf '%s' "$MK_MEMDIR")
check "UNC cwd is not probed for a repo" '[ "$d" = "$mem" ]'
# A: one network gate before any file is touched
gmsg() { [ "$out" = "network path in use ($1): check stopped" ]; }
out=$(CLAUDE_CONFIG_DIR='//no-such-server/share/.claude' bash "$ck" "$km")
check "check: UNC CLAUDE_CONFIG_DIR stops the run" 'gmsg CLAUDE_CONFIG_DIR'
out=$(CLAUDE_CONFIG_DIR='\\\\no-such-server\\share' bash "$ck" "$km")
check "check: backslash UNC CLAUDE_CONFIG_DIR stops the run" 'gmsg CLAUDE_CONFIG_DIR'
out=$(CLAUDE_CODE_PLUGIN_CACHE_DIR='//no-such-server/share/plugins' bash "$ck" "$km")
check "check: UNC plugin cache dir stops the run" 'gmsg CLAUDE_CODE_PLUGIN_CACHE_DIR'
out=$(bash "$ck" '/\no-such-server\share\memory')
check "check: mixed /\\ folder argument stops the run" 'gmsg "folder argument"'
printf '{"autoMemoryDirectory": "\\\\\\\\no-such-server\\\\share"}\n' > "$HOME/.claude/settings.json"
out=$(bash "$ck" "$km")
check "check: UNC autoMemoryDirectory stops the run" 'gmsg autoMemoryDirectory'
rm -f "$HOME/.claude/settings.json"
# plugin.json that is a directory fails
mkdir -p "$work/dir-install/.claude-plugin/plugin.json"
mk_plist "$work/dir-install"
out=$(bash "$ck" "$km")
check "check: a directory named plugin.json fails" '[[ "$out" == *"install folder is missing or has no plugin.json"* && "$out" != *"Kit working"* ]]'
cp "$work/plist.good" "$plist"
# HOME unset: set -u must not abort
out=$(env -u HOME CLAUDE_CONFIG_DIR="$HOME/.claude" bash "$ck" "$km")
check "check: runs with HOME unset" '[[ "$out" == *"PASS: memory-kit is installed"* && "$out" != *"unbound"* ]]'
# JSON-escaped slashes are not a network path
printf '{"autoMemoryDirectory": "\\/Users\\/alex\\/memory"}\n' > "$HOME/.claude/settings.json"
out=$(bash "$ck" "$km")
check "check: JSON-escaped slashes are not reported as a network path" '[[ "$out" != *"network path in use"* ]]'
d=$(. "$s/lib.sh"; mk_memdir '{}'; printf '%s' "$MK_MEMDIR")
check "lib: JSON-escaped slashes decode to one slash" '[ "$d" = "/Users/alex/memory" ]'
rm -f "$HOME/.claude/settings.json"
# E: key and true on separate lines still match
printf '{"enabledPlugins": {\n  "memory-kit@memory-kit":\n    true\n}}\n' > "$HOME/.claude/settings.json"
mv "$plist" "$work/plist.hold"
out=$(bash "$ck" "$km")
check "check: multiline settings key still matches" '[[ "$out" == *"turned on in settings but not installed"* ]]'
mv "$work/plist.hold" "$plist"
rm -f "$HOME/.claude/settings.json"
# F: a plugin path with & and | survives the fixture
odd="$work/o&d|p"
mkdir -p "$odd/.claude-plugin"; printf '{}\n' > "$odd/.claude-plugin/plugin.json"
mk_plist "$(printf '%s' "$odd")"
out=$(bash "$ck" "$km")
check "check: install path with & and | is found" '[[ "$out" == *"PASS: memory-kit is installed"* ]]'
cp "$work/plist.good" "$plist"
# 6: CLAUDE_CONFIG_DIR is honored by auto-discovery
cdir="$work/altconf"
mkdir -p "$cdir"
nc="$work/notesC"
mkdir -p "$nc"
ncm="$cdir/projects/$(san "$(abs "$nc")")/memory"
mkdir -p "$ncm/.kit"
out=$(cd "$nc" && CLAUDE_CONFIG_DIR="$cdir" bash "$ck")
check "check: auto-discovery follows CLAUDE_CONFIG_DIR" '[[ "$out" == *"has a .kit folder ($ncm)"* ]]'
out=$(bash "$ck" "${km//\//\\}")
check "check: backslashes in the folder argument work" '[[ "$out" == *"PASS: 2 of 5 memory files"* ]]'
nb="$work/notesB"
mkdir -p "$nb"
nbm="$proj/$(san "$(abs "$nb")")/memory"
mkdir -p "$nbm/.kit"
out=$(cd "$nb" && bash "$ck")
check "check: with no folder given, finds the one the hooks use" '[[ "$out" == *"has a .kit folder ($nbm)"* ]]'
out=$(bash "$ck" "$work/no-such-folder")
check "check: missing memory folder fails without creating it" '[[ "$out" == *"FAIL: no memory folder at"* ]] && [ ! -e "$work/no-such-folder" ]'
mkdir -p "$work/pc"
[ -n "$plist" ] && [ -f "$plist" ] && case "$plist" in "$work"/*) ;; *) echo "registry outside sandbox; stopping"; exit 1 ;; esac
mv "$plist" "$work/pc/installed_plugins.json"
out=$(CLAUDE_CODE_PLUGIN_CACHE_DIR="$work/pc" bash "$ck" "$km")
check "check: follows a moved plugins folder" '[[ "$out" == *"PASS: memory-kit is installed (0.1.4)"* ]]'
rm -f "$work/pc/installed_plugins.json"

# --- speed: 300 memories
for i in $(seq 1 300); do printf -- '---\nname: note %s\ndescription: filler memory number %s\nkeywords: [filler, n%s]\n---\nbody\n' "$i" "$i" "$i" > "$mem/f$i.md"; done
ms() { if date +%s%N 2>/dev/null | grep -qv N; then echo $(( $(date +%s%N) / 1000000 )); else echo $(( $(date +%s) * 1000 )); fi; }
limit=${MK_SLOW_MS:-5000}
best=999999
for _ in 1 2 3; do
  t0=$(ms)
  json UserPromptSubmit "renewal brief" | bash "$s/recall.sh" > /dev/null
  t1=$(ms)
  [ $((t1 - t0)) -lt "$best" ] && best=$((t1 - t0))
done
check "recall over 300 memories under ${limit} ms (best of 3 took ${best} ms)" '[ "$best" -lt "$limit" ]'

echo "passed $pass, failed $fails"
[ "$fails" -eq 0 ]
