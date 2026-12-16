#!/usr/bin/env bash
# Read-only kit check, run by the memory-check skill. Prints one PASS or FAIL
# line per check, two INFO lines, then "Kit working" or "Kit not working" with
# the reason. It creates, edits and tidies nothing. It reads your Claude settings
# and plugin registry to find the kit, prints only the kit version and your
# memory folder path, and makes no network requests of its own.
#
# Usage: bash check.sh [memory folder]
# With no folder it finds the one the hooks use, from the current folder.
set -u
case "$0" in */*) here=${0%/*} ;; *) here=. ;; esac
. "$here/lib.sh"

# Best-effort network gate: each path this script would use (JSON \/ undone,
# separators normalized, \ to /) is tested; one starting with // stops the run.
# It is not a guarantee that no network file is read (symlinks, odd forms).
gate() {
  local p=${2//\\\//\/}
  p=${p//\\//}
  case "$p" in //*) echo "network path in use ($1): check stopped"; exit 0 ;; esac
}
[ $# -ge 1 ] && gate "folder argument" "$1"
gate CLAUDE_CONFIG_DIR "${CLAUDE_CONFIG_DIR:-}"
gate CLAUDE_CODE_PLUGIN_CACHE_DIR "${CLAUDE_CODE_PLUGIN_CACHE_DIR:-}"
gate MEMORY_KIT_DIR "${MEMORY_KIT_DIR:-}"
gate "HOME/.claude" "${HOME:-}/.claude"
# autoMemoryDirectory in the user settings (read with the same line read as lib.sh)
_gs="${CLAUDE_CONFIG_DIR:-${HOME:-}/.claude}/settings.json"
if [ -f "$_gs" ] && [ ! -L "$_gs" ]; then
  _gre='"autoMemoryDirectory"[[:space:]]*:[[:space:]]*"([^"]*)"'
  while IFS= read -r _gl || [ -n "$_gl" ]; do
    if [[ $_gl =~ $_gre ]]; then gate autoMemoryDirectory "${BASH_REMATCH[1]}"; break; fi
  done < "$_gs"
fi

reason="" note="" net=0
isnet() { case "$1" in //*|\\\\*) return 0 ;; esac; return 1; }
pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1"; [ -n "$reason" ] || reason=$2; }

# 1. Installed: Claude Code's list of installed plugins. Claude Code keeps it in
# ~/.claude/plugins unless CLAUDE_CONFIG_DIR or CLAUDE_CODE_PLUGIN_CACHE_DIR moves it.
conf=${CLAUDE_CONFIG_DIR:-${HOME:-}/.claude}
list="${CLAUDE_CODE_PLUGIN_CACHE_DIR:-$conf/plugins}/installed_plugins.json"
settings="$conf/settings.json"
key="" ver="" installok=0
if [ -L "$list" ]; then
  echo "INFO: installed plugins list skipped (symlink)"
elif [ -f "$list" ]; then
  json=""
  IFS= read -r -d '' json < "$list" || true
  re='"(memory-kit@[^"]*)"[[:space:]]*:[[:space:]]*\[([^]]*)\]'
  if [[ $json =~ $re ]]; then
    key=${BASH_REMATCH[1]}
    entry=${BASH_REMATCH[2]}
    vre='"version"[[:space:]]*:[[:space:]]*"([^"]*)"'
    [[ $entry =~ $vre ]] && ver=${BASH_REMATCH[1]}
    ire='"installPath"[[:space:]]*:[[:space:]]*"([^"]+)"'
    if [[ $entry =~ $ire ]]; then
      ipath=${BASH_REMATCH[1]}
      ipath=${ipath//\\\\//}
      ipath=${ipath//\\//}
      if isnet "$ipath"; then
        installok=1
        note="the install folder is a network path, not checked"
        echo "INFO: install folder is a network path, not checked"
      elif [ -d "$ipath" ] && [ ! -L "$ipath/.claude-plugin/plugin.json" ] && [ -f "$ipath/.claude-plugin/plugin.json" ] && [ -s "$ipath/.claude-plugin/plugin.json" ]; then
        installok=1
      fi
    fi
  fi
fi
if [ -n "$key" ] && [ "$installok" -eq 1 ]; then
  pass "memory-kit is installed (${ver:-version not recorded})"
elif [ -n "$key" ]; then
  fail "memory-kit is listed but its install folder is missing or has no plugin.json" "it is listed as installed but its install folder is missing or has no plugin.json; reinstall it, quit the app fully, reopen it"
else
  on=0
  if [ -L "$settings" ]; then
    echo "INFO: settings file skipped (symlink)"
  elif [ -f "$settings" ]; then
    # Newlines removed so a key and its true on separate lines still match; only
    # the matched key text is kept, never the rest of the file.
    hit=$(tr -d '\r\n' < "$settings" | grep -oE '"memory-kit@memory-kit"[[:space:]]*:[[:space:]]*true' | head -n 1)
    [ -n "$hit" ] && on=1
  fi
  if [ "$on" -eq 1 ]; then
    fail "memory-kit is turned on in settings but not installed" "it is turned on but not installed yet; quit the app fully, reopen it, then type any message"
  else
    fail "memory-kit is not in the installed plugins list" "the plugin is not installed"
  fi
fi

# 2. The memory folder has the kit's .kit folder (made by the start hook).
if [ $# -ge 1 ] && [ -n "$1" ]; then
  memdir=$1
  isnet "$memdir" && net=1
  memdir=${memdir//\\//}
else
  mk_abs .
  cwd=${MK_ABS:-$PWD}
  memdir=""
  mk_memdir "{\"transcript_path\":\"$conf/projects/${cwd//[^A-Za-z0-9]/-}/check.jsonl\",\"cwd\":\"$cwd\"}" && memdir=$MK_MEMDIR
  isnet "$memdir" && net=1
fi
memdir=${memdir%/}
kit=0
if [ "$net" -eq 1 ]; then
  echo "INFO: network path, not checked ($memdir)"
  note="the memory folder is a network path, not checked"
elif [ -z "$memdir" ] || [ ! -d "$memdir" ]; then
  fail "no memory folder at ${memdir:-(not found)}" "this project has no memory folder yet"
elif [ -L "$memdir/.kit" ]; then
  echo "INFO: .kit folder skipped (symlink)"
  note="the .kit folder is a symlink, so the start hook was not checked"
elif [ -d "$memdir/.kit" ]; then
  kit=1
  pass "the memory folder has a .kit folder ($memdir)"
else
  fail "the memory folder has no .kit folder ($memdir)" "the kit's start hook has not run for this project"
fi
# Only the start hook writes .kit/welcomed (the recall hook also makes .kit, so
# the folder alone proves nothing).
proven=0
[ "$kit" -eq 1 ] && [ ! -L "$memdir/.kit/welcomed" ] && [ -f "$memdir/.kit/welcomed" ] && proven=1

# 3. Memory files with a keywords: line in their frontmatter.
total=0 withkw=0
if [ "$net" -eq 0 ] && [ -d "$memdir" ]; then
  for f in "$memdir"/*.md; do
    b=${f##*/}
    if [ -L "$f" ]; then echo "INFO: $b skipped (symlink)"; continue; fi
    [ -f "$f" ] || continue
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
if [ "$net" -eq 1 ]; then
  :
