# Lager-Durchstich und NPC-Abteilung Falkennest

Stand: Block C, Meilenstein **M5**; Lagerplaner und Kalender aus Block E (Abschnitt 5). Konzept: `documentation/konzept/09-entwicklungsplan.md` (10.8),
`04-vereinssystem.md` (Lager, Solo-Lager), Architektur: `documentation/architecture/ecamp-integration.md`.

## 1. NPC-Abteilung Falkennest

Lager gibt es auf zwei Arten: selbst geplant (Abschnitte 2 bis 6) oder als [offenes Lager](#8-offene-lager-die-fuchsenrüti-e-145-e-146), bei dem man nur
mitmacht. Beide enden mit der [Taufe](#7-die-taufe-am-letzten-abend-e-144), wenn man noch keinen Pfadinamen hat.

Wer keiner Spielerabteilung angehört (gibt es ab Block D), ist automatisch Teil der **NPC-Abteilung
Falkennest**: die Eule (Mentorin) sowie **Luca** und **Ayla** (NPC-Jugendliche), im Tannental und im laufenden Lager
(`data/npcs/npc_luca.tres`, `npc_ayla.tres`). Sie sind im Lager dabei und stehen in der Lagerchronik.

## 2. Die 7 Schritte (Prüfung M5: `tests/integration/test_camp.gd`)

| Schritt | Im Spiel | Technik |
|---|---|---|
| 1. Lager auswählen | Lagerplanungs-Tafel beim Pfadiheim → «Dieses Lager planen» | `CampService.request_select`, Vorlage aus `data/camps/templates/*.json` |
| 2. Programm festlegen | Raster Lagertag × Block (Morgen, Nachmittag, Abend), Aktivität wählen und setzen; «Vorschlag übernehmen» | `request_set_block`, mindestens 3 Blöcke auf 2 Tage (`camp_rules.tres`) |
| 3. Material vorbereiten | Materialliste: vorhanden / fehlt, rot und grün | `CampTemplate.material_for`, `CampService.missing_material` |
| 4. Lager starten | Nur mit vollständigem Material; Lebensmittel gehen in die Lagerküche | `request_start`; `camp_platz`: einen Platz frei wählen, dort stehen dann Zelte, Fahne und Kochstelle (`CampSite`, [Bauen 1.4](bauen.md#14-das-lager-und-das-bauen)) |
| 5. Aktivität durchführen | Jeder Block ist eine Mission im Tagebuch (Kategorie «camp») | Mission aus Aktivitätstyp (`data/camps/activity_types/`) |
| letzter Abend | Nur ohne Pfadinamen: die Taufe (Abschnitt 7) | `CampBaptism`, Quest `camp_taufe` |
| 6. Lager abschliessen | Abbau (eigene Lagerbauten, Zelte, Aufräumen, Verabschieden), Belohnung, Lagerabzeichen, Lagerchronik | Quest `camp_abbau`, `CampService._finish` |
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
| Geländespiel | Posten in der Umgebung finden (Karte!), Zeichen holen, zur Lagerfahne bringen |
| Lagerbau | Sitzbank im Lager bauen, Luca zeigen ([Bauen 1.4](bauen.md#14-das-lager-und-das-bauen)) |
| Zeltbau | Zweierzelt im Lager aufstellen, Ayla zeigen |
| Kochen | An der Kochstelle kochen, Ayla zum Essen rufen |
| Knotenkurs | Zwei Knoten an der Knotentafel im Lager, Luca zeigen |
| Nachtwanderung | Zur höchsten Stelle der Umgebung, Ayla erzählen |

## 4. Was man in `data/` verändern kann

- Neue Lager: weitere JSON-Datei in `data/camps/templates/` (gleiches Format, eigene `id`).
- Programm, Material, Motto, Lagertage: in der JSON-Datei.
- Missionen: `data/camps/activity_types/*.tres` (Ziele, XP, Fähigkeiten).
- Regeln: `data/camps/camp_rules.tres` (Blocknamen, Mindestprogramm, verbrauchte Kategorien, Belohnung,
  Abbau-Quest, NPC-Teilnehmende).
- Lagerabzeichen: `data/badges/lager_*.tres` mit Zähler `camp:<vorlage>`.
- Startdaten einmalig erzeugt mit `tools/data/make_camp_data.py` (nicht erneut laufen lassen).

## 5. Lagerfenster mit Reitern (Block E)

Während der Planung hat das Lagerfenster fünf Reiter, während des Lagers zwei (Programm, Kalender):

| Reiter | Inhalt |
|---|---|
| Programm | Raster Lagertag × Block wie bisher, Materialliste; im Lager: Programm mit ✓ (erledigt) und ▶ (jetzt) |
| Kalender | Eine Spalte pro Lagertag, Blöcke mit Uhrzeit und Kategorie-Kürzel, farbig wie im Lagerplaner (`CampCalendar`) |
| Ämtli | Wer macht Küche, Feuer, Material, Sanität (Abschnitt 6) |
| Budget | Lagerbeitrag einstellen, Einnahmen, Ausgaben, Überschuss (Abschnitt 6) |
| Lagerplaner | Verbindung zum Lagerplaner (eCamp auf dem Spielserver), «Im Lagerplaner speichern», Export als eigene Vorlage |

Die Vorlagenliste ist nach Herkunft gruppiert: Vorlagen der Abteilung Falkennest, eigene Vorlagen,
Lager aus dem Lagerplaner. Ein Punkt oben zeigt, ob der Lagerplaner erreichbar ist (● / ○).

«In eCamp öffnen» gibt es bewusst nicht: Das Spiel kommt nie direkt an eCamp heran (E-036). Der Kalender
im Spiel zeigt dasselbe Programm. Das Spielkonto in eCamp ist pseudonym (Spielname, erfundene Adresse
`…@scoutgame.invalid`), angelegt von der Spiel-Brücke beim ersten Speichern.

Veränderbar: Uhrzeiten der Blöcke `data/camps/camp_rules.tres` (`slot_hours`), Blockdauer und erster
Lagertag `data/balancing/ecamp.tres` (`block_duration_hours`, `period_start_date`), Farben je Kategorie
`data/camps/category_mapping.tres` (`colors`).

## 6. Ämtli, Lagerbudget und eigene Vorlagen (Block E, E-037)

**Ämtli** (Reiter «Ämtli»): Küche, Feuer, Material und Sanität werden verteilt – an sich selbst oder an Luca,
Ayla und die Eule. Höchstens 2 Ämtli pro Person, selbst mindestens 1. Eigene Ämtli stehen im Lager als
Aufgabe im Tagebuch:

| Ämtli | Aufgabe im Lager | Posten auf dem Lagerplatz |
|---|---|---|
| Küche | Abwaschen, Ayla Bescheid geben | Abwasch neben der Kochstelle |
| Feuer | Feuerholz bereitlegen, Luca Bescheid geben | Feuerholz |
| Material | Materialzelt ordnen, Luca melden, was fehlt | Materialzelt |
| Sanität | Sanitätskiste prüfen, Ayla zeigen, wo das Pflaster ist | Sanitätskiste |

Ämtli der NPCs kommen beim Lagerstart als Meldung. Nicht erledigte Ämtli fallen am Schluss weg (keine
Strafe); die Lagerchronik zeigt, wer welches Ämtli hatte (✓ = erledigt).

**Lagerbudget** (Reiter «Budget», `CampBudget`): Einnahmen = Lagerbeitrag × Teilnehmende (man selbst + 3 NPCs)
+ Zustupf vom Dorf. Ausgaben = Platzmiete × Lagertage + Lebensmittel (Einkaufspreis) + Programm-Material
× Blöcke. Das Lager startet nur, wenn das Budget aufgeht. Beim Start zahlt man den eigenen Beitrag und bekommt
die mitgebrachten Lebensmittel aus der Lagerkasse zurück. Am Schluss geht der Überschuss in die
Vereinskasse (ohne Spielerabteilung: bleibt bei der Falkennest). Ist der Überschuss klein (≤ 15 Batzen),
gibt es den Bonus «Faires Lagerbudget».

Beispiel Wochenendlager Falkennest mit Vorschlag (4 Blöcke), Beitrag 10: Einnahmen 40 + 20 = 60, Ausgaben
20 + 12 + 8 = 40, Überschuss 20. Mit Beitrag 5 geht es genau auf (fair).

**Eigene Vorlagen** (Reiter «Lagerplaner» → «Als Vorlage für Solo speichern», `CampExport`): Speichert das
geplante Lager mit dem eigenen Programm als JSON im eCamp-Format unter `user://camp_templates/eigen_….json`.
Im Solo-Spiel erscheint es an der Tafel unter «Eigene Vorlagen» – so kann man ein Lager aus dem Lagerplaner
auch offline spielen.

Veränderbar in `data/camps/camp_rules.tres`: `max_duties_per_person`, `min_own_duties`, `contribution_min`,
`contribution_max`, `contribution_step`, `contribution_default`, `village_subsidy`, `rent_per_day`,
`program_cost_per_block`, `fair_surplus_max`, `fair_budget_xp`, `fair_budget_skills`. Ämtli:
`data/camps/duties/*.tres` (Name, Beschreibung, Quest, wer es zuerst hat), Aufgaben `data/quests/camp/aemtli_*.tres`,
Lebensmittelpreise `buy_price` in `data/items/`.

Hinweis für den Export: JSON-Dateien müssen im Export-Filter enthalten sein (`data/camps/templates/*.json`).

## 7. Die Taufe am letzten Abend (E-144)

Wer noch keinen Pfadinamen hat, wird im ersten Lager getauft: nach dem letzten Programmpunkt, vor dem Abbau. So kennt man die Leute schon, und der
Name ist der Höhepunkt des Lagers statt ein Schritt der Anleitung. Im Programm steht nur «Letzter Abend: Lagerfeuer», mehr verrät es nicht.

| # | Was tun |
|---|---|
| 1 | Sich ans Lagerfeuer setzen → Filmszene: Es wird Nacht, eine Eule ruft |
| 2–4 | Allein den Lichtern nach: drei Fackeln anzünden (**Mut**, **Achtsamkeit**, **Freundschaft**) |
| 5 | Im Taufkreis den Becher trinken |
| 6 | Vor die Eule treten und den Pfadinamen aus der Liste wählen → Filmszene: Alle rufen ihn |
| 7 | Die Eule gratuliert, danach beginnt der Abbau |

Belohnung: 90 XP, Team, Abzeichen «Pfadiname».

- **Der Platz:** Der Server stellt den Taufplatz am letzten Abend selbst auf, rund 45 m neben dem Lager. `CampBaptism.find_spot` probiert Richtungen durch und
  nimmt die ruhigste Stelle: eben, frei, möglichst zwischen Bäumen. Zieht das Lager um, zieht er mit; nach dem Laden steht er wieder da.
- **Wer schon einen Namen hat,** merkt nichts davon: Nach dem letzten Programmpunkt kommt direkt der Abbau. Alte Spielstände behalten ihren Namen.
- **Mitspieler** sehen Fackeln und Runde nur bei ihrer eigenen Taufe.

Veränderbar: Quest, Bauplan und Abstand in `data/camps/camp_rules.tres` (`baptism_quest`, `baptism_building`, `baptism_distance`), Namen in
`data/story/pfadinamen.tres`. Technik der Nacht und der Filmszenen: [Hauptgeschichte, Abschnitt 4](hauptgeschichte.md#4-pfadiname).
Tests: `tests/integration/test_camp_baptism.gd`.

## 8. Offene Lager: die Fuchsenrüti (E-145, E-146)

Im Fuchsenwald, westlich der Abteilungswiese (−122/60), wohnen sechs Leute, die wie Spielerinnen und Spieler aussehen und leben. Sie haben keine
Abteilung und machen Lager für alle, die auch keine haben.

| Figur | Wer | Im Lager |
|---|---|---|
| **Zimt** | leitet die Lager, steht meistens bei der Lagertafel | Leitung, Abschied |
| **Moos** | kocht immer zu viel, hütet das Dorffeuer | Kochstelle |
| **Pixel** | baut am vierten Haus, das nie fertig wird | Einrichten, Knoten |
| **Kiwi** | ist immer am Rennen, kommt auch als Begleitung mit | Geländespiel |
| **Tinte** | schreibt das Lagerbuch | Geschichten, Nachtwanderung |
| **Lio** | erst seit einer Woche da, wohnt noch im Zelt, hat noch keinen Pfadinamen | Feuerholz |

**Das Dorf** hat drei fertige Häuser und einen Rohbau aus denselben Teilen wie jedes [Heim](heime.md), dazu Feuerstelle, Küche, Werkbank, Knotentafel, Übungsposten,
Vereinstafel, Dorftafel und Lagertafel. Jede Figur hat einen Tagesplan; am Mittag und am Abend sitzen alle am Feuer. Auf dem Dorfplatz, dem
Lagerplatz (−172/62) und dem Taufkreis (−217/62) kann niemand etwas bauen (`TerrainPad.reserved`).

**So macht man mit:** Lagertafel im Dorf oder Gespräch mit Zimt → «Offene Lager ansehen» → «Mitmachen». Das Lager beginnt sofort. Man plant nichts, bringt
nichts mit und zahlt nichts.

| Lager | Motto | Programm |
|---|---|---|
| Schnupperlager | Einmal Lagerluft | Kochen, Geschichten am Feuer, Geländespiel |
| Werklager | Was hält, das hält | Einrichten, Knoten, Feuerholz, Kochen |
| Fuchsennacht | Auf leisen Pfoten | Geländespiel, Kochen, Nachtwanderung |

- **Bedingungen:** Ausbildung fertig (`main_1_6`), keine eigene Abteilung, kein anderes Lager am Laufen. Wer eine Abteilung hat, liest einen Hinweis und plant dort
  selbst.
- **Alle drei stehen immer offen,** beliebig oft. Es gibt keine Termine, die man verpassen kann.
- **Früher gehen** kostet nichts (im gleichen Fenster, mit Rückfrage). Die Lageraufgaben fallen weg, mitmachen darf man jederzeit wieder.
- **Am Schluss:** Zelte abbauen, aufräumen, sich von Zimt verabschieden. 120 XP, 15 Batzen, ein Eintrag in der Lagerchronik; es zählt als Lager für die Abzeichen.
- **Zusammen:** Jede Person hat ihr eigenes Lager am selben Platz und sieht nur ihre Kopie, weil jede an einer anderen Stelle im Programm ist. Die anderen
  Spielfiguren sieht man trotzdem.

**So funktioniert es**

| Teil | Datei |
|---|---|
| Gastgeber: Leitung, Orte, Bedingungen, Belohnung, Texte | `data/camps/hosts/fuchsenrueti.tres` (`CampHostData`) |
| Die Lager | `data/camps/templates/*.json` mit `"host": "fuchsenrueti"`, gleiches Format wie eigene Lager |
| Programmpunkte | `data/camps/activity_types/offen_*.tres` |
| Abschluss | `data/quests/camp/offen_abschluss.tres` |
| Mitmachen, verlassen, abschliessen (Server) | `CampService.request_join`, `request_quit`, `_finish` |
| Lagerplatz | `scenes/camp/camp_site_fuchsenrueti.tscn`, `OpenCampSite` |
| Fenster | `scripts/ui/open_camp_panel.gd` |
| Dorf | `scenes/world/places/fuchsenrueti.tscn`, geschrieben von `tools/world/make_story_places.py` |
| Leute und Tagespläne | `data/npcs/npc_zimt.tres` usw., `data/npc_schedules/`, geschrieben von `tools/data/make_player_npcs.py` |

**Ein weiteres offenes Lager:** eine JSON-Datei kopieren, `id`, Titel und Programm ändern. Es erscheint von selbst an der Tafel. **Ein weiterer Gastgeber:** eine zweite
Datei in `data/camps/hosts/`, dazu Lagertafel mit derselben `host_id` und zwei Baupläne für Lager- und Taufplatz.

Figuren wie Spielfiguren: `NpcData.look` (`CharacterLook`) statt eines eigenen Modells. Alles, was man im Spiel anziehen kann, geht auch hier.
Tests: `tests/integration/test_open_camps.gd`.
