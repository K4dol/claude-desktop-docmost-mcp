# Docmost + Claude Desktop on Linux (via MCP)

Give Claude read and write access to your **self-hosted [Docmost](https://docmost.com) wiki** – without the Docmost Enterprise license.

The built-in AI features and the official MCP server of Docmost are part of the Enterprise edition. This repo shows how to connect the **free, self-hosted edition** to the **Claude Desktop app on Linux** with the community MCP server [MrMartiniMo/docmost-mcp](https://github.com/MrMartiniMo/docmost-mcp), and ships small scripts that do the setup, the config merge and the troubleshooting for you.

After the setup Claude can list spaces, search, read, create, update and move pages in your wiki – also from the Claude mobile app, as long as the chat is linked to your computer.

> This is a setup guide and helper scripts, not a fork. All credit for the MCP server goes to its author.

## Who is this for?

- You run Docmost yourself (Docker, Portainer, …) and use the free edition.
- You use the Claude Desktop app on Linux (it works the same way on macOS/Windows, only the paths differ).
- You want Claude to keep your project notes up to date instead of copying text by hand.

## How it works

```
Claude chat  ──▶  Claude Desktop app  ──▶  docmost-mcp (Node, local)  ──▶  Docmost REST API
                  (starts the server       (logs in with e-mail +        https://YOUR_DOCMOST_URL/api
                   from its config)         password, stdio transport)
```

The MCP server runs **locally on your computer**, started by the Claude Desktop app. Nothing has to be exposed to the internet. More details, including why a chat sometimes "can't see" the tools: [docs/how-it-works.md](docs/how-it-works.md).

## Requirements

| What | Notes |
| --- | --- |
| Docmost | self-hosted, reachable from your computer (LAN or VPN), e-mail/password login enabled |
| Claude Desktop | with local MCP servers (Settings → Developer) |
| Node.js + npm | Node 18 or newer (`node -v`) |
| git, jq, curl | used by the scripts |

On Arch-based distros: `sudo pacman -S nodejs npm git jq curl`
On Debian/Ubuntu: `sudo apt install nodejs npm git jq curl`

## Quick start

```bash
git clone https://github.com/K4dol/claude-desktop-docmost-mcp.git
cd claude-desktop-docmost-mcp

# 1. clone and build the MCP server to ~/.local/share/docmost-mcp
bash scripts/install.sh

# 2. add it to claude_desktop_config.json (backup is made, other settings stay untouched)
bash scripts/configure-claude.sh

# 3. quit Claude Desktop completely (tray icon → Quit) and start it again

# 4. check everything
bash scripts/doctor.sh
```

Then open a new chat and ask: *"List my Docmost spaces."*

Using the **fish** shell? Run the scripts with `bash` as shown above – do not paste bash syntax into fish.

## Manual setup

If you prefer to do it yourself, see [docs/manual-setup.md](docs/manual-setup.md). The config entry looks like this ([full example](examples/claude_desktop_config.example.json)):

```json
"mcpServers": {
  "docmost": {
    "command": "/usr/bin/node",
    "args": ["/home/YOUR_USER/.local/share/docmost-mcp/build/index.js"],
    "env": {
      "DOCMOST_API_URL": "https://YOUR_DOCMOST_URL/api",
      "DOCMOST_EMAIL": "YOUR_EMAIL",
      "DOCMOST_PASSWORD": "YOUR_PASSWORD"
    }
  }
}
```

**Do not replace** your existing `claude_desktop_config.json` – it contains other app settings. Merge the entry (the script does this with `jq`).

## Tips for working with Claude in Docmost

- **Mention Docmost in your prompt** ("…in Docmost, space *Projects*…"). Local MCP tools are loaded on demand; a vague prompt may not trigger them.
- **Use a dedicated Docmost user** for Claude (e.g. "Claude"). You see in the page history which edits came from the AI, and you can limit its spaces.
- **Updates replace the whole page.** Ask Claude to read the page first and send the full content back.
- **Tables** may not survive an update with the current server version – lists are safer.
- **Spaces** cannot be created through this server; create them in the Docmost UI.

## Troubleshooting

Run `bash scripts/doctor.sh` first. The most common problems:

| Symptom | Cause | Fix |
| --- | --- | --- |
| Server not listed, `mcp.log` empty | app was not restarted after editing the config | quit via tray icon, check `pgrep -fa -i claude`, start again |
| `main.log` says `+0 local-mcp` | same as above | same as above |
| `tsc: command not found` on build | `npm install` failed or was skipped | run `npm install` again, then `npm run build` |
| `--allow-scripts is not allowed in project-scoped installs` | npm option only works for global installs | run plain `npm install` |
| tools work in one chat, not in another | chat not linked to your computer, or Docmost not mentioned | see [docs/how-it-works.md](docs/how-it-works.md) |

Full list: [docs/troubleshooting.md](docs/troubleshooting.md). What did **not** work and why: [docs/lessons-learned.md](docs/lessons-learned.md).

## Uninstall

```bash
bash scripts/uninstall.sh            # removes the "docmost" entry from the config (with backup)
bash scripts/uninstall.sh --purge    # also deletes ~/.local/share/docmost-mcp
```

## Security

- Your Docmost password is stored in plain text in `claude_desktop_config.json`. The script sets the file to `chmod 600`. Prefer a dedicated user with access to the spaces Claude needs.
- Never commit your `claude_desktop_config.json`.
- The server talks to Docmost only; it is reachable only through the Claude Desktop app on your machine.

## Documentation

- [How it works](docs/how-it-works.md)
- [Manual setup](docs/manual-setup.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Lessons learned](docs/lessons-learned.md)
- [Kurzanleitung auf Deutsch](docs/de/ANLEITUNG.md)

## Credits

- [MrMartiniMo/docmost-mcp](https://github.com/MrMartiniMo/docmost-mcp) – the MCP server
- [Docmost](https://github.com/docmost/docmost) – open-source wiki

## License

[MIT](LICENSE)
