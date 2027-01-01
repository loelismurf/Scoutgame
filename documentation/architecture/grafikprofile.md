# Grafikprofile und Grafik-Einstellungen

Grundsatz: **gute Grafik zuerst, schwache PCs als Zweitziel** ([E-021](entscheidungen.md)).
Technik: [E-023](entscheidungen.md).

## Profile

| Profil | Renderer | Sichtweite | Bewuchs | Kleinkram am Boden | Schatten | Effekte | Kantenglättung |
|---|---|---|---|---|---|---|---|
| **Handy** (nur Handy und Tablet) | Mobile | 280 m | 45 % | bis 30 m | 1 Stufe, 45 m | – | FXAA (Auflösung 70 %, 30 Bilder pro Sekunde) |
| **Sehr niedrig** | Compatibility | 200 m | 30 % | bis 22 m | aus | – | – (Auflösung 75 %) |
| **Niedrig** | Compatibility | 300 m | 50 % | bis 38 m | 1 Stufe, 60 m | – | MSAA 2× |
| **Mittel** | Forward+ | 450 m | 75 % | bis 55 m | 2 Stufen, 100 m | Umgebungsverdeckung, Leuchten | FXAA |
| **Hoch** | Forward+ | 650 m | 100 % | bis 70 m | 4 Stufen, 130 m, weich | + gescannte Natur, natürliche Farben, räumliche Wolken, Spiegelungen, Pfützen, Bodenrelief, volumetrischer Nebel | FSR 2 (ab 810 Zeilen) |
| **Ultra** | Forward+ | 900 m | 100 % | bis 95 m | 4 Stufen, 160 m, weich, Gras wirft Schatten | + globale Beleuchtung (SDFGI), indirektes Licht, feineres Relief | FSR 2 (ab 810 Zeilen) |
| **Max** | Forward+ | 1100 m | 100 % | bis 120 m | 4 Stufen, 220 m, sehr weich | alles aus Ultra, dichter, weiter und feiner | FSR 2 (ab 1440 Zeilen) |

**Schöne Grafik** gibt es ab «Hoch», «Mittel» und tiefer sind vereinfacht (E-113). «Hoch», «Ultra» und «Max» fehlen auf Android (`desktop_only`).
«Ultra» ist für Karten wie die RTX 3060 gedacht, «Max» etwa ab RTX 4070. Was die drei zusätzlich zeigen:
[Umgebung ab Hoch](../grafik/ultra-umgebung.md).

### Profil «Handy» (E-160)

«Mittel» brachte ein Samsung S23 an die Grenze (GPU 100 %, CPU 90 %, sehr warm). «Handy» zeichnet weniger und halb so oft:

- **30 Bilder pro Sekunde:** `fps_limit` im Profil. Wer selbst eine Bildrate wählt, behält sie. Wechselt man weg, gilt wieder 60.
- **70 % Auflösung für die 3D-Welt:** Schrift und Knöpfe bleiben scharf. FSR gibt es im Mobile-Renderer nicht, das Bild wird einfach vergrössert.
- **Am PC ansehen:** Spiel mit `-- --touch` starten und im Fenster «Grafik» wählen. Ohne `--touch` fehlt das Profil (`mobile_only`).
- **Werte ändern:** `data/graphics/handy.tres`. Am meisten bringen `resolution_scale`, `view_distance`, `shadow_distance` und `cover_distance`.

Am PC verglichen (2026-12-30, RTX 3060 mit Mobile-Renderer, 2340 × 1080, ohne Grenze, am Rand von Lindwil stehend). Nebenbei lief ein anderes Programm mit
Grafiklast, darum zählt nur das Verhältnis:

| Pro Bild | Mittel | Handy |
|---|---|---|
| Zeit der Grafikkarte | 8,4 ms | 3,9 ms |
| Zeichnen auf dem Prozessor | 3,7 ms | 1,9 ms |
| Zeichenaufrufe | 1656 | 1058 |

Auf einem Handy ist «Handy» noch nicht gemessen. Selbst messen:
`godot --path . --rendering-method mobile --resolution 2340x1080 res://tests/run_probe.tscn -- --touch --grafik=handy --sekunden=12 --grenze=0`

### Speicher für Bilder und Figuren (E-169)

Ein Handy teilt den Speicher zwischen Prozessor und Grafik und beendet Spiele, die zu viel brauchen. Zwei Dinge sparen:

