# Shared helpers for memory-kit hooks. POSIX tools only (sed, awk, grep): no
# jq, python, node or git, because exec laptops may have none of them (and on
# a Mac without developer tools, running git opens an install dialog).

# Print one JSON string field from the hook input, with \\ turned into /.
mk_field() {
  printf '%s' "$1" | sed -n 's/.*"'"$2"'"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1 | sed 's#\\\\#/#g'
}

# Claude Code names a project folder after a path with every character that is
# not a letter or digit turned into "-".
mk_sanitize() { printf '%s' "$1" | sed 's/[^A-Za-z0-9]/-/g'; }

# Absolute form of an existing folder, in the style Claude Code reports
# (C:/... on Windows Git Bash, /... elsewhere).
mk_abs() { (cd "$1" 2>/dev/null && { pwd -W 2>/dev/null || pwd; }); }

# Print the folder Claude Code keys auto memory on when $1 is inside a git
# repository, else nothing. Claude Code uses the repository's shared git
# folder: its parent for an ordinary ".git" folder, the folder itself for a
# bare repository that worktrees hang off.
mk_gitkey() {
  _w="$1"
  while [ -n "$_w" ]; do
    if [ -d "$_w/.git" ]; then
      printf '%s' "$_w"
      return 0
    fi
    if [ -f "$_w/.git" ]; then
      _g=$(sed -n 's/^gitdir:[[:space:]]*//p' "$_w/.git" | head -n 1 | tr -d '\r')
      case "$_g" in
        /*|[A-Za-z]:*) ;;
        *) _g="$_w/$_g" ;;
      esac
      _c=""
      [ -f "$_g/commondir" ] && _c=$(head -n 1 "$_g/commondir" | tr -d '\r')
      if [ -z "$_c" ]; then
        printf '%s' "$_w"
        return 0
      fi
      case "$_c" in
        /*|[A-Za-z]:*) ;;
        *) _c="$_g/$_c" ;;
      esac
      _c=$(mk_abs "$_c")
      [ -n "$_c" ] || return 1
      case "$_c" in
        */.git) dirname "$_c" ;;
        *) printf '%s' "$_c" ;;
      esac
      return 0
    fi
    _p=$(dirname "$_w")
    [ "$_p" = "$_w" ] && break
    _w="$_p"
  done
  return 1
}

# Print the auto-memory folder for this session.
# Order: MEMORY_KIT_DIR env, autoMemoryDirectory in user settings, the git
# repository's project folder when the session opened inside one, then the
# folder beside the session transcript (Claude Code's default layout).
mk_memdir() {
  if [ -n "${MEMORY_KIT_DIR:-}" ]; then
    printf '%s' "$MEMORY_KIT_DIR"
    return 0
  fi
  _s="$HOME/.claude/settings.json"
  _d=""
  if [ -f "$_s" ]; then
    _d=$(sed -n 's/.*"autoMemoryDirectory"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$_s" | head -n 1)
  fi
  if [ -n "$_d" ]; then
    _d=$(printf '%s' "$_d" | sed -e 's#\\\\#/#g' -e 's#\\#/#g')
    case "$_d" in
      "~/"*) _d="$HOME/${_d#\~/}" ;;
    esac
    printf '%s' "$_d"
    return 0
  fi
  _tp=$(mk_field "$1" transcript_path)
  [ -n "$_tp" ] || return 1
  _cwd=$(mk_field "$1" cwd)
  if [ -n "$_cwd" ]; then
    _k=$(mk_gitkey "$_cwd")
    if [ -n "$_k" ]; then
      printf '%s/%s/memory' "$(dirname "$(dirname "$_tp")")" "$(mk_sanitize "$_k")"
      return 0
    fi
  fi
  printf '%s/memory' "$(dirname "$_tp")"
}

mk_now() { date +%s; }
