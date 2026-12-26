# Fotografieren

Mit **O** nimmt man die Kamera hervor, auch über «Esc → Fotoalbum → Fotografieren». Entscheid: E-105.

## So spielt es sich

- Die Figur steht still, die Kamera bewegt sich bis 7 m um sie herum: W A S D, Leertaste höher, C tiefer, Mausrad zoomt.
- E versteckt oder zeigt die eigene Figur. Klick macht das Bild, Esc beendet.
- **Fotoalbum:** Bilder mit Ort, Spieltag und Tieren. Sie liegen nur auf diesem Computer (`user://photos/`), höchstens 100.
- **Naturkunde-Album:** alle 16 Tierarten. Nach dem ersten Bild steht dort, was das Tier besonders macht, und es gibt 10 XP.
  Ein Tier zählt, wenn es gross genug, nicht am Rand und nicht verdeckt ist. Wer stillsteht, kommt näher heran.
- Aufgaben bei Förster Rüegg: «Mit der Kamera auf der Pirsch», danach «Ein Reh in der Dämmerung».

## Aufbau

| Datei | Aufgabe |
|---|---|
| `scripts/photo/photo_mode.gd` | Kamera, Sucher, Bild aufnehmen (Knoten `PhotoMode` in `main.tscn`) |
| `scripts/photo/photo_subjects.gd` | Welche Tiere sind im Bild? |
| `scripts/photo/photo_album.gd` | Bilder und Beschriftung speichern, löschen |
| `scripts/photo/photo_service.gd` | Server: Tierarten zählen, Erfahrung, Aufgaben (`photo:<Tier>`) → `Server.photos` |
| `scripts/ui/album_panel.gd` | Fenster mit Bildern und Naturkunde-Album |

## Werte ändern

`data/balancing/photo.tres`: Umkreis, Zoom, Mindestgrösse der Tiere, Erfahrung, Grösse des Albums. Texte zu den Tieren: Feld `fact` in
`data/animals/*.tres`. Neue Foto-Aufgabe: Ziel «minigame» mit `photo:animal_fox` oder `photo:*` (irgendein Tier).

Tests: `tests/integration/test_photo.gd`. Bilder: `tests/visual_tour.tscn -- --nur=foto`.
