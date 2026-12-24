# Macht aus dem Bergpanorama (documentation/grafik/bilder/orte/mountains_distant_2d.png) den Hintergrund am Horizont.
# Läuft IN Blender (wegen numpy):
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_panorama.py
#
# Schneidet den leeren Himmel weg und säubert die Kante: Das Bild hat dort schwarze, weisse und bunte Punkte. Farben am Rand
# werden darum aus dem Innern übernommen, die Transparenz geht über zwei Bildpunkte weich aus.
# Ergebnis: assets/textures/sky/mountains.png, benutzt von assets/materials/panorama.gdshader.

from pathlib import Path

import bpy
import numpy as np

ROOT: Path = Path(__file__).resolve().parents[2]
SOURCE: Path = ROOT / "documentation/grafik/bilder/orte/mountains_distant_2d.png"
TARGET: Path = ROOT / "assets/textures/sky/mountains.png"
SIZE: tuple[int, int] = (2048, 512)     # Breite, Höhe des Ergebnisses
MARGIN: int = 14                        # freie Bildpunkte über dem höchsten Gipfel


def main() -> None:
    image = bpy.data.images.load(str(SOURCE))
    width, height = image.size
    pixels = np.array(image.pixels[:], dtype=np.float32).reshape(height, width, 4)[::-1]     # Zeile 0 = oben
    solid = pixels[..., 3] > 0.9
    # Bergkante je Spalte: ab hier sind 12 Bildpunkte ohne Lücke deckend; über 5 Spalten geglättet, 3 Punkte nach innen.
    edge = np.zeros(width, dtype=np.float32)
    for x in range(width):
        run = np.convolve(solid[:, x].astype(np.int32), np.ones(12, dtype=np.int32), mode="valid")
        edge[x] = np.argmax(run >= 12)
    edge = np.array([np.median(edge[max(0, x - 2):x + 3]) for x in range(width)]) + 3.0
    rows = np.arange(height, dtype=np.float32)[:, None]
    alpha = np.clip((rows - edge[None, :]) / 2.0, 0.0, 1.0)
    colors = pixels[..., :3].copy()
    for x in range(width):                  # oberhalb der Kante die Farbe des Rands weiterführen
        first = int(edge[x]) + 2
        colors[:first, x] = colors[first, x]
    top = max(int(edge.min()) - MARGIN, 0)
    result = np.dstack([colors, alpha])[top:]
    print(f"Ausschnitt: {result.shape[1]} x {result.shape[0]}, Kante {edge.min():.0f} bis {edge.max():.0f}")
    target = bpy.data.images.new("mountains", result.shape[1], result.shape[0], alpha=True)
    target.pixels = result[::-1].ravel()
    target.scale(*SIZE)
    TARGET.parent.mkdir(parents=True, exist_ok=True)
    target.filepath_raw, target.file_format = str(TARGET), "PNG"
    target.save()


main()
