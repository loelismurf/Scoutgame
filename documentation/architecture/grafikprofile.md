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
| **Ultra** | Forward+ | 900 m | 100 % | bis 110 m | 4 Stufen, 260 m, sehr weich, Gras wirft Schatten | + globale Beleuchtung (SDFGI) | MSAA 4× + TAA |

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

- **Bild:** Render-Auflösung (FSR möglich), MSAA, FXAA, TAA, Detailstufen (`mesh_lod_threshold`),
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
