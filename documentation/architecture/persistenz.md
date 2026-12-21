# Persistenzmodell: IDs, Besitz, Transaktionen, Abstürze, Konflikte

Ergänzt [Kapitel 9.7 des Technik-Kapitels](../konzept/08-technik.md). Gilt für Solo (lokaler Server) und
Multiplayer gleich. Umsetzung ab Block B (Phase 2), Woche 8.

## 1. Grundprinzip

- **Nur der Server schreibt.** Clients senden Anfragen, der Server entscheidet, ändert und speichert.
- **Ein Ablauf zur Zeit:** Der Server verarbeitet Spielanfragen nacheinander im Hauptthread von Godot.
  Zwei Anfragen können sich deshalb nie «gleichzeitig» im Speicher überschreiben. Konflikte entstehen nur
  zwischen *veralteten Annahmen* eines Clients und dem aktuellen Stand (siehe Abschnitt 6).
- **Wichtiges sofort, Unwichtiges regelmässig:** Wertvolle Änderungen (Tausch, Kauf, Bau-Beitrag,
  Abteilungsänderungen) werden sofort ins **Journal** geschrieben. Positionen und Energie nur beim
  regelmässigen Speichern (alle 60 s).

## 2. IDs

| Art | Format | Beispiel | Regel |
|---|---|---|---|
| **Inhalts-ID** (Gegenstandsart, Quest, Rezept, NPC) | Text, Kleinbuchstaben | `holz`, `side_einkauf_imhof` | Steht in `data/`, wird nie umbenannt. Entfernte Inhalte bleiben als «veraltet» markiert, damit alte Spielstände laden |
| **Spieler-ID** | UUID v4 | `7f3c…` | Vom Server beim ersten Login erzeugt, nie wiederverwendet |
| **Objekt-ID** (gebaute Objekte, Baustellen, einzigartige Gegenstände) | UUID v4 | | Vom Server erzeugt, nie vom Client |
| **Abteilungs-ID**, **Kleingruppen-ID** | UUID v4 | | Name ist änderbar, ID nicht |
| **Transaktions-ID** | UUID v4 | | Jede Journal-Buchung hat eine; verhindert doppelte Ausführung |

Stapelbare Materialien (Holz, Seil) haben **keine** eigene Objekt-ID – sie sind Zahlen im Inventar
(`{"holz": 42}`). Nur einzigartige Dinge (ein selbst bemalter Wimpel) bekommen eine Objekt-ID.

## 3. Besitz und Zugriffsrechte

Jedes gespeicherte Objekt hat ein Feld `owner` und eine Rechte-Einstellung:

| Besitzer-Art | Wer darf ändern | Beispiele |
|---|---|---|
| `player:<id>` | Besitzer; andere nur nach Freigabe (niemand / Gruppe / Abteilung / alle) | Hütte, Truhe, Rucksack |
| `department:<id>` | Nach Rollenrechten der Abteilung (siehe Vereinssystem 5.5) | Abteilungsheim, Materiallager, Lagerbauten |
| `world` | Nur Server (Gemeinschaftsprojekte, Story-Zustand der Welt) | Hängebrücke, Dorfbrunnen |

Die Rechteprüfung liegt an **einer** Stelle im Code (`scripts/save/permissions.gd`), damit jede Anfrage
gleich geprüft wird. Umgesetzt (2026-12-19): `player:<id>` mit Freigabe `owner` (Standard) oder `all`;
`world` dürfen Spieler nie ändern. Erste geprüfte Aktion: Abbauen (`Server.request_dismantle`). Seit Block D:
`department:<id>` nach Rollenrecht `can_dismantle`, Freigabe `department` fürs Mithelfen an Bauprojekten.

## 4. Transaktionen (Tausch, Kauf, Spende)

Beispiel **Tausch zwischen zwei Spielern:**

1. A schlägt vor, B ändert oder bestätigt; beide sehen das Angebot. Jede Änderung setzt beide Bestätigungen zurück.
2. Beide bestätigen → der Server prüft **in einem Schritt**: Haben beide die Gegenstände noch? Platz im
   Rucksack? Rechte?
