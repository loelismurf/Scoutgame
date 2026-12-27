# Alp Sonnenegg (Auftrag 7d, Bilder documentation/grafik/bilder/orte/alp_*_concept.png): Wohnhaus, Stall, Käserei,
# Hofladen und Brunnentrog; dazu der Bootsverleih vom See, der gleich gebaut ist. Türseite = +Y.
#
# Ausführen: python tools/blender/build_models.py make_alp --import
# Nur einzelne bauen: Umgebungsvariable ALP=barn,trough

import math
import os
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import annex_shapes as ax  # noqa: E402
import building_shapes as bs  # noqa: E402
import camp_shapes as cs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from house_model import House  # noqa: E402
from house_shapes import HONEY, OUT, SIDEWAYS, UP, WARM, Opening, WindowStyle  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

RUBBLE: tuple[str, ms.Color] = ("rubble", (1.02, 0.98, 0.92))
LARGE_TILES: cs.Covering = cs.ROOF_TILES._replace(tile=2.80, tile_x=2.275, column=0.284375)
PLAIN: WindowStyle = WindowStyle()
SHUTTERS: WindowStyle = WindowStyle(shutters=WARM)


def niche(house: House, o: Opening, depth: float, floor: float, light: float = 0.45) -> None:
    """Offener Raum hinter einer Öffnung der Vorderwand: Boden, Rückwand, Seiten, Decke. Meldet die Öffnung an."""
    house.gaps.append(("front", o))
    frame, part = house.frame("front"), house.part
    x0, x1, z0, z1, d0, d1 = o.left - 0.05, o.right + 0.05, floor, o.top + 0.05, 0.05, depth
    for corners in ([(x0, d1, z0), (x1, d1, z0), (x1, d1, z1), (x0, d1, z1)], [(x0, d0, z0), (x0, d1, z0), (x0, d1, z1), (x0, d0, z1)],
                    [(x1, d1, z0), (x1, d0, z0), (x1, d0, z1), (x1, d1, z1)], [(x0, d0, z0), (x1, d0, z0), (x1, d1, z0), (x0, d1, z0)],
                    [(x0, d1, z1), (x1, d1, z1), (x1, d0, z1), (x0, d0, z1)]):
        part.face([frame @ Vector(p) for p in corners], [((p[0] + p[1]) / 1.2, p[2] / 1.5) for p in corners], "planks", (light, light * 0.82, light * 0.64))


def double_door(house: House, side: str, x: float, width: float, height: float, z: float) -> None:
    house.door(side, x, width, height, z, leaves=2)


def milk_can(part: ms.Part, at: Vector) -> None:
    hs.turned(part, at, [(0.15, 0.0), (0.16, 0.02), (0.16, 0.38), (0.09, 0.48), (0.09, 0.55), (0.12, 0.57)], "stahl", 10)
    hs.turned(part, at + UP * 0.57, [(0.12, 0.0), (0.11, 0.05), (0.03, 0.06)], "stahl", 10)


def farmhouse() -> None:
    """Wohnhaus: Bruchstein unten, stehende Bretter oben, Laube über die ganze Front, Holzlager an der Seite."""
    house = House("alp_farmhouse", 100, (5.2, 4.4), 5.1, 8.2, covering=LARGE_TILES, overhang=(0.9, 0.9))
    part, rng, floor, front = house.part, house.rng, 2.7, house.frame("front")
    house.door("front", -0.4, 1.3, 2.15, z=0.15)
    for x in (-3.4, 2.4):
        house.window("front", x, 1.0, 1.05, 1.05, PLAIN)
    for x in (-1.9, 1.5):
        house.window("front", x, 3.35, 1.05, 1.15, SHUTTERS)
        house.window("back", x * 1.2, 3.35, 0.95, 1.0, PLAIN)
        house.window("back", x * 1.5, 1.0, 0.95, 0.95, PLAIN)
    house.window("front", 0.0, 6.0, 0.85, 0.80, PLAIN)
    house.window("back", 0.0, 6.0, 0.85, 0.80, PLAIN)
    for side in ("left", "right"):
        house.window(side, 1.6, 3.35, 0.95, 1.05, SHUTTERS)
    house.window("right", 1.6, 1.0, 0.95, 0.95, PLAIN)
    house.wall(0.0, floor, RUBBLE, moss=1.0)
    house.wall(floor, house.eave, HONEY, upright=True)
    house.fill_holes(RUBBLE)
    house.belt(floor, WARM, 0.26)
    house.posts(floor, house.eave, WARM)
    house.roof(WARM, gutters=False)
    house.chimney(2.6, -1.4, 0.35, 0.8)
    ax.balcony(part, house, front, (-4.9, 4.9), floor + 0.15, 1.2, rng, WARM, 3, flat=False)
    left = house.frame("left")
    ax.lean_to(part, house, left, (-3.6, 0.6), 1.5, (1.8, 2.45), rng, solid=True)
    ax.firewood(part, left, (-3.35, 0.35), (0.12, 1.55), 1.32, rng)
    ax.bench(part, house, front @ Matrix.Translation((2.4, -0.05, 0)), 1.9, rng)
    for x in (-1.75, -2.15, -2.55):
        milk_can(part, front @ Vector((x, -0.35, 0.0)))
    ax.barrel(part, front @ Vector((4.5, -0.45, 0)), 0.30, 0.62, rng)
    house.export()


