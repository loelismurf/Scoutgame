# Welt «Tannental» und Zonen-Streaming

Die begehbare Welt ist **5,1 × 5,1 km** gross und in Zonen à 256 m geteilt. In der Mitte liegt das von Hand geplante
**Tannental** (1024 × 1024 m, 4 × 4 Zonen, `data/world/tannental.tres`, [E-022](entscheidungen.md)). Rundherum erfindet
das Spiel das **offene Land** selbst: Hügel, Wälder, Seen, Strassen und Dörfer (`data/world/wildland.tres`,
[E-057](entscheidungen.md)). Es gibt keine Ladebildschirme zwischen den Teilen.

## Karte

```
                         Norden (−Z): Berge Grauhorn, Falkenstock, dahinter das Bergpanorama
     ┌──────────────────────────┬──────────────────────────┐
     │  Fuchsenwald (Tannen,    │   Bergwald · Tannbach    │
     │  Laubbäume, Farn)   Alp Sonnenegg (−62/−330)        │
     │      Fuchsenhubel        │   Schlucht (69/−306)     │
     │                          │   Wanderweg Nord ↑       │
     │   Hochsitz (−203/−69)    │  Pfadiheim Falkennest    │
     │                          │  (0/−24) · Falkenhügel   │
     │ Spiegelsee (−385/−128)   │                          │
     │   ← Waldweg ─────────────┼──● Wegkreuz/Start (0/6)  │
     │   Fuchsbau (−260/40)     │  Lagerwiese Birkenried   │
     │   Fuchsenrüti (−122/60)  │  (16/12)                 │
     │                     Lindwil (Dorfplatz 0/115)       │  Birkensee (210/95): Steg, Bootsverleih,
     │                          │  Dorfstrasse ↓           │  Badeplatz, Volleyballfeld, Spielwiese (112/126)
     │ ═════════════════ Bahnhof (0/199) · Bahnlinie z = 212 ════════════════ │
     └──────────────────────────┴──────────────────────────┘
                         Süden (+Z)            Osten = +X
```

Positionen in Metern (x/z). Die Figur startet am Wegkreuz (0/8).

## Offenes Land und Dörfer

**Das Land ist endlos (E-126, E-133).** Es hat keinen Rand und entsteht erst dort, wo jemand hinkommt. Pro Quadratkilometer
gibt es rund drei Dörfer, unregelmässig verteilt: dichte Gegenden und einsame.

| Art | Wo | Was steht da |
|---|---|---|
| Dorf | im Tal | gepflasterter Platz mit Brunnen, 7–11 Häuser (auch Laden, Bäckerei, Gasthaus, Gemeindehaus) |
| Weiler | im Tal | 4–6 Häuser um eine Strassenkreuzung |
| Alpdorf | ab 48 m Höhe | Bauernhäuser, Ställe, Käserei, Kühe und Ziegen |

