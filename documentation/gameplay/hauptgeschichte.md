# Hauptgeschichte: Kapitel 1–7, Story-Instanz und Pfadiname

Stand: 2026-12-28. Ablauf für Spielende (was, wo, in welcher Reihenfolge) und Stand der Storyline:
[Storyline – Ablauf](storyline-ablauf.md). Nach dem letzten Kapitel erzählt der Geschichtenweber endlos weiter:
[Endlose Geschichte](endlose-geschichte.md). Konzept: `documentation/konzept/02-welt-und-geschichte.md` (3.4) und `05-quests.md` (6.2).

## 1. Aufbau

| Teil | Datei | Bedeutung |
|---|---|---|
| Kapitel | `data/story/kapitel_1.tres` … | Nummer, Titel, Liste der Hauptaufgaben (`quest_ids`), Abschlusstext |
| Hauptaufgaben | `data/quests/main/main_<kapitel>_<nr>.tres` | Normale Quests mit Kategorie `main` und **`auto_start = true`** |
| Pfadinamen | `data/story/pfadinamen.tres` | Die Namen, die man in der Taufe wählen darf |
| Story-Instanz | `scenes/story/falkennest_verwildert.tscn`, `vreni_estrich.tscn` | Eigene Kopie des Heims für die Kapitel-1-Szene, Estrich von Tante Vreni |
| Filmszenen | `data/story/scenes/*.tres` | Kamerafahrten mit Text mitten in einer Aufgabe |

Hauptaufgaben brauchen **keine Auftraggeberin**: Der Server (`Server.start_story`) startet jede
`auto_start`-Quest, sobald ihre `required_quests` erledigt sind – beim Anmelden, nach dem Laden und nach
jeder erledigten Aufgabe. Dabei erscheint ein Fenster mit dem `offer_text`.
Das gilt auch für Spielstände, die Kapitel 3 schon früher abgeschlossen haben: Sie bekommen 3.4 und 3.5 beim nächsten Laden. Ist die **letzte** Aufgabe
eines Kapitels erledigt, zählt der Server `story_chapter` hoch (Abzeichen «Kapitel 3» u. a.) und zeigt den
`completion_text` des Kapitels.

Neue Kapitel: Kapitel-Datei anlegen, Hauptaufgaben mit `auto_start` und `required_quests` auf die
vorige Aufgabe verketten – fertig. Startdaten wurden einmalig mit `tools/data/make_story_data.py`
erzeugt (nicht erneut laufen lassen, die Dateien werden jetzt im Editor gepflegt).

## 2. Die Kapitel

| Kapitel | Aufgaben | Orte in der Welt |
|---|---|---|
| 1 «Das Lagerbuch» | Ankunft bei Tante Vreni, Lagerbuch in ihrem Estrich, Eule am Heim, verwildertes Heim (Brombeeren, Truhe mit Halstuch), Feuer in der Feuerschale (Krawatte), 25 Aufgaben für die Leute im Tal, Knoten und Kurs. Den Pfadinamen gibt es erst im ersten Lager (E-143) | `Vreni`, `VreniTuer` (Lindwil), `HeimTuer`, `Feuerschale` |
| 2 «Ein Dach über dem Kopf» | Bretter herstellen, Dach flicken (Leiter), Dorf um Hilfe bitten (Imhof, Gisler, Rüegg) | `HeimLeiter`, Werkbank |
| 3 «Die Karte spricht» | Drei Wegzeichen im Fuchsenwald mit Karte und Kompass finden, Bauer Zbinden auf der Alp fragen, die alte Brücke in der Schlucht finden | `Wegzeichen1–3` und gleichnamige Orte (`Wegzeichen1Location` …), `AlpSonneneggLocation`, `HofSchweinetrog`, `SchluchtBrueckeLocation`, `BrueckenInschrift` |

| 4 «Wölfe am Samstag» | Drei Kinder, erste Übung, Noa suchen, Schlangenbrot am Feuer | Dorfplatz, Falkennest, Fuchsenwald |
| 5 «Über die Schlucht» | Messen, Leute gewinnen, Hängebrücke bauen, Einweihung | Tannbachschlucht, Alp |
| 6 «Der vergessene Pfad» | Geröll, Steinmännchen, Nebel, Rätsel der vier Steine | Alter Weg, Nebelgrat, Ruine Hohenfels |
| 7 «Das Sternenlager» | Lagerbuch gegen Parkplatz, Einladungen, Festwiese, Laterne durchs Tal, Fest | Lagerwiese, ganzer Weg |

