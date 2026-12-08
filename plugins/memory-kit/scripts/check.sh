#!/usr/bin/env bash
# Read-only kit check, run by the memory-check skill. Prints one PASS or FAIL
# line per check, two INFO lines, then "Kit working" or "Kit not working" with
# the reason. It creates, edits and tidies nothing.
#
# Usage: bash check.sh [memory folder]
# With no folder it finds the one the hooks use, from the current folder.
set -u
case "$0" in */*) here=${0%/*} ;; *) here=. ;; esac
. "$here/lib.sh"

reason=""
pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1"; [ -n "$reason" ] || reason=$2; }

# 1. Installed: Claude Code's list of installed plugins. Claude Code keeps it in
# ~/.claude/plugins unless CLAUDE_CONFIG_DIR or CLAUDE_CODE_PLUGIN_CACHE_DIR moves it.
conf=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
list="${CLAUDE_CODE_PLUGIN_CACHE_DIR:-$conf/plugins}/installed_plugins.json"
settings="$conf/settings.json"
key="" ver=""
if [ -f "$list" ]; then
  json=""
  IFS= read -r -d '' json < "$list" || true
  re='"(memory-kit@[^"]*)"[[:space:]]*:[[:space:]]*\[([^]]*)\]'
  if [[ $json =~ $re ]]; then
    key=${BASH_REMATCH[1]}
    entry=${BASH_REMATCH[2]}
    vre='"version"[[:space:]]*:[[:space:]]*"([^"]*)"'
    [[ $entry =~ $vre ]] && ver=${BASH_REMATCH[1]}
  fi
fi
if [ -n "$key" ]; then
  pass "memory-kit is installed (${ver:-version not recorded})"
else
  on=0
  if [ -f "$settings" ]; then
    s=""
    IFS= read -r -d '' s < "$settings" || true
    ere='"memory-kit@memory-kit"[[:space:]]*:[[:space:]]*true'
    [[ $s =~ $ere ]] && on=1
  fi
  if [ "$on" -eq 1 ]; then
    fail "memory-kit is turned on in settings but not installed" "it is turned on but not installed yet; quit the app fully, reopen it, then type any message"
  else
    fail "memory-kit is not in the installed plugins list" "the plugin is not installed"
  fi
fi

# 2. The memory folder has the kit's .kit folder (made by the start hook).
if [ $# -ge 1 ] && [ -n "$1" ]; then
  memdir=${1//\\//}
else
  mk_abs .
  cwd=${MK_ABS:-$PWD}
  memdir=""
  mk_memdir "{\"transcript_path\":\"$HOME/.claude/projects/${cwd//[^A-Za-z0-9]/-}/check.jsonl\",\"cwd\":\"$cwd\"}" && memdir=$MK_MEMDIR
fi
memdir=${memdir%/}
if [ -z "$memdir" ] || [ ! -d "$memdir" ]; then
  fail "no memory folder at ${memdir:-(not found)}" "this project has no memory folder yet"
elif [ -d "$memdir/.kit" ]; then
  pass "the memory folder has a .kit folder ($memdir)"
else
  fail "the memory folder has no .kit folder ($memdir)" "the kit's start hook has not run for this project"
fi

# 3. Memory files with a keywords: line in their frontmatter.
total=0 withkw=0
if [ -d "$memdir" ]; then
  for f in "$memdir"/*.md; do
    [ -f "$f" ] || continue
    b=${f##*/}
    [ "$b" = MEMORY.md ] && continue
    [[ $b == index-* ]] && continue
    total=$((total + 1))
    n=0
    while IFS= read -r line || [ -n "$line" ]; do
      line=${line%$'\r'}
      n=$((n + 1))
      if [ "$n" -eq 1 ]; then
        [[ $line =~ ^---[[:space:]]*$ ]] || break
        continue
      fi
      [[ $line =~ ^---[[:space:]]*$ ]] && break
      if [[ $line =~ ^[[:space:]]*keywords[[:space:]]*: ]]; then
        withkw=$((withkw + 1))
        break
      fi
    done < "$f"
  done
fi
if [ "$total" -eq 0 ]; then
  pass "no memory files yet, so no keywords to check"
elif [ "$withkw" -gt 0 ]; then
  pass "$withkw of $total memory files have a keywords line"
else
  fail "none of $total memory files has a keywords line" "no memory has recall keywords; say \"tidy my memory\" to add them"
fi

# 4 and 5. Last tidy and lesson count, from the kit's .kit folder.
lastline=""
if [ -f "$memdir/.kit/counts.jsonl" ]; then
  while IFS= read -r line || [ -n "$line" ]; do
    [ -n "${line%$'\r'}" ] && lastline=${line%$'\r'}
  done < "$memdir/.kit/counts.jsonl"
fi
tdate="" tcount=""
dre='"date"[[:space:]]*:[[:space:]]*"([0-9-]+)"'
mre='"memories"[[:space:]]*:[[:space:]]*([0-9]+)'
[[ $lastline =~ $dre ]] && tdate=${BASH_REMATCH[1]}
[[ $lastline =~ $mre ]] && tcount=${BASH_REMATCH[1]}
clock=""
if [ -f "$memdir/.kit/last-tidy" ]; then
  IFS= read -r clock < "$memdir/.kit/last-tidy" || true
  clock=${clock%$'\r'}
  case "$clock" in ''|*[!0-9]*) clock="" ;; esac
fi
day() { date -u -d "@$1" +%Y-%m-%d 2>/dev/null || date -u -r "$1" +%Y-%m-%d 2>/dev/null; }
if [ -n "$tdate" ]; then
  echo "INFO: last tidy $tdate"
elif [ -n "$clock" ]; then
  echo "INFO: no tidy has run yet; the weekly clock started $(day "$clock")"
else
  echo "INFO: last tidy: not recorded"
fi
if [ -d "$memdir" ]; then
  if [ -n "$tcount" ]; then
    echo "INFO: $total lessons saved ($tcount at the last tidy)"
  else
    echo "INFO: $total lessons saved"
  fi
else
  echo "INFO: lesson count: not recorded"
fi

if [ -z "$reason" ]; then
  echo "Kit working: it is installed and its start hook has run for this project."
else
  echo "Kit not working: $reason."
fi
exit 0