- **Kleinere Bilder** (`texture_shrink`): Von Bildern auf Modellen und am Boden fehlt die feinste Stufe. Standard in «Handy» und «Sehr niedrig», in jedem Profil
  einstellbar («Bilder auf Modellen und Boden»). Knöpfe, Schrift und Symbole bleiben scharf. Gilt nach einem Neustart, weil Godot die Bilder beim Start lädt.
- **Figuren halten nur, was sie tragen** (alle Profile): Nicht getragene Kleider und Frisuren belegen keinen Grafikspeicher mehr.

| Grafikspeicher | Vorher | Jetzt |
|---|---|---|
| Bilder nach dem Start, volle Grösse | 871 MB | 871 MB |
| Bilder, halbe Grösse («Handy», «Sehr niedrig») | 871 MB | 304 MB |
| Bilder, ein Viertel | – | 177 MB |
| Eine Figur (Form, ohne Bilder) | 17,7 MB | 1,7 MB |

Vergleichen, ohne die Einstellung zu ändern: `-- --bilder=0`, `1` oder `2`. Umgesetzt in `autoload/launch_mode.gd` und `scripts/utils/small_texture_loader.gd`.

### Genauigkeit der Menschen (E-115)

Alle Profile zeigen dieselben Figuren. `figure_detail` sagt, wie genau: Hoch und Ultra 1,0, Mittel 0,7, Niedrig 0,5, Sehr niedrig 0,35.

- Kleiner heisst: Godot nimmt früher eine einfachere Stufe des Modells (`FigureAnimator.set_detail`).
- Unter 0,75 entfallen Poren, Lichtstreuung in der Haut und Stoffgewebe (`human_skin.gdshader`, `player_clothes.gdshader`).
- Unter 0,75 entfallen auch die einzelnen Haarsträhnen, die Frisur darunter bleibt (`human_strands.gdshader`). Der Bart bleibt immer.
- Bei 0,1 verschwanden im Versuch dünne Teile wie Bärte, darum ist 0,35 der kleinste Wert der Profile.
- Im Fenster «Grafik» heisst der Wert «Genauigkeit der Menschen».

### Fell der Tiere (E-118)

`fur_layers` sagt, aus wie vielen dünnen Schichten das Fell naher Tiere besteht: Hoch 8, Ultra 14, Max 20, sonst 0 (glatt mit Fellbild). Im Fenster «Grafik» einstellbar.

### Grosse Bildschirme (2K, 4K) und Feinstruktur (E-079)

| Profil | Feinstruktur bis (`near_detail_reach`) | Dichte Kleinkram (`cover_density`) | 3D höchstens (`sharp_lines`) |
|---|---|---|---|
| Mittel | 14 m | 1,0 | 1080 Zeilen |
| Hoch | 28 m | 1,0 | 810 Zeilen (vor E-113: 1080) |
| Ultra | 38 m | 1,25 | 810 Zeilen (vor E-100: 1260) |
| Max | 50 m | 1,5 | 1440 Zeilen |

- **Auffüllen:** Ist das Fenster höher als `sharp_lines`, rechnet die Grafikkarte die 3D-Welt kleiner, und FSR 2 füllt auf. Schrift,
  Fenster und Symbole haben immer die volle Auflösung. Ausschalten: Fenster «Grafik», «2K und 4K mit FSR auffüllen».
- **Feinstruktur:** Boden (`terrain.gdshader`), Holz, Stein, Putz, Dächer und Stoff (`surface.gdshader`) und Laub (`foliage.gdshader`)
  zeigen in der Nähe eine zweite, viel feinere Lage. Stärke pro Material: `detail_repeat`, `detail_color`, `detail_normal` in
  `assets/materials/models/*.tres`.
- **Eigene Shader und Bewegung:** Nie `POSITION` schreiben, sondern `VERTEX`. Sonst kennt FSR 2 die Bewegung nicht, und die Fläche verschmiert.

