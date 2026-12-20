#!/usr/bin/env bash
# Add (or replace) the Docmost MCP entry in claude_desktop_config.json.
# Everything else in the file stays untouched. A timestamped backup is written first.
#
# Usage:
#   bash scripts/configure-claude.sh            # local mode: server on this computer
#   bash scripts/configure-claude.sh --bridge   # server mode: bridge to a server on your home server
# Non-interactive:
#   DOCMOST_URL=https://docs.example.com DOCMOST_EMAIL=… DOCMOST_PASSWORD=… bash scripts/configure-claude.sh
#   MCP_REMOTE_URL=http://server:3100/mcp MCP_AUTH_TOKEN=… bash scripts/configure-claude.sh --bridge
set -euo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname "$0")/common.sh"

need jq node curl

mode="local"
case "${1:-}" in
  "") ;;
  --bridge) mode="bridge" ;;
  *) die "unknown option: $1 (use --bridge or nothing)" ;;
esac

NODE_BIN="$(command -v node)"

if [ "$mode" = "local" ]; then
  SCRIPT="$MCP_DIR/build/index.js"
  [ -f "$SCRIPT" ] || die "$SCRIPT not found – run scripts/install.sh first"

  # --- ask for the values -----------------------------------------------------
  url="${DOCMOST_URL:-}"
  mail="${DOCMOST_EMAIL:-}"
  pw="${DOCMOST_PASSWORD:-}"

  [ -n "$url" ]  || read -r -p "Docmost URL (as in your browser, e.g. https://docs.example.com): " url
  [ -n "$mail" ] || read -r -p "Docmost e-mail of the user Claude should use: " mail
  if [ -z "$pw" ]; then
    read -r -s -p "Docmost password (input hidden): " pw; echo
  fi
  [ -n "$url" ] && [ -n "$mail" ] && [ -n "$pw" ] || die "URL, e-mail and password are required"

  url="${url%/}"
  url="${url%/api}"
  case "$url" in
    http://*|https://*) ;;
    *) url="https://$url" ;;
  esac
  api="$url/api"

  # --- quick reachability check (no credentials sent) -------------------------
  code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$url" || true)"
  case "$code" in
    2*|3*) ok "Docmost reachable ($url, HTTP $code)" ;;
    000)   warn "could not reach $url from this computer (DNS, VPN, TLS?) – continuing anyway" ;;
    *)     warn "$url answered HTTP $code – continuing anyway" ;;
  esac

  ENTRY_JQ='{command:$node, args:[$script], env:{DOCMOST_API_URL:$a, DOCMOST_EMAIL:$b, DOCMOST_PASSWORD:$c}}'
  ARG_A="$api"; ARG_B="$mail"; ARG_C="$pw"
else
  SCRIPT="$MCP_DIR/build/bridge.js"
  [ -f "$SCRIPT" ] || die "$SCRIPT not found – run scripts/install.sh first (the bridge needs version 1.1 or newer)"

  remote="${MCP_REMOTE_URL:-}"
  token="${MCP_AUTH_TOKEN:-}"
  [ -n "$remote" ] || read -r -p "MCP server URL (e.g. http://192.0.2.10:3100/mcp): " remote
  if [ -z "$token" ]; then
    read -r -s -p "MCP_AUTH_TOKEN of the server (input hidden): " token; echo
  fi
  [ -n "$remote" ] && [ -n "$token" ] || die "server URL and token are required"
  case "$remote" in
    http://*|https://*) ;;
    *) remote="http://$remote" ;;
  esac
  case "$remote" in */mcp) ;; *) remote="${remote%/}/mcp" ;; esac

  # --- check server and token --------------------------------------------------
  health="${remote%/mcp}/health"
  code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$health" || true)"
  [ "$code" = "200" ] && ok "server reachable ($health)" || warn "server not reachable at $health (HTTP $code) – continuing anyway"
  code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 -X POST "$remote" \
    -H "Authorization: Bearer $token" -H 'Content-Type: application/json' \
    -H 'Accept: application/json, text/event-stream' \
    -d '{"jsonrpc":"2.0","id":1,"method":"tools/list"}' || true)"
  case "$code" in
    200) ok "token accepted" ;;
    401) die "the server rejected the token (HTTP 401) – check MCP_AUTH_TOKEN in the server's .env" ;;
    *)   warn "token check answered HTTP $code – continuing anyway" ;;
  esac

  ENTRY_JQ='{command:$node, args:[$script], env:{MCP_REMOTE_URL:$a, MCP_AUTH_TOKEN:$b}}'
  ARG_A="$remote"; ARG_B="$token"; ARG_C=""
fi

# --- merge into the config ----------------------------------------------------
mkdir -p "$(dirname "$CLAUDE_CONFIG")"
if [ -s "$CLAUDE_CONFIG" ]; then
  jq empty "$CLAUDE_CONFIG" 2>/dev/null || die "$CLAUDE_CONFIG is not valid JSON – fix or restore a backup first"
  backup="$CLAUDE_CONFIG.bak-$(date +%Y%m%d-%H%M%S)"
  cp -p "$CLAUDE_CONFIG" "$backup"
  chmod 600 "$backup"
  ok "backup: $backup"
  src="$CLAUDE_CONFIG"
else
  src="$(mktemp)"; echo '{}' > "$src"
fi

tmp="$(mktemp "$(dirname "$CLAUDE_CONFIG")/.claude_config.XXXXXX")"
trap 'rm -f "$tmp"' EXIT
jq --arg name "$MCP_NAME" --arg node "$NODE_BIN" --arg script "$SCRIPT" \
   --arg a "$ARG_A" --arg b "$ARG_B" --arg c "$ARG_C" \
   ".mcpServers[\$name] = $ENTRY_JQ" \
   "$src" > "$tmp"
chmod 600 "$tmp"
mv "$tmp" "$CLAUDE_CONFIG"
trap - EXIT
unset ARG_B ARG_C pw token

ok "entry \"$MCP_NAME\" written to $CLAUDE_CONFIG (mode 600, $mode mode)"
# show the entry without secrets
jq --arg name "$MCP_NAME" '.mcpServers[$name] | .env |= with_entries(select(.key | test("PASSWORD|TOKEN") | not))' "$CLAUDE_CONFIG"

cat <<EOF

Now restart Claude Desktop COMPLETELY:
  1. tray icon -> Quit   (closing the window is not enough)
  2. pgrep -fa -i claude   -> no Claude Desktop process left
  3. start the app again
Then run: bash $(dirname "$0")/doctor.sh
EOF
