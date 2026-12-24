# Gemeinsames Bauen (Bauprojekte)

Stand: Block D, erweitert mit Grafik-Auftrag 6 (Aussichtsturm, Baumhaus). Konzept: [Quest-System 6.6 und Beispiel «Waldhütte»](../konzept/05-quest-system.md),
[Balancing](../konzept/06-balancing.md) (Belohnung nach eigenem Beitrag). Entscheidungen: E-029, E-048.
Überblick über alle Bauorte und das Zielbild (Eigenheim, Vereinsheim, Lager): [Bauen](bauen.md).

## Bauprojekte

| Bau | Baukunst | Wo | Etappen | Material |
|---|---|---|---|---|
| Waldhütte | 4 | Bauzone | 4 | 60 Holz, 20 Bretter, 10 Seil, 6 Stein |
| Baumhaus | 6 | Baumhaus-Baum | 4 | 80 Holz, 40 Bretter, 20 Seil, 10 Nägel |
| Aussichtsturm | 8 | Bauzone | 5 | 120 Holz, 60 Bretter, 30 Seil, 20 Stein |
| Hängebrücke (Bau des ganzen Tals) | – | feste Stelle an der Schlucht | 3 | 8 Stein, 10 Holz, 6 Seil, 14 Bretter, 6 Nägel |

Das Material von Baumhaus und Turm entspricht dem [Konzept](../konzept/07-belohnung-fortschritt-ressourcen.md).
Auf den **Aussichtsturm** führen Treppen (Plattform auf 8,3 m), ins **Baumhaus** eine Leiter (Boden auf 3,5 m).

## Im Spiel

1. **Baustelle einrichten:** Im Baumenü (B) ein Bauprojekt wählen und in einer Bauzone platzieren – auf den
   **Bauparzellen am Waldrand** (westlich der Abteilungswiese) oder auf dem **Lagerplatz der eigenen
   Abteilung**. Das **Baumhaus** braucht keine Bauzone, dafür einen **Baumhaus-Baum** (dicker Stamm, breite
   Astgabel; vier Stück im Fuchsenwald): Die Vorschau rastet dort ein, pro Baum ist Platz für ein Baumhaus.
   Zum Einrichten braucht es Baukunst (Tabelle oben); mithelfen kann man ohne Stufe.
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

## Bauten des ganzen Tals (E-074)

Die **Hängebrücke** über die Tannbachschlucht gehört niemandem und allen: Der Server legt die Baustelle beim Start selbst an
(`CommunitySite`, Marker in `scenes/story/kapitel_5.tscn`), alle dürfen mithelfen, niemand kann sie abreissen, und im Baumenü erscheint sie nicht
(`community = true` im Bauplan). Pro Welt gibt es genau eine. Das Ziel der Geschichte gilt für alle, sobald sie steht: Wer später
dazukommt, geht direkt hinüber. Das Material ist darum klein gehalten, eine Person allein schafft es.

`SuspensionBridge` legt Seile und Bretter zwischen den beiden Toren aus. Länge und Durchhang (`span`, `sag`) stehen in
`scenes/buildings/haengebruecke.tscn`, Etappen in `data/buildings/haengebruecke.tres`.

## Technik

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

## Veränderbare Werte (`data/`)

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

## Noch nicht drin

- Arbeitsschritte als kleine Minispiele (heute ein Klick pro Schritt).
- Schlafplatz, Truhe und Schnellreise in der fertigen Hütte; Baupläne für Waldhütte (Quest «Rüeggs Prüfung»), Baumhaus und Turm: Heute genügt die Stufe.
- NPC-Grundbeitrag für Gemeinschaftsprojekte auf kleinen Servern.