def barn() -> None:
    """Stall mit Heuboden: grosses Tor, offene Heuluke, Schlitze in der Rückwand."""
    house = House("alp_barn", 101, (5.0, 5.6), 3.5, 7.0, covering=LARGE_TILES, overhang=(0.9, 0.8))
    part, rng, front = house.part, house.rng, house.frame("front")
    double_door(house, "front", 0.0, 3.3, 2.75, 0.12)
    hatch = Opening(0.0, 4.15, 1.6, 1.15)
    niche(house, hatch, 1.6, 4.2, 0.32)
    for x, z in ((-1.3, 3.6), (0.0, 4.4), (1.3, 3.6)):
        house.gaps.append(("back", Opening(x, z, 0.20, 0.95)))
    base = 1.05
    house.wall(0.0, base, RUBBLE, moss=1.0)
    house.wall(base, house.eave, HONEY, upright=True, out=-0.06)
    house.fill_holes()
    for side in ("front", "back"):
        hs.timbers(part, house.frame(side), [(-5.0, 3.42, 5.0, 3.42)], WARM, rng, 0.24, 0.16)
    house.posts(base, house.eave, WARM, 0.24)
    for x in (-1.95, 1.95):
        hs.timbers(part, front, [(x, 0.0, x, 3.4)], WARM, rng, 0.22, 0.16)
        hs.timbers(part, front, [(x, 2.5, x + math.copysign(0.85, x), 3.35)], WARM, rng, 0.14, 0.12)
    ms.slab(part, (4.2, 0.95, 0.12), front @ Matrix.Translation((0, -0.42, 0.06)), rng, 0.02, moss=0.6, color=hs.STONE, jitter=0.02)
    for side in (-1, 1):                        # Luke: Rahmen, offene Läden
        hs.wood_beam(part, front, (hatch.x + side * 0.87, -0.02, hatch.z - 0.1), (hatch.x + side * 0.87, -0.02, hatch.top + 0.1), (0.14, 0.12), WARM, rng)
        hs.shutter(part, front @ Matrix.Translation((side * 1.42, -0.06, hatch.z + hatch.height / 2)), (0.86, hatch.height + 0.05), -side, WARM, rng)
    for z in (hatch.z - 0.05, hatch.top + 0.07):
        hs.wood_beam(part, front, (-1.05, -0.05, z), (1.05, -0.05, z), (0.14, 0.18), WARM, rng)
    for k in range(9):                          # Heu quillt aus der Luke
        spot = front @ Vector((rng.uniform(-0.6, 0.6), rng.uniform(0.15, 0.9), 4.22 + 0.08 * (k % 3)))
        hs.ball(part, spot, (0.75, 0.6, 0.55), "stroh", 7, 4)
        ps.crossed(part, [rng.choice(("dry_a", "dry_b"))], 2, 0.6, 0.1, 0.1, rng.random() * 3, at=spot + UP * 0.05)
    house.roof(WARM, gutters=False)
    house.export()


def cheese_wheel(part: ms.Part, at: Vector, radius: float = 0.17, tall: float = 0.10) -> None:
    hs.turned(part, at, [(radius * 0.94, 0.0), (radius, tall * 0.2), (radius, tall * 0.8), (radius * 0.94, tall)], "stroh", 14)


