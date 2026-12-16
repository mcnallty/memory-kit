# Shared helpers for memory-kit hooks. bash built-ins (the hooks also use awk): no jq, python,
# node or git, because exec laptops may have none of them (and on a Mac
# without developer tools, running git opens an install dialog).
#
# Hooks run on every prompt, and some exec laptops start processes slowly
# (security scanning; Git Bash on Windows forks slowly too). So these helpers
# use bash built-ins and set variables instead of printing into $(...): a
# process start that pushes a hook past its timeout loses the hook's output.

# MK_FIELD := one JSON string field ($2) from the hook input ($1), with JSON's
# escaped backslashes (and any single ones) turned into "/". Empty when absent.
mk_field() {
  MK_FIELD=""
  local re='"'"$2"'"[[:space:]]*:[[:space:]]*"([^"]*)"'
  [[ $1 =~ $re ]] || return 0
  MK_FIELD=${BASH_REMATCH[1]}
  MK_FIELD=${MK_FIELD//\\\\//}
  MK_FIELD=${MK_FIELD//\\//}
}

# MK_ABS := absolute form of an existing folder, in the style Claude Code
# reports (C:/... on Windows Git Bash, /... elsewhere). One subshell; only
# reached for a git worktree.
mk_abs() { MK_ABS=$(cd "$1" 2>/dev/null && { pwd -W 2>/dev/null || pwd; }); }

# MK_GITKEY := the folder Claude Code keys auto memory on when $1 is inside a
# git repository, else empty. Claude Code uses the repository's shared git
# folder: its parent for an ordinary ".git" folder, the folder itself for a
# bare repository that worktrees hang off.
mk_gitkey() {
  MK_GITKEY=""
  local w=$1 g c
  # A network path (// or \\ start) is never touched: no .git probe, no pointer read.
  case "$w" in //*|\\\\*) return 1 ;; esac
  while [[ $w == *//* ]]; do w=${w//\/\//\/}; done
  w=${w%/}
  while [ -n "$w" ]; do
    if [ -d "$w/.git" ]; then
      MK_GITKEY=$w
      return 0
    fi
    if [ -f "$w/.git" ]; then
      g=""
      IFS= read -r g < "$w/.git" || true
      g=${g%$'\r'}
      g=${g#gitdir:}
      g=${g# }
      case "$g" in //*|\\\\*) return 1 ;; esac
      case "$g" in
        /*|[A-Za-z]:*) ;;
        *) g="$w/$g" ;;
      esac
      c=""
      if [ -f "$g/commondir" ]; then
        IFS= read -r c < "$g/commondir" || true
        c=${c%$'\r'}
        case "$c" in //*|\\\\*) return 1 ;; esac
      fi
      if [ -z "$c" ]; then
        MK_GITKEY=$w
        return 0
      fi
      case "$c" in
        /*|[A-Za-z]:*) ;;
        *) c="$g/$c" ;;
      esac
      mk_abs "$c"
      [ -n "$MK_ABS" ] || return 1
      MK_GITKEY=${MK_ABS%/.git}
      return 0
    fi
    case "$w" in
      */*) w=${w%/*} ;;
      *) break ;;
    esac
  done
  return 1
}

# MK_MEMDIR := the auto-memory folder for this session ($1 = hook input).
# Order: MEMORY_KIT_DIR env, autoMemoryDirectory in user settings, the git
# repository's project folder when the session opened inside one, then the
# folder beside the session transcript (Claude Code's default layout).
# Returns 1 when none can be found.
mk_memdir() {
  MK_MEMDIR=""
  if [ -n "${MEMORY_KIT_DIR:-}" ]; then
    MK_MEMDIR=$MEMORY_KIT_DIR
    return 0
  fi
  local s="${CLAUDE_CONFIG_DIR:-${HOME:-}/.claude}/settings.json" d="" tp pd line
  local re='"autoMemoryDirectory"[[:space:]]*:[[:space:]]*"([^"]*)"'
  if [ -f "$s" ]; then
    while IFS= read -r line || [ -n "$line" ]; do
      if [[ $line =~ $re ]]; then
        d=${BASH_REMATCH[1]}
        break
      fi
    done < "$s"
  fi
  if [ -n "$d" ]; then
    d=${d//\\\//\/}
    d=${d//\\\\//}
    d=${d//\\//}
    case "$d" in
      "~/"*) d="${HOME:-}/${d#\~/}" ;;
    esac
    MK_MEMDIR=$d
    return 0
  fi
  mk_field "$1" transcript_path
  tp=$MK_FIELD
  [ -n "$tp" ] || return 1
  mk_field "$1" cwd
  if [ -n "$MK_FIELD" ] && mk_gitkey "$MK_FIELD" && [ -n "$MK_GITKEY" ]; then
    pd=${tp%/*}
    MK_MEMDIR="${pd%/*}/${MK_GITKEY//[^A-Za-z0-9]/-}/memory"
    return 0
  fi
  MK_MEMDIR="${tp%/*}/memory"
}

mk_now() { date +%s; }
