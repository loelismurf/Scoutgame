# Alte Buche und Baumhaus-Baum mit Laub aus Scans (Profil Ultra, E-100).
#
# Stamm, Kerbe, Wurzeln und Äste kommen unverändert aus dem gemalten Modell (tools/blender/vegetation/make_<Name>.py): Daran hängen
# Kollision, Häuschen und ein Hinweis der Geschichte. Nur die Krone wird ersetzt: gescannte Zweige statt gemalter Blattkarten.
#
# Ausführen: blender --background --factory-startup --python tools/blender/scans/make_scan_veterans.py -- tree_beech_old

import math
import random
import runpy
import sys
from pathlib import Path

TOOLS: Path = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS / "lib"))
sys.path.insert(0, str(TOOLS / "scans"))
import grown_wood  # noqa: E402
import impostor  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from mathutils import Vector  # noqa: E402

CELLS: tuple[str, str] = ("oval_a", "oval_b")
LEAVES: dict[str, str] = {"tree_beech_old": "scan_beech", "tree_treehouse": "scan_maple"}   # Material des Laubs
CARDS_PER_AREA: float = 2.5     # Zweige pro Kartenfläche der Kronenoberfläche


def scanned_crown(part: ms.Part, _cell: str, blobs: list[ps.Blob], card: float, middle: Vector, rng: random.Random, **_painted) -> None:
    """Füllt dieselben Laubballen wie plant_shapes.crown, aber locker mit gescannten Zweigen, auch im Innern."""
    top = max(blob.center[2] + blob.size[2] for blob in blobs)
    low = min(blob.center[2] - blob.size[2] for blob in blobs)
    for blob in blobs:
        center, size = Vector(blob.center), Vector(blob.size)
        surface = 4 * math.pi * ((size.x * size.y + size.x * size.z + size.y * size.z) / 3)
        count = round(surface / (card * card) * CARDS_PER_AREA)
        for i in range(count):
            z = 1 - 2 * (i + 0.5) / count
            out = (ps.around(i * 2.39996 + rng.uniform(-0.3, 0.3)) * math.sqrt(1 - z * z) + ps.UP * z).normalized()
            depth = rng.uniform(0.45, 1.08)
            place = center + Vector((out.x * size.x, out.y * size.y, out.z * size.z)) * depth
            facing = (out * 0.7 + Vector((rng.gauss(0, 0.6), rng.gauss(0, 0.6), rng.gauss(0.25, 0.4)))).normalized()
            up = (ps.UP * 0.8 + out * 0.6 + Vector((rng.gauss(0, 0.35), rng.gauss(0, 0.35), 0))).normalized()
            across = up.cross(facing).normalized()
            size_here = card * rng.uniform(0.7, 1.1)
            light = (0.42 + 0.34 * depth + 0.30 * (place.z - low) / (top - low)) * rng.uniform(0.9, 1.08)
            normal = ((place - middle).normalized() * 0.65 + ps.UP * 0.45 + facing * 0.15).normalized()
            ms.leaf_card(part, rng.choice(CELLS), [place - up * size_here / 2, place + up * size_here / 2], across, size_here,
                         lambda _point, n=normal: n, sway=(0.3, 0.45), shade=(light * 0.9, light * 1.05), fold=size_here * 0.12)
    part.materials = [LEAVES[NAME] if m == "scan_leaf" else m for m in part.materials]


NAME: str = sys.argv[-1]
paint_far, export = impostor.add_round_far_stage, mx.export_model
ps.crown = scanned_crown
grown_wood.install()
impostor.add_far_stage = lambda near, name, **sizes: paint_far(near, f"scan_{name}", bark_shade=0.35, **sizes)
mx.export_model = lambda name, _area: export(f"scan_{name}", "scans", lods=False)
runpy.run_path(str(TOOLS / "vegetation" / f"make_{NAME}.py"))
