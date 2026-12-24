# Schwimmen und Tauchen

Im tiefen Wasser schwimmt die Figur von selbst. Mit **C** (oder Strg, am Gamepad B) taucht sie ab. Entscheid: E-062.

## So spielt es sich

- **Schwimmen:** Wird das Wasser tiefer als 1,35 m, schwimmt die Figur. Shift macht sie schneller, mit der Leertaste kommt sie ans Ufer.
- **Tauchen:** C halten = hinunter, Leertaste = hinauf. Ohne Taste treibt die Figur langsam nach oben.
- **Atem:** Unter Wasser erscheinen Luftblasen in der Anzeige. Der Vorrat reicht 30 Sekunden, die letzten 30 % sind eine Warnung.
  Ist er leer, steigt die Figur von selbst auf. Verletzt wird niemand, und nichts geht verloren.
- **Luft holen:** An der Oberfläche ist der Atem nach 5 Sekunden wieder voll. Nach dem letzten Atemzug geht es erst ab 40 % wieder hinunter.

Zu finden gibt es im Birkensee (rund 12 m tief) Fische, Wasserpflanzen und eine versunkene Glocke. Dazu gehören die Aufgabe
«Die versunkene Glocke» beim Bootsverleiher und die Tagesaufgabe «Sauberer Seegrund» (`gt_seegrund`).

## Aufbau

| Datei | Aufgabe |
|---|---|
| `scripts/player/swimmer.gd` | Rechnet senkrechtes Tempo und Atem aus Wassertiefe und Tasten |
| `scripts/player/player.gd` | Fragt den `Swimmer` in jedem Physikschritt und bewegt die Figur |
| `scripts/world/game_world.gd` → `water_depth_at` | Wie tief ist das Wasser an dieser Stelle? |
| `scripts/ui/breath_display.gd` | Blasen in der Anzeige |
| `scripts/effects/lake_life.gd` | Fische rund um die Kamera |
| `assets/materials/underwater.gdshader` | Farbe, Licht und Sichtweite unter Wasser |
| `tools/blender/lib/figure_water.py` | Bewegungen: Wasser treten, schwimmen, tauchen |

Der Atem gehört nur zur eigenen Figur. Der Server kennt ihn nicht, weil weder Rucksack noch Aufgaben davon abhängen. Was man auf
dem Grund findet, prüft wie immer der Server.

## Werte ändern (`data/balancing/player.tres`)

| Ich möchte … | Feld |
|---|---|
| länger tauchen | `breath_seconds` |
| schneller Luft holen | `breath_recovery_seconds` |
| früher wieder abtauchen dürfen | `breath_needed_share` |
| schneller schwimmen oder tauchen | `swim_speed`, `dive_speed`, `swim_sprint_factor`, `dive_vertical_speed` |
| dass die Figur stärker nach oben treibt | `buoyancy` |

Tests: `tests/unit/test_swimmer.gd`, `tests/integration/test_diving.gd`.