3. Der Server schreibt eine Journal-Buchung mit Transaktions-ID: *«A gibt 10 holz an B, B gibt 1 wimpel_x an A»*.
4. Erst danach werden beide Inventare im Speicher geändert.
5. Scheitert eine Prüfung, wird **nichts** verändert und beide erhalten eine verständliche Meldung.

Dasselbe Muster gilt für Kauf, Verkauf, Spenden an die Abteilung und Beiträge zu Bauprojekten:
**prüfen → Journal → anwenden**. Damit gibt es nie den Zustand «A hat abgegeben, B hat nichts erhalten».

## 5. Abstürze und Wiederherstellung

### Speicherdateien

```
server_data/
├── world.json                  Weltzustand, Gemeinschaftsprojekte, Zeit
├── players/<spieler-id>.json   Inventar, Fortschritt, Position
├── departments/<id>.json       Abteilung, Rollen, Lager, Kalender
├── moderation.json             Chatsperren und Verwarnungen (pro Konto)
├── reports/<zeit>.json         Meldungen mit Zusammenhang (letzte 50 Nachrichten)
├── chat/<datum>.jsonl          Chatprotokoll, nach 30 Tagen gelöscht
├── journal/<datum>.jsonl       Fortlaufendes Journal (eine Zeile pro Buchung)
└── backups/<datum>/            Tägliche Kopien, 7 Tage aufbewahrt
```

- Jede Datei hat `save_version` und `last_transaction_id`.
- Schreiben immer **atomar**: erst `datei.json.tmp`, dann umbenennen.

### Ablauf beim Neustart nach einem Absturz

1. Letzten gespeicherten Stand jeder Datei laden.
2. Journal ab der `last_transaction_id` dieser Datei **erneut anwenden**. Buchungen, die schon enthalten sind,
   werden anhand der Transaktions-ID übersprungen.
3. Danach normal speichern und das abgearbeitete Journal archivieren.

**Höchstens verloren gehen:** Bewegung und Energie der letzten 60 Sekunden. Nie Gegenstände, Batzen,
Tauschgeschäfte oder Bau-Beiträge.

### Gemeinsame Bauprojekte wiederherstellen

- Jeder Beitrag zu einem Bauprojekt ist eine eigene Journal-Buchung
  (*«Spieler X brachte 20 holz in Etappe 2 von Baustelle Y ein»*).
- Der Projektzustand (Fortschritt pro Etappe, Beitragsliste, Ehrentafel) lässt sich **jederzeit vollständig
  aus diesen Buchungen neu berechnen**. Ist `world.json` beschädigt, werden Projekte aus dem Journal und dem
  letzten Backup rekonstruiert.
- Ein Testfall prüft genau das: Projekt aus Buchungen neu berechnen = gespeicherter Zustand.

## 6. Konflikte bei gleichzeitigen Änderungen

| Situation | Regel |
|---|---|
| Zwei Spieler nehmen das letzte Holz aus dem Materiallager | Wer zuerst beim Server ankommt, bekommt es; der zweite erhält «Nicht mehr vorhanden» |
| Zwei Spieler setzen Bauteile an dieselbe Stelle | Erste Anfrage gewinnt; zweite wird abgelehnt, Vorschau wird rot |
| Zwei Leitende ändern gleichzeitig Abteilungseinstellungen oder Rollen | **Versionsnummer:** Jede Abteilung hat `version`. Eine Änderungsanfrage enthält die Version, die der Client gesehen hat. Stimmt sie nicht mehr, wird abgelehnt mit «Die Abteilung wurde inzwischen geändert – bitte prüfen» und der Client lädt neu |
| Zwei Mitglieder starten gleichzeitig eine Abstimmung zum selben Thema | Pro Thema nur **eine** offene Abstimmung; die zweite Anfrage wird der ersten als Stimme zugeordnet |
| Zwei Freigaben im Vier-Augen-Prinzip | Die zweite Zustimmung muss von einer **anderen** Person kommen; doppelte Zustimmungen derselben Person zählen einmal |
| Spieler A verlässt die Abteilung, während B ihm eine Rolle gibt | Versionsnummer greift; Rollenvergabe an Nicht-Mitglieder wird immer abgelehnt |

