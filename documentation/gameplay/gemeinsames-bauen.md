# Gemeinsames Bauen (Bauprojekte)

Stand: Block D. Konzept: [Quest-System 6.6 und Beispiel «Waldhütte»](../konzept/05-quest-system.md),
[Balancing](../konzept/06-balancing.md) (Belohnung nach eigenem Beitrag). Entscheidung: E-029.
Überblick über alle Bauorte und das Zielbild (Eigenheim, Vereinsheim, Lager): [Bauen](bauen.md).

## Im Spiel

1. **Baustelle einrichten:** Im Baumenü (B) «Waldhütte» wählen und in einer Bauzone platzieren – auf den
   **Bauparzellen am Waldrand** (westlich der Abteilungswiese) oder auf dem **Lagerplatz der eigenen
   Abteilung**. Dafür braucht es Baukunst Stufe 4; mithelfen kann man ohne Stufe.
2. **Etappen:** Fundament → Rahmen → Wände → Dach. Jede Etappe braucht zuerst ihr Material (an der Baustelle
   «Bringen»), danach Arbeitsschritte («Mitarbeiten», kostet etwas Energie). Die fertigen Teile erscheinen
   in der Welt; ein Gerüst steht, bis alles fertig ist.
3. **Mithelfen:** Wer die Baustelle angelegt hat, wählt im Baustellenfenster: *nur ich*, *meine Abteilung*
   oder *alle*. Baustellen auf einem Abteilungsplatz gehören der Abteilung – alle Mitglieder helfen mit.
4. **Beitragsliste:** Jeder gebrachte Gegenstand und jeder Arbeitsschritt gibt Punkte. Das Fenster zeigt alle
   Helfenden mit Punkten und Anteil in Prozent.
5. **Fertig:** Alle bekommen Baukunst-XP **nach eigenem Beitrag**, dazu einen gleich grossen Bonus für alle
   mit mindestens 5 % Anteil. Wer gerade nicht da ist, bekommt die Belohnung beim nächsten Einloggen.
   An der Hütte hängt eine **Ehrentafel** mit allen Namen.
6. **Abreissen:** Nur, wenn niemand sonst mitgebaut hat. Zurück kommt das Material der fertigen Etappen und
   das schon Gebrachte. Abteilungsbauten reisst nur die Abteilungsleitung ab.

## Technik

| Teil | Datei |
|---|---|
| Etappe (Daten) | `scripts/data_types/build_stage_data.gd`; in `BuildingData.stages` |
| Regeln, Punkte, Belohnung (Server) | `scripts/building/project_service.gd` → `Server.projects` |
| Baustelle in der Welt (Anzeige) | `scripts/building/build_project.gd` (Wurzel der Gebäudeszene) |
| Szene | `scenes/buildings/waldhuette.tscn` – Knoten `Fundament`, `Rahmen`, `Waende`, `Dach`, `Geruest`, `Ehrentafel` |
| Fenster | `scripts/ui/project_panel.gd` |
| Freigabe | `Permissions.can_help` (`owner` / `department` / `all`) |
| Anfragen | `Client.project("donate" / "work" / "access", baustelle, […])` |
| Test | `tests/integration/test_projects.gd` |

Der Stand liegt als Meta `project` am Gebäude: `{stage, delivered, work, contributions, done,
pending_rewards}`. Er wird mit dem Gebäude gespeichert (`world.json`), jede Änderung sofort im Journal
(`buildings_changed`) und an alle Clients geschickt (`WorldSync._receive_building_update`).

## Veränderbare Werte (`data/`)

| Datei | Was |
|---|---|
| `data/buildings/waldhuette.tres` | Etappen (Name, Tätigkeit, Material, Arbeitsschritte, Szenenteil), Baukunst-Stufe, Grundfläche |
| `data/balancing/projects.tres` | Punkte pro Gegenstand/Arbeitsschritt, XP pro Punkt, Abschlussbonus, Mindestanteil, Fähigkeit |
| `data/needs/energy.tres` | `build_work`: Energie pro Arbeitsschritt |

Ein neues Bauprojekt: Szene mit dem Skript `BuildProject` und einem Knoten pro Etappe, dazu ein
`BuildingData` mit `stages`. Kein Code nötig.

## Noch nicht drin

- Arbeitsschritte als kleine Minispiele (heute ein Klick pro Schritt).
- Schlafplatz, Truhe und Schnellreise in der fertigen Hütte; Bauplan aus der Quest «Rüeggs Prüfung».
- NPC-Grundbeitrag für Gemeinschaftsprojekte auf kleinen Servern.
