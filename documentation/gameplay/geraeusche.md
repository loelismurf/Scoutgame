# Geräusche

Das Spiel hat 62 Geräusche aus 129 Klangdateien: Schritte je nach Boden, Schläge, Wasser, Tiere, Wetter, Fenster und Knöpfe,
dazu Trommeln, Pfeife, Herz und Wind für den [Fangtest](fangtest.md) sowie Hausglocke, Zahnpasta und Tannzapfen für die [Streiche](streiche.md).
Alle sind mit einem eigenen Skript berechnet, es gibt keine fremden Aufnahmen (E-071). Gesprochene Dialoge: [Stimmen](stimmen.md).

## Schläge im Takt

Beim Fällen, Klopfen und Bauen schlägt die Figur, und **der Schlag wirkt erst, wenn das Werkzeug trifft**. In diesem Moment
klingt es, die Späne fliegen, und die Anfrage geht an den Server. Der Zeitpunkt steht in `FigureMoves.IMPACTS`.

## Aufbau

| Teil | Datei |
|---|---|
| Abspielen, Lautstärken (Autoload `Sounds`) | `scripts/audio/sounds.gd` |
| Umgebung rund um die Kamera: Wind, Vögel, Grillen, Regen, Bach, See, unter Wasser | `scripts/audio/ambience.gd` |
| Dauergeräusch an einem Ort (Feuer, Wasserfall) | `scripts/audio/sound_source.gd` |
| Geräusche zu Ereignissen (Fenster, Kauf, Aufgabe erledigt) | `scripts/audio/sound_reactions.gd` |
| Trommeln, Wind im Ohr und Herzklopfen in einer Runde | `scripts/rounds/chase_feel.gd` |
| Streiche an der Haustür, Kuhglocke am Rücken | `scripts/pranks/prank_world.gd`, `prank_wear.gd` |
| Klangdateien erzeugen | `tools/audio/make_sounds.py`, Bausteine in `tools/audio/synth.py` |
| Test | `tests/integration/test_sounds.gd` |

Geräusche sind reine Darstellung. Jedes Programm spielt für sich, der Server weiss nichts davon.

## Ändern

| Ich möchte … | Wo |
|---|---|
| ein Geräusch lauter, leiser oder weiter hörbar | `data/sounds/<name>.tres`: `volume_db`, `reach`, `pitch_spread` |
| Vögel, Wind oder Grillen anders | `data/balancing/ambience.tres` |
| eine echte Aufnahme verwenden | WAV nach `assets/audio/`, in `data/sounds/<name>.tres` eintragen, Lizenz in `THIRD_PARTY_LICENSES.md` |
| ein Geräusch neu berechnen | `D:\Programme\Blender\blender.exe --background --factory-startup --python tools/audio/make_sounds.py -- <Name>` |

## Noch offen

- Die Klänge sind nur an Bild und Messwerten geprüft (Pegel, Tonhöhe, Schleifen ohne Knacken), **noch nicht mit den Ohren**.
- Hintergrundmusik gibt es nicht, nur die Lieder am Feuer ([Minispiele](minispiele.md)).
