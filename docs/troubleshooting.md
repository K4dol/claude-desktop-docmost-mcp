# Troubleshooting

Start with:

```bash
bash scripts/doctor.sh
```

## Logs

| File | What it tells you |
| --- | --- |
| `~/.config/Claude/logs/main.log` | app log; search for `LocalMcpServerManager`, `localMcpBridge`, `docmost` |
| `~/.config/Claude/logs/mcp.log` | general MCP log (may stay empty on some versions) |
| `~/.config/Claude/logs/mcp-server-docmost.log` | output of the server, if the app writes it |

## The server does not show up

**`main.log` shows `no stdio servers connected` / `+0 local-mcp` and `docmost` appears nowhere**

The app did not load your config entry. Almost always the app was not restarted after the config was changed. Check the timestamps: the last start in `main.log` must be *after* you edited the config.

```bash
grep -E "onQuitCleanup|LocalMcpServerManager" ~/.config/Claude/logs/main.log | tail
stat -c '%y' ~/.config/Claude/claude_desktop_config.json
```

Quit via the tray icon, make sure no process is left (`pgrep -fa -i claude`), start again.

**The config is not valid JSON**

```bash
jq . ~/.config/Claude/claude_desktop_config.json > /dev/null && echo valid
```

Restore the backup (`claude_desktop_config.json.bak`) if needed.

**"Settings → Developer" is missing**

On some versions you have to enable developer mode first (Help → Troubleshooting → Enable Developer Mode). The server works without this page – the logs are the reliable check.

## The server starts but fails

**Login errors / 401**

- Check `DOCMOST_API_URL`: it must end with `/api` and use the URL you open in the browser.
- E-mail/password login must be enabled for that user (not SSO only).
- Test the login outside Claude with step 2 of [manual setup](manual-setup.md).

**TLS errors**

Node does not trust self-signed certificates. Use the hostname with a valid certificate (e.g. behind your reverse proxy), not `https://<IP>:<port>`.

**Docmost not reachable**

The server runs on your computer. If you are away from home, your computer – not your phone – needs to reach Docmost (LAN or VPN on the computer).

## Build problems

**`tsc: command not found`**

`npm install` did not complete, so TypeScript is missing. Run `npm install` again, then `npm run build`.

**`npm error code EALLOWSCRIPTS … --allow-scripts is not allowed in project-scoped installs`**

`--allow-scripts` only works for global installs. Run plain `npm install` in the project folder.

**`install scripts blocked because they are not covered by allowScripts`**

Newer npm versions block install scripts by default. For a package that really needs its postinstall script, allow it explicitly, for example for a global install:

```bash
npm install -g --allow-scripts=PACKAGE_NAME PACKAGE_NAME
```

`MrMartiniMo/docmost-mcp` builds with plain `npm install` + `npm run build`.

## Shell problems

**fish: `command substitutions not allowed in command position`**

You pasted bash syntax into fish. Run the scripts with `bash scripts/…`, or use fish syntax (`begin; …; end | …` instead of `( … ) | …`).

## Claude says it has no Docmost access

- The chat must be linked to the computer where Claude Desktop runs.
- Mention Docmost explicitly in your prompt.
- Start a new chat after restarting the app.
- The computer must be awake and the app open.

See [how it works](how-it-works.md).
