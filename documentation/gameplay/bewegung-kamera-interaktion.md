# Bewegung, Kamera und Interaktion

Stand: Block A, Woche 1 des [Entwicklungsplans](../konzept/09-entwicklungsplan.md).
Ziel: «Man bewegt sich flüssig durch ein kleines Gelände.»

## Überblick: Welche Datei macht was?

| Datei | Aufgabe |
|---|---|
| `scenes/main/main.tscn` | Startszene: Welt «Tannental» + Spielerfigur + HUD |
| `scenes/player/player.tscn` | Spielerfigur (Klötzchen-Platzhalter), Kamera und Interaktionskugel |
| `scripts/player/player.gd` | Gehen, Rennen, Springen, Drehen, Rücksetzen nach Sturz |
| `scripts/player/camera_rig.gd` | Third-Person-Kamera mit Maus/Gamepad, Zoom, Wand-Ausweichen |
| `scripts/interaction/interactable.gd` | Macht ein Objekt «benutzbar» |
| `scripts/interaction/interactor.gd` | Wählt das beste benutzbare Objekt in Reichweite |
| `scripts/interaction/info_sign.gd`, `lantern.gd` | Zwei Beispielobjekte (Infotafel, Laterne) |
| `scripts/ui/hud.gd` + `scenes/ui/hud.tscn` | Hinweis «[E] Tafel lesen», Meldungsfenster, Tastenhinweise ([Einstieg](einstieg.md)), Bildrate auf Wunsch, Menüfenster (Esc = Pausenmenü) |
| `autoload/events.gd` | Globale Signale (Meldungen, Fenster offen/zu, Dialog, Werkbank, Baumodus) |
| `scenes/world/tannental.tscn` | Spielwelt 1 × 1 km ([Welt und Zonen](../architecture/welt-und-zonen.md)) |
| `tests/smoke_test.gd` | Automatischer Rauchtest der ganzen Szene |
| `tests/unit/test_interaction.gd`, `test_balancing_data.gd` | GUT-Tests: Zielauswahl, Datenprüfung der Werte |

## Steuerung

