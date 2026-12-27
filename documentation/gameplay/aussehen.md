# Aussehen der Spielfigur

Beim ersten Start führt «Gestalte deine Figur» durch die Wahl. Später öffnet «Aussehen» im Startmenü und im Pausenmenü das Fenster
mit der Vorschau. Wählbar sind 5 Uniformen, 3 Staturen, 6 Gesichter, 6 Augenfarben, 7 Hauttöne, 11 Frisuren in 10 Farben und
35 Kleidungsstücke auf 9 Plätzen. Alles ist kosmetisch, Kleider geben keinen Vorteil.

![Aussehen](../grafik/figuren_ergebnis/aussehen.jpg)

![Uniformen der Stufen](../grafik/figuren_ergebnis/uniformen.jpg)

## Uniform der Stufe (E-086)

| Uniform | Hemd | Besatz | Extra |
|---|---|---|---|
| Wolfstufe | türkisblau | dunkelblau | – |
| Pfadistufe | beige | braun | – |
| Piostufe, beige | beige | rot | – |
| Piostufe, rot | rot | creme | dunkle Passe, Ärmelstreifen, Schulterschnur |
| Roverstufe | grün | dunkelgrün | – |

- Die Farben gelten für beide Pfadihemden (`is_uniform` in der Kleider-Datei). Besatz heisst: Schulterklappen, Taschenklappen, Bund,
  Saum und Namensstreifen. Am linken Ärmel sitzt das Zeichen der Stufe.
- Jede Person wählt frei und kann jederzeit wechseln. Die Wahl schaltet nichts frei und hat nichts mit den Stufen-Abzeichen zu tun.
- **Farben ändern:** `data/looks/uniforms/*.tres` (`shirt_color`, `trim_color`, `pattern_color`, `emblem`), ohne Code und ohne Blender.
- **Neue Uniform:** eine Datei kopieren, neue `id`, `display_name` und `order` setzen. Sie erscheint von selbst in der Auswahl.
- **So funktioniert es:** Die Textur zeigt ein beiges Hemd. `player_uniform.gdshader` rechnet aus, wie viel heller oder dunkler jede Stelle
  ist als der Stoff, und wendet das auf die neue Farbe an. Falten und Nähte bleiben dadurch erhalten. Die Maske
  `player_uniform_mask.png` sagt, wo Stoff, Besatz und Muster liegen.

## Feinheiten der Figur (E-087)

| Teil | Was man sieht | Wo ändern |
|---|---|---|
| Gesicht | Lider, Wimpern, Brauenhaare, Iris mit Fasern, Lippenfalten, Nasenflügel | `player_details.py` (`sharpen_face`), `player_sculpt.py` (`face_relief`) |
| Ohren, Hals | Ohrmuschel mit Falten, Halsmuskeln, Schlüsselbein | `player_sculpt.py` (`ear`, `neck_muscles`) |
| Hände, Füsse | einzelne Finger und Zehen, Knöchel, Nägel, Handlinien | `player_sculpt.py` (`Hand`, `foot`, `nail_plate`) |
| Haut | Poren, leichte Rötung und Schatten | `player_skin.gdshader`, Werte in `models/player_skin.tres` |
| Haare | Strähnen, die in einzelne Haare auslaufen; am Ansatz dunkler (E-113) | `player_hair.py`, `player_hair.gdshader` |
| Masse von Kopf und Augen | natürlicher als im Konzeptbild (E-113): Kopf 8 % kleiner, Augen rund 20 % | `HEAD_SCALE`, `EYE_SHRINK` in `player_shape.py`; danach Gesichter und Figur neu bauen |
| Kleider | Webmuster, Maschen, Falten, Knöpfe mit Rand, Kragen, gerolltes Halstuch mit Freundschaftsknoten (E-090) | `player_clothes.py`, `scarf_knot.py`, `player_clothes.gdshader` |

![Links vorher, rechts mit E-113](../grafik/figuren_ergebnis/spielfigur_vorher_nachher.jpg)

Diese Feinheiten sind für alle gleich und nicht einstellbar. Die `.py`-Dateien liegen in `tools/blender/lib/` und `tools/textures/`.

**So funktioniert es:** Poren und Stofffäden stehen nicht in der grossen Textur, sondern in kleinen Kacheln, die der Shader
wiederholt. So bleibt die Oberfläche auch ganz nah scharf. Schatten und Rötung der Haut stecken in den Farben der Eckpunkte.

## Gestalte deine Figur

Fünf Schritte: Name und Stufe, Körper, Gesicht, Haare, Kleider. Der Dialog kommt, wenn im Profil noch kein Aussehen steht, also auch
einmal bei bestehenden Spielständen ohne eigenes Aussehen. «Zufällig» würfelt Körper, Gesicht und Haare aus. Gespeichert wird erst mit
«Fertig», «Schliessen» bricht ab. Beim Start über die Kommandozeile (`--solo`, `--join=…`) kommt der Dialog nicht.

Zum Testen nochmals zeigen: mit `--profile=neu` starten oder in `user://profile.json` den Eintrag `look` löschen.

