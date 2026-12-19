#!/usr/bin/env bash
# Check every link of the chain: tools, build, config, app restart, logs, Docmost.
# Never prints the password.
# Usage: bash scripts/doctor.sh
set -uo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname "$0")/common.sh"

fails=0
fail() { err "$*"; fails=$((fails + 1)); }

echo "== Tools"
for c in node npm git jq curl; do
  if command -v "$c" >/dev/null 2>&1; then ok "$c: $(command -v "$c")"; else fail "$c not installed"; fi
done

echo; echo "== MCP server"
INDEX="$MCP_DIR/build/index.js"
if [ -f "$INDEX" ]; then ok "build found: $INDEX"; else fail "missing $INDEX – run scripts/install.sh"; fi

echo; echo "== Claude Desktop config"
cfg_url=""
if [ ! -f "$CLAUDE_CONFIG" ]; then
  fail "config not found: $CLAUDE_CONFIG"
elif ! jq empty "$CLAUDE_CONFIG" 2>/dev/null; then
  fail "config is not valid JSON: $CLAUDE_CONFIG"
else
  ok "valid JSON: $CLAUDE_CONFIG"
  entry="$(jq -c --arg n "$MCP_NAME" '.mcpServers[$n] // empty' "$CLAUDE_CONFIG")"
  if [ -z "$entry" ]; then
    fail "no \"$MCP_NAME\" entry in mcpServers – run scripts/configure-claude.sh"
  else
    ok "entry \"$MCP_NAME\" present"
    cmd="$(jq -r '.command' <<<"$entry")"
    arg0="$(jq -r '.args[0] // ""' <<<"$entry")"
    cfg_url="$(jq -r '.env.DOCMOST_API_URL // ""' <<<"$entry")"
    [ -x "$cmd" ] && ok "command executable: $cmd" || fail "command not executable: $cmd (use an absolute path, e.g. $(command -v node 2>/dev/null))"
    [ -f "$arg0" ] && ok "script exists: $arg0" || fail "script not found: $arg0"
    for k in DOCMOST_API_URL DOCMOST_EMAIL DOCMOST_PASSWORD; do
      if [ -n "$(jq -r --arg k "$k" '.env[$k] // ""' <<<"$entry")" ]; then ok "$k set"; else fail "$k missing"; fi
    done
    case "$cfg_url" in */api) ;; *) warn "DOCMOST_API_URL should end with /api (is: $cfg_url)";; esac
    perm="$(stat -c '%a' "$CLAUDE_CONFIG" 2>/dev/null || stat -f '%Lp' "$CLAUDE_CONFIG" 2>/dev/null)"
    [ "$perm" = "600" ] && ok "config mode 600" || warn "config mode is $perm – consider: chmod 600 \"$CLAUDE_CONFIG\""
  fi
fi

echo; echo "== Docmost reachable from this computer"
if [ -n "$cfg_url" ]; then
  base="${cfg_url%/api}"
  code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$base" || true)"
  case "$code" in
    2*|3*) ok "$base answers (HTTP $code)" ;;
    000)   fail "$base not reachable (DNS, VPN, TLS? self-signed certificates are not trusted by Node)" ;;
    *)     warn "$base answers HTTP $code" ;;
  esac
else
  info "skipped (no URL in config)"
fi

echo; echo "== Claude Desktop app"
if pgrep -f -i 'claude' >/dev/null 2>&1; then
  ok "a Claude process is running"
else
  warn "Claude Desktop does not seem to run"
fi

MAIN_LOG="$CLAUDE_LOGS/main.log"
if [ -f "$MAIN_LOG" ] && [ -f "$CLAUDE_CONFIG" ]; then
  cfg_mtime="$(stat -c '%Y' "$CLAUDE_CONFIG" 2>/dev/null || stat -f '%m' "$CLAUDE_CONFIG")"
  last_start_line="$(grep -E 'localMcpBridge|LocalMcpServerManager' "$MAIN_LOG" | tail -n 1)"
  last_start_ts="$(cut -c1-19 <<<"$last_start_line")"
  if [ -n "$last_start_ts" ] && start_epoch="$(date -d "$last_start_ts" +%s 2>/dev/null)"; then
    if [ "$start_epoch" -lt "$cfg_mtime" ]; then
      fail "config changed AFTER the last MCP start in the log – quit Claude Desktop via tray and start it again"
    else
      ok "app (re)started after the last config change"
    fi
  fi

  echo; echo "== Last MCP lines in $MAIN_LOG"
  grep -E "LocalMcpServerManager|localMcpBridge|\b$MCP_NAME\b" "$MAIN_LOG" | tail -n 8 | sed 's/^/   /'
  if grep -E 'localMcpBridge' "$MAIN_LOG" | tail -n 1 | grep -q '+0 local-mcp'; then
    fail "last bridge line shows '+0 local-mcp' – the server was not loaded"
  fi
else
  info "no log at $MAIN_LOG"
fi

echo
if [ "$fails" -eq 0 ]; then
  ok "all checks passed – ask Claude in a NEW chat: \"List my Docmost spaces\""
else
  err "$fails check(s) failed – see docs/troubleshooting.md"
  exit 1
fi
