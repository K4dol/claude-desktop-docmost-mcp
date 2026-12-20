# How it works

## The chain

```
Claude chat
   │  (chat must be linked to your computer)
   ▼
Claude Desktop app            reads ~/.config/Claude/claude_desktop_config.json
   │  starts on app launch    → "mcpServers" → "docmost"
   ▼
docmost-mcp (Node.js)         stdio transport, logs in with e-mail + password
   │
   ▼
Docmost REST API              https://YOUR_DOCMOST_URL/api
```

Every link has to work. If one is missing, Claude has no Docmost tools.

## Where the server runs

The MCP server is a small Node.js program on **your** computer. The Claude Desktop app starts it when the app starts and stops it when the app quits. It talks to Docmost over HTTPS, so Docmost only has to be reachable from your computer (LAN or VPN). Nothing is exposed to the internet.

## Which chats can use it

The desktop app passes the tools of its local MCP servers on to chats that run **through that app or are linked to that computer**. That includes chats you continue on your phone, as long as they are linked to the computer and the app is running there.

A chat cannot use the tools when:

1. **It is not linked to your computer** – for example a plain chat started on the web or on the phone. It has no way to reach programs on your PC.
2. **The tools were never loaded** – local MCP tools are often listed by name only and loaded on demand. If the prompt does not mention Docmost, Claude may not look for them and wrongly answer that it has no access. Say "in Docmost" in your prompt.
3. **It was opened before the server existed** – start a new chat after restarting the app.
4. **The computer is asleep or the app is closed** – then the server is not running.

A quick check in a new chat: *"Are you connected to my computer? List my Docmost spaces."*

## Server mode

The server can also run as a container next to Docmost; your computer then only runs a small bridge with a token. The chain stays the same, the bridge just sits between the app and the server. See [server-mode.md](server-mode.md).

## Why not a remote MCP connector?

You could add that container as a custom connector in Claude. Then it works without your PC – but the connector has to be reachable **from the internet**, because Claude's servers call it. That means a public URL, authentication in front of it, and your wiki behind it. It also could not upload files from your computer. For a private wiki the local setup or the server mode with a bridge is the safer default.

## Why this server

| Option | Result |
| --- | --- |
| Docmost built-in AI / official MCP | Enterprise edition only |
| `@wisflux/docmost-local-mcp` | did not work on Linux in my test (see [lessons learned](lessons-learned.md)) |
| `MrMartiniMo/docmost-mcp` | works: plain Node, login via environment variables, no extra window – but no file uploads and not maintained since early 2026 |
| `K4dol/docmost-mcp` (fork) | used here: adds uploads, server mode with bridge, keeps files on updates |
