#!/usr/bin/env bash
# Remove the Docmost MCP entry from claude_desktop_config.json (with backup).
# Usage: bash scripts/uninstall.sh [--purge]
#   --purge  also delete the MCP server folder ($MCP_DIR)
set -euo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname "$0")/common.sh"

need jq

if [ -f "$CLAUDE_CONFIG" ] && jq -e --arg n "$MCP_NAME" '.mcpServers[$n]' "$CLAUDE_CONFIG" >/dev/null 2>&1; then
  backup="$CLAUDE_CONFIG.bak-$(date +%Y%m%d-%H%M%S)"
  cp -p "$CLAUDE_CONFIG" "$backup"
  chmod 600 "$backup"
  tmp="$(mktemp "$(dirname "$CLAUDE_CONFIG")/.claude_config.XXXXXX")"
  jq --arg n "$MCP_NAME" 'del(.mcpServers[$n]) | if .mcpServers == {} then del(.mcpServers) else . end' \
    "$CLAUDE_CONFIG" > "$tmp"
  chmod 600 "$tmp"
  mv "$tmp" "$CLAUDE_CONFIG"
  ok "entry \"$MCP_NAME\" removed (backup: $backup)"
  warn "the backup still contains your Docmost password or token – delete it when you no longer need it"
else
  info "no \"$MCP_NAME\" entry in $CLAUDE_CONFIG"
fi

if [ "${1:-}" = "--purge" ]; then
  if [ -d "$MCP_DIR" ]; then
    read -r -p "Delete $MCP_DIR? [y/N] " a
    if [ "$a" = "y" ] || [ "$a" = "Y" ]; then rm -rf -- "$MCP_DIR"; ok "deleted $MCP_DIR"; fi
  else
    info "$MCP_DIR not found"
  fi
fi

echo "Restart Claude Desktop (tray icon -> Quit, then start again)."
