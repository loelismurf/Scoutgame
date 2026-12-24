# Holzschilder mit gemalter Schrift (Auftrag 14, Bilder documentation/grafik/bilder/2d/sign_*_2d.png):
# vier Wandschilder (Rückseite bei y = 0, Mitte im Ursprung) und das Bahnhofschild auf zwei Pfosten.
# Textur und Umrisse macht tools/textures/build_2d_art.py.
#
# Ausführen: python tools/blender/build_models.py make_signs --import

import json
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import building_shapes as bs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import prop_shapes as pp  # noqa: E402
from house_shapes import WARM  # noqa: E402
from mathutils import Vector  # noqa: E402
from prop_shapes import NONE  # noqa: E402

THICK: float = 0.05                     # Stärke der Schilder (Meter)
ROW: float = 320 / 1024                 # Höhe eines Schilds im Atlas, Anteil der Breite
OUTLINES: dict = json.loads((Path(__file__).parent / "sign_outlines.json").read_text(encoding="utf-8"))
## Name im Atlas → Modellname und Breite in Metern
WALL_SIGNS: dict[str, tuple[str, float]] = {
    "falkennest": ("sign_falkennest", 2.1), "baeckerei": ("sign_baeckerei", 1.7),
    "laden": ("sign_laden", 1.5), "zur_linde": ("sign_zur_linde", 2.3)}
STATION: tuple[str, float] = ("bahnhof_lindwil", 2.4)
STATION_HEIGHT: float = 2.05            # Mitte des Bahnhofschilds über dem Perron


def board(part: ms.Part, name: str, width: float, middle: Vector, facing: int = 1) -> float:
    """Brett mit dem Umriss des Bilds, Bild nach vorne (+Y) oder mit facing −1 nach hinten. Ergibt die Höhe in Metern."""
    outline = OUTLINES[name]
    low, high = min(o[1] for o in outline), max(o[2] for o in outline)
    row = list(OUTLINES).index(name)
    count = len(OUTLINES)

    def corner(x: float, down: float, y: float) -> Vector:      # von vorne gesehen läuft das Bild nach −X
        return middle + Vector((facing * (0.5 - x) * width, facing * y, ((low + high) / 2 - down) * width))

    def uv(x: float, down: float) -> tuple[float, float]:
        return x, 1 - (row + down / ROW) / count

    edge_color = (0.62, 0.44, 0.28)
    for (x0, top0, end0), (x1, top1, end1) in zip(outline, outline[1:]):
        part.face([corner(x0, end0, THICK), corner(x1, end1, THICK), corner(x1, top1, THICK), corner(x0, top0, THICK)],
                  [uv(x0, end0), uv(x1, end1), uv(x1, top1), uv(x0, top0)], "signs")
        for a, b in (((x0, top0), (x1, top1)), ((x1, end1), (x0, end0))):
            part.face([corner(*a, THICK), corner(*b, THICK), corner(*b, 0), corner(*a, 0)],
                      [uv(a[0], 0.15), uv(b[0], 0.15), uv(b[0], 0.17), uv(a[0], 0.17)], "signs", edge_color)
        part.face([corner(x1, end1, 0), corner(x0, end0, 0), corner(x0, top0, 0), corner(x1, top1, 0)],
                  [uv(x1, 0.03), uv(x0, 0.03), uv(x0, 0.05), uv(x1, 0.05)], "signs", edge_color)
    for (x, top, end), turn in ((outline[0], 1), (outline[-1], -1)):
        points = [corner(x, end, THICK), corner(x, top, THICK), corner(x, top, 0), corner(x, end, 0)]
        part.face(points[::turn], [uv(0.5, 0.03), uv(0.5, 0.05), uv(0.52, 0.05), uv(0.52, 0.03)][::turn], "signs", edge_color)
    return (high - low) * width


def wall_sign(name: str) -> None:
    model, width = WALL_SIGNS[name]
    stage = bs.Stage(model)
    board(stage.part, name, width, Vector((0, 0, 0)))
    pp.finish(stage)


def station_sign() -> None:
    rng = random.Random(214)
    stage = bs.Stage("sign_bahnhof_lindwil")
    name, width = STATION
    for facing in (1, -1):                      # von beiden Seiten lesbar
        tall = board(stage.part, name, width, Vector((0, facing * 0.05, STATION_HEIGHT)), facing)
    for x in (-width * 0.36, width * 0.36):
        hs.wood_beam(stage.part, NONE, (x, 0, 0), (x, 0, STATION_HEIGHT + tall * 0.42), (0.11, 0.10), WARM, rng, Vector((0, 1, 0)), 0.012, 3)
        stage.box((x - 0.08, -0.1, 0), (x + 0.08, 0.1, STATION_HEIGHT + tall / 2))
    pp.finish(stage)


for sign in WALL_SIGNS:
    mx.new_scene()
    wall_sign(sign)
mx.new_scene()
station_sign()