def dairy() -> None:
    """Käserei aus Bruchstein; durch die halb offene Tür sieht man das Kupferkessi und Käse auf dem Tablar."""
    house = House("alp_dairy", 102, (3.2, 3.2), 2.5, 4.3, overhang=(0.75, 0.6))
    part, rng, front = house.part, house.rng, house.frame("front")
    door = Opening(0.0, 0.12, 1.75, 2.05)
    niche(house, door, 2.3, 0.12, 0.62)
    for side in ("front", "left", "right"):
        for x in ((-2.2, 2.2) if side == "front" else (0.6,)):
            house.window(side, x, 1.05, 0.75, 0.75, WindowStyle(trim=None, stone=True))
    house.wall(0.0, house.eave, RUBBLE, moss=1.0)
    for side in ("front", "back"):
        frame = house.frame(side) @ Matrix.Translation((0, -0.03, 0))
        hs.board_wall(part, frame, (-3.2, 3.2), (house.eave + 0.12, house.eave + 0.13), HONEY, rng, (), lambda x: max(house.roof_line(x), house.eave + 0.13), True)
        hs.timbers(part, house.frame(side), [(-3.3, 2.5, 3.3, 2.5)], WARM, rng, 0.26, 0.20)
    house.fill_holes()
    hs._stone_surround(part, front, door, 0.0, rng)
    leaf = Opening(-0.44, 0.12, 0.86, 2.02)
    hs.door(part, front, leaf, rng, WARM, surround="")
    kettle = front @ Vector((0.42, 1.05, 0.62))
    hs.turned(part, kettle, [(0.10, 0.0), (0.30, 0.06), (0.43, 0.24), (0.45, 0.46), (0.41, 0.58), (0.44, 0.62), (0.39, 0.62), (0.37, 0.50), (0.02, 0.48)], "kupfer", 18)
    for side in (-1, 1):
        hs.pipe(part, [kettle + Vector((side * 0.41, 0, 0.6)), kettle + Vector((side * 0.28, 0, 1.0)), kettle + UP * 1.2], 0.018, "eisen", 5)
    hs.pipe(part, [kettle + UP * 1.2, kettle + UP * 1.6], 0.018, "eisen", 5)
    for k in range(4):
        cs.log(part, kettle + Vector((-0.35, 0.1 - 0.07 * k, -0.42 + 0.05 * (k % 2))), kettle + Vector((0.35, -0.1 + 0.07 * k, -0.40)), 0.05, rng, 6)
    for level in (1.15, 1.65):
        hs.box(part, (1.75, 0.34, 0.05), front @ Matrix.Translation((0, 2.08, level)), WARM, rng)
        for k in range(4):
            cheese_wheel(part, front @ Vector((-0.6 + 0.4 * k, 2.06, level + 0.025)))
    ms.slab(part, (2.3, 0.75, 0.12), front @ Matrix.Translation((0, -0.30, 0.06)), rng, 0.02, moss=0.5, color=hs.STONE, jitter=0.02)
    milk_can(part, front @ Vector((1.65, -0.35, 0)))
    milk_can(part, front @ Vector((2.05, -0.40, 0)))
    house.roof(WARM, gutters=False)
    house.chimney(1.5, -1.0, 0.35, 0.75)
    house.export()


def counter_hut(name: str, seed: int, half: tuple[float, float], eave: float, ridge: float, base: float, opening: Opening) -> House:
    """Häuschen aus Brettern auf Steinsockel mit offener Theke vorne (Hofladen, Bootsverleih)."""
    house = House(name, seed, half, eave, ridge, overhang=(0.45, 0.45))
    niche(house, opening, 0.9, opening.z, 0.55)
    house.wall(0.0, base, RUBBLE, moss=1.0)
    house.wall(base, eave, HONEY, upright=True, out=-0.05)
    house.posts(base, eave, WARM, 0.20)
    part, rng, front = house.part, house.rng, house.frame("front")
    house.belt(base + 0.02, WARM, 0.16)
    hs.wood_beam(part, front, (opening.left - 0.18, -0.20, opening.z), (opening.right + 0.18, -0.20, opening.z), (0.50, 0.07), WARM, rng, UP)
    for x in (opening.left + 0.12, opening.right - 0.12):
        hs.wood_beam(part, front, (x, 0.0, opening.z - 0.5), (x, -0.36, opening.z - 0.05), (0.11, 0.11), WARM, rng, SIDEWAYS)
    for x in (opening.left - 0.07, opening.right + 0.07):
        hs.timbers(part, front, [(x, base, x, eave)], WARM, rng, 0.15, 0.12)
    hs.box(part, (opening.width, 0.30, 0.04), front @ Matrix.Translation((opening.x, 0.72, opening.z + 0.62)), WARM, rng)
    hs.solid_box(house, front, (opening.left - 0.2, 0, opening.z - 0.1), (opening.right + 0.2, -0.45, opening.z + 0.04))
    return house


