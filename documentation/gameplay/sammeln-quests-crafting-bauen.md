# Sammeln, Rucksack, Quests, Crafting und Bauen

Stand: Block A, Wochen 2–4 des [Entwicklungsplans](../konzept/09-entwicklungsplan.md).
Ziel: «Gesammeltes Material wird zu einem benutzbaren Gebäude» – und drei kleine Quests führen durch alles.

## Der Grundgedanke: Anfrage → Prüfung → Ergebnis

Alles, was den Spielstand ändert (Rucksack, Quests, Gebäude), läuft über den **`Server`-Autoload**
(`scripts/multiplayer/server.gd`, Entscheidung E-016). Ein Objekt in der Welt ändert nie selbst den Rucksack,
sondern fragt den Server:

```
Spieler drückt E am Holzstapel
  → GatherPoint ruft Server.request_gather(player_id, self)
      → Server prüft: Spieler nah genug? Stapel nicht leer? Platz im Rucksack?
      → ja: Holz in den Rucksack, Stapel leeren, Quest-Fortschritt prüfen, Meldung «+2 Holz»
      → nein: Meldung mit dem Grund, z. B. «Kein Platz im Rucksack.»
```

Im Solo-Spiel läuft der Server im selben Programm. In Block B (Woche 7) werden aus diesen Funktionen
Netzwerk-Anfragen (RPC) – die Prüfungen bleiben gleich.

| Anfrage | Prüft | Ergebnis |
|---|---|---|
| `request_gather` | Abstand, Sammelpunkt voll, Platz im Rucksack, Schlagtempo | Schlag zählt; beim letzten: Gegenstände, Sammelpunkt wächst nach |
| `request_harvest` | Abstand, Baum/Stein noch da, Platz im Rucksack, Schlagtempo | Baum fällt, Stamm zerlegt oder Stein weg → [Ressourcen abbauen](ressourcen-abbauen.md) |
| `request_talk` | Abstand zur Figur | Text + angebotene Quests, Quest-Ereignis «gesprochen» |
| `request_accept_quest` | Auftraggeber in der Nähe, Vorbedingungen erfüllt | Quest aktiv |
| `request_interact` | Abstand | Quest-Ereignis «benutzt» (Feuerschale, Tafel …) |
| `request_reach_location` | Spieler steht wirklich im Bereich | Quest-Ereignis «Ort erreicht» |
| `request_craft` | Werkbank in der Nähe, Zutaten vorhanden, Platz für Ergebnis | Zutaten weg, Ergebnis da |
| `request_build` | Abstand, Gelände und Nachbarn, Platz frei, Material vorhanden | Material weg, Gebäude steht |

## Überblick: Welche Datei macht was?

