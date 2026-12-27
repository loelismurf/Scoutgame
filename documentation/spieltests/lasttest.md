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

**2026-12-26, 12 Bots, 45 bis 60 Sekunden, gleicher Rechner, daneben lief ein anderes Spiel: «Server flüssig» NICHT BESTANDEN**

| Messwert | Stand vor E-102 (`main`) | Stand E-109 |
|---|---|---|
| Rechenzeit pro Bild, alle 12 da, schlechtester Abschnitt | 88 ms | 90 ms (zweiter Lauf 65 ms) |
| Rechenzeit in ruhigen Abschnitten | 6 bis 19 ms | 13 bis 26 ms |
| Leerlauf ohne Spieler, beide Server gleichzeitig | rund 5 ms | rund 5 ms |
| Speicher Server | 1256 MB | 1282 MB |

Bots, Verbindungen, Chat und Skripte waren in Ordnung. Die Neuerungen E-102 bis E-109 sind kaum die Ursache, `main` liegt ähnlich.
Der Server braucht heute sechsmal so viel Speicher wie am 2026-12-20 (seither ist die Welt stark gewachsen). Der Grund ist nicht untersucht.

**2026-12-26, Wiederholung ohne das andere Spiel, 12 Bots, 60 Sekunden: «Server flüssig» wieder NICHT BESTANDEN**

| Abschnitt | Gemeldete Rechenzeit (Durchschnitt je 5 s) | Bilder pro Sekunde |
|---|---|---|
| Bots treten bei | bis 134 ms | 58 bis 118 |
| Alle 12 da, erste 15 Sekunden | 118, 116, 50 ms | 58, 68, 131 |
| Alle 12 da, danach | 9 bis 13 ms | 141 bis 145 |
| Rund um Sekunde 65 | 41 ms (Spitze 162 ms) | 145 |

Das andere Spiel war also nicht der Grund. Teuer sind das Beitreten und die Sekunden danach. Die Spitze um Sekunde 65 passt zeitlich zum Speichern
alle 60 Sekunden; belegt ist das nicht.

**2026-12-27, nach dem Zusammenführen mit dem neuen Weltlader (E-101):** gleiches Bild, etwas besser. Beitreten bis 123 ms, danach 61 und 29 ms,
im ruhigen Betrieb 9 bis 12 ms, Speicher 1235 MB. «Server flüssig» weiterhin nicht bestanden.

**Achtung, Messwert:** `rechenzeit_ms` ist strenger als gedacht. Godot meldet unter `TIME_PROCESS` das **langsamste** Bild der letzten Sekunde, kein
einzelnes Bild. Der «Durchschnitt» ist also ein Durchschnitt der Spitzen, und die Grenze von 16 ms prüft Ruckler, nicht die mittlere Last.

## Grenzen

- Alle Programme laufen auf demselben Rechner: Die Bots brauchen selbst Rechenzeit, der Server misst also eher
  zu schlecht als zu gut. Netzwerk-Verzögerung und Paketverlust werden nicht nachgestellt.
- Die Bots spielen keine Story, bauen nicht und lagern nicht; der Test misst Bewegung, Sammeln, Chat und
  Gruppen – die häufigsten Anfragen.
- Der Spielspass-Test 2 mit echten Personen ist getrennt ([Ablauf](README.md#spielspass-test-2-ende-block-d-meilenstein-m6)).
