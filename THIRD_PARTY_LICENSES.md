# Drittanbieter-Inhalte und Lizenzen

Jedes fremde Asset, Plugin, jede Schrift und jedes Musikstück wird hier eingetragen, **bevor** es ins
Projekt kopiert wird. Ohne Eintrag kein Commit.

Bevorzugte Lizenzen: CC0, MIT, CC-BY (Namensnennung nötig), OFL (Schriften).
Nicht verwenden: «nur nicht-kommerziell» (CC-BY-NC), unklare Herkunft, KI-Bilder ohne geklärte Rechte,
offizielle Logos von PBS, WOSM oder WAGGGS (Abzeichen: nur mit Erlaubnis, siehe Eintrag unten).

| Inhalt | Pfad im Projekt | Quelle (URL) | Autor | Lizenz | Namensnennung nötig? | Datum geprüft |
|---|---|---|---|---|---|---|
| Godot Engine | (Engine, nicht im Repo) | https://godotengine.org | Godot-Mitwirkende | MIT | im Spiel-Abspann | – |
| Godot-Schnittstelle für Erweiterungen (`gdextension_interface.h`, unverändert aus Godot 4.8 ausgegeben) | `native/src/gdextension_interface.h` | https://godotengine.org | Godot-Mitwirkende | MIT (Text in der Datei) | wie Godot Engine | 2026-12-28 |
| FastNoiseLite (Rauschen «OpenSimplex2S» mit Oktaven, für grosse Entfernungen in GDScript und C++ nachgebaut) | `scripts/world/terrain/land_noise.gd`, `native/src/land.cpp` | https://github.com/Auburn/FastNoiseLite | Jordan Peck und Mitwirkende | MIT (`native/LICENSE-FastNoiseLite.txt`) | im Spiel-Abspann | 2026-12-28 |
| Open Sans (Schrift, in Godot eingebaut; Buchstaben als Umrisse im Morsebaum) | `assets/print/morsebaum_a6.svg` | https://github.com/googlefonts/opensans | The Open Sans Project Authors | SIL Open Font License 1.1 | nein (Schrift selbst liegt nicht bei) | 2026-12-27 |
| GUT – Godot Unit Test 9.7.1 (Test-Framework, nur Entwicklung) | `addons/gut/` | https://github.com/bitwes/Gut/releases/tag/v9.7.1 | Tom «Butch» Wesley und Mitwirkende | MIT (`addons/gut/LICENSE.md`) | nein (Lizenztext bleibt im Ordner) | 2026-12-19 |
| eCamp v3 (Lagerplaner, läuft als eigener Docker-Dienst neben dem Spielserver; kein Code im Spiel) | (nicht im Repo; Klon ausserhalb, `ECAMP_SOURCE` in `server/.env`) | https://github.com/ecamp/ecamp3 | eCamp-Team und Mitwirkende | AGPL-3.0 (Quellcode muss Nutzenden angeboten werden, siehe `documentation/architecture/ecamp-integration.md` Abschnitt 7) | Name «eCamp» nur nach Absprache | 2026-12-20 |
| Blender 5.3.1 (3D-Programm, erzeugt Modelle per Skript; nur Werkzeug, nicht im Spiel) | (nicht im Repo; erzeugte Dateien in `assets/models/`) | https://www.blender.org | Blender Foundation und Mitwirkende | GPL-3.0 für das Programm; erzeugte `.blend`/`.glb` gehören dem Projekt | nein | 2026-12-20 |
| Qwen3-TTS (Sprachmodelle `Qwen3-TTS-12Hz-1.7B-VoiceDesign` und `-Base`, Paket `qwen-tts`; erzeugen die Stimmen, nur Werkzeug, nicht im Spiel) | (nicht im Repo; erzeugte Dateien in `assets/audio/voices/`, `tools/voices/reference/`) | https://huggingface.co/Qwen | Qwen-Team (Alibaba Cloud) | Apache License 2.0 für Modelle und Paket | nein | 2026-12-31 |
| wav2vec2-xlsr-53-espeak-cv-ft (Lauterkennung; prüft die Aussprache der erzeugten Stimmen, nur Werkzeug, nicht im Spiel) | (nicht im Repo) | https://huggingface.co/facebook/wav2vec2-xlsr-53-espeak-cv-ft | Meta AI (Facebook) | Apache License 2.0 | nein | 2026-12-31 |
| Konzeptbilder und daraus gerechnete Modelltexturen (Holz, Stein, Rinde, Laub, Pflanzen, Figur) | `documentation/grafik/bilder/`, `assets/textures/models/`, `assets/textures/effects/`, `assets/textures/ui/`, `assets/icons/` | Microsoft Copilot, Bilder vom Entwickler erzeugt | Entwickler mit KI-Werkzeug | Rechte vorhanden (bestätigt vom Entwickler, 2026-12-25) | offen | 2026-12-25 |
| Abzeichen der Wolf- und Pfadistufe (Bilder) | `documentation/grafik/abzeichen/`, `assets/icons/stages/wolf_*.png`, `pfadi_*.png` | Vorlagen vom Entwickler geliefert | Pfadibewegung Schweiz (PBS) | Mit Erlaubnis (Angabe des Entwicklers, 2026-12-25; schriftlichen Beleg vor der Veröffentlichung ablegen) | offen | 2026-12-25 |
| PostgreSQL (Docker-Image `postgres:18-alpine`, Datenbank für eCamp) | (nicht im Repo) | https://hub.docker.com/_/postgres | PostgreSQL Global Development Group | PostgreSQL License | nein | 2026-12-20 |
| Debian (Docker-Abbild `debian:trixie-slim`, Grundlage des Spielservers auf dem NAS) | (nicht im Repo, in `builds/nas`) | https://www.debian.org | Debian-Projekt und die Autoren der Pakete | Freie Lizenzen je Paket (im Abbild unter `/usr/share/doc`) | nein | 2026-12-31 |
| Bodentexturen Grass004, Ground076, Ground037, Rock051, Gravel023, Snow010A, Ground106, Ground081 (je Farbe, NormalGL, Rauheit, Höhe; zusammengepackt; daraus auch Rinde, Stein und Fels gerechnet) | `assets/textures/terrain/`, `assets/textures/models/` (rock, cliff, rubble, bark, wood, moss) | https://ambientcg.com (z. B. https://ambientcg.com/view?id=Grass004) | ambientCG (Lennart Demes) | CC0 1.0 | nein | 2026-12-20 |
| 3D-Scans fir_sapling_medium, tree_small_02, island_tree_02, fern_02, grass_medium_02, dandelion_01, rock_moss_set_01, rock_moss_set_02, tree_stump_01, tree_stump_02, moss_01, dead_tree_trunk, dead_tree_trunk_02 (stark verkleinert; Zweige als Bilder gebacken) | `assets/models/scans/`, `assets/models/source/scan_*.blend`, `assets/textures/models/scan_*` | https://polyhaven.com/models (Seite je Modell: https://polyhaven.com/a/<Name>) | Poly Haven und die dort je Modell genannten Autoren | CC0 1.0 | nein | 2026-12-26 |
| Foto-Materialien yellow_plaster, white_plaster_rough_01, weathered_planks, grey_roof_tiles_02, cobblestone_floor_04, clay_roof_tiles_02 (neu eingeteilt und umgefärbt) | `assets/textures/models/` (plaster, planks, planks_dark, planks_painted, roof_tiles, slate, cobble) | https://polyhaven.com/textures (Seite je Material: /a/<Name>) | Poly Haven | CC0 1.0 | nein | 2026-12-27 |
| MakeHuman system assets (Haut, Augen, Brauen, Wimpern, Haare, Kleider, Schuhe; Schriftzüge auf den Kleidern übermalt) und damit berechnete Körper | `assets/textures/models/human_*`, `tools/blender/humans/bodies/`, `tools/blender/humans/wear/`, `assets/models/characters/` | https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html | MakeHuman-Community | CC0 1.0 | nein | 2026-12-27 |
| MPFB (MakeHuman-Erweiterung für Blender; nur Werkzeug, nicht im Spiel) | (nicht im Repo) | https://extensions.blender.org/add-ons/mpfb/ | MakeHuman-Community | GPL-3.0 für die Erweiterung; erzeugte Körper sind frei (CC0) | nein | 2026-12-27 |
| Schriften im GUT-Testfenster: Anonymous Pro, Courier Prime, Lobster Two | `addons/gut/fonts/` | mit GUT geliefert | Mark Simonson (Anonymous Pro), Alan Dague-Greene (Courier Prime), Pablo Impallari (Lobster Two) | SIL Open Font License 1.1 (`addons/gut/fonts/OFL.txt`) | nein | 2026-12-19 |

**Eigene Klänge, Lieder und Zeichen:** `assets/audio/` (berechnet mit `tools/audio/make_sounds.py`; die Stimmen in `assets/audio/voices/` sind
künstlich, aus Beschreibungen erzeugt und keiner echten Person nachgeahmt), die Lieder in `data/songs/` und die Zeichen in
`assets/icons/signs/` sind für dieses Projekt entstanden. Sie enthalten keine fremden Aufnahmen, Melodien oder Bilder.

**Hinweis zu GUT:** Wird nur im Editor und für Tests benutzt und gehört nicht ins fertige Spiel. Beim Einrichten
der Export-Vorlagen `addons/gut/*` und `tests/*` vom Export ausschliessen.

**Hinweis zum NAS-Paket (`builds/nas`):** Es enthält eCamp (AGPL-3.0, unverändert gebaut) und PostgreSQL. Für den eigenen Server ist das in Ordnung. Wer den Ordner
weitergibt, muss den Quellcode von eCamp mit anbieten: https://github.com/ecamp/ecamp3, Commit `22dcc7d8a`.
