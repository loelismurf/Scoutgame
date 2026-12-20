# Lasttest – 8 bis 12 Spieler auf einem Server

Grundlage: [Entwicklungsplan 10.5](../konzept/09-entwicklungsplan.md) (Lasttest, Meilenstein M6:
«Lasttest mit 12 Spielern stabil?»). Automatisch, ohne Fenster, auf einem Rechner.

## Starten

Im Projektordner (PowerShell):

```powershell
.\tests\network\load_test.ps1
```

Optionen: `-Bots 8` (Anzahl, Standard 12), `-Seconds 120` (Dauer, Standard 60), `-MaxAverageMs 16`
(Grenze für die durchschnittliche Rechenzeit pro Bild auf dem Server).

## Was passiert

- Ein **reiner Server** (`-- --server`, ohne eigene Figur) startet mit `-- --stats` und schreibt alle 5 s eine
  Zeile `STATS:` (Spieler, Bilder pro Sekunde, Rechenzeit pro Bild, Spitze, Speicher) –
  `scripts/debug/server_stats.gd`. Er speichert in `user://test_saves/load_host`, nie in den echten Spielstand.
- **Bots** (`tests/network/load_bot.gd`, `load_bot_runner.gd`) treten nacheinander bei und verhalten sich wie
  Spieler rund um die Lagerwiese: laufen (mit Positionsmeldungen, die der Server auf Plausibilität prüft),
  sammeln, Schnellchat, Emotes, freier Chat (vor dem Einstieg abgelehnt – auch das wird gezählt), in die
  Gruppe einladen und Einladungen annehmen. Jeder Bot hat ein eigenes Testprofil
  (`user://profile_lastbot_<n>.json`).
- Am Ende prüft das Skript: alle Bots fertig, keine Verbindung verloren, der Server hatte alle gleichzeitig,
  der Server blieb flüssig, keine Skriptfehler, Chatnachrichten kommen an. Protokolle liegen in
  `%TEMP%\scoutgame_lasttest\`.

Ein reiner Server nimmt `max_clients + 1` Verbindungen an (`data/balancing/network.tres`, 11 → 12 Bots), damit
eine Instanz mit oder ohne Host-Figur gleich viele Spieler hat.

## Ergebnis

**2026-12-20, 12 Bots, 60 Sekunden, ein Rechner (Windows 11, Godot 4.8): BESTANDEN**

| Messwert | Wert |
|---|---|
| Gleichzeitige Spieler | 12 |
| Rechenzeit pro Bild auf dem Server, alle 12 da (Durchschnitt je 5 s) | bis 4,6 ms (Grenze 16 ms) |
| Einzelspitze danach | 38,9 ms |
| Während die Bots beitreten (Welt und Rucksack werden verschickt) | bis 23,7 ms im Durchschnitt |
| Speicher Server | 194 MB |
| Aktionen der Bots | 264 (203 angenommen, 61 abgelehnt – v. a. freier Chat vor dem Einstieg) |
| Empfangene Chatnachrichten (alle Bots) | 1748 |
| Verbindungsabbrüche, Skriptfehler | 0 |

Auffällig: Das Beitreten ist der teuerste Moment. Treten viele gleichzeitig bei, ruckelt der Server kurz;
im Spiel verteilt sich das. Ein Ansatz für später: Welt-Stand in Teilen schicken.

## Grenzen

- Alle Programme laufen auf demselben Rechner: Die Bots brauchen selbst Rechenzeit, der Server misst also eher
  zu schlecht als zu gut. Netzwerk-Verzögerung und Paketverlust werden nicht nachgestellt.
- Die Bots spielen keine Story, bauen nicht und lagern nicht; der Test misst Bewegung, Sammeln, Chat und
  Gruppen – die häufigsten Anfragen.
- Der Spielspass-Test 2 mit echten Personen ist getrennt ([Ablauf](README.md#spielspass-test-2-ende-block-d-meilenstein-m6)).
