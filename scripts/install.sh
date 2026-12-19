#!/usr/bin/env bash
# Clone (or update) and build the Docmost MCP server.
# Usage: bash scripts/install.sh
# Env:   MCP_DIR (default ~/.local/share/docmost-mcp), MCP_REPO_URL
set -euo pipefail
# shellcheck source=scripts/common.sh
source "$(dirname "$0")/common.sh"

need git node npm

node_major="$(node -p 'process.versions.node.split(".")[0]')"
if [ "$node_major" -lt 18 ]; then
  die "Node.js 18 or newer required, found $(node -v)"
fi
ok "Node.js $(node -v), npm $(npm -v)"

if [ -d "$MCP_DIR/.git" ]; then
  info "updating $MCP_DIR"
  git -C "$MCP_DIR" pull --ff-only
elif [ -e "$MCP_DIR" ]; then
  die "$MCP_DIR exists but is not a git checkout – move it away or set MCP_DIR"
else
  info "cloning $MCP_REPO_URL to $MCP_DIR"
  mkdir -p "$(dirname "$MCP_DIR")"
  git clone "$MCP_REPO_URL" "$MCP_DIR"
fi

cd "$MCP_DIR"
info "npm install"
npm install --no-audit --no-fund
info "npm run build"
npm run build

[ -f "$MCP_DIR/build/index.js" ] || die "build/index.js not found – check the build output above"
ok "built: $MCP_DIR/build/index.js"

echo
echo "Next: bash $(dirname "$0")/configure-claude.sh"
