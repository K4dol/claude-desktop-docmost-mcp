# Docmost + Claude Desktop on Linux (via MCP)

Give Claude read and write access to your **self-hosted [Docmost](https://docmost.com) wiki** – without the Docmost Enterprise license.

The built-in AI features and the official MCP server of Docmost are part of the Enterprise edition. This repo shows how to connect the **free, self-hosted edition** to the **Claude Desktop app on Linux** with the community MCP server [docmost-mcp](https://github.com/K4dol/docmost-mcp), and ships small scripts that do the setup, the config merge and the troubleshooting for you.

After the setup Claude can list spaces, search, read, create, update and move pages in your wiki, and **put files and screenshots from your computer on a page** – also from the Claude mobile app, as long as the chat is linked to your computer.

Two ways to run it:

| | Local mode | Server mode |
| --- | --- | --- |
| MCP server runs | on your computer, started by Claude Desktop | once, as a Docker container next to Docmost |
| Docmost password | in `claude_desktop_config.json` on every computer | only on the server |
| On your computer | the server | a small bridge + a token |
| Good for | one computer, quick start | a home server, several computers / Claude Code |
| Guide | [Quick start](#quick-start) below | [docs/server-mode.md](docs/server-mode.md) |

> The MCP server is [K4dol/docmost-mcp](https://github.com/K4dol/docmost-mcp), a fork of [MrMartiniMo/docmost-mcp](https://github.com/MrMartiniMo/docmost-mcp) that adds file uploads, the server mode and fixes. Credit for the original server goes to its author.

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

In local mode the MCP server runs **on your computer**, started by the Claude Desktop app. In [server mode](docs/server-mode.md) it runs next to Docmost and your computer only runs a bridge. Either way nothing has to be exposed to the internet. More details, including why a chat sometimes "can't see" the tools: [docs/how-it-works.md](docs/how-it-works.md).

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

Running Docmost in Docker on a home server? Use [server mode](docs/server-mode.md) instead: the same `install.sh`, then `configure-claude.sh --bridge`.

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
- **Files and screenshots**: give Claude the path, e.g. *"Upload ~/Pictures/rack.png to the Docmost page 'Server'."* Images appear as images, other files as file cards at the end of the page. Images pasted into the chat cannot be uploaded – save them as a file first.
- **Updates**: ask Claude to read the page first and send the full content back with its changes. Only the blocks that changed are written; tables, callouts, toggles, math, diagrams, files and comments on the rest of the page stay as they are. Elements shown as `data-docmost-node` placeholders (diagrams, columns, mentions, …) can be kept, moved or deleted, but their inner text cannot be edited.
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
| upload takes forever | Claude sends the file through the chat instead of by path | give Claude the file path; in server mode use the bridge (`configure-claude.sh --bridge`) |
| server mode: "token rejected" | token differs from the server's `.env` | see [docs/server-mode.md](docs/server-mode.md#troubleshooting) |

Full list: [docs/troubleshooting.md](docs/troubleshooting.md). What did **not** work and why: [docs/lessons-learned.md](docs/lessons-learned.md).

## Uninstall

```bash
bash scripts/uninstall.sh            # removes the "docmost" entry from the config (with backup)
bash scripts/uninstall.sh --purge    # also deletes ~/.local/share/docmost-mcp
```

## Security

- In local mode your Docmost password is stored in plain text in `claude_desktop_config.json`. The script sets the file to `chmod 600`. Prefer a dedicated user with access to the spaces Claude needs. In server mode only a token is stored there; the password stays on the server.
- Never commit your `claude_desktop_config.json`.
- In local mode the server is reachable only through the Claude Desktop app on your machine. In server mode keep its port inside your LAN or VPN.

## Documentation

- [How it works](docs/how-it-works.md)
- [Server mode (Docker + bridge)](docs/server-mode.md)
- [Manual setup](docs/manual-setup.md)
- [Troubleshooting](docs/troubleshooting.md)
- [Lessons learned](docs/lessons-learned.md)
- [Kurzanleitung auf Deutsch](docs/de/ANLEITUNG.md)

## Credits

- [MrMartiniMo/docmost-mcp](https://github.com/MrMartiniMo/docmost-mcp) – the original MCP server by Moritz Krause
- [K4dol/docmost-mcp](https://github.com/K4dol/docmost-mcp) – the fork used here (uploads, server mode, fixes)
- [Docmost](https://github.com/docmost/docmost) – open-source wiki

## License

[MIT](LICENSE)
