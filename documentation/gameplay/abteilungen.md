# Spielerabteilungen

Stand: Block D. Konzept: [Vereinssystem 5.2–5.5](../konzept/04-vereinssystem.md). Entscheidung: E-028.

## Im Spiel

- **Abteilungswiese** westlich der Hauptstrasse (Weg bei z = 44): Abteilungstafel, Materiallager und vier
  Lagerplätze (Fuchs, Dachs, Reh, Luchs). Eine Vereinstafel steht in jedem Dorf (E-093). Das Fenster geht auch überall mit **G** auf.
- **Gründen** (nach der Ausbildung, Kapitel 1): Name, Logo aus Bausteinen (Form, Muster, Symbol, 3 Farben),
  2 Krawattenfarben, Schwerpunkt, offen/auf Anfrage, kurze Beschreibung aus Textbausteinen oder eigenem
  Text. Kein Bild-Upload.
- **Beitreten** über das Verzeichnis: offene Abteilungen direkt, sonst als Anfrage an die Leitung. Jede Person
  ist in genau einer Abteilung; austreten geht jederzeit, eingelagertes Material bleibt bei der Abteilung.
- **Rollen:** Abteilungsleitung, Stufenleitung, Gruppenleitung, Materialverantwortung, Mitglied. Rollen geben
  Werkzeuge, keine Spielvorteile. Die Abteilungsleitung wird gewählt, nicht vergeben.
- **Materiallager:** einlagern darf jedes Mitglied; entnehmen bis zum Tageslimit, Materialverantwortliche
  unbegrenzt. Jede Entnahme steht im Protokoll.
- **Lagerplatz:** Abteilungs- oder Stufenleitung wählt ihn am Schild des Platzes. Danach weht dort der Wimpel
  in den Krawattenfarben, und das Schild zeigt den Namen.
- **Krawatten:** Alle Mitglieder tragen das Halstuch in der ersten Krawattenfarbe der Abteilung.
- **Protokoll und Chronik:** Beitritte, Rollen, Entnahmen und Entfernungen sieht jedes Mitglied. Die
  **Abteilungschronik** (Block E) schreibt sich selbst, neueste Erinnerung zuerst:

  | Symbol | Eintrag | Wann |
  |---|---|---|
  | ★ | Gründung, Lagerplatz | beim Gründen, beim Wählen des Platzes |
  | ⚑ | neue Abteilungsleitung | nach einer Wahl |
  | ⛺ | Lager mit Titel, Motto, Lagerleitung | ein Mitglied schliesst ein Lager ab |
  | ⌂ | fertiger Bau mit allen Helfenden | Bau auf dem Abteilungsplatz oder für die Abteilung freigegeben |
  | ✦ | Meilenstein | 5, 10, 20, 30 Mitglieder (neue Höchstzahl) · 5., 10., 25., 50. Lager |
- **Abteilungskasse** (Block E): Der Überschuss aus dem Lagerbudget eines Mitglieds kommt hierher und steht im
  Protokoll ([Lager 6](lager.md#6-ämtli-lagerbudget-und-eigene-vorlagen-block-e-e-037)). Ausgeben kann man sie
  noch nicht (kommt mit dem Vier-Augen-Prinzip).

## Regeln bei Inaktivität («aktiv» = in den letzten 30 Tagen eingeloggt)

| Situation | Was passiert |
|---|---|
| Abteilungsleitung inaktiv | Aktive Stufen-/Gruppenleitungen starten eine Wahl (3 Tage) und stimmen ab. Die bisherige Leitung wird normales Mitglied |
| Alle Leitenden inaktiv | Jedes aktive Mitglied, das seit 14 Tagen dabei ist, kann die Wahl starten; alle aktiven Mitglieder stimmen ab. Gleichstand: längere Mitgliedschaft |
| Nur noch ein aktives Mitglied | Es wird automatisch Abteilungsleitung |
| Alle 90 Tage inaktiv | Die Abteilung **ruht**: nicht im Verzeichnis, keine Beitritte. Gebäude, Material und Lagerplatz bleiben. Sobald sich ein Mitglied einloggt, ist sie wieder aktiv |
| Zwei Änderungen gleichzeitig | Rollen und Einstellungen tragen die Versionsnummer mit; ist sie veraltet, lehnt der Server ab |

Wer nicht abstimmt, wird nicht gezählt. Eine Wahl endet, wenn alle abgestimmt haben oder die Frist vorbei ist.

## Technik

| Teil | Datei |
|---|---|
| Abteilung (Daten, JSON) | `scripts/guilds/department.gd` |
| Alle Anfragen und Regeln (Server) | `scripts/guilds/department_registry.gd` → `Server.departments` |
| Text- und Datenfilter | `scripts/moderation/text_filter.gd` (auch für den Chat) |
| Fenster | `scripts/ui/guild_panel.gd`, Logo: `scripts/ui/logo_view.gd` |
| Welt | `scenes/guilds/guild_plot.tscn`, `department_storage.tscn`, `guild_board.tscn`; Krawatten: `scripts/guilds/neckerchief_painter.gd` |
| Anfragen vom Client | `Client.guild("found" / "join" / "answer" / "leave" / "remove" / "role" / "settings" / "deposit" / "withdraw" / "plot" / "election" / "vote", […])` |
| Speichern | `departments/<id>.json` (alle 60 s) und jede Änderung sofort im Journal |
| Chronik-Einträge | `DepartmentRegistry.record_camp` (aus `CampService`), `record_building` (aus `ProjectService`), Meilensteine beim Beitritt |
| Test | `tests/integration/test_guilds.gd` (Chronik: `test_chronicle_writes_itself`), Bau: `tests/integration/test_projects.gd` |

Clients bekommen ihre eigene Abteilung ganz, von allen anderen nur das Öffentliche (Verzeichnis, Lagerplätze,
Krawattenfarben der Anwesenden) – kein Protokoll, kein Lager.

## Veränderbare Werte (`data/`)

| Datei | Was |
|---|---|
| `data/balancing/guilds.tres` | Kapitel zum Gründen, max. Mitglieder, Namenslänge, **Lagerplätze**, Tageslimit, Protokolllänge, Fristen (30/90/14/3 Tage), Chronik: `chronicle_max_entries`, `member_milestones`, `camp_milestones` |
| `data/guilds/roles/*.tres` | Rechte jeder Rolle (aufnehmen, entfernen, Rollen vergeben, Platz wählen, Einstellungen, Lager leiten, bauen, unbegrenzt entnehmen) |
| `data/guilds/logo_parts.tres` | Formen, Muster, Symbole, Farben (Feldnamen der Palette), Textbausteine, Schwerpunkte |
| `data/moderation/blocked_words.tres` | Gesperrte Wörter und harmlose Ausnahmen (z. B. «marsch») |

Ein neuer Lagerplatz: Eintrag in `plots` von `guilds.tres` und ein `GuildPlot` mit derselben `plot_id` in
`scenes/world/tannental.tscn` (Ordner `Interactables`).

## Pfadiheim der Abteilung

Jede Abteilung kann in einem Dorf im offenen Land ein eigenes Pfadiheim abstecken und mit allen Mitgliedern bauen. Bezahlt wird aus
Rucksack und Materiallager: [Pfadiheime und Eigenheime](heime.md).

## Noch nicht drin (später)

- Kleingruppen, Abstimmungen über Projekte, Kalender, Abteilungsabzeichen, Partnerschaften, Phasen.
- Vier-Augen-Prinzip für grosse Ausgaben aus der Kasse (beim Bauen gibt es keines, E-046).
- Einladungen und Filter im Verzeichnis (aktive Zeiten).
