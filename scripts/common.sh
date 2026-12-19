# shellcheck shell=bash
# Shared settings for all scripts. Override any value with an environment variable.

MCP_REPO_URL="${MCP_REPO_URL:-https://github.com/MrMartiniMo/docmost-mcp.git}"
MCP_DIR="${MCP_DIR:-$HOME/.local/share/docmost-mcp}"
MCP_NAME="${MCP_NAME:-docmost}"

case "$(uname -s)" in
  Darwin) _CLAUDE_DIR="$HOME/Library/Application Support/Claude" ;;
  *)      _CLAUDE_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/Claude" ;;
esac
CLAUDE_DIR="${CLAUDE_DIR:-$_CLAUDE_DIR}"
CLAUDE_CONFIG="${CLAUDE_CONFIG:-$CLAUDE_DIR/claude_desktop_config.json}"
CLAUDE_LOGS="${CLAUDE_LOGS:-$CLAUDE_DIR/logs}"

if [ -t 1 ]; then
  C_OK=$'\e[32m'; C_WARN=$'\e[33m'; C_ERR=$'\e[31m'; C_DIM=$'\e[2m'; C_OFF=$'\e[0m'
else
  C_OK=""; C_WARN=""; C_ERR=""; C_DIM=""; C_OFF=""
fi

ok()   { printf '%s[ OK ]%s %s\n'   "$C_OK"   "$C_OFF" "$*"; }
warn() { printf '%s[WARN]%s %s\n'   "$C_WARN" "$C_OFF" "$*"; }
err()  { printf '%s[FAIL]%s %s\n'   "$C_ERR"  "$C_OFF" "$*" >&2; }
info() { printf '%s  ->%s  %s\n'    "$C_DIM"  "$C_OFF" "$*"; }
die()  { err "$*"; exit 1; }

need() {
  local missing=()
  for c in "$@"; do command -v "$c" >/dev/null 2>&1 || missing+=("$c"); done
  if [ "${#missing[@]}" -gt 0 ]; then
    die "missing tools: ${missing[*]} – install them first (e.g. sudo pacman -S ${missing[*]} / sudo apt install ${missing[*]})"
  fi
}
