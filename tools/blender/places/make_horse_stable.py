# Pferdestall für jedes Dorf: Holzbau mit vier offenen Boxen, halben Boxentüren, Heuluke und Vordach. Türseite = +Y.
# Die Boxen sind leer; die Pferde stellt das Spiel hinein (scripts/horses/horse_stable.gd, BOXES).
#
# Ausführen: python tools/blender/build_models.py make_horse_stable --import

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import annex_shapes as ax  # noqa: E402
import camp_shapes as cs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from house_model import House  # noqa: E402
from house_shapes import HONEY, UP, WARM, Opening, WindowStyle  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

RUBBLE: tuple[str, ms.Color] = ("rubble", (1.02, 0.98, 0.92))
LARGE_TILES: cs.Covering = cs.ROOF_TILES._replace(tile=2.80, tile_x=2.275, column=0.284375)
BOXES: tuple[float, ...] = (-3.6, -1.2, 1.2, 3.6)
BOX_WIDTH, BOX_TOP, DOOR_HEIGHT, DEPTH = 1.75, 2.55, 1.18, 4.6


def horse_box(house: House, x: float) -> None:
    """Offene Box: Bretterwände innen, Stroh am Boden, davor die untere Hälfte der Tür; die obere steht offen."""
    part, rng, frame = house.part, house.rng, house.frame("front")
    o = Opening(x, 0.0, BOX_WIDTH, BOX_TOP)
    house.gaps.append(("front", o))
    x0, x1, z1, d0, d1 = o.left - 0.18, o.right + 0.18, BOX_TOP + 0.1, 0.04, DEPTH
    walls = ([(x0, d1, 0), (x1, d1, 0), (x1, d1, z1), (x0, d1, z1)], [(x0, d0, 0), (x0, d1, 0), (x0, d1, z1), (x0, d0, z1)],
             [(x1, d1, 0), (x1, d0, 0), (x1, d0, z1), (x1, d1, z1)], [(x0, d1, z1), (x1, d1, z1), (x1, d0, z1), (x0, d0, z1)])
    for corners in walls:
        part.face([frame @ Vector(p) for p in corners], [((p[0] + p[1]) / 1.2, p[2] / 1.5) for p in corners], "planks", (0.62, 0.50, 0.38))
    floor = [(x0, d0, 0.05), (x1, d0, 0.05), (x1, d1, 0.05), (x0, d1, 0.05)]
    part.face([frame @ Vector(p) for p in floor], [(p[0] / 1.5, p[1] / 1.5) for p in floor], "straw", (0.85, 0.78, 0.62))
    count = 7                                   # untere Türhälfte aus stehenden Brettern
    wide = BOX_WIDTH / count
    for i in range(count):
        hs.box(part, (wide - 0.012, 0.05, DOOR_HEIGHT - 0.08), frame @ Matrix.Translation((o.left + (i + 0.5) * wide, -0.02, DOOR_HEIGHT / 2 + 0.04)), WARM, rng)
    for z in (0.22, DOOR_HEIGHT - 0.10):
        hs.wood_beam(part, frame, (o.left, -0.065, z), (o.right, -0.065, z), (0.12, 0.05), WARM, rng)
    hs.wood_beam(part, frame, (o.left + 0.06, -0.06, 0.28), (o.right - 0.06, -0.06, DOOR_HEIGHT - 0.16), (0.11, 0.04), WARM, rng)
    hs.wood_beam(part, frame, (o.left, -0.03, DOOR_HEIGHT + 0.02), (o.right, -0.03, DOOR_HEIGHT + 0.02), (0.12, 0.06), WARM, rng, UP)
    hs.pipe(part, [frame @ Vector((o.right - 0.22, -0.10, DOOR_HEIGHT - 0.1)), frame @ Vector((o.right + 0.12, -0.10, DOOR_HEIGHT - 0.1))], 0.014, "eisen", 6)
    # Obere Türhälfte, ganz aufgeklappt an der Wand neben der Box
    hs.shutter(part, frame @ Matrix.Translation((o.left - 0.31, -0.07, (DOOR_HEIGHT + BOX_TOP) / 2 + 0.02)), (0.56, BOX_TOP - DOOR_HEIGHT - 0.06), 1, WARM, rng)
    for side in (-1, 1):
        hs.wood_beam(part, frame, (x + side * (BOX_WIDTH / 2 + 0.06), -0.03, 0.0), (x + side * (BOX_WIDTH / 2 + 0.06), -0.03, BOX_TOP + 0.1), (0.13, 0.13), WARM, rng)
    hs.wood_beam(part, frame, (o.left - 0.18, -0.04, BOX_TOP + 0.09), (o.right + 0.18, -0.04, BOX_TOP + 0.09), (0.18, 0.15), WARM, rng)


def horse_stable() -> None:
    house = House("horse_stable", 210, (5.1, 2.6), 3.2, 5.2, across=True, covering=LARGE_TILES, overhang=(1.15, 0.6))
    part, rng = house.part, house.rng
    for x in BOXES:
        horse_box(house, x)
    house.door("right", 0.9, 1.05, 2.1, z=0.10)
    house.window("right", -1.1, 1.25, 0.9, 0.8, WindowStyle())
    house.window("left", 0.0, 1.25, 1.1, 0.8, WindowStyle())
    hatch = Opening(0.0, 3.05, 1.1, 1.0)
    house.gaps.append(("left", hatch))
    side = house.frame("left")
    part.face([side @ Vector((x, 0.35, z)) for x, z in ((-0.6, 3.0), (0.6, 3.0), (0.6, 4.1), (-0.6, 4.1))], [(0, 0), (1, 0), (1, 1), (0, 1)], "planks", (0.25, 0.2, 0.15))
    for k in range(6):                          # Heu schaut aus der Luke
        spot = side @ Vector((rng.uniform(-0.4, 0.4), rng.uniform(0.02, 0.3), 3.16 + 0.07 * (k % 3)))
        hs.ball(part, spot, (0.6, 0.5, 0.45), "stroh", 7, 4)
        ps.crossed(part, [rng.choice(("dry_a", "dry_b"))], 2, 0.5, 0.1, 0.1, rng.random() * 3, at=spot + UP * 0.05)
    base = 0.55
    for where in ("back", "left", "right"):
        house.wall(0.0, base, RUBBLE, (where,), moss=1.0)
        house.wall(base, house.eave, HONEY, (where,), upright=True)
    house.wall(0.0, house.eave, HONEY, ("front",), upright=True)
    house.fill_holes()
    house.posts(0.0, house.eave, WARM, 0.22)
    for where in ("left", "right"):
        hs.timbers(part, house.frame(where), [(-2.6, 3.02, 2.6, 3.02)], WARM, rng, 0.2, 0.14)
    house.roof(WARM)
    front = house.frame("front")
    for x in (-4.85, 0.0, 4.85):                # Streben tragen das Vordach
        hs.wood_beam(part, front, (x, -0.02, 2.05), (x, -0.95, 2.86), (0.12, 0.12), WARM, rng)
    ax.barrel(part, front @ Vector((4.86, -0.42, 0)), 0.28, 0.6, rng)
    house.export()


mx.new_scene()
horse_stable()
