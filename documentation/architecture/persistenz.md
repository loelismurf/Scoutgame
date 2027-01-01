# Persistenzmodell: IDs, Besitz, Transaktionen, Abstürze, Konflikte

Ergänzt [Kapitel 9.7 des Technik-Kapitels](../konzept/08-technik.md). Gilt für Solo (lokaler Server) und
Multiplayer gleich. Umsetzung: [Abschnitt 8](#8-umsetzung).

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
`world` dürfen Spieler nie ändern. Erste geprüfte Aktion: Abbauen (`Server.request_dismantle`). Dazu:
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
├── players/<spieler-id>.json   Inventar, Truhe, Fortschritt, Position, Entdecktes auf der Karte (`explored`)
├── departments/<id>.json       Abteilung, Rollen, Lager, Kalender
├── moderation.json             Chatsperren und Verwarnungen (pro Konto)
├── reports/<zeit>.json         Meldungen mit Zusammenhang (letzte 50 Nachrichten)
├── chat/<datum>.jsonl          Chatprotokoll, nach 30 Tagen gelöscht
├── accounts.json               Konten: Name, Passwort und angemeldete Geräte (beides nur als Hash) → Spieler-ID
├── server.json                 Ausweis des Servers, geheim (nicht weitergeben)
├── journal/current.jsonl       Journal seit dem letzten Speichern (eine Zeile pro Buchung)
├── journal/archive/            Abgearbeitete Journale, rund 7 Tage Spielzeit
├── backups/<datum>/            Tägliche Kopien, 7 Tage aufbewahrt
├── damaged/                    Beschädigte Dateien
└── before_restore/<zeit>/      Stand vor dem Zurückspielen einer Sicherung
```

- Jede Datei hat `save_version` und `last_transaction_id`.
- Schreiben immer **atomar**: erst `datei.json.tmp`, dann umbenennen.

### Speichern im Hintergrund (E-123)

Alle 60 s schreibt `SaveSession.save_in_background()` den ganzen Stand in einem eigenen Thread. Vorher stand das Bild dabei 10 bis 26 ms still,
fast nur wegen der Festplatte; jetzt sind es 0,3 ms.

1. Der Hauptthread sammelt alles in einem Zug und kopiert es (`_collect_files`). Was danach passiert, gehört nicht mehr zu diesem Stand.
2. Der Thread schreibt Sicherung, Dateien und zuletzt das Archiv des Journals (`_write_files`). Solange gehören ihm die Dateien.
3. Neue Buchungen warten so lange im Speicher und kommen direkt danach ins Journal, sonst landeten sie mit dem alten Journal im Archiv.

Jede andere Stelle, die liest oder schreibt (beitreten, verlassen, melden …), ruft zuerst `finish_saving()` und wartet damit die wenigen Millisekunden.
Wer in `save_session.gd` einen neuen Zugriff auf `_store` einbaut, muss das ebenfalls tun. Beim Beenden speichert `save_game()` wie bisher und wartet.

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
- Buchen, beitreten und verlassen, während im Hintergrund gespeichert wird → nach einem Absturz ist alles da (`test_save_safety.gd`).

---

## 8. Umsetzung

| Datei | Aufgabe |
|---|---|
| `scripts/save/save_store.gd` | Dateien: sicheres Schreiben, Journal, Backups – weiss nichts über das Spiel |
| `scripts/save/save_session.gd` | Was gespeichert wird und wann; Laden mit Journal (Node in `scenes/main/main.tscn`) |
| `scripts/save/save_migrations.gd` | Alte Spielstände auf die aktuelle `save_version` bringen |
| `data/balancing/save.tres` | `autosave_seconds` (60), `backup_days` (7) |
| `scripts/save/save_commands.gd` | Startbefehle `--list-backups` und `--restore=…` |
| `tests/unit/test_save_store.gd`, `tests/integration/test_save_load.gd`, `test_save_safety.gd` | Tests inkl. Absturz und beschädigter Dateien |
| `tests/network/server_crash.ps1` | Echter Server wird abgeschossen, beschädigt und zieht um, der Mitspieler hat danach noch alles |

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
| Alles inkl. Position, Blickrichtung, Entdecktes auf der Karte (`explored`, auch beim Verein in `departments/<id>.json`), Land (`land`: Zahl und [Landbuch](welt-und-zonen.md#das-landbuch)), Nachwachszeiten der Sammelpunkte, gefällte Bäume und abgebaute Steine (`harvested`, nur Abweichungen) | alle 60 s und beim Beenden | `world.json`, `players/<id>.json` |

Beispiel einer Journal-Zeile:
`{"tx": "…uuid…", "time": "2026-12-19T09:15:04", "players": {"<spieler-id>": {"inventory": {…}, "quests": {…}}}, "buildings_added": []}`

**Mitspieler**: Konten in `accounts.json` ([Anmeldung](../multiplayer/netzwerk.md#anmelden-mit-konto-e-175)). `logins`: Name → Spieler-ID und gesalzene
Prüfsumme des Passworts. `accounts`: SHA-256 des Zugangsschlüssels jedes angemeldeten Geräts → Spieler-ID. Jede Änderung geht sofort ins Journal und in die Datei.
Das Aussehen gehört zum Spielerstand (`look`), nicht mehr zum Gerät.
Stand pro Mitspieler in `players/<id>.json`, gespeichert beim Gehen und alle 60 s. Der lokale Spieler
(Solo/Host) steht in `world.json` (`local_player_id`).

**Abteilungen**: `departments/<id>.json` beim vollen Speichern, jede Änderung sofort als
`departments` in der Journal-Buchung. Beim Laden gilt: Datei, danach alle Buchungen nach `world.json`.
Rollen und Einstellungen prüfen die Versionsnummer (`version`) gegen gleichzeitige Änderungen.

**Bauprojekte**: Der Stand hängt am Gebäude (`project`) und steht in `world.json`; jede Änderung
geht sofort als `buildings_changed` ins Journal (neuer Stand ersetzt den alten beim Laden).

**Chat und Moderation**: Stummgeschaltete und Blockierte stehen im Spielerstand (`muted`,
`blocked`, Konto-IDs). Chatprotokoll, Meldungen und `moderation.json` schreibt SaveSession direkt (nicht
über das Journal); Protokolle älter als `log_days` (data/balancing/chat.tres) löscht der Server beim Start.
Spielgruppen, Begleitungen und die Übungs-Seilbrücke werden bewusst nicht gespeichert.

**Schenken und Tauschen** (E-166): Beide Rucksäcke ändern sich im selben Bild und stehen darum in derselben Journal-Buchung
([Regeln](../gameplay/schenken-und-tauschen.md)). Ein laufender Tausch wird bewusst nicht gespeichert.

## 9. Sichere Daten auf dem Server

Gilt für reine Server, Hosts und das Solo-Spiel.

**Jede Datei hat Kopien.** Beim Lesen gilt die erste, die heil ist:

| Reihenfolge | Kopie | Alter |
|---|---|---|
| 1 | `datei.json` | höchstens 60 s |
| 2 | `datei.json.tmp` | ein Speichern, das vor dem Umbenennen abbrach |
| 3 | `datei.json.bak` | die Version vor dem letzten Speichern |
| 4 | `backups/<tag>/datei.json` | bis 7 Tage, neuste zuerst |

Stammt der Inhalt aus einer älteren Kopie, kommen alle Buchungen seither aus `journal/archive/` dazu. Rucksack, Quests, Bauten,
Abteilungen und Konten sind darum auch nach einer beschädigten Datei auf dem letzten Stand. Position, Tageszeit und Nachwachszeiten
stammen aus der Kopie. Die beschädigte Datei liegt zum Nachschauen in `damaged/`.

**Gibt es von Welt, Konten oder Ausweis gar keine heile Kopie,** wird nichts gespeichert und niemand hereingelassen; ein reiner Server beendet
sich mit einer Fehlermeldung. So wird nie eine leere Welt über die alten Daten geschrieben.

**Nach einem Absturz** übernimmt der Server beim Start auch die Buchungen der Mitspieler in deren Dateien.

**Tägliche Sicherung** (`backups/<tag>/`): Welt, Konten, Ausweis, Sperren, alle Spieler und Abteilungen, beim ersten Speichern des Tages.
Anzahl Tage: `backup_days` in `data/balancing/save.tres`.

### Sicherung zurückspielen

Server zuerst beenden. Nach einem Absturz zwei Minuten warten, sonst hält der Befehl den Server für laufend.

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . -- --list-backups
```
```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . -- --restore=2026-12-24
```

Läuft der Server mit `--save-dir=…`, dieselbe Option auch hier angeben. Der bisherige Stand wandert nach `before_restore/<zeit>/`.
Konten, Sperren und Ausweis bleiben auf dem heutigen Stand, damit niemand ausgesperrt wird. Wer erst nach dem Tag der Sicherung dazukam,
beginnt neu. `before_restore/` und `damaged/` räumt das Spiel nicht selbst auf.

### Server umziehen

Server beenden, den ganzen Speicherordner auf den neuen Rechner kopieren und dort starten. Alle behalten ihr Konto, auch mit neuer
Adresse. Danach nur noch einen der beiden laufen lassen: Zwei Server mit demselben Ausweis hätten zwei verschiedene Spielstände.
Wer den Ordner hat, kann sich als dieser Server ausgeben, also nicht weitergeben.

### Was das nicht abdeckt

- Eine kaputte Festplatte: Alle Kopien liegen auf demselben Laufwerk.
- Einen Stromausfall im selben Augenblick: Die letzten Buchungen können noch im Zwischenspeicher von Windows sein.
- Einen Wechsel der Adresse, bevor jemand das erste Mal mit dieser Version beigetreten ist: Alte Profile kennen nur die Adresse.
- Ein vergessenes Passwort: Das setzt zurück, wer den Server betreibt ([Anleitung](../multiplayer/dauerbetrieb.md#jemand-hat-sein-passwort-vergessen)).

