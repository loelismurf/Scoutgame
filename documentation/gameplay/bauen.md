# Bauen

Wo, was und wie man baut. Entscheidungen: [E-029, E-046, E-048, E-069, E-096 und E-155](../architecture/entscheidungen.md).
Eigenheim und Pfadiheim, Teil für Teil gebaut, haben ein eigenes Dokument: [Heime](heime.md).

## Kurz gesagt

Gebaut wird **nur auf eigenem Grund** (E-155): auf dem eigenen Grundstück und auf dem Gelände der Abteilung, bei der man Mitglied ist.
Das Grundstück selbst steckt man fast überall im Land ab. Die Vorschau zeigt grün oder rot und sagt, warum es an
einer Stelle nicht geht. Der Server prüft mit denselben Regeln:

| Nicht erlaubt | Wert zum Verändern (`data/balancing/rules.tres`) |
|---|---|
| Auf Wegen, Strassen und gepflasterten Plätzen | `path_gap` |
| Im See, am Bach, an der Schlucht | `water_gap` |
| Wo es zu steil ist (grosse Bauten dürfen etwas mehr Höhenunterschied unter sich haben) | `max_tilt_base`, `max_tilt_per_meter` |
| Direkt bei Figuren, Tafeln, Sammelstellen und auf der Festwiese der Geschichte | `object_gap` |
| In der Dorfmitte und wo ein Dorf noch Häuser plant | `village_center_gap` |
| Auf fremden Grundstücken und Abteilungsplätzen, im Lager von jemand anderem, auf anderen Bauten und Bäumen | – |

- **Wo man darf:** auf dem eigenen Eigenheim-Grundstück, beim Pfadiheim der eigenen Abteilung und auf ihrem Platz. Auf dem Grundstück:
  Taste B, dann «Andere Bauten». Der Bau gehört dann zum Heim, und wer dort bauen darf, darf ihn auch abbauen. Vor einem Umzug räumt man sie weg.
- **Ausnahmen:** Lagerbauten stehen im eigenen Lager, das Baumhaus an seinem Baumhaus-Baum. Grundstücke und Lager steckt man überall im Land ab
  ([Heime](heime.md)).
- **Bestehende Bauten** auf freiem Land bleiben stehen. Man kann sie benutzen und abbauen.
- **Obergrenze:** 30 Bauten pro Person und 30 pro Abteilung (`max_buildings`). Heime und Lagerbauten zählen nicht.
- **Abteilungsplätze:** Die vier Plätze auf der Abteilungswiese bleiben als Fahnenplätze. Was dort steht, gehört immer der Abteilung.

## Was man bauen kann