def farm_shop() -> None:
    """Hofladen zur Selbstbedienung: Theke mit Äpfeln und Käse unter der grün-weissen Markise."""
    opening = Opening(0.0, 1.05, 2.1, 1.15)
    house = counter_hut("alp_farm_shop", 103, (1.6, 1.35), 2.45, 3.65, 0.62, opening)
    part, rng, front = house.part, house.rng, house.frame("front")
    house.door("back", 0.0, 0.95, 1.95, 0.1)
    house.fill_holes()
    ax.awning(part, front, (-1.25, 1.25), 2.42, 0.95, 0.42, (ax.AWNING_GREEN, ax.CREAM), rng)
    ax.crate_of(part, house, front @ Matrix.Translation((-0.55, -0.12, 1.09)), (0.72, 0.42, 0.22), "apples", rng)
    for at in ((0.28, -0.16, 1.09), (0.66, -0.08, 1.09), (0.66, -0.08, 1.20), (0.30, -0.14, 1.20), (-0.4, 0.72, 1.70), (0.1, 0.72, 1.70), (0.6, 0.72, 1.70)):
        cheese_wheel(part, front @ Vector(at), 0.18, 0.11)
    house.roof(WARM, rafters=0.6, gutters=False)
    house.export()


def boat_rental() -> None:
    """Bootsverleih am See: Theke mit hochgeklapptem Laden, Paddel an der Wand, Bootstor auf der Seite."""
    opening = Opening(-1.0, 1.05, 1.5, 1.05)
    house = counter_hut("boat_rental", 104, (2.4, 2.1), 2.45, 3.75, 0.5, opening)
    part, rng, front = house.part, house.rng, house.frame("front")
    house.door("left", 0.1, 2.3, 1.95, 0.1, leaves=2)
    house.fill_holes()
    for k in range(6):                          # Klappladen
        t0, t1 = k / 6, (k + 1) / 6
        a, b = Vector((opening.x, -0.05 - 0.85 * t0, 2.30 - 0.32 * t0)), Vector((opening.x, -0.05 - 0.85 * t1, 2.30 - 0.32 * t1))
        hs.wood_beam(part, front, (opening.left - 0.15, (a.y + b.y) / 2, (a.z + b.z) / 2), (opening.right + 0.15, (a.y + b.y) / 2, (a.z + b.z) / 2), (0.15, 0.04), WARM, rng, Vector((0, -0.35, 0.94)))
    for x in (opening.left, opening.right):
        hs.wood_beam(part, front, (x, -0.02, 1.45), (x, -0.72, 1.98), (0.07, 0.07), WARM, rng, SIDEWAYS)
    for k, x in enumerate((0.72, 1.12)):        # Paddel
        hs.pipe(part, [front @ Vector((x, -0.10, 0.95)), front @ Vector((x, -0.10, 2.15))], 0.024, "holz_hell", 6)
        for z0, z1, w0, w1 in ((0.45, 0.60, 0.05, 0.10), (0.60, 0.90, 0.10, 0.08), (0.90, 1.0, 0.08, 0.03)):
            points = [(x - w0, z0), (x + w0, z0), (x + w1, z1), (x - w1, z1)]
            part.face([front @ Vector((a, -0.115, b)) for a, b in points], [mx.swatch_uv("holz_hell")] * 4, mx.PALETTE_MATERIAL_NAME)
        hs.box(part, (0.12, 0.035, 0.05), front @ Matrix.Translation((x, -0.10, 2.16)), WARM, rng)
    hs.wood_beam(part, front, (0.52, -0.12, 1.55), (1.32, -0.12, 1.55), (0.12, 0.06), WARM, rng)
    for x, z in ((-1.35, 1.09), (-0.7, 1.72), (-1.25, 1.72)):
        hs.box(part, (0.42, 0.28, 0.24), front @ Matrix.Translation((x, 0.35 if z < 1.5 else 0.72, z + 0.12)), HONEY, rng)
    lamp = front @ Matrix.Translation((-0.62, -0.08, 1.55))
    ax.lamp(part, lamp, rng)
    ms.slab(part, (1.6, 0.6, 0.12), front @ Matrix.Translation((-1.0, -0.42, 0.06)), rng, 0.02, moss=0.5, color=hs.STONE, jitter=0.02)
    house.roof(WARM, rafters=0.7, gutters=False)
    house.export()


