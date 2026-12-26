# Grafikprofile und Grafik-Einstellungen

Stand Block C. Grundsatz: **gute Grafik zuerst, schwache PCs als Zweitziel** ([E-021](entscheidungen.md)).
Technik: [E-023](entscheidungen.md).

## Profile

| Profil | Renderer | Sichtweite | Bewuchs | Kleinkram am Boden | Schatten | Effekte | Kantenglättung |
|---|---|---|---|---|---|---|---|
| **Sehr niedrig** | Compatibility | 200 m | 30 % | bis 22 m | aus | – | – (Auflösung 75 %) |
| **Niedrig** | Compatibility | 300 m | 50 % | bis 38 m | 1 Stufe, 60 m | – | MSAA 2× |
| **Mittel** | Forward+ | 450 m | 75 % | bis 55 m | 2 Stufen, 100 m | Umgebungsverdeckung, Leuchten | FXAA |
| **Hoch** (Standard) | Forward+ | 650 m | 100 % | bis 75 m | 4 Stufen, 160 m, weich | + indirektes Licht, volumetrischer Nebel | MSAA 2× |
| **Ultra** | Forward+ | 900 m | 100 % | bis 110 m | 4 Stufen, 200 m, weich, Gras wirft Schatten | + globale Beleuchtung (SDFGI) | MSAA 4× + TAA |

### Grosse Bildschirme (2K, 4K) und Feinstruktur (E-079)

| Profil | Feinstruktur bis (`near_detail_reach`) | Dichte Kleinkram (`cover_density`) | 3D höchstens (`sharp_lines`) |
|---|---|---|---|
| Mittel | 14 m | 1,0 | 1080 Zeilen |
| Hoch | 24 m | 1,0 | 1080 Zeilen |
| Ultra | 38 m | 1,4 | 1260 Zeilen |

- **Auffüllen:** Ist das Fenster höher als `sharp_lines`, rechnet die Grafikkarte die 3D-Welt kleiner, und FSR 2 füllt auf. Schrift,
  Fenster und Symbole haben immer die volle Auflösung. Ausschalten: Fenster «Grafik», «2K und 4K mit FSR auffüllen».
- **Feinstruktur:** Boden (`terrain.gdshader`), Holz, Stein, Putz, Dächer und Stoff (`surface.gdshader`) und Laub (`foliage.gdshader`)
  zeigen in der Nähe eine zweite, viel feinere Lage. Stärke pro Material: `detail_repeat`, `detail_color`, `detail_normal` in
  `assets/materials/models/*.tres`.
- **Eigene Shader und Bewegung:** Nie `POSITION` schreiben, sondern `VERTEX`. Sonst kennt FSR 2 die Bewegung nicht, und die Fläche verschmiert.

Gemessen am 2026-12-25 (RTX 3060, stehend am Bahnhof / auf der Wiese, Bilder pro Sekunde, Bildschirm ohne V-Sync):

| Profil | Full HD | 2K | 4K | 4K vor E-079 |
|---|---|---|---|---|
| Hoch | 72 / 86 | 65 / 70 | 58 / 59 | 43 / 42 |
| Ultra | 41 / 44 | 38 / 43 | 38 / 38 | 24 / 25 |
| Niedrig (Compatibility) | 254 / 291 | 214 / 232 | 149 / 152 | nicht gemessen |

In Full HD kostet das Mehr an Details Bilder: vorher Hoch 88 / 103, Ultra 55 / 57. Grösster Posten ist das Gras.

Gemessen am 2026-12-26 nach E-107, Dreiecke im Bild in Millionen (Budget: Niedrig 2, sonst 5). Diese Zahlen hängen nicht vom Computer ab:

| Ort | Hoch vorher | Hoch | Niedrig |
|---|---|---|---|
| Weg zum Dorf | 6,03 | 4,56 | 1,22 |
| Vom Bahnhof ins Dorf | 5,11 | 4,16 | 1,16 |
| Pfadiheim | 6,30 | 5,07 | 1,49 |
| Wald | 7,52 | 4,85 | 1,30 |
| Birkensee | 4,46 | 3,48 | 0,83 |
| Spiegelsee | 6,68 | 4,57 | 1,27 |

Bilder pro Sekunde am 2026-12-26 nach E-107 (RTX 3060, 1920 × 1080, ohne V-Sync, stehend, ohne andere Spiele; «Hoch» zweimal gemessen):

| Ort | Sehr niedrig | Niedrig | Mittel | Hoch | Ultra |
|---|---|---|---|---|---|
| Weg zum Dorf | 261 | 271 | 113 | 77 / 72 | 40 |
| Vom Bahnhof ins Dorf | 261 | 153 | 147 | 89 / 86 | 43 |
| Pfadiheim | 196 | 135 | 142 | 87 / 86 | 45 |
| Wald | 268 | 303 | 96 | 79 / 79 | 46 |
| Birkensee | 410 | 361 | 175 | 101 / 99 | 50 |
| Spiegelsee | 272 | 263 | 125 | 84 / 84 | 49 |