## 7. Tests (Pflicht)

- Tausch: Abbruch nach Schritt 3 simulieren → nach Neustart ist der Tausch genau einmal ausgeführt.
- Server während eines Bau-Beitrags beenden → Beitrag ist nach Neustart vorhanden, nicht doppelt.
- Alte Spielstand-Version laden → Migration läuft, nichts geht verloren.
- Versionskonflikt in einer Abteilung → zweite Änderung wird sauber abgelehnt.

---

## 8. Umsetzung (Stand 2026-12-19, Block B Woche 8 vorgezogen)

| Datei | Aufgabe |
|---|---|
| `scripts/save/save_store.gd` | Dateien: sicheres Schreiben, Journal, Backups – weiss nichts über das Spiel |
| `scripts/save/save_session.gd` | Was gespeichert wird und wann; Laden mit Journal (Node in `scenes/main/main.tscn`) |
| `scripts/save/save_migrations.gd` | Alte Spielstände auf die aktuelle `save_version` bringen |
| `data/balancing/save.tres` | `autosave_seconds` (60), `backup_days` (7) |
| `tests/unit/test_save_store.gd`, `tests/integration/test_save_load.gd` | Tests inkl. Absturz |

**Speicherort:** `user://server_data/` – unter Windows
`%APPDATA%\Godot\app_userdata\Scoutgame – Abenteuer im Tannental\server_data\`.
Im Spieltest-Modus bekommt jede Testperson einen eigenen frischen Ordner unter `server_data_spieltest/`.
**Neu anfangen:** Spiel schliessen und den Ordner `server_data` löschen (oder umbenennen).

**Was wann gespeichert wird:**

| Was | Wann | Wo |
|---|---|---|
| Rucksack, Quests (ganzer Spielerzustand) | sofort nach jeder Änderung, eine Buchung pro Bild | `journal/current.jsonl` |
| Neu gebaute Gebäude (Objekt-ID, Bauplan, Besitzer `player:<id>`, Freigabe `access`, Position, Drehung) | sofort | Journal (`buildings_added`) |
| Abgebaute Gebäude (Objekt-ID) | sofort | Journal (`buildings_removed`) |
| Alles inkl. Position, Blickrichtung, Nachwachszeiten der Sammelpunkte, gefällte Bäume und abgebaute Steine (`harvested`, nur Abweichungen) | alle 60 s und beim Beenden | `world.json`, `players/<id>.json` |

Beispiel einer Journal-Zeile:
`{"tx": "…uuid…", "time": "2026-12-19T09:15:04", "players": {"<spieler-id>": {"inventory": {…}, "quests": {…}}}, "buildings_added": []}`

**Mitspieler** (Block B Woche 7): Konten in `accounts.json` (nur SHA-256 des Zugangsschlüssels → Spieler-ID),
Stand pro Mitspieler in `players/<id>.json`, gespeichert beim Gehen und alle 60 s. Der lokale Spieler
(Solo/Host) steht in `world.json` (`local_player_id`).

**Abteilungen** (Block D): `departments/<id>.json` beim vollen Speichern, jede Änderung sofort als
`departments` in der Journal-Buchung. Beim Laden gilt: Datei, danach alle Buchungen nach `world.json`.
Rollen und Einstellungen prüfen die Versionsnummer (`version`) gegen gleichzeitige Änderungen.

**Bauprojekte** (Block D): Der Stand hängt am Gebäude (`project`) und steht in `world.json`; jede Änderung
geht sofort als `buildings_changed` ins Journal (neuer Stand ersetzt den alten beim Laden).

**Chat und Moderation** (Block D): Stummgeschaltete und Blockierte stehen im Spielerstand (`muted`,
`blocked`, Konto-IDs). Chatprotokoll, Meldungen und `moderation.json` schreibt SaveSession direkt (nicht
über das Journal); Protokolle älter als `log_days` (data/balancing/chat.tres) löscht der Server beim Start.
Spielgruppen, Begleitungen und die Übungs-Seilbrücke werden bewusst nicht gespeichert.

**Noch nicht umgesetzt:** Tausch.

