# Effekte

Feuer, Rauch, Wolken, Gischt, Regen, Spuren und kurze Effekte beim Arbeiten (Grafik-Auftrag 13, Entscheid E-054).

![Effekte](effekte_ergebnis/effekte.jpg)

## Was es gibt

| Effekt | Wo | Szene oder Skript |
|---|---|---|
| Feuer mit Funken und Rauch | Feuerstellen, Kamin im Pfadiheim, Fackeln, Laternen (nur Flamme) | `scenes/effects/fire.tscn`, `flame.tscn`, `FlickerLight` |
| Kaminrauch | Häuser im Dorf, Alp, Pfadiheim | `chimney_smoke.tscn`, verteilt durch `make_world.py` (`CHIMNEYS`) |
| Fliessendes Wasser | Bäche und Wasserfall: Muster und Schaum wandern so schnell wie das Wasser, im Gefälle schneller | `water.gdshader`, `waterfall.gdshader` ([Licht](licht.md)) |
| Brunnen | Dorfplatz, Alp, Bausatz und neue Dörfer: Strahl fällt, Ringe laufen nach aussen, Spritzer und Plätschern (nur in der Nähe) | `water_basin.gdshader`, `scenes/effects/fountain_water.tscn`, `scenes/world/places/village_fountain.tscn`, Ton `data/sounds/fountain.tres` |
| Unter Wasser | Farbe, Lichtstrahlen, Lichtnetz auf dem Grund, Luftblasen, Fische | `underwater.gdshader`, `StepEffects`, `LakeLife` ([Tauchen](../gameplay/schwimmen-und-tauchen.md)) |
| Gischt | Wasserfall in der Tannbachschlucht | `waterfall_mist.tscn` |
| Ziehende Wolken | Himmel, mehr bei schlechtem Wetter | `CloudLayer` (Knoten `Clouds`) |
| Regentropfen und Ringe | bei Regen; unter einem Dach regnet es nicht | `SkyController`, `EffectLayer` |
| Fussspuren | Erdwege, Waldboden, Ufer, Schnee – nicht auf Gras, Kies und Pflaster | `StepEffects`, `GroundMarks` |
| Tierspuren, Ringe hinter Enten | wo die Tiere gehen und schwimmen | `Animal`, Felder `track…` in `AnimalData` |
| Staub, Spritzer | schnell laufen, landen, durchs Wasser gehen | `StepEffects` |
| Blätter, Funken, Staub | Baum fällen, Feldstein abbauen | `HarvestField`, Feld `hit_effect` in `HarvestData` |
| Fallende Blätter | tagsüber im Wald | `EffectLayer` |
| Spur zum Ort | endlose Geschichte, «Spurensuche» | `StorySites`, Feld `shows_tracks` in `StoryPlotData` |

## So funktioniert es

- `EffectLayer` (Knoten `Effects` in der Welt) ist die zentrale Stelle. Ein kurzer Effekt braucht eine Zeile und räumt sich
  selbst weg: `EffectLayer.burst_at(self, EffectLayer.DUST, position)`.
- `GroundMarks` zeichnet alle Spuren in einem Schritt. Ist der Vorrat voll, ersetzt die neuste Spur die älteste.
- `SkyController` gibt die Helligkeit des Tages als globalen Shader-Wert `daylight` weiter. Rauch, Wolken und Spuren werden
  darum nachts dunkel, Flammen nicht.
- `PathSurface` rechnet aus, wie hoch die gezeichnete Wegfläche liegt. Schuhe, Pfoten und Spuren stehen dadurch genau darauf.
- Die Bilder macht `tools/textures/build_effects.py` aus den Konzeptbildern (in Blender ausführen, Ziel `assets/textures/effects/`).

## Werte ändern

| Ich möchte … | Wo |
|---|---|
| weniger Partikel auf schwachen Computern | `effects_amount` in `data/graphics/*.tres` |
| mehr Regentropfen | `rain_drops` in `data/balancing/sky.tres` |
| dass Spuren länger liegen bleiben | `track_seconds`, `track_count` am Knoten `Effects` |
| mehr oder schnellere Wolken | `count`, `drift` am Knoten `Clouds` |
| dass ein Tier andere Spuren macht | `track`, `track_size`, `track_step` in `data/animals/*.tres` |
| dass Brunnenwasser schneller fällt oder stärkere Ringe wirft | `fall_speed`, `ring_strength` in `assets/materials/models/water_basin.tres` (Vorgaben im Shader) |
| Rauch aus einem weiteren Haus | Eintrag in `CHIMNEYS` in `tools/world/make_world.py` |

Bilder zur Kontrolle: Bildertour mit `--nur=effekte`.