«Sehr niedrig» und «Niedrig» laufen mit Compatibility. Ein Lauf misst nur 90 Bilder pro Ort; einzelne Werte schwanken darum. Mit der
Tabelle vom 2026-12-25 sind sie nicht direkt vergleichbar (andere Standorte). Selbst messen, wenn sonst nichts läuft:
`tests/visual_tour.tscn -- --nur=leistung --profil=hoch`

Die Berge am Horizont (Fernlandschaft) sind in jedem Profil sichtbar; die Sichtweite bestimmt, wie weit
Zonen mit Bäumen und Häusern geladen werden. Gras und Blumen haben zusätzlich eine eigene, kurze Sichtweite
(× `detail_distance_factor`).

«Kleinkram am Boden» (`cover_distance`) ist dichtes Gras, Klee, Kiesel und Laub rund um die Kamera
([Welt und Zonen](welt-und-zonen.md#kleinkram-am-boden)). Gemessen am 2026-12-24 (RTX 3060, 1920 × 1080, auf der Wiese
stehend / mit 25 m/s durch die Welt): Sehr niedrig 704 / 740 Bilder pro Sekunde, Niedrig 453 / 485, Hoch 161 / 156, Ultra 76 / 69.
«Mittel» ist nicht gemessen. Beim Erscheinen einer neuen Zone dauern einzelne Bilder bis rund 40 ms.

**Erster Start:** «Hoch» – oder «Niedrig», wenn Godot nur den Compatibility-Renderer starten konnte.

## Dateien

| Datei | Aufgabe |
|---|---|
| `data/graphics/*.tres` | Die fünf Profile (`GraphicsProfile`) – alle Werte hier ändern |
| `scripts/data_types/graphics_profile.gd` | Beschreibung jedes Werts |
| `scripts/settings/graphics.gd` | Autoload `Graphics`: laden, speichern, anwenden |
| `scripts/ui/graphics_panel.gd` | Fenster «Grafik» (Startmenü und Pausenmenü) |
| `data/balancing/graphics.tres` | Lichtausgleich für den Compatibility-Renderer (unverändert) |
| `user://settings.cfg` | Wahl des Spielers: Profil, Render-Auflösung, Bildrate, V-Sync |
| `user://graphics_override.cfg` | Nur wenn das Profil einen anderen Renderer braucht als `project.godot` |

## Was ein Profil einstellt

- **Bild:** Render-Auflösung (FSR 2), MSAA, FXAA, TAA, Detailstufen (`mesh_lod_threshold`),
  Schattenkarte und Weichzeichnung, Bildrate, V-Sync.
- **Welt** (sobald `GameWorld` sich anmeldet): Sichtweite und Bewuchs des WorldStreamers, Schatten der
  Sonne (Stufen, Distanz, Halbschatten), Nebel, SSAO, SSIL, SDFGI, Leuchten, volumetrischer Nebel.
  Die Welt-Szene bleibt dabei unverändert (die Umgebung wird kopiert).
- Effekte, die der Compatibility-Renderer nicht kennt, schaltet Godot selbst ab.

## Renderer wechseln

Godot wählt den Renderer beim Programmstart. Wählt der Spieler ein Profil mit anderem Renderer, schreibt
`Graphics` die Datei `user://graphics_override.cfg` (Godot liest sie über
`application/config/project_settings_override`), und das Fenster zeigt «nach einem Neustart aktiv».
Beim Wechsel zurück auf Forward+ wird die Datei gelöscht.

Notfall (z. B. Spiel startet auf einem alten PC nicht): die Datei löschen oder mit
`--rendering-method gl_compatibility` starten.

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --path . --rendering-method gl_compatibility
```

## Prüfen

- `tests/unit/test_graphics_profiles.gd`: fünf Profile, aufsteigend, Renderer passend, `project.godot` stimmt.
- `tests/integration/test_graphics_settings.gd`: speichern/laden, Override-Datei, Wirkung auf die Welt
  (eigene Dateien in `user://test_graphics/`).
- Bildertour mit Profil (echte Einstellungen bleiben unberührt):

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --path . res://tests/visual_tour.tscn -- --out=C:/Temp/tour --grafik=ultra
```

Gemessen auf dem Entwickler-PC (RTX 3060, 1280 × 720): Ultra ca. 85 FPS, Hoch ca. 90 FPS,
Sehr niedrig (Compatibility) ca. 95 FPS. Der Test auf einem echten schwachen PC folgt am Schluss.
