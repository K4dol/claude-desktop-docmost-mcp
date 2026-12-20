# Kurzanleitung auf Deutsch

Mit diesem Repo bekommt Claude Lese- und Schreibzugriff auf dein selbst gehostetes **Docmost**-Wiki, auch mit der kostenlosen Version. Dafür nutzt es den MCP-Server [K4dol/docmost-mcp](https://github.com/K4dol/docmost-mcp) in der **Claude-Desktop-App unter Linux**. Das ist ein Fork von [MrMartiniMo/docmost-mcp](https://github.com/MrMartiniMo/docmost-mcp) mit Datei-Uploads und Server-Modus.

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

## Server-Modus (Docker neben Docmost)

Läuft Docmost in Docker auf einem Heimserver, kann der MCP-Server als Container daneben laufen. Das Docmost-Passwort liegt dann nur auf dem Server, dein PC bekommt nur eine kleine Brücke und einen Token. Einrichtung: [docs/server-mode.md](../server-mode.md), kurz:

```bash
bash scripts/install.sh
bash scripts/configure-claude.sh --bridge   # fragt nach http://DEIN_SERVER:3100/mcp und dem Token
```

## Dateien hochladen

Sag Claude den Pfad, z. B. „Lade ~/Bilder/rack.png auf die Docmost-Seite Server hoch.“ Bilder erscheinen als Bild, andere Dateien als Datei-Karte am Ende der Seite. Bilder, die du direkt in den Chat einfügst, kann Claude nicht hochladen. Speichere sie vorher als Datei.

## Wichtig

- Die Config-Datei **nicht ersetzen**, nur ergänzen. Das Skript macht das mit `jq` und legt vorher eine Sicherung an.
- Im lokalen Modus steht das Passwort im Klartext in der Config. Am besten legst du in Docmost einen eigenen Benutzer für Claude an. Im Server-Modus steht dort nur der Token.
- In Chats „Docmost“ ausdrücklich nennen. Die Werkzeuge werden erst bei Bedarf geladen.
- Der Chat muss mit deinem PC verbunden sein, und der PC muss laufen. Dann geht es auch vom Handy aus.
- Spaces kann der Server nicht anlegen, nur Seiten.
- Bei einem Update schreibt der Server nur die Blöcke, die sich geändert haben. Tabellen, Hinweisboxen, aufklappbare Abschnitte, Formeln, Diagramme, Dateien und Kommentare im Rest der Seite bleiben unverändert.
- Diagramme, Spalten und Erwähnungen erscheinen für Claude als Platzhalter (`data-docmost-node`). Claude kann sie behalten, verschieben oder löschen, aber den Text darin nicht ändern.

## Wenn es nicht geht

Siehe [Troubleshooting](../troubleshooting.md). Der häufigste Fehler ist, dass die App nach der Änderung nicht richtig neu gestartet wurde. Dann steht im Log `~/.config/Claude/logs/main.log` „+0 local-mcp“.
