# Minispiele: Knoten, Feuer, Karte, Kompass, Angeln, Bogen und Musik

Stand: 2026-12-25. Konzept: `documentation/konzept/05-quest-system.md` (Lernmissionen) und
`03-spielsysteme.md` (Minispiele).

## 1. Knoten (Knotentafel)

An der **Knotentafel** beim Pfadiheim und in jedem Dorf (`scenes/interactables/knot_table.tscn`, Klasse `KnotTable`) öffnet
sich das Knotenfenster (`KnotPanel`). Links stehen 15 Knoten und 5 Bünde (E-095), rechts das Brett
(`KnotBoard`): Man führt das Seilende Punkt für Punkt – die Anleitung zum aktuellen Schritt steht darüber,
«Tipp» lässt den richtigen Punkt blinken und zeigt das nächste Stück Seil blass voraus, ein falscher Punkt lässt
das Brett wackeln.

**Die Knoten sind echt (E-089):** Jedes Seil (`KnotRope`) hat einen festen Weg aus Punkten mit x, y und Höhe. Ein Schritt lässt das
Seil auf diesem Weg bis zum nächsten Punkt wachsen. Wo sich zwei Seile kreuzen, liegt das mit der grösseren Höhe vorne; Stangen
haben ebenfalls eine Höhe, das Seil läuft davor oder dahinter durch. Beim Festziehen gleitet der Weg in `tight_paths` über. Grössere
Knoten ziehen sich in mehreren Stufen fest (ein Weg pro Stufe); der Knopf dafür erscheint erst, wenn der Knoten so weit ist.
`tests/unit/test_knot_shapes.gd` prüft entlang jedes Seils, ob jede Kreuzung zum echten Knoten passt. Beim Spierenstich ist egal, mit welchem Seil
man beginnt; danach führt man das angefangene Seil fertig.

| Knoten | Brett | Wofür |
|---|---|---|
| Samariterknoten, Weberknoten, Spierenstich / Fischer | zwei Seile | Seile verbinden |
| Achterknoten, Doppelter Achter, Palstek / Rettungsschlinge | frei | Stopper, feste Schlaufe |
| Päckli / Zauber / Flasche | Flasche | etwas anhängen |
| Mastwurf, Maurer, Brezel / Schiffer, Anker, Prusik, Fuhrmann, Spanner | Pfahl oder Seil | festmachen und spannen |
| Foulardknoten / Pfadiknopf | zwei Tuchenden | Pfadikrawatte binden (E-090) |
| Kreuzbund, Kreisbund, Parallelbund, schiefer Parallelbund, Dreibeinbund | zwei oder drei Stangen | Lagerbauten |

**Server-autoritativ:** Am Ende schickt das Fenster die geführte Reihenfolge
(`Client.tie_knot` → `Server.request_tie_knot`). Der Server prüft: Knotentafel in der Nähe, nötiges
Vorwissen gelernt (`needs` im Knoten; was man schon kann, bleibt offen), Reihenfolge richtig. Dann zählt er `knot:<id>` und beim ersten Mal
`knots_learned` (Abzeichen «Knotenkönig/in» bei 20), gibt XP (weniger bei häufiger Wiederholung in derselben
Woche, wie bei Jobs) und meldet das Quest-Ereignis `minigame_done` mit `knot:<id>`.

**Neuer Zieltyp `minigame`** (`MinigameObjective`): `minigame_id = "knot:mastwurf"` (bestimmter Knoten) oder
`"knot:*"` (irgendeiner), `amount` = wie oft. Beispiel: Nebenaufgabe «Knotenkunde» der Eule
(`data/quests/side/side_knotenkunde.tres`, nach «Feuer im Kamin»).

