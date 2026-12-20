# Server mode: run the MCP server next to Docmost

In the default setup the MCP server runs on your computer and holds your Docmost password. In server mode it runs **once, as a Docker container next to Docmost** – for example on a home server, a Proxmox VM or a NAS. Your computers only get a small **bridge** and a token.

```
Claude Desktop / Claude Code (your computer)
   │  starts
   ▼
bridge (Node.js, stdio)      only knows the server URL + token
   │  reads local files for uploads
   ▼  HTTP, token
docmost-mcp container        holds the Docmost login
   │  Docker network
   ▼
Docmost
```

## When is this worth it?

- Several computers (or Claude Desktop + Claude Code) use the same wiki: one server, one place for the password.
- Your Docmost password should not sit in plain text on your laptop.
- Docmost already runs in Docker on a server that is always on.

The local setup is simpler if you only have one computer.

## Why the bridge?

The server cannot see files on your computer. Without the bridge the AI would have to send a file as Base64 text through the chat – every character written out by the AI. That works for tiny generated files, but a 1 MB photo takes ages or fails. The bridge reads the file itself and sends it straight to the server, up to Docmost's upload limit.

It also replaces the [mcp-remote](https://www.npmjs.com/package/mcp-remote) helper that Claude Desktop would otherwise need to talk to an HTTP server.

## 1. On the Docker host

Requirements: Docker with Compose v2, Docmost running in Docker on the same host.

```bash
mkdir -p /opt/docmost-mcp && cd /opt/docmost-mcp
curl -fsSLO https://raw.githubusercontent.com/K4dol/claude-desktop-docmost-mcp/main/server/docker-compose.yml
curl -fsSL  https://raw.githubusercontent.com/K4dol/claude-desktop-docmost-mcp/main/server/.env.example -o .env
chmod 600 .env
```

Find the values for `.env`:

```bash
docker ps --format '{{.Names}}\t{{.Image}}' | grep docmost      # name of the Docmost container
docker inspect YOUR_DOCMOST_CONTAINER --format '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}'   # -> DOCMOST_NETWORK
docker inspect YOUR_DOCMOST_CONTAINER --format '{{index .Config.Labels "com.docker.compose.service"}}'        # -> service name in DOCMOST_API_URL
openssl rand -hex 32                                             # -> MCP_AUTH_TOKEN
```

Edit `.env`, then start it:

```bash
docker compose up -d --build
docker ps --filter name=docmost-mcp        # Status: healthy
curl http://localhost:3100/health          # {"status":"ok"}
```

Docmost itself is not changed. The container only joins Docmost's network. If Docmost is managed by Portainer, this stack shows up there as "limited" – that is fine.

## 2. On each computer

```bash
git clone https://github.com/K4dol/claude-desktop-docmost-mcp.git
cd claude-desktop-docmost-mcp
bash scripts/install.sh                     # builds the server package incl. the bridge
bash scripts/configure-claude.sh --bridge   # asks for http://YOUR_SERVER:3100/mcp and the token
```

Quit Claude Desktop via the tray icon, start it again, then run `bash scripts/doctor.sh`.

**Claude Code** uses the same bridge:

```bash
claude mcp add docmost -s user \
  -e MCP_REMOTE_URL=http://YOUR_SERVER:3100/mcp -e MCP_AUTH_TOKEN=YOUR_TOKEN \
  -- node ~/.local/share/docmost-mcp/build/bridge.js
```

Try it in a new chat: *"Upload ~/Pictures/test.png to the Docmost page 'Test'."*

## Updates

- Server: `cd /opt/docmost-mcp && docker compose build --pull && docker compose up -d`
- Computers: `bash scripts/install.sh` (pulls and rebuilds)

## Security

- The token gives the same access as the Docmost user behind it. Treat it like a password; use a dedicated Docmost user with access only to the spaces the AI needs.
- Keep port 3100 inside your LAN or VPN. Do not forward it to the internet: there is no HTTPS and no login page, only the token.
- `.env` on the server and `claude_desktop_config.json` on your computer should be readable only by you (`chmod 600`).

## Limits

- Images pasted into a chat cannot be uploaded – the AI only sees them. Save the image as a file and give the AI its path.
- Elements without a Markdown form (diagrams, columns, mentions, …) appear as placeholders: they can be kept, moved or deleted, but their inner text cannot be edited. See the [server README](https://github.com/K4dol/docmost-mcp#known-limitations).

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `doctor.sh`: health not reachable | container running? `docker ps`; firewall on the host? port 3100 open in the LAN? |
| `doctor.sh`: token rejected | the token in `claude_desktop_config.json` differs from `MCP_AUTH_TOKEN` in the server's `.env` |
| tools answer "Docmost login failed" | check `DOCMOST_EMAIL` / `DOCMOST_PASSWORD` in `.env`, then `docker compose up -d`; see `docker logs docmost-mcp` |
| `network ... not found` on `docker compose up` | `DOCMOST_NETWORK` is wrong – see the `docker inspect` command above |
| upload says "File too large" | Docmost's `FILE_UPLOAD_SIZE_LIMIT` (default 50mb), or a reverse proxy limit in front of Docmost |
