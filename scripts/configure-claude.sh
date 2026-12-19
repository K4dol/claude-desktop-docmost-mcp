#!/usr/bin/env bash
# Add (or replace) the Docmost MCP entry in claude_desktop_config.json.
# Everything else in the file stays untouched. A timestamped backup is written first.
#
# Usage: bash scripts/configure-claude.sh
# Non-interactive: DOCMOST_URL=https://docs.example.com DOCMOST_EMAIL=… DOCMOST_PASSWORD=… bash scripts/configure-claude.sh
set -euo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname "$0")/common.sh"

need jq node curl

INDEX="$MCP_DIR/build/index.js"
[ -f "$INDEX" ] || die "$INDEX not found – run scripts/install.sh first"
NODE_BIN="$(command -v node)"

# --- ask for the values -------------------------------------------------------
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

# --- quick reachability check (no credentials sent) ---------------------------
code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$url" || true)"
case "$code" in
  2*|3*) ok "Docmost reachable ($url, HTTP $code)" ;;
  000)   warn "could not reach $url from this computer (DNS, VPN, TLS?) – continuing anyway" ;;
  *)     warn "$url answered HTTP $code – continuing anyway" ;;
esac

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
jq --arg name "$MCP_NAME" --arg node "$NODE_BIN" --arg idx "$INDEX" \
   --arg api "$api" --arg mail "$mail" --arg pw "$pw" \
   '.mcpServers[$name] = {command:$node, args:[$idx],
      env:{DOCMOST_API_URL:$api, DOCMOST_EMAIL:$mail, DOCMOST_PASSWORD:$pw}}' \
   "$src" > "$tmp"
chmod 600 "$tmp"
mv "$tmp" "$CLAUDE_CONFIG"
trap - EXIT
unset pw

ok "entry \"$MCP_NAME\" written to $CLAUDE_CONFIG (mode 600)"
jq --arg name "$MCP_NAME" '.mcpServers[$name] | {command, args, DOCMOST_API_URL: .env.DOCMOST_API_URL, DOCMOST_EMAIL: .env.DOCMOST_EMAIL}' "$CLAUDE_CONFIG"

cat <<EOF

Now restart Claude Desktop COMPLETELY:
  1. tray icon -> Quit   (closing the window is not enough)
  2. pgrep -fa -i claude   -> no Claude Desktop process left
  3. start the app again
Then run: bash $(dirname "$0")/doctor.sh
EOF
