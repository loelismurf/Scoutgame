# Spielerabteilungen

Konzept: [Vereinssystem 5.2–5.5](../konzept/04-vereinssystem.md). Entscheidung: E-028.

## Im Spiel

- **Abteilungswiese** westlich der Hauptstrasse (Weg bei z = 44): Abteilungstafel, Materiallager und vier
  Materiallagerplätze (Fuchs, Dachs, Reh, Luchs). Eine Vereinstafel steht in jedem Dorf (E-093). Das Fenster geht auch überall mit **G** auf.
- **Gründen** (nach der Ausbildung, Kapitel 1): Name, Logo aus Bausteinen (Form, Muster, Symbol, 3 Farben),
  2 Farben für die Fahne, [Krawatte](#krawatteneditor-e-150), Schwerpunkt, offen/auf Anfrage, kurze Beschreibung aus Textbausteinen oder eigenem
  Text. Kein Bild-Upload.
- **Ohne Abteilung** macht man bei den [offenen Lagern der Fuchsenrüti](lager.md#8-offene-lager-die-fuchsenrüti-e-145-e-146) mit.
- **Beitreten** über das Verzeichnis: offene Abteilungen direkt, sonst als Anfrage an die Leitung. Jede Person
  ist in genau einer Abteilung; austreten geht jederzeit, eingelagertes Material bleibt bei der Abteilung.
- **Rollen:** Abteilungsleitung, Stufenleitung, Gruppenleitung, Materialverantwortung, Mitglied. Rollen geben
  Werkzeuge, keine Spielvorteile. Die Abteilungsleitung wird gewählt, nicht vergeben.
- **Umzug zum Pfadiheim (E-156):** Sobald das Pfadiheim abgesteckt ist, ist der Materiallagerplatz dort: Die Vereinskiste am Gartentor ersetzt
  das Materiallager auf der Wiese, der Platz auf der Wiese wird frei. Das Material kommt mit. Bauten auf der Wiese bleiben stehen, bis man sie
  abbaut; so lange kann keine andere Abteilung den Platz wählen. Ältere Spielstände ziehen von selbst um.
- **Materiallager:** einlagern darf jedes Mitglied; entnehmen bis zum Tageslimit, Materialverantwortliche
  unbegrenzt. Jede Entnahme steht im Protokoll. Was nur einer Person gehört (Sternenlaterne, Krawatte …), nehmen Lager und Gruppenkiste nicht an
  → [Schenken und Tauschen](schenken-und-tauschen.md).
- **Vereinskiste:** Zugang zum gleichen Lager auf dem eigenen Materiallagerplatz und neben dem Gartentor des Pfadiheims (`club_chest.gd`). Nur Mitglieder
  können sie öffnen.
- **Materiallagerplatz:** Abteilungs- oder Stufenleitung wählt ihn am Schild des Platzes. Danach weht dort der Wimpel
  in den Farben der Fahne, und das Schild zeigt den Namen.
- **Krawatten:** Alle Mitglieder tragen die Krawatte der Abteilung, auf Wunsch mit eigenem Muster für die Leitenden.
- **Protokoll und Chronik:** Beitritte, Rollen, Entnahmen und Entfernungen sieht jedes Mitglied. Die
  **Abteilungschronik** schreibt sich selbst, neueste Erinnerung zuerst:

  | Symbol | Eintrag | Wann |
  |---|---|---|
  | ★ | Gründung, Materiallagerplatz | beim Gründen, beim Wählen des Platzes |
  | ⚑ | neue Abteilungsleitung | nach einer Wahl |
  | ⛺ | Lager mit Titel, Motto, Lagerleitung | ein Mitglied schliesst ein Lager ab |
  | ⌂ | fertiger Bau mit allen Helfenden | Bau auf dem Abteilungsplatz oder für die Abteilung freigegeben |
  | ✦ | Meilenstein | 5, 10, 20, 30 Mitglieder (neue Höchstzahl) · 5., 10., 25., 50. Lager |
- **Vereinskasse:** Jedes Mitglied kann eigene Batzen einzahlen (Seite «Lager» im Abteilungsfenster bei der Kiste, Seite «Material» am Pfadiheim).
  Daraus bezahlt ihr Grundstück und Ausbau des Pfadiheims ([Kosten](heime.md#kosten)). Auch der Überschuss aus dem Lagerbudget eines Mitglieds
  ([Lager 6](lager.md#6-ämtli-lagerbudget-und-eigene-vorlagen-e-037)) und die Belohnungen der Gruppenziele kommen hierher.
  Ausgeben: siehe [Kasse und zweite Zustimmung](#kasse-und-zweite-zustimmung).

## Kleingruppen, Kalender, Abstimmungen (E-104)

### Kleingruppen
- Leitungen gründen sie: Art (Fähnli, Equipe, Rotte), Name, Symbol, Farbe. Höchstens 6 Gruppen mit je 8 Personen;
  jedes Mitglied ist in höchstens einer.
- **Gemeinsames Ziel:** Die Gruppenleitung wählt eine Vorlage, z. B. «Helfende Hände». Alles, was die Mitglieder tun, zählt.
  Kein Zeitlimit. Belohnung: Batzen für die Vereinskasse, Eintrag im Gruppenbuch und in der Chronik.
- **Gruppenkiste** beim Materiallager, **Gruppentag** (Wochentag der Spielzeit), **Gruppenbuch** und ein eigener **Chatkanal**.
- Aufgelöst wird sie von ihrer Leitung oder der Abteilungs- und Stufenleitung. Die Kiste kommt ins Materiallager.

### Kalender
- Termine in echter Zeit, mit Vorlagen oder eigenem Text (Wort- und Datenfilter), höchstens 60 Tage voraus.
- Mitglieder **schlagen vor**, alle anderen Rollen tragen direkt ein und nehmen Vorschläge an.
- «Ich bin dabei» anklicken; 15 Minuten vorher erinnert das Spiel alle Anwesenden.

### Abstimmungen
- Jedes Mitglied stellt eine **freie Frage** (Ja/Nein oder 2–4 Antworten) oder **schlägt einen Bau vor**. Frist 3 Tage oder bis alle
  abgestimmt haben; wer nicht stimmt, wird nicht gezählt; umentscheiden geht. Gleichstand heisst Nein oder «unentschieden».
- Ist ein Bau beschlossen, darf ihn **jedes Mitglied einmal** für die Abteilung beginnen, auch ohne Baurecht.
- **Auflösen** braucht die Mehrheit *aller* aktiven Mitglieder. Vorher müssen Pfadiheim, Materiallager und Gruppenkisten leer
  sein. Bauten gehören danach allen, der Name wird frei, die Datei bleibt auf dem Server liegen.

### Kasse und zweite Zustimmung
- Abteilungs- und Stufenleitung und Materialverantwortung kaufen Ladenware aus der Kasse direkt ins Materiallager.
- Jeder Einkauf braucht eine **zweite Person** (eine Leitung oder die Materialverantwortung). Ausnahme: Die Materialverantwortung
  hat ein Wochenbudget (60 Batzen).
- **Entfernen:** Die Stufenleitung schlägt vor, die Abteilungsleitung entscheidet. Das zweite Entfernen innert 7 Tagen braucht auch
  bei der Abteilungsleitung eine zweite Leitung. Die Abteilungsleitung selbst kann man nur abwählen.
- Ist sonst niemand Aktives da, der zustimmen könnte, bestätigt die Person nach 24 Stunden selbst.

## Regeln bei Inaktivität («aktiv» = in den letzten 30 Tagen eingeloggt)

| Situation | Was passiert |
|---|---|
| Abteilungsleitung inaktiv | Aktive Stufen-/Gruppenleitungen starten eine Wahl (3 Tage) und stimmen ab. Die bisherige Leitung wird normales Mitglied |
| Alle Leitenden inaktiv | Jedes aktive Mitglied, das seit 14 Tagen dabei ist, kann die Wahl starten; alle aktiven Mitglieder stimmen ab. Gleichstand: längere Mitgliedschaft |
| Nur noch ein aktives Mitglied | Es wird automatisch Abteilungsleitung |
| Alle 90 Tage inaktiv | Die Abteilung **ruht**: nicht im Verzeichnis, keine Beitritte. Gebäude, Material und Materiallagerplatz bleiben. Sobald sich ein Mitglied einloggt, ist sie wieder aktiv |
| Niemand mehr Mitglied (alle ausgetreten) | Die Abteilung bleibt noch 90 Tage gespeichert, niemand kann beitreten. Danach löscht sie der Server mit Pfadiheim, Bauten, Material und Kasse; Name und Plätze sind wieder frei (E-172). Wer als Letzte oder Letzter austritt, sieht vorher einen Hinweis |
| Zwei Änderungen gleichzeitig | Rollen und Einstellungen tragen die Versionsnummer mit; ist sie veraltet, lehnt der Server ab |

Wer nicht abstimmt, wird nicht gezählt. Eine Wahl endet, wenn alle abgestimmt haben oder die Frist vorbei ist.
Wer während der Wahl austritt oder entfernt wird, wählt nicht mehr mit; eine schon abgegebene Stimme zählt dann nicht.

## Technik

| Teil | Datei |
|---|---|
| Abteilung (Daten, JSON) | `scripts/guilds/department.gd` |
| Alle Anfragen und Regeln (Server) | `scripts/guilds/department_registry.gd` → `Server.departments` |
| Kleingruppen, Kalender, Abstimmungen, Kasse | `scripts/guilds/department_life.gd` → `Server.departments.life`, Seiten: `scripts/ui/guild_life_pages.gd` |
| Text- und Datenfilter | `scripts/moderation/text_filter.gd` (auch für den Chat) |
| Fenster | `scripts/ui/guild_panel.gd`, Logo: `scripts/ui/logo_view.gd` |
| Welt | `scenes/guilds/guild_plot.tscn`, `department_storage.tscn`, `guild_board.tscn`; Krawatten an den Figuren: `scripts/guilds/neckerchief_painter.gd` |
| Krawattenmuster prüfen und zeichnen | `scripts/guilds/tie_pattern.gd`, Editor: `scripts/ui/tie_editor.gd`, Vorlagen: `data/guilds/tie_templates.json` |
| Anfragen vom Client | `Client.guild("found" / "join" / "answer" / "leave" / "remove" / "role" / "settings" / "deposit" / "donate" / "withdraw" / "plot" / "election" / "vote", […])` |
| Speichern | `departments/<id>.json` (alle 60 s) und jede Änderung sofort im Journal |
| Chronik-Einträge | `DepartmentRegistry.record_camp` (aus `CampService`), `record_building` (aus `ProjectService`), Meilensteine beim Beitritt |
| Gruppenziele zählen | `Server.count_stat(s)` → `DepartmentLife.record_stats` |
| Test | `tests/integration/test_department_life.gd`, `tests/integration/test_guilds.gd` (Chronik: `test_chronicle_writes_itself`), Bau: `tests/integration/test_projects.gd` |

Clients bekommen ihre eigene Abteilung ganz, von allen anderen nur das Öffentliche (Verzeichnis, Lagerplätze,
Krawattenmuster der Anwesenden) – kein Protokoll, kein Lager.

## Krawatteneditor (E-150)

Beim Gründen und unter «Einstellungen» öffnet «Krawatte gestalten» den Editor. Eine Abteilung hat **höchstens zwei Muster**: eines für alle, auf Wunsch
ein zweites für die Leitenden (Rollen mit `is_leader`). Daneben dreht sich eine Figur, die das Muster trägt.

- **Gestalten:** 6 Aufteilungen, 2 Grundfarben, bis zu 4 Streifen am Rand, 6 Symbole und freies Malen auf 32 × 16 Feldern (auf Wunsch gespiegelt).
- **Vorlagen:** 6 freie Muster und je eines in den Farben der 26 Kantone. Die Kantonsmuster sind eigene Entwürfe, keine echten Krawatten.
- **Echte Krawatten ergänzen:** Muster in `data/guilds/tie_templates.json` eintragen, ohne Code. Ein Eintrag hat `name`, `group` (Überschrift), `layout`, `colors`,
  `stripes`, `symbol`, `symbol_color` und `cells`; die Bedeutung steht oben in `tie_pattern.gd`. Die Muster von pfadikrawatten.ch brauchen vorher eine
  [Erlaubnis](../architecture/entscheidungen.md#e-150-krawatteneditor-mit-höchstens-zwei-mustern-keine-übernahme-von-pfadikrawattench).
- **So funktioniert es:** Das Muster ist ein kleines Dictionary ohne Text und Bild. Der Server prüft es (`Department.checked_ties`) und schickt jeder Figur das ihre.
  Erst der Client zeichnet daraus das Bild. Abteilungen von früher bekommen ein Muster aus ihren zwei Farben.

![Krawatteneditor](../grafik/figuren_ergebnis/krawatteneditor.jpg)

## Veränderbare Werte (`data/`)

| Datei | Was |
|---|---|
| `data/balancing/guilds.tres` | Kapitel zum Gründen, max. Mitglieder, Namenslänge, **Lagerplätze**, Tageslimit, Protokolllänge, Fristen (30/90/14/3 Tage), Chronik: `chronicle_max_entries`, `member_milestones`, `camp_milestones` |
| `data/balancing/guilds.tres` (Gruppen Kleingruppen, Kalender, Abstimmungen und Kasse) | Grössen, Arten, Terminvorlagen, Erinnerung, Wartefristen |
| `data/guilds/goals/*.tres` | Ziele der Kleingruppen: Zähler, Menge, Batzen. Neues Ziel = neue Datei |
| `data/guilds/roles/*.tres` | Rechte jeder Rolle (Kleingruppen, Termine, Einkauf, Wochenbudget, aufnehmen, entfernen, Rollen vergeben, Platz wählen, Einstellungen, Lager leiten, bauen, unbegrenzt entnehmen) |
| `data/guilds/logo_parts.tres` | Formen, Muster, Symbole, Farben (Feldnamen der Palette), Textbausteine, Schwerpunkte |
| `data/moderation/blocked_words.tres` | Gesperrte Wörter und harmlose Ausnahmen (z. B. «marsch») |

Ein neuer Materiallagerplatz: Eintrag in `plots` von `guilds.tres` und ein `GuildPlot` mit derselben `plot_id` in
`scenes/world/tannental.tscn` (Ordner `Interactables`).

## Pfadiheim der Abteilung

Jede Abteilung kann irgendwo im Land ein eigenes Pfadiheim abstecken und mit allen Mitgliedern bauen. Bezahlt wird aus
Rucksack und Materiallager: [Pfadiheime und Eigenheime](heime.md).

## Noch nicht drin (später)

- Abteilungsabzeichen, Partnerschaften, Phasen.
- Beim Bauen gibt es kein Vier-Augen-Prinzip (E-046).
- Einladungen und Filter im Verzeichnis (aktive Zeiten).
