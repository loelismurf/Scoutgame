# Projektregeln für KI-Assistenten

Projekt: «Scoutgame – Abenteuer im Tannental» (Arbeitstitel), kooperatives Open-World-Spiel mit
Pfadi-Thematik, Zielgruppe ab 12 Jahren. Engine Godot 4.x, Sprache GDScript.
Konzept: `documentation/konzept/` (Einstieg: `00-kurzfassung.md`), Entscheidungen:
`documentation/architecture/entscheidungen.md`.

## Fortschritt
- Arbeitsliste: `entwicklung.md` (Checkliste nach Blöcken A–E). Zu Beginn einer Sitzung den Punkt
  «Nächster offener Punkt» lesen; nach jedem erledigten Schritt dort abhaken, «Nächster offener Punkt»
  nachführen und eine Zeile im Protokoll ergänzen.

## Sprache
- Dokumentation und Code-Kommentare auf Deutsch, **Schweizer Rechtschreibung** (ss statt ß).
- Code-Bezeichner (Variablen, Funktionen, Dateinamen) auf Englisch, GDScript-Stilrichtlinie, statische Typen.
- Nur Godot-4-Syntax verwenden (keine Godot-3-Ausdrücke wie `yield`, `export var`, `onready var`).

## Arbeitsweise (Vibe Coding, aber verständlich)
- Der Entwickler will den Code verstehen und selbst weiterentwickeln können. Code ist für Menschen geschrieben.
- Kleine Schritte: eine Funktion → Test → Commit → kurze Erklärung, wie sie funktioniert und welche Werte
  in `data/` veränderbar sind.
- Vor grösseren Änderungen: bestehende Struktur analysieren, betroffene Dateien nennen, Plan kurz erklären.
- Nur notwendige Dateien ändern, keine Neuimplementierung funktionierender Systeme.
- Keine Spielwerte im Code: Balancing, Preise, Kosten gehören nach `data/`.
- Keine neuen Plugins oder externen Dienste ohne Rückfrage; Lizenzen in `THIRD_PARTY_LICENSES.md` eintragen.
- Dokumentation im selben Schritt wie den Code aktualisieren; wichtige Entscheidungen ins Entscheidungslog.

## Feste Designregeln
- Kein Pay-to-win, kein Login-Zwang, keine Streaks, kein Verfall bei Abwesenheit.
- Server-autoritativ für Inventar, Quests, Wirtschaft, Bauen, Abteilungen, Chat. Solo = lokaler Server.
- Chat: alle Nachrichten über den Server mit Wort- und Datenfilter; kein Welt-Chat; keine persönlichen
  oder realen Daten.
- eCamp: nur der Spielserver spricht mit dem eCamp-Fork (Adapter in `scripts/guilds/camp/`);
  keinen eCamp-Code (AGPL) ins Spiel kopieren.
- Keine offiziellen Logos oder Markenzeichen von PBS, WOSM, WAGGGS. Ausnahme: die Abzeichen der Wolf- und Pfadistufe (Erlaubnis vorhanden, E-091).
