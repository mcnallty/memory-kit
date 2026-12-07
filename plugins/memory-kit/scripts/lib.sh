# Shared helpers for memory-kit hooks. POSIX tools only (sed, awk, grep): no
# jq, python or node, because exec laptops may have none of them.

# Print the auto-memory folder for this session.
# Order: MEMORY_KIT_DIR env, autoMemoryDirectory in user settings, then the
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
  _tp=$(printf '%s' "$1" | sed -n 's/.*"transcript_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
  [ -n "$_tp" ] || return 1
  # JSON escapes Windows backslashes as \\ ; turn them into forward slashes.
  _tp=$(printf '%s' "$_tp" | sed 's#\\\\#/#g')
  printf '%s/memory' "$(dirname "$_tp")"
}

mk_now() { date +%s; }