| Aktion | Tastatur/Maus | Gamepad | Name in der Eingabebelegung |
|---|---|---|---|
| Gehen | W A S D oder Pfeiltasten | linker Stick | `move_forward`, `move_back`, `move_left`, `move_right` |
| Rennen | Shift halten | linken Stick drücken | `sprint` |
| Springen | Leertaste | A / Kreuz | `jump` |
| Abtauchen im Wasser | C oder Strg | B / Kreis | `dive` ([Schwimmen und Tauchen](schwimmen-und-tauchen.md)) |
| Benutzen | E | X / Quadrat | `interact` |
| Beil oder Säge wechseln (beim Fällen) | Q | – | `switch_tool` ([Ressourcen abbauen](ressourcen-abbauen.md)) |
| Taschenlampe ein/aus | L | – | `toggle_flashlight` |
| Frage beantworten: Ja / Nein | T / U | – | `answer_yes`, `answer_no` ([Fragen](chat-und-moderation.md#befehle)) |
| Kamera drehen | Maus | rechter Stick | `look_left`, `look_right`, `look_up`, `look_down` |
| Zoom | Mausrad | Steuerkreuz hoch/runter | `camera_zoom_in`, `camera_zoom_out` |
| Pausenmenü (gibt die Maus frei) | Esc | – | `release_mouse` |

Tasten ändern: *Projekt → Projekteinstellungen → Eingabezuordnung*. Im Code werden nur die Aktionsnamen
verwendet, nie feste Tasten. Davon lebt die [Touch-Steuerung](touch-steuerung.md): Ihre Knöpfe drücken dieselben Aktionen.

## Wie die Bewegung funktioniert

1. Die Eingabe wird als 2D-Vektor gelesen (`Input.get_vector`). Gamepad-Sticks liefern Zwischenwerte,
   so kann man langsam schleichen.
2. Die Kamera übersetzt den Vektor in eine Richtung in der Welt: «vorwärts» ist immer dort, wohin die Kamera
   schaut (`CameraRig.get_move_direction`).
3. Die Geschwindigkeit nähert sich mit `move_toward` der Zielgeschwindigkeit an – Beschleunigen und
   Bremsen fühlen sich dadurch weich, aber direkt an.
4. Nur das Modell (`Visual`) dreht sich in Laufrichtung, nicht der ganze Körper. Die Kollisionskapsel
   ist rund, die Drehung spielt für die Physik keine Rolle.
5. **Springen** verzeiht kleine Ungenauigkeiten:
   - *Kojotenzeit*: Kurz nach dem Verlassen einer Kante darf man noch springen.
   - *Sprungpuffer*: Wer kurz vor der Landung drückt, springt trotzdem.
6. Fällt die Figur tiefer als `fall_reset_height` unter das Gelände, kommt sie zum Startpunkt zurück.

Steigungen bis 45° sind begehbar (Godot-Standard `floor_max_angle`). Bergauf wird die Figur langsamer: ab 15° allmählich, ab 40° noch 45 % Tempo
(`uphill_from_degrees`, `uphill_full_degrees`, `uphill_speed_factor` in `data/balancing/player.tres`). Die Füsse laufen dabei am Boden, auch beim Rennen. Einen Rand hat
die Welt nicht. Steckt die Figur im Boden fest (z. B. nach einem Sprung an einen Ort), holt die
Welt sie nach oben (`scripts/world/game_world.gd`).

## Gehen, Traben, Rennen

Der `FigureAnimator` (`scripts/player/figure_animator.gd`) wählt die Gangart nach dem Tempo: bis 2,2 m/s Gehen, bis 5,2 m/s
Traben, darüber Rennen (`jog_from`, `run_from`). `gait_margin` verhindert, dass die Figur an der Grenze hin und her wechselt.
Die Animation läuft genau so schnell, dass die Füsse nicht rutschen: Die Schrittlänge steht im Modell. Beim Beschleunigen und in
Kurven neigt sich die Figur. Die Bewegungen selbst stehen in `tools/blender/lib/figure_gaits.py`
([E-058](../architecture/entscheidungen.md)).

**Springen** hat drei Bewegungen (`tools/blender/lib/figure_jumps.py`, E-129): Sprung aus dem Stand, Schrittsprung im Laufen und das
Abfedern beim Landen. Vom Absprung bis zur Landung läuft genau eine davon. Der `FigureAnimator` merkt die Landung daran, dass die Figur
nicht mehr so schnell fällt wie im freien Fall. Das stimmt auch am Hang, auf einer Kante und bei Mitspielern.

## Taschenlampe

Zu kaufen im Dorfladen (25 Batzen), ein und aus mit [L] oder im Rucksack. Die Figur hält sie vor sich, der Lichtkegel zeigt dorthin, wohin
sie schaut. Er hängt am Körper und nicht an der Hand, sonst würde das Licht bei jedem Schritt zittern. Mitspieler sehen das Licht ebenfalls;
der Server lässt nur Lampen leuchten, die im Rucksack sind.

| Wert (`beam` in `data/items/taschenlampe.tres`) | Start | Wirkung |
|---|---|---|
| `energy`, `color` | 8, warmweiss | Helligkeit und Farbe |
| `reach` / `angle` / `softness` | 28 m / 28° / 0,9 | Reichweite, halbe Öffnung, weicher Rand |
| `tilt` | 9° | So viel zeigt der Kegel nach unten |
| `has_shadows` | ja | Schatten im Licht der eigenen Lampe (nur wenn das Grafikprofil Schatten hat) |

Eine weitere Lampe braucht keinen Code: einem Gegenstand das Feld `beam` geben. Skripte: `scripts/player/hand_lamp.gd` (Licht),
`arm_hold.gd` (Armhaltung), `player_sync.gd` (Netzwerk).

## Wie die Kamera funktioniert

```
CameraRig (folgt der Figur weich, dreht sich links/rechts)
  └ SpringArm3D (neigt sich hoch/runter, wird vor Wänden kürzer)
      └ Camera3D
```

- Der **SpringArm3D** prüft jedes Bild, ob zwischen Figur und Kamera etwas im Weg ist (nur Physik-Ebene 1
  «world»). Wenn ja, rückt die Kamera näher heran – zum Testen ins Pfadiheim laufen.
- **Physik-Interpolation** ist eingeschaltet: Die Physik läuft mit 60 Schritten pro Sekunde, die Kamera
  liest die geglättete Position. So ruckelt nichts, auch auf 144-Hz-Bildschirmen.
- Beim Einfangen der Maus meldet das System oft einen grossen Sprung; die erste Mausbewegung danach wird
  deshalb ignoriert.

## Wie Interaktion funktioniert

```
Spielerfigur                                  Objekt in der Welt (z. B. Infotafel)
  └ Interactor (Kugel, r = 1,5 m)   findet →    └ Interactable (Area3D, Ebene 3)
        │                                             │ Signal «interacted»
        │ Taste E → try_interact()                    ▼
        └──────────────────────────────────▶   Skript am Objekt (info_sign.gd)
                                                      │ Events.message_requested
                                                      ▼
                                                    HUD zeigt Text
```

- Der Interactor wählt jedes Physik-Bild das **nächste** Objekt. Objekte **hinter** der Figur zählen doppelt
  so weit entfernt – was man anschaut, gewinnt.
- Das HUD liest `current_target` und zeigt «[E] Tafel lesen». Die Taste wird aus der Eingabebelegung gelesen.
- **Für Block B (Multiplayer) wichtig:** Laterne und Tafel ändern keinen Spielstand und dürfen deshalb direkt
  reagieren. Objekte, die Inventar, Quests usw. verändern, schicken eine *Anfrage* an die Spiellogik
  (siehe Technik-Kapitel 9.6).

### Anleitung: Neues benutzbares Objekt erstellen

1. Neue Szene, Wurzel z. B. `StaticBody3D`, Modell und Kollisionsform hinzufügen.
2. Kind-Node `Area3D` hinzufügen, Skript `scripts/interaction/interactable.gd` zuweisen, Name «Interactable».
3. Darunter eine `CollisionShape3D` (z. B. Kugel mit 1 m Radius) – so nah muss man herankommen.
4. Im Inspektor `prompt_text` setzen, z. B. «Truhe öffnen».
5. Skript an die Wurzel hängen und im Tab *Node → Signale* das Signal `interacted` der Area damit verbinden.
6. In der Funktion die Aktion programmieren. Vorlage: `scripts/interaction/lantern.gd`.

Physik-Ebene und Einstellungen der Area setzt `interactable.gd` automatisch.

## Veränderbare Werte

### `data/balancing/player.tres` (Spielerfigur)

| Wert | Start | Wirkung |
|---|---|---|
| `walk_speed` | 4,0 m/s | Gehgeschwindigkeit |
| `sprint_speed` | 7,0 m/s | Rennen |
| `ground_acceleration` | 30 m/s² | Anfahren am Boden (höher = direkter) |
| `ground_deceleration` | 40 m/s² | Anhalten am Boden |
| `air_acceleration` | 8 m/s² | Lenken in der Luft |
| `turn_speed` | 12 | Drehgeschwindigkeit der Figur |
| `jump_velocity` | 5,0 m/s | ergibt ca. 1,25 m Sprunghöhe |
| `coyote_time` | 0,12 s | Kojotenzeit |
| `jump_buffer_time` | 0,12 s | Sprungpuffer |
| `interaction_radius` | 1,5 m | Reichweite für «Benutzen» |
| `fall_reset_height` | −20 m | So tief unter dem Gelände geht es zurück zum Start |

### `data/balancing/camera.tres` (Kamera)

| Wert | Start | Wirkung |
|---|---|---|
| `distance` / `min_distance` / `max_distance` | 5 / 2 / 9 m | Abstand und Zoom-Grenzen |
| `zoom_step`, `zoom_smoothing` | 0,5 m, 10 | Zoom pro Mausrad-Schritt, Weichheit |
| `height` | 1,5 m | Blickpunkt über den Füssen |
| `start_pitch_deg` / `min_pitch_deg` / `max_pitch_deg` | −20° / −70° / 25° | Neigung |
| `mouse_sensitivity` | 0,15 °/px | Mausempfindlichkeit |
| `gamepad_sensitivity` | 140 °/s | Stick-Empfindlichkeit |
| `follow_smoothing` | 15 | Wie direkt die Kamera folgt |

### Fenster «Steuerung» (Pause und Startmenü → Einstellungen)

Jede Person stellt auf ihrem Computer selbst ein: Mausempfindlichkeit und Drehtempo am Gamepad (20–300 % der Werte oben), Hoch/Runter
umkehren und alle Tasten. Ist eine Taste schon vergeben, tauschen die beiden Aktionen. Fest bleiben Esc, linke und rechte Maustaste,
Mausrad und die Gamepad-Knöpfe. Das Fenster ist zugleich die Übersicht aller Tasten: Die festen stehen unten. Gespeichert wird in `user://settings.cfg`, Abschnitt `[controls]`.

- Code: `scripts/settings/controls.gd` (Autoload `Controls`), Fenster `scripts/ui/controls_panel.gd`.
- **Neue Aktion umbelegbar machen:** in der Eingabebelegung des Projekts anlegen und in `Controls.ACTIONS` mit Namen eintragen.
  Soll sie fest bleiben, kommt sie in `ControlsPanel.FIXED`. Fehlt sie an beiden Orten, schlägt `test_controls` an.
- **Taste in einem Text nennen:** nie «Drück M» schreiben, sondern `{key:toggle_map}`. `InputNames.fill()` setzt die echte Taste ein
  (Meldungen, Gespräche und Aufgabentexte tun das schon).

Die Skript-Standardwerte in `scripts/data_types/` sind absichtlich 0: Alle echten Werte stehen in den
`.tres`-Dateien (siehe [E-014](../architecture/entscheidungen.md)).

## Spielwelt

Das frühere Testgelände (CSG-Klötze, 120 × 120 m) ist in Block C durch die Welt «Tannental» ersetzt worden:
Neue Spielerinnen und Spieler kommen am Bahnhof an ([Einstieg](einstieg.md)). Beim Wegkreuz (Testszenen, Sturz): Pfadiheim Falkennest geradeaus, Falkenhügel mit Aussicht rechts, Fuchsenwald links,
Lindwil im Süden. Karte und Aufbau: [Welt und Zonen](../architecture/welt-und-zonen.md).

## Automatischer Test

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . res://tests/smoke_test.tscn
```

Prüft 11 Punkte (Boden, Springen, Landen, Laufen, Kamera, Tafel, HUD, Laterne, Sturz-Rücksetzung).
Am Ende steht `ALLE TESTS BESTANDEN` (Exit-Code 0) oder die Anzahl der Fehler (Exit-Code 1).

Zusätzlich prüfen GUT-Tests (`tests/unit/`) die Zielauswahl des Interactors in einer Mini-Welt und ob die
Werte in `data/balancing/` stimmig sind (z. B. Rennen schneller als Gehen). Start siehe README.

## Bekannte Grenzen

- Keine Treppen: `CharacterBody3D` steigt keine Stufen hoch. Treppen werden später als unsichtbare Rampe
  mit sichtbaren Stufen gebaut.
- Die Füsse passen sich der Neigung des Bodens nicht an (an steilen Hängen sichtbar).
- Texte (Tafeln, Hinweise) stehen noch direkt in Szenen/Skripten, nicht in Übersetzungsdateien.