| Datei | Aufgabe |
|---|---|
| `autoload/game_data.gd` | Lädt alle Daten aus `data/` beim Start; Zugriff per ID, z. B. `GameData.get_item("holz")` |
| `scripts/inventory/inventory.gd` | Rucksack-Logik: Stapel, Plätze, «ganz oder gar nicht» |
| `scripts/multiplayer/server.gd` | Alle Anfragen (siehe Tabelle oben), Spielerzustände |
| `scripts/world/gather_point.gd` | Sammelpunkt (Totholz, Steine, Brennnesseln, Beeren), wächst nach |
| `scripts/npc/npc.gd` + `scenes/npc/npc.tscn` | Figur mit Namen; Gespräch öffnet das Dialogfenster |
| `scripts/quests/quest_log.gd` | Quest-Tagebuch eines Spielers: aktive Quests, Schritt, Fortschritt |
| `scripts/quests/objectives/*.gd` | Je ein Zieltyp pro Datei (Liste unten) |
| `scripts/world/quest_location.gd` | Unsichtbarer Bereich für das Ziel «Ort erreichen» |
| `scripts/crafting/crafting_station.gd` | Werkbank; öffnet das Herstellen-Fenster |
| `scripts/building/build_zone.gd` | Bereich, in dem gebaut werden darf |
| `scripts/building/build_rules.gd` | «Darf hier gebaut werden?» – gleiche Prüfung für Vorschau und Server |
| `scripts/building/build_placer.gd` | Bauvorschau (grün/rot), Drehen, Bestätigen |
| `scripts/ui/*_panel.gd` | Fenster: Rucksack, Dialog, Laden … (alle erben von `MenuPanel`) |
| `scripts/ui/tile_panel.gd` | Grundform von Baumenü (`build_menu_panel.gd`) und Herstellen (`crafting_panel.gd`): Bilder mit Angaben darunter |
| `scripts/ui/quest_tracker.gd`, `notification_feed.gd` | Quest-Anzeige oben links, Meldungen rechts |
| `scripts/ui/journal_panel.gd` | Tagebuch (J): «Zuerst: Start-Quests» (bis die Ausbildung fertig ist), Hauptgeschichte, allgemeine Quests, Erledigtes |
| `scripts/quests/quest_markers.gd` | Markierungen in der Welt: «!» neue Quest, «▼» mit Entfernung über dem aktuellen Ziel |
| `scripts/ui/safety_hints.gd` | Sicherheitshinweise beim ersten Feuer / ersten Schnitzen oder Sägen |
| `scripts/ui/pause_menu_panel.gd` | Pausenmenü (Esc): Weiterspielen, Pass, Aussehen, Bücher, Einstellungen, Steuerung, Spiel verlassen (ins Startmenü), Beenden |
| `scripts/ui/settings_panel.gd` | «Einstellungen» im Pausenmenü: führt zu Grafik, Ton und Bedienungshilfen. Neue Einstellungsfenster kommen hier dazu |
| `scripts/ui/quest_banner.gd` | Banner «Aufgabe erledigt!» mit Belohnung |
| `scripts/ui/world_effects.gd`, `floating_text.gd` | Effekte: Gebäude poppt auf, «+2 Holz» schwebt über dem Sammelpunkt |
| `scripts/utils/input_names.gd` | Lesbare (deutsche) Tastennamen aus der Eingabebelegung |
| `tests/integration/test_hud_feedback.gd` | Tests für Pausenmenü, Banner und Effekte |
| `tests/unit/test_inventory.gd`, `test_quest_log.gd`, `test_game_data.gd` | Unit-Tests |
| `tests/integration/test_quest_playthrough.gd` | Spielt alle drei Quests in der echten Spielwelt durch |
| `tests/visual_tour.tscn` | Bildertour: speichert Bildschirmfotos aller Fenster (braucht Grafik) |
| `scripts/debug/playtest_session.gd` | Spieltest-Modus (`-- --spieltest`), siehe [Spieltests](../spieltests/README.md) |
| `scripts/debug/test_world.gd` | Testwelt: alles offen zum Ausprobieren, siehe [Testwelt](../tutorials/testwelt.md) |

## Steuerung (neu)

| Aktion | Tastatur/Maus | Gamepad | Eingabebelegung |
|---|---|---|---|
| Rucksack öffnen/schliessen | Tab oder I | Y / Dreieck | `toggle_inventory` |
| Tagebuch öffnen/schliessen | J | Steuerkreuz links | `toggle_journal` |
| Pfadi-Pass (Rang, Fähigkeiten, Abzeichen) | P | über das Pausenmenü | `toggle_profile` |
| Baumenü öffnen/schliessen | B | Back/Select | `toggle_build_menu` |
| Abtauchen | C oder Strg | B / Kreis | `dive` ([Tauchen](schwimmen-und-tauchen.md)) |
| Nächstes Dorf zeigen | N | rechten Stick drücken | `next_village` ([Orientierung](orientierung.md)) |
| Minikarte ein- und ausblenden | H | – | `toggle_minimap` |
| Umsehen, ohne zu gehen | V | – | `toggle_free_look` |
| Vollbild ein- und ausschalten | F11 oder Alt+Enter | – | `toggle_fullscreen` |
| Minikarte zoomen | Bild hoch / Bild runter, Num + / − | – | `minimap_zoom_in`, `minimap_zoom_out` |
| Gebäude drehen (15°) | R | rechte Schultertaste | `build_rotate` |
| Gebäude platzieren | Linksklick | X / Quadrat | `build_confirm` |
| Bauen abbrechen | Rechtsklick oder Esc | B / Kreis | `build_cancel` |
| Eigenes Gebäude abbauen (davor stehen) | X | Steuerkreuz rechts | `dismantle` |
| Fenster schliessen / Pausenmenü | Esc oder «Schliessen» | – | `release_mouse` |

