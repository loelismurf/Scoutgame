# Schneidet aus der gemalten Talkarte (documentation/grafik/bilder/2d/valley_map_2d.png) das Bild für die Infotafeln.
# Läuft IN Blender (wegen numpy):
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_valley_map.py
#
# Ergebnis: assets/textures/models/valley_map.png (Seitenverhältnis 5 : 3 wie die Tafel in make_boards.py).

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_model_textures as mt  # noqa: E402

TOP: int = 150              # erste Bildzeile des Ausschnitts (darüber: Himmel und Gipfel)
HEIGHT: int = 614

picture = mt.load(mt.IMAGES / "2d" / "valley_map_2d.png")[TOP:TOP + HEIGHT, :, :3]
mt.save("valley_map", mt.resize(picture, 1024, 612))