Belohnungen (XP, Fähigkeiten, Batzen, Gegenstände) stehen wie bei allen Quests in der Quest-Datei.

## 3. Story-Instanz

Konzept 3.4: Story-Momente, die einen Ort stark verändern, spielen in einer eigenen Kopie. Die
öffentliche Welt bleibt gleich (Entscheidung E-025).

- **`StoryInstances`** (Knoten `World/Instances`, `scripts/story/story_instances.gd`) baut Instanzen
  600 m über dem Tal auf, ein «Platz» pro Spieler (80 m Abstand). Welche Instanz-ID zu welcher Szene
  gehört, steht im Inspector (`instance_scenes`).
- **`InstanceDoor`** (`scenes/story/story_door.tscn`): Tür hinein; nur benutzbar, solange
  `required_quest` läuft. Für alle anderen ist das Heim normal und die Bretter vor der Tür unsichtbar.
  `story_exit.tscn` ist die Tür hinaus (leere `instance_id`).
- **Server-autoritativ:** `Server.request_use_door` prüft Abstand und Quest, baut die Instanz (beim
  Mitspieler unter gleichem Namen per RPC) und versetzt die Figur (`Server.teleport_player`,
  `PlayerSync.server_teleport` – die Bewegungsprüfung nimmt den Sprung an).
- **Speichern:** Wer in einer Instanz ist, wird mit dem Platz vor der Tür gespeichert
  (`Server.position_for_save`). Verlässt jemand das Spiel, wird seine Instanz abgebaut.
- In Instanzen regnet es nicht (`StoryInstances.is_instance_position`).
- **Räume aus Heim-Bauteilen:** `StoryRoom` (`scripts/story/story_room.gd`) stellt einen Raum aus denselben Teilen auf wie ein Heim. Der Plan liegt in
  `data/story/rooms/` und kommt aus `tools/data/make_heim_blueprints.py`. So ist der Estrich von Tante Vreni gebaut; das Lagerbuch liegt dort offen am Boden.
- Liegt ein Ziel in einer Instanz, führt der Wegzeiger zu ihrer Tür (`StoryInstances.instance_with`).
- Später: Mitglieder einer Spielgruppe teilen dieselbe Instanz (Block D, Gruppenquests).

## 4. Pfadiname

Zieltyp **`pfadiname`** (`PfadinameObjective`): Spricht man mit der genannten Figur, zeigt das
Dialogfenster die Namen aus `data/story/pfadinamen.tres` als Knöpfe. Der Server
(`Server.request_choose_pfadiname`) nimmt nur Namen aus der Liste und nur einmal; so kommen keine
echten oder unpassenden Namen ins Spiel. Der Name steht im Pfadi-Pass (Titelzeile) und im Spielstand
(`PlayerState.pfadiname`).

### Die Taufe am letzten Lagerabend (`camp_taufe`, E-132, E-143, E-144)