elif [ "$total" -eq 0 ]; then
  pass "no memory files yet, so no keywords to check"
elif [ "$withkw" -gt 0 ]; then
  pass "$withkw of $total memory files have a keywords line"
else
  fail "none of $total memory files has a keywords line" "no memory has recall keywords; say \"tidy my memory\" to add them"
fi

# 4 and 5. Last tidy and lesson count, from the kit's .kit folder.
lastline=""
if [ "$kit" -eq 1 ] && [ -L "$memdir/.kit/counts.jsonl" ]; then
  echo "INFO: counts.jsonl skipped (symlink)"
elif [ "$kit" -eq 1 ] && [ -f "$memdir/.kit/counts.jsonl" ]; then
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
if [ "$kit" -eq 1 ] && [ -L "$memdir/.kit/last-tidy" ]; then
  echo "INFO: last-tidy skipped (symlink)"
elif [ "$kit" -eq 1 ] && [ -f "$memdir/.kit/last-tidy" ]; then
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
if [ "$net" -eq 0 ] && [ -d "$memdir" ]; then
  if [ -n "$tcount" ]; then
    echo "INFO: $total lessons saved ($tcount at the last tidy)"
  else
    echo "INFO: $total lessons saved"
  fi
else
  echo "INFO: lesson count: not recorded"
fi

if [ -n "$reason" ]; then
  echo "Kit not working: $reason."
elif [ -n "$note" ]; then
  echo "Kit installed; $note."
elif [ "$proven" -eq 1 ]; then
  echo "Kit working: it is installed and its start hook has run for this project."
else
  echo "Kit installed; startup hook not yet proven (start a new session and re-check)."
fi
exit 0
