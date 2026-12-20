# Lessons learned

What I tried on CachyOS (Arch-based, KDE Plasma, Claude Desktop for Linux) before the setup in this repo worked. Maybe it saves you an hour.

## 1. Docmost's own AI and MCP server

Both are part of the Enterprise edition. With the free self-hosted edition you need a community MCP server.

## 2. `@wisflux/docmost-local-mcp` – dropped

A promising package built for self-hosted instances without an Enterprise license. It is a thin npm wrapper that downloads a Rust binary in a `postinstall` script, and it signs in through its own login window.

What went wrong:

1. **`binary not found`** with `npx` – the binary was never downloaded.
2. Cause: newer npm versions **block install scripts** unless they are allowed:
   `install scripts blocked because they are not covered by allowScripts`.
   Installing globally with `--allow-scripts=@wisflux/docmost-local-mcp` fixed the download.
3. **The login window crashed** immediately (`The Docmost sign-in window exited unexpectedly (code 101)`), both from the app and from the terminal. WebKitGTK was installed. There is no CLI login, so there was no way around the window.

Result: removed again (`npm uninstall -g …`, `rm -rf ~/.npm/_npx`).

## 3. `MrMartiniMo/docmost-mcp` – works

Plain Node/TypeScript, login with e-mail and password from environment variables, no window. Not published on npm, so it is cloned and built from the repository.

## 4. Things that cost time

| Pitfall | Lesson |
| --- | --- |
| Replacing `claude_desktop_config.json` | It holds other app settings. Merge with `jq`, keep a backup. |
| Closing the window instead of quitting | The app keeps running in the tray and never reloads the config. Quit via tray, check `pgrep`. |
| `npx` / `node` not found by the app | Use absolute paths (`/usr/bin/node`, full path to `build/index.js`). |
| fish shell | Bash snippets with `( … ) \| …` fail. Use `bash script.sh`. |
| `--allow-scripts` in a project folder | Only allowed for global installs. |
| A new chat "has no access" | It was not linked to the computer, or Docmost was not mentioned. |
| `main.log` | The fastest check: `+0 local-mcp` means the config was not loaded. |

## 5. Uploading files through the chat is too slow

The first server mode used [mcp-remote](https://www.npmjs.com/package/mcp-remote) and let the AI send files as Base64. An upload of a normal photo "took forever": the AI has to write out every character (about 1.3 million for 1 MB), and for images pasted into the chat it does not even have the file bytes. The fix is the bridge: it runs on the computer, reads the file from disk and sends it to the server directly. Images pasted into a chat still cannot be uploaded by any MCP server.

