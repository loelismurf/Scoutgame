# Touch-Steuerung

Für Handy und Tablet im Querformat; am PC ändert sich nichts. Fertig gebaut. **Offen:** Kapitel 1 auf einem echten Handy und einem Tablet nur mit den Fingern
durchspielen und das Profil «Handy» dort messen ([Android-App](../tutorials/android-app.md#messungen)). Entscheide: [E-159 und E-163](../architecture/entscheidungen.md).

## Bedienung

| Finger | Wirkung |
|---|---|
| Daumen links | Stick: Er erscheint dort, wo der Daumen aufsetzt. Kleiner Ausschlag = langsam, über den Ring hinaus = rennen |
| Wischen auf freier Fläche | Kamera drehen |
| Zwei Finger auf freier Fläche | Zoom |
| **Benutzen** | wie E: sprechen, öffnen, arbeiten (halten), absteigen, Bogen und Angel. Blass, wenn nichts in der Nähe ist |
| **Springen** | wie Leertaste, im Wasser auftauchen |
| Zusatzknöpfe | nur da, wenn sie etwas bewirken, siehe unten |
| **Menü** | klappt grosse Knöpfe auf: Rucksack, Tagebuch, Karte, Bauen, Abteilung, Spielgruppe, Chat, Fotografieren, Nächstes Dorf, Pfadi-Pass, Pause. |
| Zurück-Taste (Android) | wie Esc: schliesst, was offen ist, sonst Pausenmenü. Das Spiel beendet sie nicht |
| Wischen in einem Fenster | rollt, auch über Knöpfen |
| Minikarte antippen | grosse Karte |

| Situation | Knöpfe |
|---|---|
| Zu Fuss | Benutzen, Springen; dazu Lampe (wenn im Rucksack), Pferd rufen (wenn man eines hat), Abbauen (vor einem eigenen Bau) |
| Im Wasser | Benutzen, Springen oder Auftauchen, Abtauchen (halten) |
| Auf dem Pferd | Absteigen, Springen, Schneller, Langsamer |
| Im Kanu | Aussteigen |
| Angeln | ein grosser Knopf: Einholen, beim Biss Anhauen |
| Beil und Säge | ein grosser Knopf: Schlagen oder Drücken; Werkzeug wechseln |
| Bauen und Heim | Aufstellen (Abstecken, Abbauen), Drehen, Fertig; bei Boden, Wand, Treppe und Dach Geschoss höher und tiefer |
| Fotomodus | Foto, Figur zeigen oder verstecken, Höher, Tiefer, Fertig; Stick bewegt die Kamera, zwei Finger zoomen |

**Herstellen und Bauen:** Der erste Tipp auf ein Bild wählt aus und zeigt, was es braucht. Erst der Knopf «Herstellen» oder «Bauen» darunter legt los. Im
Heim-Fenster heisst er «Aufstellen». Am PC genügt weiterhin ein Klick aufs Bild, weil dort schon das Darüberfahren alles zeigt.

Die Minikarte liegt mit Touch **oben rechts**, kleiner und ohne die Knöpfe am Rand. Darunter stehen Uhrzeit, Energie und Batzen. So bleibt unten alles frei.

**Chat:** Zu sieht man die letzten drei Zeilen oben links unter den Aufgaben. Offen liegt das Eingabefeld zuoberst, damit die Bildschirmtastatur es nicht verdeckt.
**Anfragen** haben grosse Knöpfe «Ja» und «Nein». **Knöpfe in Fenstern** sind höher als am PC. **Kleine Bildschirme** (bis 90 mm hoch) beginnen mit
Schriftgrösse 130 %, solange niemand unter *Bedienungshilfen* etwas anderes wählt.

**Karte:** ein Finger verschiebt, zwei zoomen (die Stelle unter den Fingern bleibt liegen), dazu Knöpfe + und −. Die Knöpfe stehen links neben der Karte.
**Bogen:** Irgendwo wischen verschiebt das Visier, «Spannen» halten und loslassen schiesst. So verdeckt kein Finger die Scheibe.
**Musik:** Jeder Finger zählt. Während eines Lieds mit Griffen liegen die Griffe links und die Saiten rechts; Liste und Auswahl verschwinden so lange. Über den Saiten steht der nächste Handgriff.
**Knoten und Morsen:** Punkte und Zeichen sind leichter zu treffen. Drucken gibt es mit Touch nicht.
**Bildschirmtastatur:** Verdeckt sie ein Textfeld, rückt die ganze Oberfläche hoch.

**Texte** nennen mit Touch die Knöpfe statt der Tasten: «Benutzen» statt E, «Menü → Karte» statt M. Hinweise für Neue stehen oben in der Mitte.
**Erklärungen:** Was am PC beim Darüberfahren erscheint (z. B. woher ein Ding im Rucksack kommt), zeigt ein Tipp darauf.

## Einstellungen

Pausenmenü → *Steuerung*. Der Teil «Touch» ist nur auf Geräten mit berührbarem Bildschirm da; solange man mit den Fingern spielt, fehlen dort Maus und Tasten.

| Einstellung | Werte | Wirkung |
|---|---|---|
| Touch-Knöpfe | Automatisch, Immer ein, Aus | Automatisch: ein Finger zeigt sie, Taste oder Maus blendet sie aus. Auf dem Handy gibt es keine Wahl |
| Grösse der Knöpfe | 80 bis 130 % | auch Stick und «Menü» |
| Deckkraft der Knöpfe | 30 bis 100 % | ganz unsichtbar geht nicht |
| Tempo beim Umsehen | 20 bis 300 % | Drehen der Kamera beim Wischen |
| Seiten tauschen | ein, aus | Knöpfe links, Stick rechts; die Karte öffnet dann links |

Gespeichert in `user://settings.cfg`, Abschnitt `[touch]`. «Hoch und runter umkehren» gilt auch beim Wischen.

## Am PC ausprobieren

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64.exe" --path . -- --touch
```

Dann gilt die Maus als Finger, immer nur einer. Auf einem Laptop mit Touchscreen braucht es das nicht: Der erste Finger blendet die Knöpfe ein, eine Taste
oder ein Mausklick blendet sie wieder aus.

## So funktioniert es

1. `InputMode` (Autoload) merkt, ob Finger oder Tasten benutzt werden, und meldet jeden Wechsel mit `changed`.
2. `TouchControls` zeigt dann Stick und Knöpfe. Hinter einem Fenster und in der Einleitung sind sie weg.
3. Stick und Knöpfe drücken **gewöhnliche Aktionen** der Eingabebelegung (`move_forward`, `jump`, `interact` …). Figur, Pferd und Kanu wissen nichts von Touch.
4. Hinter den Knöpfen liegt die `LookArea`. Sie dreht die Kamera und fängt die unechten Mausklicks ab, die Godot aus jedem Finger macht. Ohne sie
   würde jedes Umsehen ein Gebäude aufstellen.
5. Tasten stehen in Texten als `{key:toggle_map}`. `InputNames` setzt die Taste oder den Knopf ein. **In `data/` darum nie «Klick», «Maus» oder eine Taste
   direkt schreiben** – ein Test prüft es bei Quests, Anleitung und Tipps.
6. Verschwindet ein Knopf, während man ihn hält, lässt er die Aktion los. Sonst ginge die Figur nach dem Schliessen eines Fensters allein weiter.

| Teil | Datei |
|---|---|
| Finger oder Tasten? | `scripts/settings/input_mode.gd` |
| Ebene mit allen Knöpfen, Anordnung | `scripts/ui/touch/touch_controls.gd` (Node `TouchControls` in `scenes/main/main.tscn`) |
| Aufgeklapptes Menü | `scripts/ui/touch/touch_menu.gd`; neuer Eintrag = eine Zeile in `ENTRIES` |
| Rollen in Fenstern | `scripts/ui/touch/touch_scroll.gd` |
| Knöpfe des Fotomodus | `scripts/ui/touch/photo_touch.gd` |
| Zuerst wählen, dann herstellen | `scripts/ui/tile_panel.gd` (`_choose`, `_add_start_button`), `scripts/ui/home_panel.gd` |
| Oberfläche über die Tastatur rücken | `scripts/ui/touch/keyboard_shift.gd` |
| Einstellungen | `scripts/settings/touch_settings.gd` (`InputMode.settings`), Fenster: `scripts/ui/controls_panel.gd` |
| Namen der Knöpfe in Texten | `scripts/utils/input_names.gd` (`TOUCH_NAMES`) |
| Erklärungen beim Antippen | `scripts/ui/touch/touch_tips.gd` |
| Hinweise für Neue | `data/balancing/key_hints.tres`, Feld `touch_text` (leer = kommt mit Touch nicht) |
| Knopf, Stick, Wischfläche | `scripts/ui/touch/touch_button.gd`, `touch_stick.gd`, `look_area.gd` |
| Minikarte und Anzeigen umstellen | `scripts/ui/hud.gd` (`_place_corner`, `_place_minimap`) |
| Test | `tests/integration/test_touch.gd`, Bilder: `tests/visual_tour.tscn -- --nur=touch --groesse=1560x720` |

**In Godot 4.8 gemessen:** Drei Finger gleichzeitig (Stick, Wischen, Knopf) gehen mit gewöhnlichen Knöpfen. `Input.action_press` allein erreicht
`_unhandled_input` nicht, darum schicken die Knöpfe ein `InputEventAction`. Die unechten Mausklicks bleiben eingeschaltet, denn so funktionieren alle Fenster.

**Masse:** Ein 6,1-Zoll-Handy quer hat bei unseren 720 Punkten etwa 11 Punkte pro Millimeter. Unter 84 Punkten (48 dp) trifft man einen Knopf schlecht.

**Neuer Knopf:** in `TouchControls` die Aktion mit einem Platz in `PLACES` eintragen und in `_wanted_buttons()` sagen, wann er da ist und was darauf steht.
Den Namen für Texte in `InputNames.TOUCH_NAMES` ergänzen. **Neue Aktion ohne Knopf:** im Test unter `WITHOUT_BUTTON` begründen, sonst schlägt er fehl.

## Veränderbar in `data/balancing/touch.tres`

| Wert | Start | Wirkung |
|---|---|---|
| `stick_size`, `stick_tip_size` | 200 / 90 | Ring und Knopf des Sticks |
| `stick_area` | 0,36 × 0,62 | Feld unten links, in dem der Stick erscheinen kann (Anteil des Bildschirms) |
| `run_from` / `run_until` | 1,35 / 1,15 | Ab hier rennt die Figur, darunter geht sie wieder (1 = Rand des Rings) |
| `look_degrees_per_px` | 0,22° | Drehtempo beim Wischen |
| `zoom_px_per_meter` | 70 | Kleiner = schnellerer Zoom |
| `interact_size`, `jump_size`, `extra_size`, `menu_size` | 132 / 112 / 96 / 84 | Grösse der Knöpfe; unter 84 trifft man sie auf dem Handy schlecht |
| `margin`, `gap`, `corner_margin` | 28 / 18 / 12 | Abstände |
| `button_color`, `pressed_color`, `edge_color`, `idle_alpha` | – | Farben und Durchsichtigkeit |
| `menu_entry_size`, `menu_gap` | 178 × 84 / 12 | Knöpfe im aufgeklappten Menü |
| `window_button_margin` | 14 | Höhe der Knöpfe in Fenstern (am PC 6) |
| `scroll_deadzone` | 14 | So weit wischen, bis ein Fenster rollt |
| `chat_lines`, `above_keyboard` | 3 / 0,45 | Chatzeilen, wenn er zu ist; Anteil des Bildschirms über der Tastatur |
| `small_screen_mm`, `small_screen_text` | 90 / 1,3 | Ab hier abwärts grössere Schrift beim ersten Start |
| `keyboard_gap` | 12 | Abstand zwischen Textfeld und Bildschirmtastatur |
| `aim_meters_per_px` | 0,004 | Bogen: So weit wandert das Visier pro Bildpunkt; kleiner = genauer |
| `song_board_height`, `guitar_board_height` | 260 / 310 | Höhe der Saiten |
| `knot_reach`, `morse_sign_size` | 3 / 54 × 60 | Wie leicht man Knotenpunkte und Morsezeichen trifft |
| `minimap_scale` | 0,75 | Grösse der Minikarte im Vergleich zum PC |
