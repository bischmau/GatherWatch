# HunterWatch

HunterWatch ist ein eigenständiges Jäger-Addon für World of Warcraft: Forever. Zielclient ist Forever 1.60.1 mit TOC-Interface `16001`. Einstellungen, Chatmeldungen und die mitgelieferte Dokumentation sind auf Englisch.

## Code und Kompatibilität

- `HunterWatch/HunterWatch.lua` enthält die Addon-Logik, Ereignisse und Erinnerungen. `HunterWatch/Options.lua` enthält das Einstellungsmenü. Die Ladereihenfolge steht in `HunterWatch/HunterWatch.toc`.
- Verwende Lua und WoW-APIs, die der Zielclient unterstützt. Prüfe bei Änderungen an Zaubern, Tracking oder klickbaren Warnungen die Kampfrestriktionen und behalte die vorhandenen Schutzprüfungen bei.
- `HunterWatchDB` wird pro Charakter gespeichert. Bestehende Einstellungen müssen beim Aktualisieren erhalten bleiben. Ergänze fehlende Werte über die vorhandenen Defaults und migriere alte Werte, wenn sich ihre Bedeutung oder Struktur ändert.
- Halte `HunterWatch/README.txt` bei Änderungen an Befehlen, Einstellungen oder Standardwerten aktuell. Passe `README.md` an, wenn sich die Funktionsübersicht oder Installation ändert. Bei einem Versionswechsel müssen TOC und Versionsangabe in `HunterWatch/README.txt` übereinstimmen.

## Testen und Installieren

- Prüfe geänderte Lua-Dateien mit einem kompatiblen Lua-Syntaxprüfer, sofern verfügbar. Für WoW-API, Ereignisse und Kampfverhalten ist ein Test im Forever-Client erforderlich.
- Öffne nach einem Update mit `/reload` das Einstellungsmenü über `/hw` und prüfe den betroffenen Ablauf. `/hw check` zeigt den aktuellen Status. Verwende für Tests gezielter Funktionen die in `HunterWatch/README.txt` beschriebenen Befehle. Gib an, welche Ingame-Prüfungen noch ausstehen.
- Entwickle in der Git-Arbeitskopie. Der lokale Testclient lädt das Addon aus `D:\Games\WOW\World of Warcraft\_forever_\Interface\AddOns\HunterWatch`. Vergleiche bei Abweichungen die Dateien beider Kopien, bevor du eine Testversion installierst. Für eine Installation werden die Dateien aus dem Repository-Unterordner `HunterWatch/` verwendet.
