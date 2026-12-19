# Kurzanleitung auf Deutsch

Mit diesem Repo bekommt Claude Lese- und Schreibzugriff auf dein selbst gehostetes **Docmost**-Wiki, auch mit der kostenlosen Version. Dafür nutzt es den MCP-Server [MrMartiniMo/docmost-mcp](https://github.com/MrMartiniMo/docmost-mcp) in der **Claude-Desktop-App unter Linux**.

## Voraussetzungen

- Docmost läuft und ist von deinem PC aus erreichbar (LAN oder VPN)
- Login mit E-Mail und Passwort ist aktiv
- Claude-Desktop-App
- `node`, `npm`, `git`, `jq`, `curl`
  (Arch/CachyOS: `sudo pacman -S nodejs npm git jq curl`)

## Einrichtung

```bash
git clone https://github.com/K4dol/claude-desktop-docmost-mcp.git
cd claude-desktop-docmost-mcp
bash scripts/install.sh            # MCP-Server nach ~/.local/share/docmost-mcp bauen
bash scripts/configure-claude.sh   # Eintrag in claude_desktop_config.json (mit Sicherung)
```

Dann die App **komplett** neu starten: Tray-Symbol → **Beenden**, mit `pgrep -fa -i claude` prüfen, dass nichts mehr läuft, und neu starten. Nur das Fenster zu schließen reicht nicht.

Zum Prüfen:

```bash
bash scripts/doctor.sh
```

Danach in einem neuen Chat: „Zeig meine Docmost-Spaces.“

Wenn du **fish** verwendest, starte die Skripte mit `bash …`. Bash-Befehle direkt in fish einzufügen, funktioniert nicht.

## Wichtig

- Die Config-Datei **nicht ersetzen**, nur ergänzen. Das Skript macht das mit `jq` und legt vorher eine Sicherung an.
- Das Passwort steht im Klartext in der Config. Am besten legst du in Docmost einen eigenen Benutzer für Claude an.
- In Chats „Docmost“ ausdrücklich nennen. Die Werkzeuge werden erst bei Bedarf geladen.
- Der Chat muss mit deinem PC verbunden sein, und der PC muss laufen. Dann geht es auch vom Handy aus.
- Spaces kann der Server nicht anlegen, nur Seiten. Tabellen besser als Listen schreiben.

## Wenn es nicht geht

Siehe [Troubleshooting](../troubleshooting.md). Der häufigste Fehler ist, dass die App nach der Änderung nicht richtig neu gestartet wurde. Dann steht im Log `~/.config/Claude/logs/main.log` „+0 local-mcp“.
