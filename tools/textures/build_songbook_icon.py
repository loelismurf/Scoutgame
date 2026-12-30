# Icon für das Rondo: das Lagerbuch mit rotem statt grünem Einband (assets/icons/items/lagerbuch.png → rondo.png).
# Läuft IN Blender (wegen numpy), im Projektordner:
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_songbook_icon.py
from pathlib import Path

import bpy
import numpy as np

ICONS = Path("assets/icons/items").resolve()

image = bpy.data.images.load(str(ICONS / "lagerbuch.png"))
width, height = image.size
pixels = np.array(image.pixels[:], dtype=np.float32).reshape(height, width, 4)
red, green, blue = pixels[..., 0], pixels[..., 1], pixels[..., 2]
# Wie grün ist ein Punkt? Papier und abgewetzte Kanten bleiben, wie sie sind.
cloth = np.clip((green - np.maximum(red, blue)) * 80.0, 0.0, 1.0)[..., None]
dyed = np.stack([green * 1.5, green * 0.42, green * 0.34], axis=-1)
pixels[..., :3] = np.clip(pixels[..., :3] * (1.0 - cloth) + dyed * cloth, 0.0, 1.0)
result = bpy.data.images.new("rondo", width, height, alpha=True)
result.pixels = pixels.ravel()
result.filepath_raw = str(ICONS / "rondo.png")
result.file_format = "PNG"
result.save()
