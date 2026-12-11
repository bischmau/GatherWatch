# HunterWatch

HunterWatch ist ein eigenständiges Jäger-Addon für World of Warcraft: Forever. Einstellungen, Chatmeldungen und Dokumentation sind auf Englisch.

Der auslieferbare Addon-Ordner ist `HunterWatch/`. Die Projektübersicht steht in `README.md`, die Bedienungsanleitung in `HunterWatch/README.txt`.

## Arbeitskopie

- Entwickle im separaten Git-Checkout. Behandle `D:\Games\WOW\World of Warcraft\_forever_\Interface\AddOns\HunterWatch` als schreibgeschützt.
- Installiere Änderungen nur auf ausdrücklichen Auftrag. Vergleiche bei Abweichungen zuvor Arbeitskopie und Spielinstallation.
- Verwende zur Installation ausschließlich den Repository-Unterordner `HunterWatch/`.
- Führe bei einem beauftragten Update der Spielinstallation `.\Update-HunterWatch.ps1` aus dem Repository-Stamm aus.

## Versionierung

- Erhöhe die Patch-Version einmal pro abgeschlossener funktionaler Änderung oder zusammengehörigem Änderungspaket, einschließlich Bugfixes und Performance-Optimierungen.
- Andere Versionsänderungen nur auf ausdrücklichen Auftrag.
- Keine Versionserhöhung bei reinen Analysen, Dokumentationsänderungen oder Refactorings ohne funktionale Auswirkungen.
- Halte Versionsangaben in TOC und Dokumentation konsistent.
- Erstelle Tags und GitHub-Releases nur auf ausdrücklichen Auftrag.

## Code und Kompatibilität

- `HunterWatch/HunterWatch.lua`: Addon-Logik, Ereignisse und Erinnerungen.
- `HunterWatch/Options.lua`: Einstellungsmenü.
- `HunterWatch/HunterWatch.toc`: Ladereihenfolge. Stelle sicher, dass Abhängigkeiten vor dem ersten Zugriff geladen werden.
- Verwende ausschließlich vom Zielclient unterstützte Lua- und WoW-APIs.
- Berücksichtige bei Zaubern, Tracking und klickbaren Warnungen die Kampfrestriktionen. Erhalte bestehende Schutzprüfungen.

## Dokumentation und Projektwissen

- Aktualisiere `HunterWatch/README.txt` bei Änderungen an Befehlen, Einstellungen oder Standardwerten.
- Aktualisiere `README.md` bei Änderungen der Funktionsübersicht oder Installation.
- Verwende das Open Knowledge Format (OKF) unter `knowledge/` mit `index.md` als Einstiegspunkt.
- Dokumentiere relevantes, nicht unmittelbar aus dem Code ersichtliches Wissen, insbesondere Designentscheidungen, Berechnungsregeln und technische Einschränkungen.
- Halte Wissensdateien kompakt, thematisch getrennt, redundanzfrei und aktuell.
- Lies Wissensdateien nur bei konkretem Bedarf. Aktualisiere sie nur bei tatsächlichen Wissensänderungen.

## Performance

- Vermeide blockierende Operationen sowie unnötige Berechnungen, Tabellenallokationen, API-Abfragen und UI-Aktualisierungen.
- Berücksichtige große Datenbestände, lange Spielsitzungen und häufig ausgelöste Ereignisse.
- Stelle eine zuverlässige Cache-Invalidierung sicher.
- Prüfe bei Ziel- und Spielzustandswechseln, ob Timer abgebrochen oder neu gestartet werden müssen.
- Optimiere nur bei nachvollziehbarem Nutzen.

## Datenintegrität

- Erhalte bestehende Nutzerdaten und Einstellungen.
- `HunterWatchDB` wird pro Charakter gespeichert. Ergänze fehlende Werte über bestehende Defaults und migriere alte Werte bei Änderungen ihrer Bedeutung oder Struktur.

## Prüfung

- Prüfe Änderungen mit `git diff --check`.
- Prüfe geänderte Lua-Dateien mit einem kompatiblen Lua-Parser, falls verfügbar.
- Prüfe Laufzeitänderungen nach ausdrücklich beauftragter Testinstallation mit `/reload` im betroffenen Spielablauf.
- Nenne ausstehende WoW-Laufzeitprüfungen.

## Code-Reviews

- Unterscheide bestätigte Fehler, potenzielle Risiken, bewusste Designentscheidungen und Verbesserungsvorschläge.
- Bewerte Auffälligkeiten anhand ihrer tatsächlichen Auswirkungen im Forever-Client.
- Nimm bei reinen Prüfaufträgen keine Codeänderungen vor.

## Repository

- GitHub: https://github.com/bischmau/HunterWatch
- Verwende den lokalen Git-Checkout als primäre Arbeitsgrundlage.
- Greife nur bei Bedarf auf das Remote-Repository zu.
- Pushe keine sensiblen oder privaten Daten.
- Führe Pulls, Commits und Pushes nur auf ausdrücklichen Auftrag durch.