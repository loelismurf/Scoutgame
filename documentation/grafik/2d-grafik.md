# 2D-Grafik: Icons, Abzeichen, Karte und Schilder

Die gemalten Bilder aus Grafik-Auftrag 14 in den Fenstern, auf der Karte und an den Häusern.

![Fenster und Schilder](2d_ergebnis/fenster.jpg)

## Wo die Bilder erscheinen

| Bild | Wo im Spiel | Eintrag in den Daten |
|---|---|---|
| Fähigkeiten | Pfadi-Pass | `icon` in `data/skills/*.tres` |
| Abzeichen | Album im Pfadi-Pass; nicht verdiente blass, geheime nur als Scheibe | `icon` in `data/badges/*.tres` |
| Wetter | Anzeige oben rechts | `icon` in `data/weather/*.tres` |
| Tageszeit | Anzeige oben rechts | `phase_hours`, `phase_icons` in `data/balancing/time.tres` |
| Energie, Batzen | Anzeige oben rechts, Laden | – |
| Emotes | Knöpfe im Schnellchat | `emote_icons` in `data/balancing/chat.tres` |
| Kartenmarkierungen | Karte: Orte, Ziele, Fundorte der endlosen Geschichte | `label_icons` in `data/map/tannental_map.tres` |
| Wimpelmuster | Logo der Abteilung: 7 neue Muster und 3 neue Symbole | `patterns`, `symbols`, `symbol_pictures` in `data/guilds/logo_parts.tres` |
| Tagebuchseiten | Hintergrund des Tagebuchs, wechselt mit dem Kapitel | `JournalPanel.PAGES` |
| Talkarte | Startmenü und Infotafeln | – |
| Holzschilder | Bäckerei, Laden, Gasthaus «Zur Linde», Pfadiheim (nach dem Renovieren), Bahnhof | `SIGNS` in `tools/world/make_world.py` |

## Abzeichen der vier Stufen

111 Bilder in `assets/icons/stages/`, gezeichnet von `tools/textures/build_stage_badges.py` aus vorhandenen Motiven. Form = Stufe
(Wolf rund, Pfadi Rechteck, Pio Sechseck, Rover Raute), Farbe = Beziehung. Mehr: [Abzeichen](../gameplay/abzeichen.md).

## Ein Abzeichen mit Bild anlegen

64 Motive liegen in `assets/icons/badges/`, 23 davon sind vergeben. Neues Abzeichen: Datei in `data/badges/` kopieren,
`id`, Text und Zähler anpassen und bei `icon` ein freies Motiv wählen. Code braucht es keinen.

## Bilder neu erzeugen

```powershell
& "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_2d_art.py
```

```powershell
python tools/blender/build_models.py make_signs --import
```

Einzelne Icons macht `tools/textures/build_icons.py`. In Fenstern zeigt `IconView.create(bild, grösse)` ein Bild an.

- Neue Muster und Symbole immer **hinten anhängen**: Gespeicherte Logos merken sich die Nummer.
- Die erste Tagebuchseite hatte am Rand bunte Bildfehler; dort liegt das Papier der zweiten Seite.

Bilder zur Kontrolle: Bildertour mit `--nur=fenster`.