## Aufbau

| Datei | Aufgabe |
|---|---|
| `data/looks/options.tres` (`LookOptions`) | Staturen, Gesichter, Hauttöne, Frisuren, Haarfarben, Plätze für Kleider |
| `data/looks/garments/*.tres` (`GarmentData`) | Ein Kleidungsstück: Platz, Name, Bild, was es verdeckt |
| `data/looks/uniforms/*.tres` (`UniformData`) | Farben, Zeichen und Zusätze der Stufen |
| `data/looks/default_look.tres` (`CharacterLook`) | So sieht eine neue Figur aus |
| `scripts/data_types/character_look.gd` | Gewähltes Aussehen; `from_dict` prüft fremde und alte Werte |
| `scripts/player/player_visual.gd` | Zeigt am Modell die passenden Teile und färbt Haut und Haare |
| `scripts/ui/look_panel.gd` | Fenster «Aussehen» |
| `scripts/ui/character_creator.gd` | «Gestalte deine Figur», baut auf dem Fenster «Aussehen» auf |

**So funktioniert es:** `player.glb` enthält alle Kleider und Frisuren als eigene Netze am selben Skelett. `PlayerVisual`
schaltet nur die getragenen sichtbar. Lange Ärmel und Hosen blenden Arme und Beine aus, damit keine Haut durch den Stoff
schaut. Drei Verformungen (Blend Shapes) passen die Teile an: `sturdy` (Statur), `under_hat` (Haare liegen unter dem Hut
flach) und `in_boots` (Hosenbeine stecken im Stiefel).

**Speichern und Mehrspieler (E-055):** Das Aussehen liegt im Profil dieses Rechners (`user://profile.json`), nicht im
Spielstand. Beim Beitreten und nach jeder Änderung geht es an den Server. Er prüft es und schickt es allen weiter.

## Kleiderschrank und Laden (E-073)

14 Stücke gehören allen von Anfang an, auch die ganze Pfadikleidung. 18 kauft man für 60 bis 300 Batzen, 3 gibt es als Belohnung:

| Stück | Woher |
|---|---|
| Geflochtenes Armband, Lager-T-Shirt | Ende von Kapitel 4 und Kapitel 7 |
| Bäckerschürze | eine Schicht in der Bäckerei |
| alle anderen mit Preis | Dorfladen, Dorfmarkt, Hofladen und Alpladen, je eigene Auswahl |

- Im Laden steht jedes Stück mit Bild und Preis; gekaufte kann man dort gleich anziehen. Im Fenster «Aussehen» steht bei fehlenden Stücken, woher man sie bekommt.
- Was jemand besitzt, steht im Spielstand (`PlayerState.wardrobe`, Regeln in `scripts/player/wardrobe.gd`). Der Server prüft Kauf und Anziehen.
  Was man nicht besitzt, zeigt er den anderen nicht.
- Werte: `price` und `unlock_hint` in `data/looks/garments/`, Angebot in `data/shops/` (`garments_for_sale`), Belohnung in der Quest-Datei
  (`reward_garments`). Ein Test prüft, dass jedes Stück irgendwo zu bekommen ist.

## Etwas ändern

- **Farbe, Name oder Reihenfolge:** direkt in den Dateien unter `data/looks/`. Listen in `options.tres` nur hinten
  verlängern, denn gespeicherte Aussehen merken sich die Nummer.
- **Neues Kleidungsstück:** Form in `tools/blender/lib/player_clothes.py`, Bildausschnitt in
  `tools/textures/build_player_textures.py`, dann eine Datei in `data/looks/garments/` mit derselben `id`.
- **Neue Frisur:** Funktion in `tools/blender/lib/player_hair.py`, Eintrag in `STYLES` und in `options.tres`.

```powershell
D:\Programme\Blender\blender.exe --background --factory-startup --python tools/textures/build_player_textures.py
python tools/blender/build_models.py player --import
D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe --path . res://tests/art/look_studio.tscn -- --out=C:/Temp/looks
```

Die dritte Zeile ist das Fotostudio: Es fotografiert alle Frisuren und Kleider von vorn und hinten (der Ordner muss
schon bestehen). Mit `--only=uniform_nah,dialog` macht es nur diese Bilder, `--only=nah` zeigt Gesicht, Hände und Füsse von nahem.
Die Texturen lassen sich einzeln bauen: `-- faces`, `hair`, `tiles`, `clothes` oder `icons` am Ende der ersten Zeile.

## Noch offen

- Verdiente Abzeichen am Hemd kommen später (das Zeichen am Ärmel zeigt nur die Stufe).
- Die Leute im Dorf tragen noch ihre eigenen, gemalten Kleider, nicht die neuen Uniformfarben. Hände und Ohren sind auch bei ihnen
  modelliert (E-088), Gesicht und Haare sind einfacher als bei der Spielfigur.
- Die Bilder der Pfadihemden in der Kleiderauswahl und im Laden sind immer beige.
- Die Gesichter sind gemalt, es gibt keine Mimik. Die Körperformen für Kinder und Erwachsene (`char_base_*`) sind nicht umgesetzt.
