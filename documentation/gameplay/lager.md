# Lager-Durchstich und NPC-Abteilung Falkennest

Stand: Block C, Meilenstein **M5**; Lagerplaner und Kalender aus Block E (Abschnitt 5). Konzept: `documentation/konzept/09-entwicklungsplan.md` (10.8),
`04-vereinssystem.md` (Lager, Solo-Lager), Architektur: `documentation/architecture/ecamp-integration.md`.

## 1. NPC-Abteilung Falkennest

Wer keiner Spielerabteilung angehört (gibt es ab Block D), ist automatisch Teil der **NPC-Abteilung
Falkennest**: die Eule (Mentorin) sowie **Luca** und **Ayla** (NPC-Jugendliche) auf der Lagerwiese
(`data/npcs/npc_luca.tres`, `npc_ayla.tres`). Sie sind im Lager dabei und stehen in der Lagerchronik.

## 2. Die 7 Schritte (Prüfung M5: `tests/integration/test_camp.gd`)

| Schritt | Im Spiel | Technik |
|---|---|---|
| 1. Lager auswählen | Lagerplanungs-Tafel beim Pfadiheim → «Dieses Lager planen» | `CampService.request_select`, Vorlage aus `data/camps/templates/*.json` |
| 2. Programm festlegen | Raster Lagertag × Block (Morgen, Nachmittag, Abend), Aktivität wählen und setzen; «Vorschlag übernehmen» | `request_set_block`, mindestens 3 Blöcke auf 2 Tage (`camp_rules.tres`) |
| 3. Material vorbereiten | Materialliste: vorhanden / fehlt, rot und grün | `CampTemplate.material_for`, `CampService.missing_material` |
| 4. Lager starten | Nur mit vollständigem Material; Lebensmittel gehen in die Lagerküche | `request_start`; Zelte, Fahne und Kochstelle erscheinen (`CampSite`) |
| 5. Aktivität durchführen | Jeder Block ist eine Mission im Tagebuch (Kategorie «camp») | Mission aus Aktivitätstyp (`data/camps/activity_types/`) |
| 6. Lager abschliessen | Abbau (Zelte, Aufräumen, Verabschieden), Belohnung, Lagerabzeichen, Lagerchronik | Quest `camp_abbau`, `CampService._finish` |
| 7. Fortschritt speichern | Lager läuft nach dem Neustart an derselben Stelle weiter; Chronik und Abzeichen bleiben | `CampState` im Spielstand, `CampService.resume` beim Laden |

Das Lager zählt in Programmblöcken, nicht in Echtzeit: Es geht nur weiter, wenn man spielt (Konzept:
«Lagerzeit läuft nur, wenn Teilnehmende online sind»).

## 3. Lagervorlage im eCamp-Format

`data/camps/templates/wochenendlager_falkennest.json` hat die Felder eines eCamp-Exports: `periods`
(Lagertage), `categories` (LS, LA, LP, ES), `activities`, `scheduleEntries` (Programmvorschlag) und
`materialItems` mit `gameItemId` (die vorgeschlagene Spalte im Fork). In Block E liefert der eCamp-Adapter
dieselbe Struktur – nur die Datenquelle wechselt (Entscheidung E-026).

Aus jeder Aktivität wird beim Laden der Daten eine Mission (`camp_<vorlage>_<aktivität>`). Welcher
Aktivitätstyp gilt, steht in der Aktivität (`activityType`) oder in der Zuordnung Kategorie → Typ
(`data/camps/category_mapping.tres`: ES → Kochen, LA → Geländespiel, LP → Lagerbau, LS → Knotenkurs).

| Aktivitätstyp | Mission |
|---|---|
| Geländespiel | Posten im Wald finden (Karte!), Zeichen holen, zur Lagerfahne bringen |
| Lagerbau | Sitzbank in der Bauzone bauen, Luca zeigen |
| Kochen | An der Kochstelle kochen, Ayla zum Essen rufen |
| Knotenkurs | Zwei Knoten an der Knotentafel, Luca zeigen |
| Nachtwanderung | Zur Aussicht auf dem Falkenhügel, Ayla erzählen |

## 4. Was man in `data/` verändern kann

- Neue Lager: weitere JSON-Datei in `data/camps/templates/` (gleiches Format, eigene `id`).
- Programm, Material, Motto, Lagertage: in der JSON-Datei.
- Missionen: `data/camps/activity_types/*.tres` (Ziele, XP, Fähigkeiten).
- Regeln: `data/camps/camp_rules.tres` (Blocknamen, Mindestprogramm, verbrauchte Kategorien, Belohnung,
  Abbau-Quest, NPC-Teilnehmende).
- Lagerabzeichen: `data/badges/lager_*.tres` mit Zähler `camp:<vorlage>`.
- Startdaten einmalig erzeugt mit `tools/data/make_camp_data.py` (nicht erneut laufen lassen).

## 5. Lagerfenster mit Reitern (Block E)

Während der Planung hat das Lagerfenster drei Reiter, während des Lagers zwei:

| Reiter | Inhalt |
|---|---|
| Programm | Raster Lagertag × Block wie bisher, Materialliste; im Lager: Programm mit ✓ (erledigt) und ▶ (jetzt) |
| Kalender | Eine Spalte pro Lagertag, Blöcke mit Uhrzeit und Kategorie-Kürzel, farbig wie im Lagerplaner (`CampCalendar`) |
| Lagerplaner | Verbindung zum Lagerplaner (eCamp auf dem Spielserver), «Im Lagerplaner speichern» |

Die Vorlagenliste ist nach Herkunft gruppiert: Vorlagen der Abteilung Falkennest, eigene Vorlagen,
Lager aus dem Lagerplaner. Ein Punkt oben zeigt, ob der Lagerplaner erreichbar ist (● / ○).

«In eCamp öffnen» gibt es bewusst nicht: Das Spiel kommt nie direkt an eCamp heran (E-036). Der Kalender
im Spiel zeigt dasselbe Programm. Das Spielkonto in eCamp ist pseudonym (Spielname, erfundene Adresse
`…@scoutgame.invalid`), angelegt von der Spiel-Brücke beim ersten Speichern.

Veränderbar: Uhrzeiten der Blöcke `data/camps/camp_rules.tres` (`slot_hours`), Blockdauer und erster
Lagertag `data/balancing/ecamp.tres` (`block_duration_hours`, `period_start_date`), Farben je Kategorie
`data/camps/category_mapping.tres` (`colors`).

Hinweis für den Export: JSON-Dateien müssen im Export-Filter enthalten sein (`data/camps/templates/*.json`).