**Knoten vorführen** (`KnotExamObjective`): Eine Figur will einen von mehreren Knoten sehen. Im Gespräch erscheint der Knopf «Knoten
zeigen: …», das Knotenfenster öffnet sich ohne Tipps. Wer das Fenster vorher schliesst, hat nichts gezeigt: Die Prüfung bleibt offen. Ein falscher Punkt beendet die Prüfung; dann verlangt der Server zuerst eine
Übung an der Knotentafel (`Client.show_knot` → `Server.request_show_knot`). Beispiel: letzter Schritt von «Knotenkunde».

**Zum Ausdrucken** (`KnotPrint`): «Diesen Knoten drucken» und «Alle drucken» schreiben eine Seite mit Bild und Text zu jedem Schritt
nach `user://` und öffnen sie im Browser. Ab `MANY_STEPS` Schritten stehen drei statt zwei Bilder nebeneinander.

## 1b. Feuer machen (Feuerschale)

In Kapitel 1 («Feuer im Kamin») öffnet die Feuerschale das Fenster `FirePanel`. Vorher ist sie verwittert
([Storyline 1.5](storyline-ablauf.md)). Neben jeder hergerichteten Feuerstelle steht ein Wassereimer.

1. **Vorbereiten:** Handgriffe anklicken. Die Reihenfolge ist nur so weit fest wie nötig: Wasser darf früh oder spät kommen,
   aber vor dem Anzünden. Passt ein Handgriff nicht, erklärt das Spiel, warum. Nasse Äste taugen nie.
2. **Glut anblasen:** «Pusten» gedrückt halten und die Glut im grünen Bereich halten. Verlieren kann man nicht, es dauert nur länger.

Danach prüft der Server Abstand und Reihenfolge (`Client.light_fire` → `Server.request_light_fire`) und meldet `minigame_done` mit
`fire:<quest_interaction_id>`. Das Anblasen läuft nur am eigenen Bildschirm. Ohne passende Aufgabe zündet man ein Feuer wie bisher einfach an.

**Veränderbar** in `data/minigames/feuer.tres`: Handgriffe und Texte (`steps`, `needs` = was vorher erledigt sein muss), `glow_rise`,
`glow_fall`, `good_glow` (grüner Bereich) und `hold_seconds`. Ein neuer Handgriff braucht für sein Bild eine Zeile in `FireBoard`.

### Feuerwache

Ein Feuer lässt man nie allein (E-130). Wer eines anzündet, ist die Feuerwache.

- Ab 14 m Entfernung kommt die Warnung **«Feuer nicht allein lassen!»**.
- Am Feuer (E) gibt es dafür drei Knöpfe: **Feuer löschen**, die Wache einer **Figur** in der Nähe geben oder **Mitspielende fragen**.
- Wer die Wache hat, bleibt da: Eine Figur geht nicht mehr weiter. Mitspielende werden gewarnt, wenn sie weggehen.
- Geht man trotzdem, löscht nach 60 m oder einer Minute jemand aus dem Dorf das Feuer. Eine Figur löscht es nach zehn Minuten.

Regeln auf dem Server: `scripts/fire/fire_watch.gd` (`Server.fires`). **Veränderbar** in `data/balancing/fire_watch.tres`: alle Entfernungen und Zeiten.
Test: `tests/integration/test_fire_watch.gd`.

**Dorffeuer** (`Campfire.tended_by`): In der Fuchsenrüti sitzt Moos am Mittag und am Abend am Feuer: Dann brennt es, und beim Gehen löscht Moos es wieder.
Solange Moos dort sitzt, kann es niemand anders löschen. Umkreis: `tended_radius` in `data/balancing/fire_watch.tres`.

## 1c. Kurse am Übungsposten

