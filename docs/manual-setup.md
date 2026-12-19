# Manual setup

The scripts in `scripts/` do exactly these steps. Use this page if you want to understand or adapt them.

Replace the placeholders:

| Placeholder | Example |
| --- | --- |
| `YOUR_DOCMOST_URL` | `docs.example.com` |
| `YOUR_USER` | your Linux user name (`whoami`) |
| `YOUR_EMAIL` / `YOUR_PASSWORD` | login of the Docmost user Claude should use |

## 1. Build the MCP server

```bash
git clone https://github.com/MrMartiniMo/docmost-mcp.git ~/.local/share/docmost-mcp
cd ~/.local/share/docmost-mcp
npm install
npm run build
ls build/index.js
```

`build/index.js` must exist.

## 2. Test it

```bash
env DOCMOST_API_URL=https://YOUR_DOCMOST_URL/api \
    DOCMOST_EMAIL='YOUR_EMAIL' \
    DOCMOST_PASSWORD='YOUR_PASSWORD' \
    node ~/.local/share/docmost-mcp/build/index.js
```

It should start and wait without errors (it talks over stdin/stdout). Stop it with `Ctrl+C`.

## 3. Add it to Claude Desktop

Config file:

| OS | Path |
| --- | --- |
| Linux | `~/.config/Claude/claude_desktop_config.json` |
| macOS | `~/Library/Application Support/Claude/claude_desktop_config.json` |
| Windows | `%APPDATA%\Claude\claude_desktop_config.json` |

The file usually contains other app settings. **Do not overwrite it.** Merge the entry with `jq`:

```bash
CFG=~/.config/Claude/claude_desktop_config.json
cp "$CFG" "$CFG.bak"
jq --arg url  'https://YOUR_DOCMOST_URL/api' \
   --arg mail 'YOUR_EMAIL' \
   --arg pw   'YOUR_PASSWORD' \
   --arg node "$(command -v node)" \
   --arg idx  "$HOME/.local/share/docmost-mcp/build/index.js" \
   '.mcpServers.docmost = {command:$node, args:[$idx],
     env:{DOCMOST_API_URL:$url, DOCMOST_EMAIL:$mail, DOCMOST_PASSWORD:$pw}}' \
   "$CFG.bak" > "$CFG"
chmod 600 "$CFG"
jq '.mcpServers.docmost | {command, args, url: .env.DOCMOST_API_URL}' "$CFG"
```

Tips:

- Use **absolute paths** for `command` and `args`. Desktop apps often do not see the `PATH` of your shell.
- In bash and zsh, a command that starts with a space is not saved in the history if `HISTCONTROL=ignorespace` (bash) or `setopt HIST_IGNORE_SPACE` (zsh) is set. fish never saves such commands. That keeps the password out of your history.

## 4. Restart the app

Closing the window is **not** enough.

1. Tray icon → **Quit**
2. `pgrep -fa -i claude` – no Claude Desktop process should be left
3. Start the app again

## 5. Check

```bash
grep -E "LocalMcpServerManager|localMcpBridge|docmost" ~/.config/Claude/logs/main.log | tail -n 10
```

You should see the server, not `0 servers` / `+0 local-mcp`. Then ask Claude in a new chat to list your Docmost spaces.

## Update the server

```bash
cd ~/.local/share/docmost-mcp
git pull
npm install
npm run build
```

Restart Claude Desktop afterwards.