Neuste Werte (E-113): [Umgebung ab Hoch](../grafik/ultra-umgebung.md#bildrate).

Gemessen am 2026-12-25, vor E-100 (neue Werte für Ultra: [Umgebung im Profil Ultra](../grafik/ultra-umgebung.md#bildrate)) (RTX 3060, stehend am Bahnhof / auf der Wiese, Bilder pro Sekunde, Bildschirm ohne V-Sync):

| Profil | Full HD | 2K | 4K | 4K vor E-079 |
|---|---|---|---|---|
| Hoch | 72 / 86 | 65 / 70 | 58 / 59 | 43 / 42 |
| Ultra | 41 / 44 | 38 / 43 | 38 / 38 | 24 / 25 |
| Niedrig (Compatibility) | 254 / 291 | 214 / 232 | 149 / 152 | nicht gemessen |

In Full HD kostet das Mehr an Details Bilder: vorher Hoch 88 / 103, Ultra 55 / 57. Grösster Posten ist das Gras.

Gemessen am 2026-12-27, alles aus E-100 bis E-109 zusammen (RTX 3060, 1920 × 1080, ohne V-Sync und ohne Bildratengrenze, stehend).
Bilder pro Sekunde / Dreiecke im Bild in Millionen:

| Ort | Sehr niedrig | Niedrig | Mittel | Hoch | Ultra |
|---|---|---|---|---|---|
| Weg zum Dorf | 206 / 0,85 | 220 / 1,66 | 142 / 2,67 | 87 / 4,72 | 73 / 6,31 |
| Vom Bahnhof ins Dorf | 306 / 0,51 | 236 / 1,39 | 138 / 2,38 | 87 / 3,69 | 75 / 5,16 |
| Pfadiheim | 270 / 0,96 | 215 / 1,90 | 132 / 3,11 | 80 / 5,19 | 70 / 6,84 |
| Wald | 402 / 0,65 | 272 / 1,45 | 91 / 2,87 | 75 / 5,51 | 59 / 8,18 |
| Birkensee | 465 / 0,43 | 319 / 0,84 | 177 / 1,52 | 104 / 2,71 | 83 / 4,39 |
| Spiegelsee | 472 / 0,88 | 262 / 1,73 | 95 / 2,80 | 77 / 5,19 | 72 / 6,25 |

«Sehr niedrig» und «Niedrig» laufen mit Compatibility. Ein Lauf pro Profil, 90 Bilder pro Ort: Einzelne Werte schwanken um einige Bilder.
Vor dem Zusammenführen lag Ultra an denselben Orten bei 40 bis 50. Selbst messen, wenn sonst nichts läuft:
`tests/visual_tour.tscn -- --nur=leistung --profil=hoch --groesse=1920x1080`

Die Berge am Horizont (Fernlandschaft) sind in jedem Profil sichtbar; die Sichtweite bestimmt, wie weit
Zonen mit Bäumen und Häusern geladen werden. Gras und Blumen haben zusätzlich eine eigene, kurze Sichtweite
(× `detail_distance_factor`).

«Kleinkram am Boden» (`cover_distance`) ist dichtes Gras, Klee, Kiesel und Laub rund um die Kamera
([Welt und Zonen](welt-und-zonen.md#kleinkram-am-boden)). Gemessen am 2026-12-24 (RTX 3060, 1920 × 1080, auf der Wiese
stehend / mit 25 m/s durch die Welt): Sehr niedrig 704 / 740 Bilder pro Sekunde, Niedrig 453 / 485, Hoch 161 / 156, Ultra 76 / 69.
«Mittel» ist nicht gemessen. Aktuelle Werte für Hoch und Ultra: [Umgebung im Profil Ultra](../grafik/ultra-umgebung.md#bildrate).

## Leistungstest beim ersten Start (E-175)

Beim allerersten Programmstart misst das Spiel rund fünf Sekunden lang, wie schnell das Gerät ist, und wählt das Profil. Die Wahl steht in den Einstellungen des
Geräts und gilt darum für das Sologame und alle Server. Wiederholen: Einstellungen → Grafik → «Passendes Profil suchen». Ohne Test («Überspringen», Start mit
`--solo` oder `--join`) gilt am PC «Hoch», ohne Vulkan «Niedrig», auf Handy und Tablet «Handy».

**So funktioniert es:** `PerformanceTest` zeichnet immer dieselbe Wiese mit Bäumen (`PerformanceScene`, 1920 × 1080, egal wie gross das Fenster ist) und nimmt den mittleren Wert der
Zeit, die die Grafikkarte pro Bild braucht. Danach löst der Prozessor eine feste Rechenaufgabe. Das schönste Profil, dessen Grenzen beide Zeiten einhalten, gilt. Braucht es
einen anderen Renderer oder kleinere Bilder, bietet das Fenster den Neustart an.

**Grenzen** (`data/balancing/performance_test.tres`, Forward+). Grösser = das Profil kommt auch auf langsameren Geräten:

| Profil | Grafikkarte höchstens | Prozessor höchstens |
|---|---|---|
| Max | 1,9 ms | 3,9 ms |
| Ultra | 4,1 ms | 5,4 ms |
| Hoch | 4,8 ms | 6,9 ms |
| Mittel | 5,8 ms | 9,0 ms |
| Niedrig | 12 ms | 5,3 ms |
| Sehr niedrig | alles andere | alles andere |

**Woher die Zahlen kommen:** Gemessen am 2027-01-01 auf der RTX 3060 (Test: 3,5 bis 3,75 ms und 2,7 ms). Ziel sind 60 Bilder pro Sekunde an der engsten Stelle. Beispiel: «Ultra»
braucht dort 15,6 ms von 16,7 ms, also darf eine Karte 1,07-mal langsamer sein, das ergibt rund 4 ms. Beim Prozessor bleiben 15 % Reserve. «Niedrig» verlangt einen schnelleren Prozessor als
«Mittel», weil der Compatibility-Renderer jeden Zeichenaufruf einzeln abschickt.

| Am Rand von Lindwil, 1920 × 1080 | Sehr niedrig | Niedrig | Mittel | Hoch | Ultra | Max |
|---|---|---|---|---|---|---|
| Grafikkarte pro Bild | 6,4 ms | 9,0 ms | 8,2 ms | 8,8 ms | 11,9 ms | 23,9 ms |
| Ganzes Bild bei 320 × 180 (fast nur Prozessor) | – | 7,3 ms | 4,3 ms | 5,6 ms | 7,2 ms | – |

**Nur geschätzt** sind die Grenzen für andere Grafikkarten, für den Compatibility-Renderer und für Handys (`mobile_limits`). «Mittel» schlägt der Test auf Handys nie vor, weil das S23
damit sehr warm wurde. Zum Nachmessen auf einem anderen Gerät (schreibt die Zeiten in die Ausgabe, ändert keine Einstellung):

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --path . res://tests/performance_probe.tscn -- --laeufe=3
```

Wer die Szene oder die Rechenaufgabe ändert, muss alle Grenzen neu messen. Den ersten Start nochmals erleben: in `user://settings.cfg` die Zeile `profile` löschen.

## Alles einzeln einstellbar (E-101)

Ein Profil ist nur der Ausgangspunkt. Im Fenster «Grafik» stehen darunter über 50 Einstellungen in sechs Gruppen zum Aufklappen. Jede Änderung gilt
sofort und wird gespeichert. Geändertes ist farbig, und ein Knopf stellt die Werte des Profils wieder her. Wählt man ein Profil neu, sind die
eigenen Werte ebenfalls weg.

- **Welche Einstellungen es gibt:** `data/balancing/graphics_options.tres` (Name, Erklärung, Grenzen, Kosten). Ein neuer Wert in
  `graphics_profile.gd` braucht dort einen Eintrag, sonst schlägt `test_graphics_profiles.gd` fehl. Das Fenster zeigt ihn dann von selbst.
- **Im Code:** `Graphics.current_profile()` liefert das Profil samt eigenen Werten. Die Dateien in `data/graphics/` bleiben unverändert.

## Bildratengrenze (E-101)

Voreingestellt sind höchstens 60 Bilder pro Sekunde (Profil «Handy»: 30), zur Wahl stehen 30 bis 240 oder unbegrenzt. Mit V-Sync passt `Graphics.engine_limit()` die
Zahl an den Bildschirm an, weil sonst manche Bilder doppelt so lange stehen wie andere:

| Bildschirm | 60 Hz | 75 Hz | 100 Hz | 120 Hz | 144 Hz | 165 Hz | 240 Hz |
|---|---|---|---|---|---|---|---|
| Gewählt 60, es läuft mit | 60 | 75 | 50 | 60 | 72 | 55 | 60 |

Weicht die Zahl ab, steht das im Fenster. Ohne V-Sync gilt genau der gewählte Wert.

## Vollbild (E-123)

**F11**, **Alt+Enter** oder «Vollbild» im Fenster «Grafik». Das Spiel merkt sich die Wahl; voreingestellt ist das Fenster. Die Taste lässt sich unter
«Steuerung» ändern (`toggle_fullscreen`), Alt+Enter gilt immer.

- Das Bild hat im Vollbild die Auflösung des Bildschirms. Ist er grösser als das Fenster, kostet das Bildrate; dagegen hilft die Render-Auflösung.
- Damit das Spiel ohne Fensterwechsel startet, steht das Vollbild zusätzlich in `user://graphics_override.cfg` (`display/window/size/mode`).
- Zurück im Fenster hat es wieder die vorherige Grösse. Begann das Spiel im Vollbild, gilt die Grösse aus `project.godot`.
- Auf Android gibt es die Einstellung nicht (`Graphics.can_choose_fullscreen()`).

## Fest ausgeschnittenes Laub (E-123)

Blätter sind Bilder mit ausgeschnittenem Rand. Ist der Rand weich, zeichnet Godot das Laub ohne MSAA wie durchsichtiges Glas: jedes Blatt voll, auch die
verdeckten. Ab «Hoch» (gescannte Pflanzen) sind die Blätter jetzt fest ausgeschnitten; FSR 2 oder TAA glätten den Rand über mehrere Bilder.
Sonst bleibt der Rand weich. In «Mittel» wären feste Blätter im Wald 0,8 ms schneller, die gemalten Pflanzen bekämen in der Ferne aber dunklere Ränder.

- `assets/materials/leaf_edge.gdshaderinc` enthält den Rand für `foliage.gdshader` und `far_tree.gdshader`. Wie dicht die Kronen wirken, bestimmt `LEAF_EDGE`.
- `Graphics._apply_leaf_edges()` wählt die Art passend zu Glättung und Pflanzen, indem es die Zeile `#define SMOOTH_EDGES` vor den Shader setzt oder wegnimmt.

## Shader werden vor dem Spiel vorbereitet (E-101)

Ein Shader, der erst beim ersten Zeichnen übersetzt wird, hält das Bild kurz an. Drei Dinge verhindern das:

1. `ShaderWarmup` (`scripts/effects/shader_warmup.gd`) zeigt hinter dem Ladebild jedes Material der Welt einmal winzig klein, dazu alle Pflanzen in
   jeder Detailstufe, Effekte, Fische und Wasserpflanzen. Neue Effekte in `scenes/effects/` sind von selbst dabei (`warm_folders` in
   `data/balancing/loading.tres`).
2. Godot bereitet Shader nur für die Kantenglättung vor, die beim Programmstart gilt. Darum schreibt `Graphics` sie in
   `user://graphics_override.cfg`. Wechselt man Profil oder MSAA im laufenden Spiel, kann es bis zum nächsten Start einzelne Stocker geben.
3. In der [PC-Version](../tutorials/pc-version.md) ist die Option **Shader Baker** (`shader_baker/enabled`) eingeschaltet: Die meisten Shader liegen schon
   übersetzt im Spiel, aber nur für den Grafiktreiber aus `project.godot` (Vulkan). 13 übersetzt die exe trotzdem erst beim ersten Start (rund 3 Sekunden);
   vermutlich gehört das Laub dazu, dessen Shader-Text `Graphics._apply_leaf_edges()` erst im Spiel ändert. Zusätzlich stand das Bild bei zwei von vier ersten Starts
   23 Sekunden still (RTX 3060), vermutlich weil auch der Grafiktreiber noch nichts gespeichert hatte. Einen Server stört das nicht mehr (E-178).

Das Ladebild wartet dafür höchstens 60 Sekunden (`max_warm_seconds` in `data/balancing/loading.tres`), meist sind es wenige.

Nachmessen (nach neuen Materialien oder Effekten). `Flaeche` und `ZEICHNEN` müssen nach dem Laden überall 0 sein; `Feinschliff` läuft im Hintergrund und
stört nicht:

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --path . res://tests/shader_probe.tscn -- --grafik=hoch
```

Die Messung liest die Kantenglättung aus der echten Startdatei. Für ein anderes Profil das Spiel vorher einmal mit diesem Profil starten.

**Neue Zonen** ruckelten ebenfalls, aber nicht wegen der Shader: Eine Zone kam mit allen Bäumen und bis zu 900 Stämmen in einem einzigen Bild in die Welt.
`WorldStreamer` verteilt sie jetzt auf viele Bilder (`DRAWINGS_PER_PART`, Kollision siehe `ZoneCollision`). Die Zone, in der jemand steht, ist weiterhin sofort
vollständig. Die grösste Bremse beim Rennen war aber die Physik-Interpolation unbeweglicher Nodes (E-110).

## Dateien

| Datei | Aufgabe |
|---|---|
| `data/graphics/*.tres` | Die Profile (`GraphicsProfile`) – alle Werte hier ändern; `server.tres` gilt nur für den reinen Server |
| `scripts/data_types/graphics_profile.gd` | Beschreibung jedes Werts |
| `scripts/settings/graphics.gd` | Autoload `Graphics`: laden, speichern, anwenden |
| `scripts/ui/graphics_panel.gd` | Fenster «Grafik» (Startmenü und Pausenmenü) |
| `scripts/ui/performance_test.gd`, `scripts/settings/performance_scene.gd` | Leistungstest und seine Szene |
| `data/balancing/performance_test.tres` | Grenzen pro Profil, Dauer, Testszene |
| `assets/materials/texture_level.gdshaderinc` | Ersatz für `textureQueryLod`, das Compatibility nicht kennt (Haare) |
| `data/balancing/graphics.tres` | Lichtausgleich für den Compatibility-Renderer (unverändert) |
| `data/balancing/graphics_options.tres` | Alle einzeln einstellbaren Werte mit Erklärung und Grenzen |
| `scripts/effects/shader_warmup.gd` | Shader hinter dem Ladebild vorbereiten |
| `assets/materials/leaf_edge.gdshaderinc` | Rand der Blätter, fest oder weich |
| `user://settings.cfg` | Wahl des Spielers: Profil, eigene Werte, Grafiktreiber, Render-Auflösung, Bildrate, V-Sync, Vollbild |
| `user://graphics_override.cfg` | Renderer, Grafiktreiber, Kantenglättung und Vollbild für den nächsten Start, wenn sie von `project.godot` abweichen |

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
Entsprechen Renderer, Grafiktreiber, Kantenglättung und Fenster wieder `project.godot`, wird die Datei gelöscht.

### Grafiktreiber (E-122)

Forward+ läuft unter Windows mit **Vulkan** (Standard) oder **Direct3D 12**. Gewählt wird im Fenster «Grafik», gültig ist es nach einem Neustart. Die Wahl
geht über dieselbe Datei wie der Renderer (`rendering_device/driver.windows`). Profile mit Compatibility benutzen OpenGL, dort fehlt die Zeile.

Kann die Grafikkarte kein Direct3D 12, startet Godot von selbst mit Vulkan, und das Fenster sagt es (`Graphics.driver_was_refused()`).

Gemessen am 2026-12-27 (RTX 3060, 1920 × 1080, «Hoch», ohne V-Sync und ohne Bildratengrenze), Zeit pro Bild:

| Ort | Vulkan | Direct3D 12 |
|---|---|---|
| Dorf, stehend | 9,5 ms | 8,4 ms |
| Wald, stehend | 12,2 ms | 11,2 ms |
| Lauf durch die Welt, Mitte | 6,8 ms | 6,6 ms |

Der erste Start mit Direct3D 12 dauerte 22 bis 37 Sekunden, danach 8 (Vulkan: 11, danach 7 bis 9). Godot meldet mit Direct3D 12 deutlich mehr
Grafikspeicher (3,7 statt 2,0 GB). Shader-Prüfung mit Direct3D 12: Nach dem Laden wird keiner mehr übersetzt.

Mit einem bestimmten Treiber starten, ohne die Einstellung zu ändern:

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --path . --rendering-driver d3d12
```

Notfall (z. B. Spiel startet auf einem alten PC nicht): die Datei löschen oder mit
`--rendering-method gl_compatibility` starten.

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --path . --rendering-method gl_compatibility
```

## Prüfen

- `tests/unit/test_graphics_profiles.gd`: alle Profile, aufsteigend, gescannte Natur nur ab «Hoch», Renderer passend, `project.godot` stimmt.
- `tests/integration/test_graphics_settings.gd`: speichern/laden, Override-Datei, Wirkung auf die Welt
  (eigene Dateien in `user://test_graphics/`).
- Bildertour mit Profil (echte Einstellungen bleiben unberührt):

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --path . res://tests/visual_tour.tscn -- --out=C:/Temp/tour --grafik=ultra
```

Gemessen auf dem Entwickler-PC (RTX 3060, 1280 × 720): Ultra ca. 85 FPS, Hoch ca. 90 FPS,
Sehr niedrig (Compatibility) ca. 95 FPS. Der Test auf einem echten schwachen PC folgt am Schluss.