Erste Hilfe, Übermitteln und Draussen sein: [Ausbildung und Kurse](ausbildung-und-kurse.md#kurse-am-übungsposten).

## 2. Karte (Taste M)

`MapPanel` zeigt eine Wanderkarte: Farben wie auf einer Landeskarte (Wiese, Wald, Fels, Schnee,
Wasser), Schummerung mit Licht von Nordwesten, Höhenlinien (jede fünfte dicker), Wege und Bäche, Raster
mit Planquadraten (A–H, 1–8), Massstab, Nordpfeil, Ortsnamen, eigene Position (Pfeil in Blickrichtung) und
die Ziele laufender «Gehe zu»-Aufgaben (rote Kreise, z. B. die Wegzeichen in Kapitel 3). Dazu kommen die
Orte der endlosen Geschichte als kleine Wimpel: unentdeckte nur mit «?», entdeckte und Orte laufender Episoden
mit Namen ([Endlose Geschichte](endlose-geschichte.md)). Blaue Punkte mit Namen zeigen, wo die Figuren gerade sind
(sie gehen nach ihrem [Tagesplan](alltagssysteme.md) umher).

**Ausschnitt:** Die Knöpfe zeigen das Tannental, die Umgebung (1 km, die Figur bleibt in der Mitte) oder das ganze Land (5 km). Mit gedrückter
linker Maustaste verschiebt man, mit dem Mausrad oder Bild hoch / Bild runter zoomt man (250 m bis 12 km). Ab 2,4 km gilt die Übersicht mit den Dörfern.

**Nebel (E-127):** Man sieht nur, was man selbst oder jemand aus dem Verein entdeckt hat; rund um jede Figur werden 110 m frei. Ortsnamen, Leute,
Dörfer und Fundorte im Nebel fehlen auch, dasselbe gilt für die Minikarte. Ziele von Aufgaben stehen immer da. Sucht eine Aufgabe eine Stelle auf der
Karte, liegt das ganze Tannental offen. Wer einen Verein verlässt, behält die eigenen Entdeckungen.

**Zuerst finden:** Die Karte liegt am Anfang im Estrich von Tante Vreni neben dem Lagerbuch (`main_1_1`). Vorher sagt die Taste nur, wo sie liegen
könnte. Ab welchem Ziel sie aufgeht, steht in `data/balancing/tutorial.tres` (`map_quest`, `map_step`, `no_map_message`). Die Minikarte geht von Anfang an.

**Gehen mit offener Karte:** Die Karte liegt rechts, die Figur läuft links daneben weiter; auch schwimmen, reiten und paddeln geht. Die rechte Maustaste
neben der Karte dreht die Kamera. Alle anderen Fenster halten die Figur an (`MenuPanel.lets_walk`).

| Teil | Datei |
|---|---|
| Fenster, Markierungen, Verschieben und Zoomen | `scripts/ui/map_panel.gd` |
| Kartenbild in Stücken, im Hintergrund gezeichnet | `scripts/map/map_tiles.gd`, `map_image.gd` |
| Was entdeckt ist (ein Bit pro Feld von 32 m) | `scripts/map/explored_map.gd`, gezeichnet von `fog_layer.gd` |
| Server: wer deckt was auf, Karte des Vereins | `scripts/map/exploration_service.gd` |
| Werte: Umkreis, Farbe des Nebels, Ausschnitte, Schärfe | `data/map/map_view.tres` |

Das Bild wird **aus dem Gelände gezeichnet** (`MapImage.build`, gleiche Daten wie die 3D-Welt). Ändert sich das Gelände in `data/world/`,
stimmt die Karte automatisch.

Die Karte passt sich der Fensterhöhe an (`MapPanel._fit_map`, 300 bis 600 Punkte), damit man nie scrollen muss.

**Karte lesen (Zieltyp `map`, `MapObjective`):** Eine Aufgabe kann verlangen, eine Stelle auf der Karte anzuklicken. In der Quest-Datei
stehen `map_position` (x = Osten, y = Süden) und `tolerance` (so viele Meter daneben zählt noch). Der Server prüft den Klick
(`Server.request_mark_map`) und nennt bei einem Fehlgriff die Himmelsrichtung. Beispiel: `data/quests/main/main_1_weg.tres`.

## 3. Kompass

Mit dem Gegenstand **Kompass** (Belohnung am Ende von Kapitel 2, auch im Dorfladen für 15 Batzen) erscheint
oben in der Mitte ein Kompassband (`CompassStrip`) mit Himmelsrichtungen und Gradzahl der Blickrichtung.
0° = Norden (−z in der Welt), 90° = Osten (+x). Kapitel 3 gibt Peilungen in Grad an
(«Richtung 222°, bis zum Fuchsbau»); ein Test prüft, dass diese Zahlen zur Lage der Wegzeichen passen.

**Peilung einstellen:** Hat das aktuelle «Geh zu …»-Ziel eine Peilung (`compass_bearing` im Ziel, z. B. 222),
zeigt das Band dort eine orange Marke – liegt sie ausserhalb des Bandes, zeigt ein Pfeil am Rand, wohin man sich
drehen muss. **Rätsel ohne Markierung:** Mit `marker_delay_seconds` (beliebiges Quest-Ziel) erscheinen «▼» und
der Kreis auf der Karte erst nach dieser Wartezeit, mit dem Tipp «Das Ziel ist jetzt markiert». Die Zeit zählt
ab dem Moment, in dem das Ziel aktuell wird (nach einem Neustart beginnt sie von vorne). Bildertour:
`-- --nur=kompass`.

## 4. Angeln

Mit einer **Angelrute** am tiefen Wasser stehen, [E]: auswerfen, warten, beim Biss nochmals [E]. Dann [E] halten und loslassen, damit
die Spannung im guten Bereich bleibt. Reisst sie ab oder bleibt sie zu lange locker, ist der Fisch weg. Verloren geht dabei nichts.

- Fünf Fischarten (`data/fish/`) mit eigenen Tageszeiten, Wetter und Tiefe. Zu kleine Fische schwimmen zurück (`keep_from`), zählen aber fürs
  **Fischbuch** im Pfadi-Pass. Dort stehen auch die Rekordlänge und ein Satz über den Fisch.
- **Der Server** wählt Fisch und Zeitpunkt und prüft Rute, Ort und Zeiten (`LeisureService`). Das Geschick läuft im eigenen Programm.
- Aufgabe «Der erste Fang», Bratfisch als Rezept, Abzeichen fürs volle Fischbuch.

## 5. Bogenschiessen

Am Schiessstand sechs Pfeile schiessen: Taste halten spannt den Bogen, loslassen schiesst. Wer zu lange hält, zittert stärker, ein
kaum gespannter Bogen schiesst zu tief. Der Server zählt die Punkte aus den Treffern selbst. Aufgabe «Ruhige Hand», Abzeichen ab 36 Punkten.

## 6. Musik am Feuer

Mit einer **Gitarre** (Dorfladen Imhof, 120 Batzen) an jedem Feuer oder an der Leihgitarre beim Falkennest. Es gibt zwei Arten zu spielen:

- **Einfach:** eines der Grundlieder wählen und die Töne im Takt treffen (vier Tasten).
- **Mit Griffen** (E-158): wie auf einer echten Gitarre. Links den Griff wählen (Tasten 1–8 oder anklicken), rechts zupfen (Q W E R T Z, von der
  tiefen zur hohen Saite, oder die Saite anklicken) oder alle Saiten anschlagen (Leertaste, oder mit der Maus über die Saiten streichen). Ein Anschlag zählt nur,
  wenn Griff, Saite und Zeitpunkt stimmen. Der nächste Griff ist orange umrandet, der Liedtext läuft mit.
  **Die Bedienung steht immer da (E-165):** Über den Saiten alle Tasten und darunter der nächste Handgriff, z. B. «Griff G [1] dann [Q] zupfen».
  Stimmt der Griff, steht ein grünes Häkchen davor; die zweite Taste leuchtet, sobald man sie drücken soll. Auch auf Saiten, Kreisen, Balken und Griffen
  steht die Taste. Mit dem Gamepad erscheinen dessen Knöpfe, mit Touch steht in Worten, was zu tun ist.
  **Musik gibt es nur, wenn man richtig spielt:** Zu jedem getroffenen Anschlag klingt ein Stück Melodie, sonst bleibt sie stumm. Falscher Griff, falsche Saite
  oder falscher Moment klingen verstimmt und schnarren.
  Ohne Lied kann man frei spielen. Gamepad: Schultertasten wechseln den Griff, A schlägt an, X zupft die Saite, die dran ist.

Ab 60 % Treffern ist ein Lied **gelungen** und zählt für Aufgaben, ab 90 % ist es **gelernt** (Häkchen in der Liste, Abzeichen). Wer alle fünf Grundlieder
gelernt hat, bekommt das **Rondo**: im Dorfladen für 60 Batzen oder über Aylas Aufgabe «Das vergessene Rondo» im Unterstand auf dem Falkenhügel.
Erst mit dem Rondo spielt man mit Griffen, und erst dann sieht man die Lieder, die nur im Rondo stehen.

**Gedrucktes Buch (E-161):** Beim Gestalten der Figur sagt man, ob man das «Rondo» als gedrucktes Buch besitzt. Lieder mit `license: buch` sind nur
mit «Ja» spielbar, sonst stehen sie grau in der Liste. Die Antwort liegt im Profil dieses Computers und lässt sich in den Einstellungen
bei «Liederbuch Rondo» ändern. Das Spiel kann sie nicht überprüfen. Die Grundlieder und die Geschichte brauchen das Buch nie.
Einzelne Lieder gibt es nur bei «Mit Griffen» (`modes: griffe`, zuerst «Eine Seefahrt»).

Alle bisherigen Melodien und Texte sind für dieses Spiel geschrieben. Weitere Lieder und Griffe: [Lieder importieren](lieder-importieren.md).

Code: `scripts/leisure/song_play.gd` (Treffer), `guitar_play.gd` (dazu Griffe), `leisure_service.gd` (Server), `scripts/ui/song_panel.gd`,
`guitar_board.gd`, `chord_button.gd`, `guitar_guide.gd` (Anzeige der Bedienung), `key_cap.gd` (gezeichnete Taste). Test: `tests/integration/test_songbook.gd`.

## 7. Was man in `data/` verändern kann

- Angeln, Bogen, Musik: `data/balancing/leisure.tres` (Wartezeit bis zum Biss, Zeit zum Anschlagen, Spannung, Ringe und Punkte, Zittern,
  Genauigkeit im Takt). Alle Werte sind im Inspector erklärt. Fische: `data/fish/`.
- Lieder: `tools/songs/` und dann der Import. Ab wann ein Lied gelungen oder gelernt ist (`song_done_from`, `song_learned_from`), Erfahrung mit Griffen
  (`advanced_xp_factor`), Lautstärke der Melodie (`melody_db`): `data/balancing/leisure.tres`. Wann es das Rondo gibt und was es kostet
  (`needs_stat_amount`, `buy_price`): `data/items/rondo.tres`.

- Knoten: XP (`reward_xp`) und Fähigkeiten (`reward_skills`) direkt in `data/knots/*.tres`. Wege der Seile, Schritte und Texte stehen
  in `tools/data/make_knot_data.py`; das Skript darf jederzeit erneut laufen und behält XP und Fähigkeiten. Danach
  `tests/art/knot_sheet.gd` starten: Es speichert von jedem Knoten ein Bild mit allen Schritten.
- Karte: `data/map/tannental_map.tres` – Ausschnitt, Auflösung, Raster, Höhenlinien-Abstand, Ortsnamen,
  Quest-Ziele an/aus (`show_quest_targets`), Wimpel der endlosen Geschichte an/aus (`show_story_sites`),
  Figuren an/aus (`show_npcs`).
- Kompass: `data/items/kompass.tres` (Preis), Angebot im Dorfladen `data/shops/dorfladen.tres`.
- Kompass-Rätsel: in der Quest-Datei beim Ziel `compass_bearing` (Peilung in Grad, −1 = keine) und
  `marker_delay_seconds` (Wartezeit bis zur Hilfe, 0 = sofort markiert), z. B. `data/quests/main/main_3_2.tres`.
