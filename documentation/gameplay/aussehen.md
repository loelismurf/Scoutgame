# Aussehen der Spielfigur

Im Startmenü und im Pausenmenü öffnet «Aussehen» das Fenster mit der Vorschau. Wählbar sind 3 Staturen, 6 Gesichter,
7 Hauttöne, 11 Frisuren in 10 Farben und 35 Kleidungsstücke auf 9 Plätzen. Alles ist kosmetisch, Kleider geben keinen Vorteil.

![Aussehen](../grafik/figuren_ergebnis/aussehen.jpg)

## Aufbau

| Datei | Aufgabe |
|---|---|
| `data/looks/options.tres` (`LookOptions`) | Staturen, Gesichter, Hauttöne, Frisuren, Haarfarben, Plätze für Kleider |
| `data/looks/garments/*.tres` (`GarmentData`) | Ein Kleidungsstück: Platz, Name, Bild, was es verdeckt |
| `data/looks/default_look.tres` (`CharacterLook`) | So sieht eine neue Figur aus |
| `scripts/data_types/character_look.gd` | Gewähltes Aussehen; `from_dict` prüft fremde und alte Werte |
| `scripts/player/player_visual.gd` | Zeigt am Modell die passenden Teile und färbt Haut und Haare |
| `scripts/ui/look_panel.gd` | Fenster «Aussehen» |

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
schon bestehen).

## Noch offen

- Abzeichen am Hemd kommen später.
- Die Gesichter sind gemalt, es gibt keine Mimik. Die Körperformen für Kinder und Erwachsene (`char_base_*`) sind nicht umgesetzt.
