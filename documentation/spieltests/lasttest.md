# Lasttest – 8 bis 12 Spieler auf einem Server

Grundlage: [Entwicklungsplan 10.5](../konzept/09-entwicklungsplan.md) (Lasttest, Meilenstein M6:
«Lasttest mit 12 Spielern stabil?»). Automatisch, ohne Fenster, auf einem Rechner.

## Starten

Im Projektordner (PowerShell):

```powershell
.\tests\network\load_test.ps1
```

Optionen: `-Bots 8` (Anzahl, Standard 12), `-Seconds 120` (Dauer, Standard 60), `-MaxAverageMs 16`
(Grenze für die durchschnittliche Rechenzeit pro Bild auf dem Server), `-ServerExe builds\server\ScoutgameServer.console.exe`
(gegen die [Server-exe](../multiplayer/dauerbetrieb.md#server-exe) statt gegen das Projekt), `-Container <Name> -Port <Port>` (gegen einen laufenden
[Server in Docker](../multiplayer/nas.md); nur mit einem Testordner, die Bots hinterlassen Konten).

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

12 Bots, ein Rechner (Windows 11, Godot 4.8), Bots und Server gleichzeitig darauf. Grenze: 16 ms, wenn alle da sind.

| Datum | Beitreten bis | Alle da, bis | Speicher | «Server flüssig» |
|---|---|---|---|---|
| 2026-12-20 | 23,7 ms | 4,6 ms | 194 MB | ja |
| 2026-12-26 (viel grössere Welt) | 134 ms | 116 ms, später 9 bis 13 ms | 1256 MB | nein |
| 2026-12-27 (neuer Weltlader, E-101) | 123 ms | 61 ms, später 9 bis 12 ms | 1235 MB | nein |
| **2026-12-30, reiner Server ohne Grafik (E-168)** | **14 ms** | **7,5 ms** | **476 MB** | **ja** |
| **2026-12-30, Server-exe** | **11,5 ms** | **8,6 ms** | **335 MB im Ganzen** | **ja** |
| **2026-12-31, Linux-Server in Docker** | **12,5 ms** | **5,5 ms** | **255 MB im Ganzen** | **ja** |
| 2026-12-30, dasselbe, Spielstand auf einem Windows-Ordner | 64 ms | 20 ms | 256 MB im Ganzen | nein |

- Die 335 MB sind der ganze Arbeitsspeicher des Programms, die Zahlen darüber nur der Teil, den Godot selbst zählt. In einer exe zählt Godot nicht mit.
- **Ohne die Bots daneben** braucht der Server mit 12 laufenden Personen 2 bis 4 ms, ohne Personen unter 1,5 ms. Der Rest kommt vom ausgelasteten Computer.
- Seit E-168 rechnet der Server 30-mal pro Sekunde statt 60-mal (nur in der letzten Zeile). Er hätte also bis 33 ms Zeit.
- `rechenzeit_ms` ist streng: Godot meldet unter `TIME_PROCESS` das **langsamste** Bild der letzten Sekunde. Geprüft werden also Ruckler, nicht die mittlere Last.

## Grenzen

- Alle Programme laufen auf demselben Rechner: Die Bots brauchen selbst Rechenzeit, der Server misst also eher
  zu schlecht als zu gut. Netzwerk-Verzögerung und Paketverlust werden nicht nachgestellt.
- Die Bots spielen keine Story, bauen nicht und lagern nicht; der Test misst Bewegung, Sammeln, Chat und
  Gruppen – die häufigsten Anfragen.
- Der Spielspass-Test 2 mit echten Personen ist getrennt ([Ablauf](README.md#spielspass-test-2-ende-block-d-meilenstein-m6)).
