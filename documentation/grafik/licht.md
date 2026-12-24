# Licht und Atmosphäre

Tageszeit, Wetter, Wasser, nasser Boden, Farbstimmung und der Umriss um benutzbare Dinge (Grafik-Auftrag 2, Entscheid E-056).

![Licht und Atmosphäre](licht_ergebnis/licht.jpg)

## Was es gibt

| Teil | So sieht man es | Wo |
|---|---|---|
| Tag und Nacht | ein Spieltag dauert 48 Minuten; Sonne, Mond, Morgen- und Abendrot | `SkyController`, `WorldClock` |
| Wetter | Sonne, Wolken, Regen, Gewitter, Nebel | `data/weather/`, `SkyController` |
| Farbstimmung | am Abend kräftiger, nachts und bei bedecktem Himmel blasser | `SkyController`, Werte in `data/balancing/sky.tres` |
| Nasser Boden | wird bei Regen langsam dunkel und glänzend und trocknet danach langsam | globaler Shader-Wert `wetness`, `terrain.gdshader` |
| Wasser | Strömung, Wellen und Schaum; der Grund ist verzogen zu sehen und verschwindet mit der Tiefe (E-061) | `water.gdshader`, `water.tres` |
| Umriss | heller Rand um das, was man mit E benutzen kann | `TargetHighlight` an der Spielfigur |
| Bauplätze | gestampfte Erde statt einer einfarbigen Fläche | `assets/materials/build_ground.tres` (`only_layer` = Bodenschicht) |
| Wind | Laub und Gras bewegen sich | `foliage.gdshader` |
| Berge am Horizont | gemalte Bergkette | `MountainPanorama` |

Verwitterte und renovierte Gebäude sind eigene Modelle oder Bauzustände, es gibt dafür keinen Regler im Material.

## So funktioniert es

- `SkyController` liest zehnmal pro Sekunde Uhrzeit und Wetter und stellt Licht, Himmel, Nebel und Farbstimmung ein. Er ändert
  nie den Spielstand; jeder Computer rechnet für sich und kommt zum selben Bild.
- **Nässe:** ein Wert von 0 (trocken) bis 1 (nass). Er wandert langsam zum Ziel, das das Wetter vorgibt. Boden und Wasser lesen
  ihn als globalen Shader-Wert. Nach einem Zeitsprung setzt `settle_wetness()` ihn sofort.
- **Wasser:** Das Netz der Bäche bringt mit, wie viele Sekunden das Wasser bis zu jeder Stelle braucht (`ZoneBuilder`). Der Shader zieht
  die Zeit davon ab. So fliesst das Muster in jeder Kurve mit und im Gefälle schneller. Seen haben Dünung statt Strömung. Das
  Wasser schluckt Licht pro Meter, zuerst Rot. Im Compatibility-Renderer fehlt nur die Verzerrung des Grundes.
- **Umriss:** `TargetHighlight` schaut, welches Ziel der `Interactor` gewählt hat, und legt ein zweites Material darüber, das
  eine etwas grössere, umgestülpte Hülle zeichnet. Keinen Umriss bekommen Pflanzen aus Blattkarten, Bäume und Steine der
  Landschaft (ein gemeinsames MultiMesh) und grosse Dinge wie Häuser.
- **Zwei Renderer:** Forward+ rechnet mit linearen Farben, der Compatibility-Renderer (schwache Computer) mit sRGB. Darum
  rechnet der Import die gemalten Farben der Modelle um (`tools/import/model_import.gd`, Aufgabe 4). Ein eigener Shader, der
  feste Farbwerte benutzt, muss das mit `#if CURRENT_RENDERER == RENDERER_COMPATIBILITY` selbst berücksichtigen
  (Beispiel: `player_skin.gdshader`).

## Werte ändern

| Ich möchte … | Wo |
|---|---|
| kräftigere oder blassere Farben | `day_…`, `dusk_…`, `night_…` in `data/balancing/sky.tres` |
| dass Regenwetter grauer wirkt | `overcast_fade` in `data/balancing/sky.tres` |
| dass der Boden schneller nass oder trocken wird | `soak_seconds`, `dry_seconds` in `data/balancing/sky.tres` |
| dass nasser Boden dunkler ist oder mehr glänzt | `wet_darkness`, `wet_roughness` im Material des Bodens |
| trüberes oder klareres Wasser | `absorption`, `deep_color` in `assets/materials/water.tres` |
| mehr Strömung, Wellen oder Schaum | `flow_strength`, `ripple_strength`, `foam_depth`, `foam_speed` in `assets/materials/water.tres` |
| andere Sicht beim Tauchen | `absorption`, `darkening`, `light_shafts` in `assets/materials/underwater.tres` |
| anderen Umriss | Farbe und Breite in `assets/materials/interaction_outline.tres` |
| auch grössere Dinge umranden | `outline_max_size` in `data/balancing/player.tres` |
| längere oder kürzere Tage | `real_minutes_per_day` in `data/balancing/time.tres` |

Bilder zur Kontrolle: Bildertour mit `--nur=licht`. Für schwache Computer zusätzlich mit
`--rendering-method gl_compatibility` vor `--path`.