Der Pfadiname gehört nicht mehr zum Start. Man bekommt ihn am letzten Abend des ersten Lagers, egal ob eigenes oder offenes Lager. Ablauf und
Regeln: [Lager, Abschnitt 7](lager.md#7-die-taufe-am-letzten-abend-e-144).

| Teil | Datei |
|---|---|
| Fackelweg, Taufkreis, Figuren | `scenes/camp/taufplatz.tscn` (Falkennest) und `taufplatz_fuchsenrueti.tscn`, geschrieben von `tools/world/make_story_places.py` |
| Wann und wo der Platz entsteht | `scripts/camp/camp_baptism.gd` |
| Ziele, Worte an den Fackeln | `data/quests/camp/camp_taufe.tres` |
| Filmszenen «Nacht» und «Name» | `data/story/scenes/taufe_nacht.tres`, `taufe_name.tres` |
| Filmszenen abspielen | `scripts/story/story_scenes.gd`, `cutscene.gd` |
| Nacht im Zeitraffer | `scripts/story/story_night.gd` |
| Klatschen und Jubeln | `scripts/story/story_cheer.gd` |

- **`StoryScenes`** wartet, bis das Gespräch zu ist, und zeigt dann die Filmszene. Im Schwarzbild am Anfang tauscht `StoryPresence` die Figuren aus. Jede Taste
  überspringt sie. `{name}` im Text ist der eigene Pfadiname.
- **`StoryNight`** ändert nur das Bild auf dem eigenen Computer (`WorldClock.shown_hour`). Alles, was zählt, rechnet weiter mit `WorldClock.hour`.
- Weggehen beendet die Nacht: Der Himmel läuft im Zeitraffer weiter bis zur richtigen Stunde. Der Taufplatz bleibt, bis das Lager abgebaut ist.

Verändern: Texte und Dauer jeder Einstellung in `taufe_*.tres`; Uhrzeit, Umkreis und Tempo der Nacht am Node `Nacht/Himmel`; Plätze der Figuren und
Fackeln in `make_story_places.py`, danach das Skript ausführen.

## 5. Neue Bausteine für Quests

| Baustein | Wo | Wofür |
|---|---|---|
| `QuestData.auto_start` | Quest-Datei | Hauptaufgabe beginnt von selbst |
| `InteractObjective.grant_item` / `grant_amount` | Ziel «interact» | Gegenstand beim Benutzen erhalten (Truhe, Kiste) |
| `InstanceDoor.required_item` | Tür in eine Instanz | Gegenstand muss im Rucksack sein (Hebel für das Heim), wird nicht verbraucht |
| `InteractObjective.required_tool` | Ziel «interact» | Werkzeug muss im Rucksack sein; sonst Meldung «Werkzeug benötigt: …» |
| Ziel `pfadiname` | `scripts/quests/objectives/pfadiname_objective.gd` | Namenswahl |
| `QuestObjective.reminder` | jedes Ziel | Was beteiligte Figuren sagen, solange das Ziel offen ist |
| `QuestObjective.done_title` / `done_text` | jedes Ziel | Was man liest, wenn es erfüllt ist. Bei «talk» sagt es die Figur selbst |
| `Npc.is_in_scene` | Figur in einer Szene | keine Nebenaufgaben, kein Laden, kein Mitkommen |
| Orts-ID der Instanz | Ziel «go_to» mit `location_id = <instanz_id>` | erfüllt beim Betreten der Instanz |

### Szenen der Geschichte in der Welt (E-072)

Alles, was nur zu einem Teil der Geschichte gehört (Kinder bei der Übung, Geröll, geschmückte Wiese, Gäste am Fest), liegt unter `World/Geschichte` in
`scenes/story/kapitel_4.tscn` bis `kapitel_7.tscn`. **`StoryPresence`** zeigt es zwischen zwei Punkten der Geschichte (`from_quest`/`from_step` bis
`until_quest`/`until_step`, 99 = erledigt). Jede Person sieht dabei ihren eigenen Stand, andere sehen vielleicht noch das Geröll.

- Figuren, die in einer Szene stehen, fehlen so lange im Dorf (`replaces_npcs`). `Npc.set_away(grund, weg)` sammelt die Gründe: Szene der Geschichte
  oder unterwegs als Begleiter. Erst wenn keiner mehr gilt, steht die Figur wieder an ihrem Platz.
- `lingers_within`: Das Fest bleibt, bis man weggeht.
- `QuestData.carried_item` und `carried_from_step`: Die Figur trägt etwas sichtbar in der Hand (Sternenlaterne).
- `RiddleStone` und das Ziel «Reihenfolge»: Rätsel. Der Server kennt die Lösung, nicht das Objekt.

`tools/world/make_story_places.py` und `tools/data/make_story_4_7.py` haben Szenen und Quests erzeugt. Wer im Editor weiterarbeitet, lässt sie
nicht mehr laufen, sie überschreiben sonst die Änderungen.

## 6. Was man in `data/` verändern kann

- Texte, Reihenfolge und Belohnungen der Hauptaufgaben: `data/quests/main/`.
- Kapitel-Titel und Abschlusstexte: `data/story/kapitel_*.tres`.
- Erlaubte Pfadinamen: `data/story/pfadinamen.tres`.
- Tante Vreni: `data/npcs/npc_vreni.tres`; Lagerbuch, Halstuch, Krawatte: `data/items/`.