| Bau | Kosten | Grundfläche | Wo | Besonderes |
|---|---|---|---|---|
| Sitzbank | 6 Holz, 2 Bretter | 1,8 × 0,7 m | eigener Grund | sofort fertig |
| Feuerstelle | 10 Steine, 4 Holz | 1,6 × 1,6 m | eigener Grund | sofort fertig, zum Kochen |
| Nähtisch | 4 Holz, 4 Bretter, 2 Nägel | 1,6 × 0,9 m | Heim | sofort fertig, für Blachen, Decken und Wimpel |
| Waldhütte | 60 Holz, 20 Bretter, 10 Seile, 6 Steine | 5,4 × 5,4 m | eigener Grund | 4 Etappen, Baukunst Stufe 4 |
| Baumhaus | 80 Holz, 40 Bretter, 20 Seile, 10 Nägel | 4,4 × 4,4 m | Baumhaus-Baum | 4 Etappen, Baukunst Stufe 6 |
| Aussichtsturm | 120 Holz, 60 Bretter, 30 Seile, 20 Steine | 5,2 × 5,2 m | eigener Grund | 5 Etappen, Baukunst Stufe 8 |
| Lagerplatz | nichts | 22 × 22 m | überall | Hier steht dein Lager, nur während eines Lagers ([siehe unten](#das-lager-und-das-bauen)) |
| Zweierzelt | 2 Blachen, 4 Zeltpflöcke | 2,1 × 2,4 m | Lager | sofort fertig |
| Gruppenzelt | 4 Blachen, 8 Zeltpflöcke, 1 Seil | 7 × 7 m | Lager | sofort fertig |
| Lagertor | 8 Holz, 2 Seile | 4,4 × 0,6 m | Lager | sofort fertig |
| Fahnenmast | 4 Holz, 1 Seil, 1 Wimpel | 0,8 × 0,8 m | Lager | sofort fertig |
| Wimpelkette | 2 Holz, 1 Seil, 2 Wimpel | 5,3 × 0,4 m | Lager | sofort fertig |
| Lagertisch | 4 Bretter, 4 Nägel | 2 × 1,8 m | Lager | sofort fertig |
| Eigenheim (Grundstück) | 6 Holz, 2 Seile | 24 × 24 m | überall | danach Teil für Teil ([Heime](heime.md)) |
| Pfadiheim (Grundstück) | 60 Holz, 40 Bretter, 40 Steine, 20 Nägel, 12 Seile, 400 Batzen | 36 × 36 m | überall | nur mit Abteilung, aus der Vereinskasse ([Heime](heime.md)) |
| Hängebrücke | 10 Holz, 14 Bretter, 6 Seile, 8 Steine, 6 Nägel | 22 × 3 m | feste Stelle an der Schlucht | 3 Etappen, Bau des ganzen Tals, nicht im Baumenü |

Bauten mit Etappen baut man allein oder zusammen: [Bauprojekte](#bauprojekte). «Lager» heisst: nur im
Umkreis des eigenen Lagerplatzes, solange das Lager läuft ([Lager](#das-lager-und-das-bauen)). «Heim» heisst: auf dem eigenen Grundstück, beim Pfadiheim der eigenen
Abteilung oder auf ihrem Platz.

**Das Baumenü richtet sich nach dem Ort (E-125):** Beim Lager stehen die Lagerbauten zuvorderst, beim Heim der Nähtisch (und das Heim-Fenster mit
allen Möbeln), im Freien nur die Grundstücke und das Baumhaus. Regeln: `scripts/building/build_place.gd`.

Ob ein Bau auf jeden eigenen Grund, zum Lager oder zum Heim gehört, legt `allowed_in` in `data/buildings/*.tres` fest. Die Hängebrücke steht nicht im Baumenü.

## Ablauf

```
B → Baumenü → Bauplan wählen
  → Vorschau (BuildPlacer): Raster 0,25 m, Drehung in 15°-Schritten (R), grün oder rot
  → Klick → Client.build → Server.request_build
      → prüft der Reihe nach:
          1. höchstens 10 m entfernt
          2. Gelände passt, niemand wird gestört, Platz frei      (BuildRules.check_placement)
          3. nötige Fähigkeitsstufe
          4. für die Abteilung: Mitglied mit Rollenrecht can_build, Obergrenze
          5. Material im Rucksack
      → Material weg, Gebäude steht, wird gespeichert und an alle geschickt
```

**Abbauen (X):** Das ganze Material kommt in den Rucksack zurück. Hat nicht alles Platz, bleibt der Bau stehen.

- Eigene Bauten: der Besitzer.
- Abteilungsbauten: nur die Abteilungsleitung (`can_dismantle`).
- Bauprojekte: nur, wenn niemand sonst mitgebaut hat.

**Bauen für die Abteilung:** Alle Rollen ausser «Mitglied» dürfen etwas platzieren (`can_build` in
`data/guilds/roles/`). Mitglieder helfen an Baustellen mit.

## Das Lager und das Bauen

**Den Platz wählst du selbst.** Ein Lager beginnt mit der Aufgabe «Ein Platz für das Lager»: irgendwo im Land eine Stelle suchen, im
Baumenü «Lagerplatz» wählen, setzen. Er braucht 22 × 22 m ohne Bäume und darf leicht geneigt sein. Stehen Bäume im Weg, sagt der
Hinweis, wie viele. Erst danach beginnen Programm und Ämtli.

- **Was dort steht** (`CampSite`): Zelte, Lagertor, Fahne, Küche, Knotentafel, Luca und Ayla. Alle sehen das Lager, benutzen kann es nur,
  wem es gehört. Der Posten fürs Geländespiel und die Aussicht für die Nachtwanderung liegen in der Umgebung.
- **Eigene Lagerbauten** stehen frei im Umkreis von 40 m, höchstens 14: Zweierzelt, Gruppenzelt, Lagertor, Fahnenmast, Wimpelkette,
  Lagertisch, Sitzbank und Feuerstelle.
- **Umziehen** geht, solange noch keine eigenen Lagerbauten stehen: «Lagerplatz» nochmals setzen.
- **Pause:** Geht die Person, wird eingepackt. Kommt sie wieder, steht alles am selben Ort. Hat dort inzwischen jemand gebaut, rückt das
  Lager auf den nächsten freien Fleck.
- **Schluss:** Nach dem letzten Programmpunkt geht nur noch Abbauen. Das Lager endet erst, wenn alles weg ist. Das Material kommt zurück,
  und was nicht in den Rucksack passt, wartet bei Luca.

Werte: `data/buildings/*.tres` (`costs`, `allowed_in`), `data/camps/camp_rules.tres` (`stake_reach`, `max_height_difference`, `build_reach`,
`max_builds`, `depot_npc`). Technik: `scripts/camp/camp_ground.gd`, `scripts/camp/camp_site.gd`, Entscheide E-069 und E-096.

## Bauprojekte

Grosse Bauten entstehen in Etappen, allein oder zusammen. Kosten: [Tabelle oben](#was-man-bauen-kann). Auf den **Aussichtsturm** führen Treppen (Plattform auf
8,3 m), ins **Baumhaus** eine Leiter (Boden auf 3,5 m).

1. **Baustelle einrichten:** Im Baumenü (B) ein Bauprojekt wählen und an einer freien,
   ebenen Stelle platzieren, für sich oder mit dem Haken «Für … bauen» für die
   Abteilung. Das **Baumhaus** braucht einen **Baumhaus-Baum** (dicker Stamm, breite
   Astgabel; vier Stück im Fuchsenwald): Die Vorschau rastet dort ein, pro Baum ist Platz für ein Baumhaus.
   Zum Einrichten braucht es Baukunst; mithelfen kann man ohne Stufe.
2. **Etappen:** bei der Waldhütte Fundament → Rahmen → Wände → Dach. Jede Etappe braucht zuerst ihr Material (an der Baustelle
   «Bringen»), danach Arbeitsschritte («Mitarbeiten», kostet etwas Energie). Die fertigen Teile erscheinen
   in der Welt; ein Gerüst steht, bis alles fertig ist.
3. **Mithelfen:** Wer die Baustelle angelegt hat, wählt im Baustellenfenster: *nur ich*, *meine Abteilung*
   oder *alle*. Baustellen auf einem Abteilungsplatz gehören der Abteilung – alle Mitglieder helfen mit.
4. **Beitragsliste:** Jeder gebrachte Gegenstand und jeder Arbeitsschritt gibt Punkte. Das Fenster zeigt alle
   Helfenden mit Punkten und Anteil in Prozent.
5. **Fertig:** Alle bekommen Baukunst-XP **nach eigenem Beitrag**, dazu einen gleich grossen Bonus für alle
   mit mindestens 5 % Anteil. Wer gerade nicht da ist, bekommt die Belohnung beim nächsten Einloggen.
   Am Bau hängt eine **Ehrentafel** mit allen Namen.
6. **Abreissen:** Nur, wenn niemand sonst mitgebaut hat. Zurück kommt das Material der fertigen Etappen und
   das schon Gebrachte. Abteilungsbauten reisst nur die Abteilungsleitung ab.
7. **Klettern:** An der Leiter «Hinaufklettern» oder «Hinunterklettern» (E). Springen lässt die Leiter los.

### Bauten des ganzen Tals (E-074)

Die **Hängebrücke** über die Tannbachschlucht gehört niemandem und allen: Der Server legt die Baustelle beim Start selbst an
(`CommunitySite`, Marker in `scenes/story/kapitel_5.tscn`), alle dürfen mithelfen, niemand kann sie abreissen, und im Baumenü erscheint sie nicht
(`community = true` im Bauplan). Pro Welt gibt es genau eine. Das Ziel der Geschichte gilt für alle, sobald sie steht: Wer später
dazukommt, geht direkt hinüber. Das Material ist darum klein gehalten, eine Person allein schafft es.

`SuspensionBridge` legt Seile und Bretter zwischen den beiden Toren aus. Länge und Durchhang (`span`, `sag`) stehen in
`scenes/buildings/haengebruecke.tscn`, Etappen in `data/buildings/haengebruecke.tres`.

## Technik

| Teil | Datei |
|---|---|
| Bauplan (Daten) | `scripts/data_types/building_data.gd`, `data/buildings/*.tres` |
| Platz einer Abteilung (Quader, `size`, `plot_id`) | `scripts/building/build_zone.gd` |
| Regeln für Vorschau und Server | `scripts/building/build_rules.gd` |
| Vorschau | `scripts/building/build_placer.gd` |
| Baumenü (Kacheln mit Bild) | `scripts/ui/build_menu_panel.gd`, Grundform `tile_panel.gd` (E-141) |
| Bilder der Bauten | `assets/icons/buildings/<id>.png`, Feld `icon` im Bauplan |
| Bauen und Abbauen (Server) | `scripts/multiplayer/server.gd` → `request_build`, `request_dismantle` |
| Rechte | `scripts/save/permissions.gd` |
| Baustellen mit Etappen | `scripts/building/project_service.gd`, `build_project.gd` |
| Abteilungsplatz | `scripts/guilds/guild_plot.gd`, `scenes/guilds/guild_plot.tscn` |
| Zonen in der Welt | `scenes/world/tannental.tscn` |

**Baumenü:** Jede Baute ist eine Kachel mit Bild. Fährt man mit der Maus darüber oder wählt sie mit dem Gamepad, zeigt das Infofeld
Name, Beschreibung und Material mit dem eigenen Vorrat. Auf dem Touchscreen öffnet der kleine Knopf «i» dasselbe Feld, ohne zu bauen (E-060).
Neues Bild: `godot --path . -s tools/icons/render_building_icons.gd` fotografiert die Modelle, bei Grundstücken das Haus aus dem Bauplan.

Gespeichert wird pro Gebäude in `world.json`: `object_id`, `building_id`, `owner`, `access`, `position`, `rotation_y`, `project`. Wer einen Bau der
Abteilung aufgestellt hat, merkt es sich nicht.

Veränderbare Werte: Kosten, Grundfläche und Stufe in `data/buildings/`, `max_build_distance` und
`dismantle_refund_ratio` in `data/balancing/rules.tres`. Lage und Grösse der Zonen stehen in der Welt-Szene.

### Technik der Bauprojekte

| Teil | Datei |
|---|---|
| Etappe (Daten) | `scripts/data_types/build_stage_data.gd`; in `BuildingData.stages` |
| Regeln, Punkte, Belohnung (Server) | `scripts/building/project_service.gd` → `Server.projects` |
| Baustelle in der Welt (Anzeige) | `scripts/building/build_project.gd` (Wurzel der Gebäudeszene) |
| Szenen | `scenes/buildings/waldhuette.tscn`, `baumhaus.tscn`, `aussichtsturm.tscn` – `Model` (Blender-Modell mit einem Objekt `Stage1_…` pro Etappe), `Geruest`, `Ehrentafel`, `Interactable` |
| Fester Bauplatz | `scripts/building/build_anchor.gd` an `scenes/world/nature/tree_treehouse.tscn`; `BuildRules` erlaubt den Bau nur dort |
| Leiter | `scripts/building/ladder.gd` (Punkte unter `Weg`), Klettern in `scripts/player/player.gd` → `climb_along` |
| Fenster | `scripts/ui/project_panel.gd` |
| Freigabe | `Permissions.can_help` (`owner` / `department` / `all`) |
| Anfragen | `Client.project("donate" / "work" / "access", baustelle, […])` |
| Tests | `tests/integration/test_projects.gd`, `test_large_buildings.gd` (Baumhaus-Baum, Leiter, Weg auf den Turm) |

Der Stand liegt als Meta `project` am Gebäude: `{stage, delivered, work, contributions, done,
pending_rewards}`. Er wird mit dem Gebäude gespeichert (`world.json`), jede Änderung sofort im Journal
(`buildings_changed`) und an alle Clients geschickt (`WorldSync._receive_building_update`).

### Werte der Bauprojekte

| Datei | Was |
|---|---|
| `data/buildings/waldhuette.tres`, `baumhaus.tres`, `aussichtsturm.tres` | Etappen (Name, Tätigkeit, Material, Arbeitsschritte, Szenenteil), Baukunst-Stufe, Grundfläche |
| `data/buildings/baumhaus.tres` | `anchor`: Art des Bauplatzes, `anchor_hint`: Hinweis, wenn keiner in der Nähe ist |
| `data/balancing/player.tres` | `climb_speed`: Klettertempo (unter 3 m/s bleiben) |
| `data/balancing/projects.tres` | Punkte pro Gegenstand/Arbeitsschritt, XP pro Punkt, Abschlussbonus, Mindestanteil, Fähigkeit |
| `data/needs/energy.tres` | `build_work`: Energie pro Arbeitsschritt |

Ein neues Bauprojekt: Szene mit dem Skript `BuildProject` und einem Knoten pro Etappe, dazu ein
`BuildingData` mit `stages`. Kein Code nötig. `part_node` ist der Pfad zum Knoten, z. B. `Model/Stage1_Foundation`.

Ein weiterer Baumhaus-Baum: `tree_treehouse.tscn` in `scenes/world/tannental.tscn` unter `Nature` stellen, Gruppe
`snap_to_ground`, Meta `keep_clear_radius` 7.5. Der Boden soll im Umkreis von 3 m fast flach sein.

## Noch offen

- Material von Abteilungsbauten auf dem Abteilungsplatz landet beim Abbauen im Rucksack, nicht im Materiallager. Beim Pfadiheim ist das gelöst.
- Gemeinsame Lager mehrerer Personen: Heute gehört ein Lager einer Person, die anderen spielen Figuren.
- Arbeitsschritte als kleine Minispiele (heute ein Klick pro Schritt).
- Schlafplatz, Truhe und Schnellreise in der fertigen Hütte; Baupläne für Waldhütte (Quest «Rüeggs Prüfung»), Baumhaus und Turm: Heute genügt die Stufe.
- NPC-Grundbeitrag für Gemeinschaftsprojekte auf kleinen Servern.