def trough() -> None:
    """Brunnentrog aus einem ausgehöhlten Stamm (entlang X) auf zwei Steinen, mit Holzrinne am Pfosten."""
    rng = random.Random(105)
    stage = bs.Stage("alp_trough")
    part, half, radius, middle = stage.part, 1.55, 0.44, 0.62
    lip, inner = 0.22, 0.29
    count = 14
    start = math.asin(lip / radius)
    outer = [(math.cos(t) * radius, middle + math.sin(t) * radius) for t in [start - (math.pi + 2 * start) * k / count for k in range(count + 1)]]    # vom rechten Rand unten herum
    tone = (0.95, 0.84, 0.70)

    def strip(profile: list[tuple[float, float]], x0: float, x1: float, material: str, color: ms.Color) -> None:
        length = 0.0
        for (y0, z0), (y1, z1) in zip(profile, profile[1:]):
            step = math.hypot(y1 - y0, z1 - z0)
            points = [Vector((x0, y0, z0)), Vector((x1, y0, z0)), Vector((x1, y1, z1)), Vector((x0, y1, z1))]
            part.face(points, [(length / 1.2, x0 / 1.5), (length / 1.2, x1 / 1.5), ((length + step) / 1.2, x1 / 1.5), ((length + step) / 1.2, x0 / 1.5)], material, color)
            length += step

    strip(outer, -half, half, "wood_dead", (1.0, 0.86, 0.68))
    top = middle + lip
    strip([(-math.cos(start) * radius, top), (-inner, top)], -half, half, "planks", tone)
    strip([(inner, top), (math.cos(start) * radius, top)], -half, half, "planks", tone)
    cut = half - 0.22
    for x0, x1 in ((-half, -cut), (cut, half)):
        strip([(-inner, top), (inner, top)], x0, x1, "planks", tone)
    for side in (-1, 1):
        points = [Vector((-cut, side * inner, top - 0.3)), Vector((cut, side * inner, top - 0.3)), Vector((cut, side * inner, top)), Vector((-cut, side * inner, top))]
        part.face(points if side > 0 else points[::-1], [(p.z, p.x / 1.5) for p in points], "planks", tuple(c * 0.6 for c in tone))
        points = [Vector((side * cut, -inner, top - 0.3)), Vector((side * cut, inner, top - 0.3)), Vector((side * cut, inner, top)), Vector((side * cut, -inner, top))]
        part.face(points[::-1] if side > 0 else points, [(p.z, p.y) for p in points], "planks", tuple(c * 0.6 for c in tone))
        disc = [Vector((side * half, y, z)) for y, z in outer]
        part.face(disc[::-1] if side > 0 else disc, [(0.5 + p.y / radius / 2.1, 0.5 + (p.z - middle) / radius / 2.1) for p in disc], "wood_end")
        ms.slab(part, (0.62, 0.78, 0.40), Matrix.Translation((side * 1.02, 0, 0.12)), rng, 0.05, moss=0.8, color=hs.STONE, jitter=0.05)
    water = [Vector((-cut, -inner, top - 0.07)), Vector((cut, -inner, top - 0.07)), Vector((cut, inner, top - 0.07)), Vector((-cut, inner, top - 0.07))]
    part.face(water, [(p.x - (half - 0.57), p.y) for p in water], "water_basin")     # Abstand vom Strahl
    hs.wood_beam(part, Matrix(), (half + 0.22, 0, -0.05), (half + 0.22, 0, 1.50), (0.24, 0.24), WARM, rng, OUT, 0.045)
    spout = [Vector((half + 0.28, 0, 1.22)), Vector((half - 0.42, 0, 1.16))]
    hs.wood_beam(part, Matrix(), spout[0], spout[1], (0.15, 0.05), WARM, rng, UP)
    for side in (-1, 1):
        hs.wood_beam(part, Matrix(), spout[0] + Vector((0, side * 0.07, 0.05)), spout[1] + Vector((0, side * 0.07, 0.05)), (0.09, 0.03), WARM, rng, SIDEWAYS)
        cs.bolt(part, (half + 0.22, side * 0.12, 1.05), (0, side, 0), 0.028)
    fall = [Vector((half - 0.42 - 0.03 * k, 0, 1.18 - (0.03 * k * k))) for k in range(5)] + [Vector((half - 0.57, 0, top - 0.08))]
    ms.tube(part, fall, [0.026] * 5 + [0.036], 10, "water_basin")
    stage.box((-half, -radius, 0.15), (half, radius, top))
    stage.box((half + 0.1, -0.12, 0), (half + 0.34, 0.12, 1.5))
    stage.build()
    mx.export_model("alp_trough", "places")


MODELS = {"farmhouse": farmhouse, "barn": barn, "dairy": dairy, "farm_shop": farm_shop, "boat_rental": boat_rental, "trough": trough}
wanted = [name for name in os.environ.get("ALP", "").split(",") if name]
for name, build in MODELS.items():
    if not wanted or name in wanted:
        mx.new_scene()
        build()