**Jedes Abenteuer hat sein eigenes Land.** Ein neues würfelt eine Zahl (`LandKey.seed`), aus der alles gerechnet wird. Sie steht im Spielstand
(`world.json`, `land`), zusammen mit dem [Landbuch](#das-landbuch): Es hält fest, mit welchen Werten gerechnet wird. Wer einem Server beitritt, bekommt
beides von dort. Das fertige Gelände wird nie gespeichert oder übertragen: Zahl und Landbuch ergeben auf jedem Rechner dasselbe Land. Das Tannental in
der Mitte ist immer gleich. Spielstände von vor E-126 behalten ihre alten Dörfer (`LandKey.LAYOUT_GRID`).

**So plant der `WildPlanner`:**

1. Das Land ist in Felder von 440 m geteilt, pro Feld höchstens ein Dorf. Ob es eines gibt, sagt ein langsames Rauschen (`region_noise`). Die Stelle im
   Feld ist zufällig, von mehreren gewinnt die flachste. Kommen sich zwei Dörfer näher als 200 m, bleibt eines weg.
2. Strassen: Zwei Dörfer sind verbunden, wenn kein drittes näher bei beiden liegt. So hängen **immer alle Dörfer zusammen**, auch mit dem Tannental,
   ohne dass jemand das ganze Netz kennen muss.
3. Seen an tiefen Stellen, weg von Dörfern und Strassen. Die Bahnlinie läuft auf z = 212 bis ans Ende der Welt.
4. Namen sind im weiten Umkreis einmalig: Blöcke von 13 × 13 Feldern haben eigene Vorsilben («Hinternusswil»).

**Strassen ohne Lücken:** Die Wegfläche ist ein flaches Band über dem Boden. Wo dieser zwischen zwei Punkten höher ist, hebt `ZoneBuilder.band_raise` das
Band an, sonst wüchse Gras hindurch. In der Ferne gehören die Strassen zum groben Boden (`_add_far_roads`).

**Dörfer entstehen im Lauf des Spiels.** Am ersten Spieltag gibt es rund die Hälfte. Wo später eines hinkommt, steht eine
Tafel an einem leeren Bauplatz. Bis Spieltag 14 werden alle gegründet. Jedes beginnt mit 3 Häusern, danach kommt pro Spieltag
eines dazu, bis es fertig ist. Steht jemand auf einem Bauplatz, wartet das Haus.

**Entdecken:** Wer ein Dorf zum ersten Mal betritt, bekommt 15 XP und das Banner «Entdeckt!». Die Karte (M) hat dafür die
Ansicht «Ganzes Land»; Dörfer sind dort Punkte, besuchte tragen ihren Namen. Diese Dörfer zählen als `villages` und nicht
für die Abzeichen der festen Entdeckungsorte.

**Grundstücke (E-066, E-097):** Im ganzen Land, auch im Tannental, kann man Pfadiheime und Eigenheime abstecken ([Heime](../gameplay/heime.md)). Der `TerrainSampler` kennt
sie als `TerrainLot` (ebene Fläche mit Übergang und eigenem Weg, falls eine Strasse in der Nähe ist, ohne Bewuchs). `WorldStreamer.set_lot` und `remove_lot` bauen die
betroffenen Zonen im Hintergrund neu und tauschen sie aus, ohne dass Dorf oder Leute verschwinden.

**Hinfinden:** Taste N zeigt das nächste Dorf auf Minikarte, Kompass und Karte ([Orientierung](../gameplay/orientierung.md)). Die Aufgabe
«Über den Talrand» der Eule führt nach Kapitel 3 zum ersten Dorf.

**In den Dörfern:** Dorfkern mit Werkbank für alle, Pfadi-Ecke mit Feuerstelle und Tafeln ([E-093](../gameplay/ausbildung-und-kurse.md)), Stand mit Laden und Aufgaben (E-068), Grundstücke für Eigenheim und Pfadiheim (E-066). **Noch nicht drin:** Die Häuser
der Leute sind Kulisse, man kann sie nicht betreten.

**Nebeltal** (Nordosten des Tannentals, Kapitel 6): Hinter der Hängebrücke führt der alte Weg über den Nebelgrat hinunter zum Bergsee und zur Ruine
Hohenfels. Den Nebel macht ein `FogZone`-Knoten: Je näher die Kamera der Mitte kommt, desto dichter; von oben sieht man das Nebelmeer.
Nach Kapitel 6 wird er dünner (`thins_after_quest`, `thin_share`). Gelände: `tools/world/terrain_shape.py`, Ruine:
`tools/blender/places/make_hohenfels.py`.

| Teil | Datei |
|---|---|
| Werte | `data/world/wildland.tres` (`WildlandData`), erzeugt von `tools/world/make_world.py` |
| Welches Land (Zahl und Art) | `scripts/world/wildland/land_key.gd`, gesetzt mit `WorldStreamer.set_land` |
| Planung (Dörfer, Strassen, Seen, Namen) | `scripts/world/wildland/wild_planner.gd`, Ergebnis `settlement_plan.gd` |
| Dorf aufstellen und wachsen lassen | `scripts/world/wildland/settlement.gd` |
| Leute auf Spaziergang, Ortsschild | `village_stroll.gd`, `place_name_sign.gd` (gleicher Ordner) |
| Leute im Dorf | `data/npcs/dorf_*.tres` (`%s` im Gruss wird zum Dorfnamen) |

| Ich möchte … | Wert in `wildland.tres` |
|---|---|
| ein bestimmtes Land | in `world.json` des Spielstands `land.seed` (vor dem ersten Haus im offenen Land) |
| mehr Dörfer | `village_chance` und `lonely_chance` (0–1), `cell_size` kleiner |
| Dörfer regelmässiger oder wilder verteilt | `village_jitter`, `village_distance` |
| grössere Dörfer | `village_houses`, `hamlet_houses` |
| schnelleres Wachsen | `founded_share`, `last_founding_day`, `first_houses`, `days_per_house` |
| höhere Hügel | `hill_amplitude` |

`cell_size`, `village_jitter` und die Wahrscheinlichkeiten nicht in einer laufenden Welt ändern: Die Dörfer liegen danach an anderen Orten. Achtung:
`make_world.py` überschreibt `wildland.tres`; bleibende Werte dort in `wildland_tres()` eintragen.

## Kleinkram am Boden

Zusätzlich zu den Pflanzen der Streu-Schichten liegt rund um die Kamera **Kleinkram**: Gras, Klee, Blümchen, Kiesel, Zweige
und Laub ([E-059](entscheidungen.md)). Auf einer Wiese sind es rund 22 Stück pro Quadratmeter, vorher waren es 0,16.
Seit E-079 kommen direkt vor der Kamera kurzes Gras, feine Steinchen, Nadeln und Waldkraut dazu: rund 60 Stück pro Quadratmeter.

- Der Boden ist in Flecken von 16 × 16 m geteilt, für die dichtesten Sorten (Reichweite bis 20 m) in Flecken von 8 × 8 m. Die zufälligen
  Stellen wiederholen sich alle 16 m.
- Für jeden Fleck und jede Sorte liegt eine fertige Liste der Stücke im Arbeitsspeicher, die dort wirklich wachsen, zusammen 6 bis 20 MB
  ([E-124](entscheidungen.md)). Sie ist danach sortiert, wie weit man ein Stück sieht: In der Ferne zeichnet die Grafikkarte nur den Anfang der Liste.
- `CoverMap` rechnet pro Zone zwei kleine Karten: die Höhe und was wo wächst (Wiese, Wald, Steine). Auf Wegen, Plätzen, im
  Wasser und in Häusern wächst nichts.
- Der Shader stellt jedes Stück auf die richtige Höhe, bewegt es im Wind und biegt es vor Füssen zur Seite.

| Was | Wo |
|---|---|
| Sorten (Menge, Grösse, Farbe, Standort) | `data/world/cover/*.tres` (`CoverLayer`) |
| Sichtweite und Dichte | `cover_distance` (22 m bis 110 m) und `cover_density` im Grafikprofil |
| Code | `scripts/world/cover/`, `assets/materials/ground_cover.gdshader` |

## Aufbau

| Teil | Datei | Aufgabe |
|---|---|---|
| Rechenkern | `native/`, `scripts/world/terrain/native_core.gd` | Dieselbe Rechnung wie `terrain_sampler.gd` und `zone_builder.gd` in C++, mehr als zehnmal so schnell ([Anleitung](../../native/README.md)). Fehlt er, rechnet GDScript |
| Welt-Szene | `scenes/world/tannental.tscn` | Licht, Himmel, Nebel, `Landscape` (WorldStreamer) und alle Spielobjekte |
| Weltdaten | `data/world/tannental.tres` (`WorldData`) | Grösse, Zonen, Gelände, Wege, Bewuchs, Materialien |
| Gelände-Bausteine | `scripts/data_types/terrain_*.gd`, `scatter_layer.gd` | Anstieg, Hügel/See, ebene Fläche, Weg/Bach, Schlucht, Streu-Schicht |
| Höhenrechnung | `scripts/world/terrain/terrain_sampler.gd` | Höhe, Bodenschichten, Abstand zu Wegen – rein rechnerisch, auch im Thread |
| Zonen-Inhalt | `scripts/world/terrain/zone_builder.gd` | Boden-Dreiecke mit weichen Normalen, Weg-Bänder, Bach, Standorte der Pflanzen |
| Boden-Material | `assets/materials/terrain.tres` + `terrain.gdshader` | Mischt 8 Bodentexturen (Gras, Waldboden, Fels …) nach den Anteilen pro Ecke |
| Bodentexturen | `assets/textures/terrain/` | Zwei Textur-Stapel, erzeugt mit `tools/world/build_terrain_textures.gd` (CC0, ambientCG) |
| Laden/Entladen | `scripts/world/terrain/world_streamer.gd` | Zonen um die Spieler, Fernlandschaft, Seen |
| Mesh-Backen | `scripts/world/terrain/mesh_baker.gd` | Macht aus einer Pflanzen-Szene pro Entfernungsstufe (nah, Fernbild) ein Mesh für MultiMesh |
| Welt-Wurzel | `scripts/world/game_world.gd` | Setzt Spielobjekte auf den Boden, Weltgrenze, holt eingesteckte Figuren nach oben |
| Gebäude je Zone | `scenes/world/tannental/zone_X_Z.tscn` | Häuser und Dorfplatz von Lindwil als Modelle (`assets/models/places/`), Pfadiheim als begehbares Haus (`scenes/world/places/falkennest.tscn`), Hochsitz, Fuchsbau, Aussichtskanzel und Bachsteg, Alp, Schlucht, Seeufer, Bahnhof mit Gleisen und Zug, Sägerei (60/119), Spielwiese (112/126) und lose Requisiten |
| Bergpanorama | `scripts/world/mountain_panorama.gd`, `assets/materials/panorama.gdshader` | Bemalter Ring am Horizont, Farbe vom `SkyController` |
| Grosse Geländeformen | `tools/world/terrain_shape.py` | Hügel, Anstiege und Schlucht – für den Generator **und** für Blender-Modelle, die genau ins Gelände passen |
| Pflanzen | `scenes/world/nature/*.tscn`, `scenes/world/common/tree_pine.tscn` | Bäume, Büsche, Gras, Blumen, Farn, Steine |
| Startpunkt-Generator | `tools/world/make_world.py` | Hat Weltdaten, Pflanzen und Zonen-Szenen einmal erzeugt |

### Zwei Schichten

1. **Spielobjekte** (Figuren, Tafeln, Sammelstellen, Quest-Orte, Gebäude der Spieler) sind
   **immer geladen** und haben feste Pfade wie `World/GatherPoints/Totholz1`. Netzwerk, Speichern und Quests
   finden sie darüber. Nodes in der Gruppe `snap_to_ground` setzt `GameWorld` beim Start auf den Boden
   (Meta-Wert `ground_offset` hebt sie an, z. B. den Quest-Ort auf dem Falkenhügel). An ihrer Stelle wachsen
   keine Bäume.
2. **Landschaft** (Boden, Wege, Bach, Pflanzen, Häuser) lädt der `WorldStreamer` zonenweise:
   - Die Zone unter einem Spieler sofort (auch nach einem Sprung an einen fernen Ort).
   - Nachbarzonen im Hintergrund (`WorkerThreadPool`), höchstens eine fertige Zone pro Bild. Auch die Nodes entstehen dort (E-110).
   - Kollision (`zone_collision.gd`) nur bis 200 m um die Spieler, ein Stück pro Bild; wo jemand steht, sofort.
   - Neue Dinge, die sich nie bewegen, brauchen `physics_interpolation_mode = OFF`, sonst kostet jeder Node rund 0,4 ms.
   - Prüfen, ob es beim Rennen flüssig bleibt: `godot --path . res://tests/run_probe.tscn -- --grafik=ultra --tempo=12`
   - Entladen, wenn eine Zone mehr als `load_distance` + 64 m entfernt ist.
   - Auf dem Server (auch Solo) zählen alle Spieler – Bauen und Sammeln funktionieren überall.
   - Immer da: die grobe **Fernlandschaft** (32-m-Raster) und die Seen.

### Genaue Stellen in der endlosen Welt

Godot speichert Orte (`Vector3`) mit 32 Bit pro Zahl. Je weiter weg von der Mitte, desto gröber werden die Schritte: nach 60 km 4 mm, nach
1650 km 12 cm. Figuren zittern dann. Darum gibt es zwei Arten von Stellen (E-133):

| Art | Typ | Wofür |
|---|---|---|
| in der **Szene** | `Vector3` | alles, was Godot zeichnet und bewegt, und Abstände zwischen Dingen in der Nähe |
| in der **Welt** | `WorldPosition` (dreimal 64 Bit) | was die Zeit überdauert oder den Rechner verlässt: Spielstand, Netzwerk, Karte, Orte aus `data/` |

- `WorldPosition.origin` sagt, welche Stelle der Welt im Nullpunkt der Szene liegt (immer ein Vielfaches von 4096 m). Umgerechnet wird nur mit
  `WorldPosition.of(punkt)` und `stelle.scene()`.
- Der **Geländerechner** (`TerrainSampler`) zählt ab seinem eigenen Nullpunkt (`origin`). Eine Zone rechnet immer ab ihrer Ecke
  (`sampler.for_zone(zone)`), und ihr Node steht an dieser Ecke. So ist der Boden überall gleich fein.
- Der **Dorfplaner** merkt sich Dörfer, Strassen und Seen ab der Mitte ihres Feldes. Wer fragt, gibt mit, ab welchem Nullpunkt er zählt.
- Das **Rauschen** der Hügel kommt nahe der Mitte von Godot und weiter draussen aus `LandNoise`, einem Nachbau mit 64 Bit.

#### Die Szene wandert mit

Ist die eigene Figur mehr als 4096 m vom Nullpunkt der Szene weg, rückt `GameWorld` alles nach (`WorldShift.move_to`): Figuren, Häuser, Boden und
Kamera gehen im selben Augenblick um ein Vielfaches von 4096 m zurück. Rund ums Tannental (2048 m) liegt der Nullpunkt immer am Anfang.
Jeder Rechner macht das für sich, der Server weiss davon nichts: Übers Netz gehen nur Stellen der Welt.

Wer etwas Neues baut, braucht davon meistens nichts zu wissen. Vier Fälle gibt es:

| Fall | Was tun |
|---|---|
| Eine Stelle speichern, verschicken oder aus `data/` lesen | `WorldPosition.of(punkt).to_list()` und zurück `WorldPosition.from_list(liste).scene()`; feste Orte im Tannental `WorldPosition.scene_of(ort)` |
| Ein Skript merkt sich eine Stelle über mehrere Bilder | `WorldPosition.follow(self)` in `_ready` und eine Funktion `shift_by(by)`, die «by» dazuzählt |
| Ein Behälter für Dinge, die irgendwo in der Welt stehen | `WorldPosition.stay_at_zero(self)`: Er bleibt im Nullpunkt, seine Kinder rücken einzeln nach |
| Etwas soll auch nach einer langen Reise auf den Millimeter gleich stehen (Gebäude) | `WorldPosition.pin(node, stelle)` |

**Muster in Shadern**, die sich nach der Lage in der Welt richten (Bodenkacheln, Pfützen, Wellen, Wiegen im Wind), müssen in 4096 m ganzzahlig
hineinpassen, sonst springen sie beim Nachrücken. Dafür gibt es `assets/materials/world_pattern.gdshaderinc` (`per_meter`, `whole_waves`,
`place_hash`). Dauernde Partikel (Rauch, Regen) füllt `EffectParticles.refill` am neuen Ort sofort wieder auf.

`test_world_shift.gd` prüft das für das ganze Spiel: Kein Ding verlässt seinen Ort in der Welt, und kein Skript behält eine alte Stelle. Schlägt dieser
Test nach einer Änderung an, nennt er das Skript und die Variable. Meistens fehlt dort `follow`.

**Grenze:** Ein Programm hat nur eine Szene. Spielen zwei Leute mehr als etwa 5000 km auseinander auf demselben Server, rechnet er die weiter
entfernte Person gröber (halbe Meter). Auf ihrem eigenen Bildschirm bleibt trotzdem alles genau.

Geprüft bis eine Million Kilometer weit draussen (`test_world_terrain.gd`, `test_native_core.gd`, `test_wild_planner.gd`). Genau bleibt es bis rund vier
Millionen Kilometer.

#### Gegenden

Damit es auf einer langen Reise immer wieder Neues gibt, ist die Welt in Gegenden von rund 10 km geteilt (`LandRegions`). Zu Hause, bis 6 km ums
Tannental, gelten die Grundwerte aus `wildland.tres`. Dahinter liegen sieben Arten, jede in einer eigenen Datei unter `data/world/regions/`:

| Gegend | Was man dort findet |
|---|---|
| Hügelland | wie zu Hause |
| Seenland | flach, viele grosse Seen, Laubbäume |
| Hochalpen | hohe Gipfel mit Schnee, Lärchen, wenige Alpdörfer |
| Tiefer Wald | fast nur Tannenwald, Dörfer sind selten |
| Jurahöhen | hohe Weiden mit einzelnen grossen Bäumen, kaum Seen |
| Kornland | Ebene mit goldenen Feldern und vielen Dörfern |
| Birkenmoor | Birken und viele kleine Tümpel |

- **Werte ändern:** In der Datei der Gegend stehen Höhe (`ground_height`), Hügel (`hill_amplitude`), Wald (`forest_threshold`, `trees`), goldene Felder
  (`golden_fields`), Dörfer und Seen. Grösse und Übergang der Gegenden stehen in `wildland.tres` (`region_size`, `region_blend`, `regions_from`).
- **Neue Gegend:** Datei kopieren, Werte ändern, in `wildland.tres` bei `regions` anfügen. In bestehenden Abenteuern kommt sie nur dort vor, wo noch
  niemand war (siehe [Landbuch](#das-landbuch)).
- **Verteilung:** Ein Ort gehört zum nächsten Mittelpunkt. Je sieben Quadrate nebeneinander sind verschieden, darum kommt man auf etwa 70 km durch jede Art.
- **Weiche Grenzen:** Die Werte stehen alle 256 m fest und werden dazwischen gemischt. Bäume mischen sich an der Grenze einzeln.
- **Alte Abenteuer** (vor E-133) haben Gegenden erst hinter dem früheren Rand bei 62 km, sonst läge ein Haus plötzlich am Hang (`LandKey.layout`).
- Beim ersten Betreten gibt es ein Banner mit dem Eigennamen («Blauweiher») und Erfahrung (`region_xp`). Auf der Karte stehen die Namen in der Übersicht.

#### Das Landbuch

Was jemand gesehen hat, bleibt für immer so, auch wenn das Spiel später neue Gegenden bekommt (E-135). Dafür führt der Server in jedem Abenteuer ein
Landbuch (`LandBook`, gespeichert in `world.json` unter `land.book`):

| Teil | Inhalt |
|---|---|
| `rules` | die allgemeinen Werte aus `wildland.tres` (Dorfabstand, Häuser, Strassen, Namen …), wie sie beim Start des Abenteuers waren |
| `kinds` | jede Gegend, die in diesem Abenteuer vorkommt, mit allen Werten |
| `today` | welche davon das Spiel heute kennt; nur diese kommen in neue Quadrate |
| `squares` | welche Gegend in welchem Quadrat von 10 km liegt, z. B. `"3,-1": 2` |

- **Eintragen:** Einmal pro Kilometer schaut der Server nach, von welchen Quadraten das Land rund um eine Figur abhängt, und schreibt sie ins Buch
  (`LandBook.remember`). Das ist mehr, als man sieht: Hügel gehen über Grenzen ineinander über, und ob eine Strasse vorbeiführt, hängt von Dörfern ab, die
  mehrere Kilometer weit weg liegen (`WildPlanner.influence_reach`). Eine neue Gegend beginnt darum frühestens etwa 12 km hinter dem Entdeckten, im
  Mittel rund 20 km.
- **Nicht eingetragene Quadrate** werden ausgelost (`LandRegions.draw`), und zwar überall gleich. Darum muss der Server während des Spiels nichts nachliefern.
- **Werte einer Gegend ändern:** Beim nächsten Start kommt die neue Fassung ins Buch und gilt für neue Quadrate. Die alte bleibt, wo jemand war. Fassungen,
  die in keinem Quadrat vorkommen, fallen weg.
- **Allgemeine Werte ändern:** gilt nur für neue Abenteuer, sonst würden Strassen an der Grenze abreissen. Ausgenommen sind Leute, Tiere, Erfahrung und
  Preise (`LandBook.NOT_LAND`): Sie gelten überall sofort. Ein ganz neues Feld in `WildlandData` übernimmt ein altes Abenteuer beim nächsten Start.
- **Beim Entwickeln:** Wer an einer Gegend schraubt und das Ergebnis sehen will, beginnt ein neues Abenteuer. Im bestehenden bleibt Besuchtes, wie es war.
- **Ältere Abenteuer** bekommen ihr Buch beim ersten Laden: Der Server trägt alles nach, was auf den Karten aller Spielenden und Vereine aufgedeckt ist.
- **Eine Gegend entfernen** geht auch: Sie kommt nirgends mehr neu vor, bleibt aber, wo sie schon jemand gesehen hat. Die Baummodelle müssen im Spiel bleiben.
- **Nicht im Buch** stehen das Tannental selbst (`tannental.tres`) und die Modelle. Sie kommen immer aus den Spieldateien.

Geprüft mit dem echten Spiel (`test_new_region.gd`): reisen, speichern, achte Gegend dazu, Alpen und Dorfabstand geändert, neu gestartet. Besuchte Orte
sind genau gleich, die neue Gegend liegt nur draussen.

### Gelände rechnen

Höhe an einem Punkt = Grundhöhe + Anstiege (`TerrainRamp`) + Hügel/Mulden (`TerrainHill`) − Bachrinnen +
Rauschen (`LandNoise`, neben Wegen geglättet), danach **ebene Flächen** (`TerrainPad`) weich
eingeblendet. Ebene Flächen sind exakt flach – darauf stehen Häuser und der Start.

Der Boden ist ein Raster mit 2 m Abstand, jedes Feld zwei Dreiecke. Jeder Rasterpunkt hat eine **weiche
Normale** aus den vier Nachbarhöhen (auch über Zonengrenzen hinweg), deshalb wirkt der Boden rund statt kantig.
`ZoneBuilder.surface_height()` liefert genau die Höhe dieser Dreiecke; `GameWorld.ground_position()` nutzt
sie für Spawn, Tests und das Hochholen eingesteckter Figuren.

**Eine Formel ändern:** Höhen, Bodenschichten und Standorte stehen zweimal da, in GDScript und in `native/src/land.cpp`. Beide müssen auf das
letzte Bit gleich sein ([Anleitung](../../native/README.md#eine-formel-ändern)); `test_native_core.gd` prüft es. Werte in `data/` darf man frei ändern.

### Bodenschichten und Texturen

`TerrainSampler.ground_weights()` rechnet pro Rasterpunkt die **Anteile der Bodenschichten** (zusammen 1).
Wie ein Maler: Zuerst ist alles Gras, dann wird darübergemalt – Waldboden im Fuchsenwald (weicher Waldrand),
trockenes Gras ab 35 m, Fels an steilen Stellen (ab 38°), Schnee ab 110 m, Ufer an Bach und See. Die Übergänge
sind weich (`ground_blend_height`, `ground_blend_angle`).

Die Anteile gehen als Vertex-Farbe (Schichten 0–3) und `CUSTOM0` (Schichten 4–7) an den Boden-Shader
`assets/materials/terrain.gdshader`. Er
- legt die Texturen von oben auf die Welt (Welt-Koordinaten, darum passen Zonen und Wege nahtlos zusammen),
- zeichnet Fels zusätzlich von der Seite (triplanar), damit steile Hänge nicht verzerren,
- mischt nach der **Höhe der Texturen**: Steine und Erdflecken schauen zuerst aus dem Gras, statt eines
  weichen Farbverlaufs entsteht ein natürlicher Rand,
- legt grossflächige helle/dunkle Flecken und in der Ferne eine grössere Kachel darüber (weniger Wiederholung).

**Wege** aus einer Bodenschicht (`weg`, `kies`) sind Bänder mit demselben Shader: in der Mitte 100 % Weg,
am Rand (`path_edge_width`) genau der Boden darunter – so geht der Weg weich in die Wiese über. Das Band wird
`path_view_offset` Meter zur Kamera hin gezeichnet, damit kleine Bodenbuckel nicht durchschauen. Schienen
(`eisen`) bleiben Palettenfarbe.

## Entdeckungsorte und Sammelstellen in der ganzen Welt

Stand «Welt füllen» (E-041). Damit es sich lohnt, die Welt zu erkunden, liegen in der ganzen Welt
**Entdeckungsorte** und **Sammelstellen** – nicht nur rund ums Pfadiheim. Der Test
`tests/integration/test_discoveries.gd` verlangt, dass beide in mindestens 8 der 16 Zonen vorkommen.

Nicht verwechseln: Diese **festen Entdeckungsorte** (Landmarke, einmalige XP, `data/discoveries/`) sind etwas anderes
als die **Wimpel-Orte der endlosen Geschichte** (immer wieder neu erfunden, mit Quest –
[Endlose Geschichte](../gameplay/endlose-geschichte.md), E-039). Beide zählen eigene Werte im Fortschritt
(`discoveries` bzw. `discoveries_completed`/`places_discovered`).

### Entdeckungsorte

Betritt man den Bereich zum ersten Mal, erscheint das Banner «Entdeckt!» mit einem kurzen Text, und es gibt
Erfahrung. Jeder Ort zählt pro Spieler nur einmal.

| Ort | Lage (x/z) | Landmarke | XP | Zone |
|---|---|---|---|---|
| Alter Hochsitz | −203/−69 | Hochsitz (Zone 1/1) | 20 | 1/1 |
| Fuchsbau | −260/40 | Fuchsbau (Zone 0/2) | 20 | 0/2 |
| Gipfel des Fuchsenhubels | −150/−250 | Steinmann | 30 | 1/1 |
| Steg am Birkensee | 146/98 | Bootssteg ins Wasser | 20 | 2/2 |
| Glocke im Birkensee | auf dem Grund | versunkene Glocke ([Tauchen](../gameplay/schwimmen-und-tauchen.md)) | 30 | 2/2 |
| Gumpe am Tannbach | 62/−222 | Steinkranz am Bach | 25 | 2/1 |
| Rastplatz am Wanderweg | −131/−291 | Bank aus Rundholz | 20 | 1/0 |
| Gipfel des Grauhorns | −260/−440 | Steinmann mit Gipfelbuch | 50 | 0/0 |
| Hirschlichtung | 330/−120 | Futterkrippe | 25 | 3/1 |
| Alter Grenzstein | −160/296 | Grenzstein | 20 | 1/3 |
| Storchennest im Ried | 300/320 | Nest auf 6-m-Pfahl | 25 | 3/3 |

| Teil | Datei |
|---|---|
| Daten (Name, Text, XP, Fähigkeiten) | `data/discoveries/*.tres` (`DiscoveryData`) |
| Bereich in der Welt | Knoten unter `World/Discoveries` in `scenes/world/tannental.tscn` (`scripts/world/discovery_spot.gd`, Radius im Inspector) |
| Landmarken | `scenes/world/landmarks/*.tscn` – aus Bausatz-Teilen und Palettenfarben, als Kind «Landmark» |
| Server | `Server.request_discover` (prüft den Ort selbst, vergibt XP, Zähler `discovery:<id>` und `discoveries`) |
| Anzeige | Banner `QuestBanner.show_discovery`, Meldung «Entdeckt: …» |
| Abzeichen | `data/badges/entdecker.tres` (3 Orte), `data/badges/tannental_kenner.tres` (alle Orte) |

**Neuen Ort anlegen:** Datei in `data/discoveries/` kopieren und anpassen → in `tannental.tscn` unter
`Discoveries` einen Knoten «Area3D» mit `discovery_spot.gd` anlegen (Gruppe `snap_to_ground`), Daten zuweisen,
optional eine Landmarke als Kind. Danach `amount` im Abzeichen «Tannental-Kenner» auf die neue Anzahl setzen
und `python tools/i18n/extract_texts.py` ausführen.

Meta-Angaben am Knoten: `keep_clear_radius` hält eine grössere Fläche frei von Bäumen (z. B. 12 m auf
einem Gipfel), `ground_offset` hebt den Ort an (Gumpe: auf Uferhöhe statt im Bachbett).

Ansehen: Bildertour mit `-- --nur=entdeckungen` (ein Bild pro Ort, mit Banner).

Einzelne grosse Naturobjekte (alte Buche mit Kerbe am Waldweg, vier umgestürzte Stämme) stehen von Hand gesetzt unter
`Nature` in `scenes/world/tannental.tscn`; `keep_clear_radius` hält den Wald um sie frei. Ansehen: `-- --nur=natur`.

**Achtung bei neuen Schichten mit Kollision:** `TerrainSampler.is_tree_free()` sucht damit freie Plätze für die endlose
Geschichte. Solche Schichten nur dort streuen, wo ohnehin Wald ist (gleicher oder höherer `noise_threshold`).

### Bäume und Steine abbauen

Bäume und Feldsteine der Landschaft sind abbaubar: Die Pflanzenschicht verweist mit `harvest` auf eine Datei in
`data/harvest/`. Der Zustand liegt im `HarvestField` (`World/Harvest`), nicht in der Zone, und bleibt beim Entladen
erhalten. Details: [Ressourcen abbauen](../gameplay/ressourcen-abbauen.md).

### Sammelstellen

Die 21 Stellen rund ums Heim bleiben (die Geschichte braucht sie). Dazu kommen 18 Stellen draussen in der Welt:

| Art | Wo |
|---|---|
| Totholz 9–13 | Waldweg beim Hochsitz, Fuchsenwald Süd, Mitte und West, Wanderweg Nord |
| Steine 6–10 | Tannbach-Ufer, Fuchsenhubel, Fuss von Grauhorn und Falkenstock, Ried Süd |
| Beeren 4–8 | Waldweg, Hochsitz, Fuchsbau, Hirschlichtung, Ried Süd |
| Nesseln 6–8 | Unterer Tannbach, Ufer Birkensee, Ried Ost |

Neue Stelle: in `tannental.tscn` unter `GatherPoints` eine Sammelstellen-Szene aus `scenes/world/common/`
einfügen (Gruppe `snap_to_ground`). Der Test prüft, dass sie nicht im See und nicht an einem zu steilen Hang liegt.

## Werte ändern

Alles in `data/world/tannental.tres` (im Godot-Inspector aufklappbar):

| Was | Wo | Hinweis |
|---|---|---|
| Hügel versetzen, höher machen, See | `hills` | `has_water` + `water_level` für einen See |
| Neuer ebener Platz (z. B. für ein Haus) | `pads` | `height` fest angeben, `falloff` = weicher Rand |
| Platz, auf dem niemand bauen darf | `pads` → `reserved` | z. B. die Fuchsenrüti mit Lagerplatz und Taufkreis (E-145) |
| Gepflasterter Platz | `pads` → `paved_radius`, `paved_lift` | Im Kreis wächst nichts, Wege enden am Rand. Das Pflaster selbst ist ein Modell in der Zonen-Szene (`lw_plaza`); `paved_lift` hebt Figuren und Tiere darauf an |
| Lichtung oder Weide im Wald | `meadows` (`TerrainMeadow`: Mitte, halbe Breite und Länge) | Gras statt Waldboden. Pro Streu-Schicht sagt `on_meadows`, ob sie dort wächst (Bäume und Farn: nein, Weideblumen: nur dort) |
| Weg oder Bach | `paths` | Punkte der Reihe nach; `is_water` + `depth` für einen Bach |
| Wald dichter/lockerer | `scatter_layers` → `spacing`, `noise_threshold` | kleiner `spacing` = dichter; höherer Schwellwert = mehr Lichtungen |
| Pflanzen am und im See | `scatter_layers` → `lake_depth`, `floats` | Wassertiefe von–bis, z. B. (−0,1, 0,8) für Schilf; `floats` = schwimmt (Seerosen). (0, 0) = Schicht an Land |
| Kein Bewuchs im Schnee | `scatter_layers` → `grows_in_snow` | aus = nur unterhalb von `snow_height` |
| Pflanzenarten mischen | `scatter_layers` → `scenes` | jede Szene erlaubt, auch ein echtes Modell |
| Welche Bodenschicht wo | Gruppe «Bodenschichten» | `ground_layers` = Reihenfolge der Texturen; Höhen/Winkel weiter unten |
| Weiche Übergänge, Wegrand | Gruppe «Bodenschichten» | `ground_blend_height`, `ground_blend_angle`, `path_edge_width`, `path_view_offset` |
| Aussehen des Bodens | `assets/materials/terrain.tres` (Inspector) | Kachelgrösse und Farbton pro Schicht, Höhen-Mischung, Normalen-Stärke, Flecken |
| Feinheit des Bodens | `grid_step` (2 m) | kleiner = mehr Dreiecke |

Nach einer Änderung das Spiel neu starten; der Test `tests/unit/test_world_terrain.gd` prüft u. a., dass
alle ebenen Flächen flach sind.

Häuser versetzen: in `tools/world/make_world.py` die Liste `model_houses` (Lage der **Türseite**, Blickrichtung, Masse).
`tests/integration/test_world_streaming.gd` prüft danach, dass kein Haus eine Figur oder ein Spielobjekt verdeckt.

Gebäude in einer Zone: `scenes/world/tannental/zone_X_Z.tscn` im Editor öffnen und Bausatz-Teile
verschieben oder hinzufügen. Die Lage ist in Welt-Koordinaten; Zone = `floor((x + 512) / 256)`.

**Generator:** `tools/world/make_world.py` erzeugt `data/world/tannental.tres` und die Zonen-Szenen und überschreibt sie.
Darum Änderungen, die bleiben sollen, im Generator eintragen. Die Materialien für Boden und Wasser rührt er nicht mehr an.

## Bessere Grafik später einbauen (E-021)

Die Welt ist so gebaut, dass detailliertere Grafik **ohne Code-Änderung** eingesetzt werden kann:

| Heute | Später | Wie |
|---|---|---|
| Vegetation (seit E-045 alles texturierte Blender-Modelle) | Modelle aus Blender oder Asset-Paketen | `.glb`/Szene in `scatter_layers.scenes` eintragen – `MeshBaker` übernimmt eigene Materialien |
| ~~Boden mit Vertex-Farben~~ | **erledigt (E-038):** texturierter Boden mit 8 Schichten | andere Texturen: siehe «Bodentexturen austauschen» |
| ~~Wasser als glatte Fläche~~ | **erledigt (E-056):** Shader mit Wellen, Tiefe und Schaum am Ufer | Werte in `assets/materials/water.tres` ([Licht](../grafik/licht.md)) |
| Häuser aus Bausatz-Teilen | Detailmodelle | Teil gleichen Namens und Pivots ersetzen (Produktionsstandards Abschnitt 3) |
| ~~Gras als einfache Büschel~~ | **erledigt (E-059):** dichtes Gras mit Wind | `data/world/cover/`, siehe «Kleinkram am Boden» |

Teure Effekte (weiche Schatten, Umgebungsverdeckung, globale Beleuchtung, volumetrischer Nebel) schaltet das
Grafikprofil ein; die Welt selbst braucht dafür keine Änderung.

## Bodentexturen austauschen

Die Texturen stammen von [ambientCG](https://ambientcg.com) (CC0, siehe `THIRD_PARTY_LICENSES.md`).
Welches Paket zu welcher Schicht gehört, steht oben in `tools/world/build_terrain_textures.gd` (`SOURCES`).

1. Pro Schicht das Paket `<Name>_1K-JPG.zip` laden und in einen Ordner entpacken (`<Quelle>/<Name>/…`).
2. Neue Textur? In `SOURCES` den Namen ändern; neue Schicht? zusätzlich in `ground_layers` eintragen
   (höchstens 8) und im Material `layer_size`/`layer_tint` ergänzen.
3. Stapel neu bauen:
   ```powershell
   & "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . -s tools/world/build_terrain_textures.gd -- --quelle=C:/Pfad/zur/Quelle
   ```
4. Godot öffnen (importiert neu). Prüfen mit der Bildertour `-- --nur=gelaende`.

## Grenzen

- Kein Höhlen- oder Überhang-Gelände (Höhenfeld).
- Pflanzen haben eine Kollision nur am Stamm (Bäume); Büsche, Gras, Farn und Feldsteine sind begehbar.
- Wege sind Bänder knapp über dem Boden (zur Kamera versetzt gezeichnet); wo ein Weg in einen Hang
  eingeschnitten ist, wirft die Böschung einen schmalen Schatten auf den Weg.
- Die Bodenschichten haben 2 m Auflösung (Rasterpunkte); feinere Muster (z. B. ein schmaler Trampelpfad)
  brauchen ein eigenes Weg-Band.
- Alte Spielstände aus dem Testgelände: Sammelstellen-Zeiten gehen verloren (anderer Pfad), die Figur wird
  bei Bedarf aus dem Boden geholt; Gebäude auf ebenen Flächen bleiben (gleiche Stelle).