Solange ein Fenster offen ist, steht die Figur still und die Maus ist frei (Signal `Events.menu_toggled`).
Im Baumodus rückt die Kamera über die rechte Schulter, damit die Figur die Vorschau nicht verdeckt.

**Abbauen:** Steht die Figur vor einem eigenen Gebäude, zeigt der Hinweis zusätzlich «[X] Abbauen». Das
Material kommt ganz zurück (`dismantle_refund_ratio` in `rules.tres`, Konzept: Experimentieren wird nicht
bestraft). Ob man darf, entscheidet der Server mit `scripts/save/permissions.gd`: eigene Gebäude ja, fremde
nur, wenn der Besitzer sie für alle freigegeben hat (Feld `access` = `all`; ein Menü dafür folgt mit
Gruppen/Abteilungen), Welt- und Abteilungsbauten nie.

## Daten – was du ohne Programmieren ändern kannst

Alle Dateien sind Godot-Ressourcen (`.tres`) und lassen sich im Inspektor bearbeiten. **Dateiname = ID**
(wird von `test_game_data.gd` geprüft).

| Ordner | Inhalt | Wichtige Felder |
|---|---|---|
| `data/items/` | Gegenstände | `display_name`, `max_stack`, `color` (Platzhalter fürs Symbol), Preise |
| `data/gathering/` | Was ein Sammelpunkt gibt | `item`, `amount`, `respawn_seconds` (Standard 300 = 5 Min.), `hits_by_hand`, `hits_with_tool`, `tools` |
| `data/harvest/` | Bäume und Steine der Landschaft | Schläge, Ertrag, Wachstum → [Ressourcen abbauen](ressourcen-abbauen.md) |
| `data/handwork/` | Bewegung und Werkzeug bei Arbeitsstellen, beim Herstellen und bei der Pferdepflege | `move`, `tool`, `seconds`, `used_at` |
| `data/work_tools/` | Werkzeuge, die am Ort bereitliegen (nie im Rucksack) | `model` |
| `data/recipes/` | Werkbank-Rezepte | `ingredients`, `result`, `station_id`, `required_skill`, `required_level` |
| `data/buildings/` | Baupläne | `costs`, `scene`, `footprint` (Grösse der Grundfläche für die Platzprüfung) |
| `data/npcs/` | Figuren | `display_name`, `greeting`, `model`, `held_item` |
| `data/safety_hints/` | Sicherheitshinweise (Konzept 6) | `title`, `text`; Rezepte verweisen mit `safety_hint_id`, die Feuerstelle ebenso |
| `data/quests/<kategorie>/` | Quests | Ziele, Belohnung, `required_quests`, Texte (`summary`: ein Satz für die Start-Quests im Tagebuch); «Nur zu bestimmten Zeiten»: `only_weekdays`, `only_from_hour`/`only_to_hour`, `only_weathers` ([Alltagssysteme 6](alltagssysteme.md#quests-nur-zu-bestimmten-zeiten)) |
| `data/balancing/rules.tres` | Allgemeine Regeln | `backpack_slots` (30), `max_use_distance` (3.5 m), `max_station_distance`, `max_build_distance` (10 m), `dismantle_refund_ratio` (1.0 = alles zurück) |
| `data/balancing/camera.tres` | Kamera | neu: `build_shoulder_offset` (1.2 m) |

### Zieltypen für Quests

| Typ | Datei | Erfüllt, wenn … |
|---|---|---|
| Sammeln | `collect_objective.gd` | genug vom Gegenstand im Rucksack ist |
| Bringen | `deliver_objective.gd` | man mit den Gegenständen mit der Figur spricht (sie werden abgegeben) |
| Sprechen | `talk_objective.gd` | man mit der Figur spricht |
| Ort erreichen | `go_to_objective.gd` | man einen `QuestLocation`-Bereich betritt |
| Karte lesen | `map_objective.gd` | man die gesuchte Stelle auf der Karte anklickt ([Minispiele](minispiele.md)) |
| Benutzen | `interact_objective.gd` | man ein Objekt mit passender `interaction_id` benutzt (optional mit `required_tool` im Rucksack) |
| Herstellen | `craft_objective.gd` | man genug davon an der Werkbank hergestellt hat |
| Bauen | `build_objective.gd` | man das Gebäude gebaut hat |
| Dorf besuchen | `visit_village_objective.gd` | man irgendein Dorf im offenen Land betritt |
| Bau des Tals | `project_objective.gd` | die Baustelle des ganzen Tals (z. B. Hängebrücke) fertig ist |
| Reihenfolge | `sequence_objective.gd` | man mehrere Stellen in der richtigen Reihenfolge benutzt; ein Fehler beginnt von vorn |
| Knoten zeigen | `knot_exam_objective.gd` | man der Figur einen der Knoten ohne Tipp vorführt ([Minispiele](minispiele.md)) |

**Hinweis der Figuren (`reminder`):** Wer in einem laufenden Schritt vorkommt oder die Aufgabe vergeben hat, sagt beim Ansprechen, was als
Nächstes zu tun ist, statt des üblichen Grusses. Den Text legt `reminder` am Ziel fest; ohne eigenen Text baut ihn der Server aus der
Beschreibung des Ziels. Hat die Figur gerade etwas Eigenes zu sagen (Tageszeit, Szene), hängt sie es an.

**Rückmeldung beim Benutzen von Arbeitsstellen** (`TaskSpot`, z. B. Äste, Teigtisch, Abfall): Wer [E] drückt,
sieht immer eine Meldung. Klappt es, steht «Erledigt: <Ziel>» rechts. Klappt es nicht, sagt der Server warum
(`Server._why_interaction_useless`):

| Meldung | Wann |
|---|---|
| «Werkzeug benötigt: <Gegenstand>» | Das Ziel ist dran, aber `required_tool` fehlt im Rucksack |
| «Zuerst: <aktuelles Ziel>» | Die Stelle gehört zu einem späteren Ziel der laufenden Aufgabe (Reihenfolge!) |
| «Hier hast du schon alles erledigt.» | Die Stelle ist in der laufenden Aufgabe schon abgehakt |
| «Dafür brauchst du zuerst die Aufgabe «<Titel>» von <Figur>.» | Keine laufende Aufgabe braucht die Stelle |

Werkzeug verlangen: im Ziel «interact» der Quest-Datei `required_tool` auf einen Gegenstand aus `data/items/`
setzen (das Werkzeug wird nicht verbraucht). Objekte mit eigener Wirkung (Tafel, Laterne) melden nichts,
weil dort ja immer etwas passiert – nur Interactables mit `quest_only = true` (setzt `TaskSpot` selbst) erklären sich.
Test: `tests/integration/test_interaction_feedback.gd`.

**Wann gibt es [E], und wann liegt etwas da?** Den Hinweis [E] zeigt eine Arbeitsstelle nur, wenn eine eigene Aufgabe genau auf
sie wartet; im Lager nur im eigenen. In einer Spielgruppe gibt es ihn auch sonst, weil man anderen helfen kann. Die Meldungen
oben sieht man darum vor allem in der Gruppe oder wenn ein Werkzeug fehlt. Was zu sehen ist, bestimmen zwei Schalter am `TaskSpot`:

| Schalter | Ohne Aufgabe | Mit Aufgabe | Nach dem Benutzen | Beispiele |
|---|---|---|---|---|
| keiner | zu sehen | zu sehen | bleibt | Teigtisch, Ofen |
| `clears_away` | zu sehen | alle Stücke, [E] nur am aktuellen | weg, bis es die Aufgabe wieder gibt (`cooldown_minutes` der Quest) | Äste, Abfall, Laub |
| `only_when_needed` | unsichtbar | nur, wenn die Stelle gerade dran ist | weg | Ferkel, Steinplätze der Geschichte |

`clears_away` ist in `task_branches.tscn` und `task_litter.tscn` schon eingeschaltet, gilt also für jede Stelle mit diesen Szenen.
Beides gilt für jede Person einzeln: Massgebend ist das eigene Quest-Tagebuch, der Server prüft beim Benutzen selbst. Wer Abfall
aufhebt, nimmt ihn den anderen nicht weg. Tests: `tests/integration/test_quest_items.gd` (zwei Personen),
`test_camp_building.gd` (Abfall im Lager).

Designregeln aus dem Konzept (Kapitel 6), geprüft durch `test_game_data.gd`: jede Quest hat mindestens
zwei verschiedene Zieltypen und höchstens ein Sammelziel.

### Orientierung: Markierungen und Tagebuch

- **«!» (gelb)** über einer Figur: Sie hat eine Quest, die du jetzt annehmen kannst. Man sieht es wie den Namen bis 22 m
  ([Orientierung](orientierung.md)).
- **«▼» (blau)** über dem Ziel des aktuellen Schritts – Figur, Objekt, Ort, Werkbank oder Lager. Ab 8 m
  Entfernung steht die Distanz darüber; das Zeichen ist auch durch Hindernisse sichtbar.
  Sammelziele haben keine Markierung (die Beschreibung sagt, wo man suchen soll).
- Form und Farbe unterscheiden sich, damit auch farbenblinde Spielerinnen und Spieler sie auseinanderhalten.
- Einstellbar im Inspektor des Nodes `QuestMarkers` (`scenes/main/main.tscn`): `marker_height`, `show_distance_from`.

### Arbeiten mit Werkzeug (E-139)

Bei jeder Arbeit hält die Figur, was dazu passt. Was im Rucksack ist (Beil, Pickel, Säge), hat Vorrang. Sonst nimmt sie das Werkzeug, das bereitliegt:

| Arbeit | Bewegung | Werkzeug | Eingetragen in |
|---|---|---|---|
| Schaf scheren | `shear` | Schermaschine | `data/gathering/schaf_scheren.tres` |
| Kuh und Ziege melken | `milk` | beide Hände, auf dem Schemel | `data/gathering/*_melken.tres` |
| Schilf und Heublumen schneiden | `cut` | Sichel | `data/harvest/` |
| Pilze schneiden, Harz abkratzen | `cut` | Taschenmesser | `data/harvest/` |
| Kräuter, Nesseln, Brombeerranken | `cut` | Gartenschere | `data/harvest/`, `data/gathering/`, `data/handwork/schneiden.tres` |
| Bergkristall, Reparaturen, Werkbank | `hammer` | Hammer | `data/harvest/`, `data/handwork/haemmern.tres` |
| Ausmisten und heuen / Laub rechen | `fork` / `sweep` | Heugabel / Rechen | `data/handwork/gabeln.tres`, `rechen.tres` |
| Pferde putzen | `brush` | Bürste | `data/handwork/striegeln.tres` |
| Kochen am Feuer | `stir` | Kochlöffel | `data/handwork/ruehren.tres` |
| Teig kneten, nähen | `knead` | Hände | `data/handwork/kneten.tres` |

**Neue Arbeitsstelle:** ihre `interaction_id` bei der passenden Tätigkeit unter `used_at` eintragen. **Neues Werkzeug:** Datei in `data/work_tools/` mit
einem Modell, dessen Griff im Ursprung liegt und das nach +Y zeigt. **Fester Arbeitsplatz:** Knoten `WorkPlace` (`Marker3D`, −Z = Blickrichtung) in der Szene
des Sammelpunkts. Beides prüft `tests/integration/test_handwork.gd`.

### Rückmeldung (damit sich Sammeln und Bauen gut anfühlen)

- Sammelpunkt: Der volle Teil (`Full`) schrumpft beim Sammeln weg, der abgesammelte Zustand bleibt sichtbar (Strauch ohne
  Beeren, geschnittene Nesseln, einzelne Zweige); beim Nachwachsen kommt er mit leichtem Überschwingen zurück;
  darüber schwebt «+2 Holz» auf.
- Gebäude: poppt beim Bauen von 30 % auf volle Grösse (`WorldEffects` in `scenes/main/main.tscn`:
  `pop_duration`, `pop_start_scale`).
- Quest abgeschlossen: Banner oben in der Mitte mit Titel und Belohnung (`QuestBanner` im HUD:
  `visible_seconds`).
- Das Pausenmenü (Esc) führt mit «Steuerung» zu allen Tasten. Dort kann man sie auch ändern
  ([Fenster «Steuerung»](bewegung-kamera-interaktion.md#fenster-steuerung-pause-und-startmenü--einstellungen)). Die Welt läuft im Hintergrund weiter (wie später im Mehrspieler-Modus).

### Sicherheitshinweise

Konzept 6 verlangt beim ersten Mal einen kurzen, freundlichen Hinweis, wo eine Tätigkeit im echten Leben
gefährlich sein kann. Umgesetzt: Feuer anzünden (`feuer`), Schnitzen und Sägen an der Werkbank
(`werkzeug`). Jeder Hinweis erscheint einmal pro Spielsitzung; gespeichert wird das mit den Einstellungen
(Block B). Neuer Hinweis: Datei in `data/safety_hints/` anlegen und die ID beim Rezept bzw. Objekt eintragen.

### Die drei Test-Quests

1. **Feuerholz fürs Falkennest** (Förster Rüegg, Waldrand): 5 Holz schlagen → der Eule bringen →
   Feuerschale beim Pfadiheim anzünden → Rüegg berichten. Belohnung: 3 Bretter.
2. **Der Blick vom Aussichtspunkt** (Eule, nach Quest 1): auf das Plateau steigen → Tafel lesen →
   der Eule erzählen. Belohnung: 2 Seile, 4 Fasern.
3. **Eine Bank vor dem Haus** (Eule, nach Quest 2, nur mit eigenem Grundstück: `needs_own_plot`): 2 Bretter an der Werkbank herstellen →
   Sitzbank bauen, wo sie einem gefällt → der Eule zeigen. Belohnung: 2 Zeltpflöcke, 4 Steine.

## Wie man etwas Neues hinzufügt

- **Neuer Gegenstand:** Eine Datei in `data/items/` kopieren, umbenennen, `id` = Dateiname setzen.
- **Neues Rezept:** Datei in `data/recipes/` kopieren; Zutaten und Ergebnis zeigen auf Gegenstände.
- **Neuer Sammelpunkt:** Datei in `data/gathering/` anlegen und eine der Szenen
  `scenes/world/common/gather_*.tscn` in die Welt ziehen (oder eine neue mit anderem Aussehen bauen).
  Fertige Modelle ohne Sammelpunkt: `gather_mushrooms.glb` und `gather_herbs.glb` in `assets/models/gathering/`. Ihnen
  fehlen noch Gegenstand, Sammelregel und Verwendung.
- **Neue Quest:** Eine Quest in `data/quests/` kopieren. Ziele im Inspektor unter `objectives` hinzufügen.
  Für «Benutzen» bekommt das Objekt in der Welt dieselbe `interaction_id` (bei Tafeln und Laternen/Feuern
  heisst das Feld `quest_interaction_id`). Danach die GUT-Tests laufen lassen – sie melden fehlende Figuren
  oder Gegenstände.
- **Neues Gebäude:** Szene in `scenes/buildings/` bauen (StaticBody3D mit Kollision), dann eine Datei in
  `data/buildings/` mit `scene`, `costs` und passender `footprint`.

## Persönliche Truhe (E-083)

Truhen stehen beim Pfadiheim, auf dem Dorfplatz von Lindwil und als Bauelement «Truhe» in Eigenheimen. Alle zeigen denselben Inhalt, und nur
man selbst sieht ihn. Platz: `chest_slots` in `data/balancing/rules.tres` (200).

- **Voller Rucksack:** Belohnungen, Geschichts-Gegenstände und gefangene Fische landen in der Truhe, mit Meldung. Dafür wächst sie notfalls
  über 200 Plätze hinaus; selbst einlagern geht dann erst wieder, wenn Platz ist.
- Beim Sammeln und Herstellen gilt weiter: Ohne Platz im Rucksack geht es nicht.
- Aufgaben und Rezepte zählen nur, was im Rucksack ist.
- Code: `scripts/inventory/chest_service.gd` (Server, prüft Menge und Nähe), `scripts/ui/chest_panel.gd` (Fenster).
- **Weitere Truhe aufstellen:** `scenes/interactables/personal_chest.tscn` in die Welt ziehen, Gruppe `snap_to_ground`.
- **Belohnung im Code geben:** `inventory.add_or_overflow(…)` statt `add(…)`, dann geht nichts verloren.

## Bekannte Grenzen (bewusst vereinfacht für Block A)

- Sitzbank und Feuerstelle sind sofort fertig. Bauetappen und Mithelfen gibt es bei Bauprojekten
  ([Gemeinsames Bauen](gemeinsames-bauen.md)). Wo gebaut werden darf und was geplant ist: [Bauen](bauen.md).
- Symbole der Gegenstände sind Farbflächen; echte Symbole kommen mit dem Kunststil (Block C).
