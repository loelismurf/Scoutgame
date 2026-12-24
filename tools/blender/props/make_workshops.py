# Handwerk (Auftrag 8, Bilder documentation/grafik/bilder/requisiten/): kleine Sägerei mit Schlitten und Bretterstapel,
# Holzbackofen und Teigtisch.
#
# Ausführen: python tools/blender/build_models.py make_workshops --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import building_shapes as bs  # noqa: E402
import camp_shapes as cs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import prop_shapes as pp  # noqa: E402
from house_shapes import HONEY, SIDEWAYS, UP, WARM  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from prop_shapes import NONE, at  # noqa: E402

AHEAD: Vector = Vector((0, 1, 0))
FRONT: Matrix = Matrix.Rotation(math.pi, 4, "Z")
TRIM: hs.Wood = hs.Wood("planks_painted", hs.paint(0.27, 0.36, 0.30))
FRESH: hs.Wood = hs.Wood("planks_fresh", (1.0, 0.94, 0.84))


def wheel(part: ms.Part, center: Vector, radius: float, rng: random.Random) -> None:
    """Schwungrad mit Holzspeichen, Achse entlang X."""
    turn = Matrix.Translation(center) @ Matrix.Rotation(math.pi / 2, 4, "Y")
    pp.lathe(part, turn, [(radius - 0.09, -0.05), (radius, -0.05), (radius, 0.05), (radius - 0.09, 0.05), (radius - 0.09, -0.05)], "planks", 18, 0.8, WARM.color)
    pp.lathe(part, turn, [(radius + 0.001, -0.03), (radius + 0.012, -0.028), (radius + 0.012, 0.028), (radius + 0.001, 0.03)], "@eisen", 18)
    pp.lathe(part, turn, [(0.0, -0.09), (0.09, -0.09), (0.09, 0.09), (0.0, 0.09)], "@eisen", 10)
    for k in range(8):
        a = k / 8 * math.tau
        out = Vector((0, math.cos(a), math.sin(a)))
        hs.wood_beam(part, NONE, center + out * 0.07, center + out * (radius - 0.06), (0.05, 0.045), WARM, rng, SIDEWAYS, 0.008, 1)


def sawmill() -> None:
    """Offene Sägerei: Dach auf vier Pfosten (3.4 × 4.4 m), Gattersäge, Schlitten mit Stamm auf Schienen nach vorne."""
    rng = random.Random(160)
    stage = bs.Stage("sawmill")
    part, hx, hy, eave = stage.part, 1.7, 2.1, 2.45
    for x in (-hx, hx):
        for y in (-hy, hy):
            for k, (dx, dy, z) in enumerate(((-0.12, 0.1, 0.10), (0.12, 0.11, 0.10), (-0.11, -0.12, 0.10), (0.12, -0.11, 0.10), (0, 0, 0.30))):
                size = (0.24, 0.24, 0.20) if k < 4 else (0.40, 0.40, 0.18)
                ms.slab(part, size, at(x + dx, y + dy, z), rng, 0.03, moss=0.5 if k < 4 else 0.1, color=hs.STONE, jitter=0.02)
            hs.wood_beam(part, NONE, (x, y, 0.38), (x, y, eave), (0.20, 0.20), WARM, rng, AHEAD, 0.022, 2)
            for a, b in (((x, y - math.copysign(0.05, y), 1.75), (x, y - math.copysign(0.70, y), eave - 0.02)), ((x - math.copysign(0.05, x), y, 1.75), (x - math.copysign(0.65, x), y, eave - 0.02))):
                hs.wood_beam(part, NONE, a, b, (0.12, 0.10), WARM, rng, SIDEWAYS if a[0] == b[0] else AHEAD, 0.014, 1)
            cs.bolt(part, (x + math.copysign(0.10, x), y, 1.85), (x, 0, 0), 0.025)
            stage.box((x - 0.22, y - 0.22, 0), (x + 0.22, y + 0.22, eave))
        hs.wood_beam(part, NONE, (x, -hy - 0.30, eave + 0.08), (x, hy + 0.30, eave + 0.08), (0.18, 0.18), WARM, rng, SIDEWAYS, 0.018, 3)
    rise = 1.45
    for y in (-hy, hy):
        hs.wood_beam(part, NONE, (-hx - 0.12, y, eave + 0.02), (hx + 0.12, y, eave + 0.02), (0.18, 0.18), WARM, rng, AHEAD, 0.018, 2)
        if y < 0:
            hs.wood_beam(part, NONE, (0, y, eave + 0.1), (0, y, eave + rise + 0.05), (0.14, 0.12), WARM, rng, AHEAD, 0.014, 1)
        for side in (-1, 1):
            hs.wood_beam(part, NONE, (side * (hx + 0.05), y, eave + 0.12), (0, y, eave + rise + 0.10), (0.14, 0.12), WARM, rng, AHEAD, 0.014, 2)
    # Giebel vorne mit Bergmotiv, hinten offen
    gable = at(0, hy + 0.02, eave + 0.12) @ FRONT
    pp.shape(part, gable, [(-1.66, 0), (1.66, 0), (0, 1.38)], 0.05, "planks", WARM.color, 1.2, lying=True)
    peak = hs.paint(0.86, 0.62, 0.22)
    for outline, material, color, lift in (([(-0.62, 0.10), (0.62, 0.10), (0.36, 0.42), (0.24, 0.32), (0.02, 0.68), (-0.20, 0.36), (-0.32, 0.46)], "plaster", peak, 0.030),
                                           ([(-0.10, 0.50), (0.02, 0.42), (0.10, 0.52), (0.02, 0.68)], "@papier", ms.WHITE, 0.034)):
        pp.shape(part, gable @ at(0, -lift, 0), outline, 0.004, material, color, 0.8, back=False)
    for x in (-0.72, 0.74):
        for z, w in ((0.10, 0.13), (0.22, 0.10), (0.33, 0.07)):
            pp.shape(part, gable @ at(x, -0.036, 0), [(-w, z), (w, z), (0, z + 0.18)], 0.004, "@nadeln", back=False)
    cover = ms.Part()                           # Dach: First entlang Y
    pp.small_roof(cover, (hy + 0.55, hx + 0.48), eave + 0.02, rise + 0.38, rng, TRIM)
    hs.merge(part, cover, Matrix.Rotation(math.pi / 2, 4, "Z"))
    for side in (-1, 1):
        stage.hulls.append([Vector((x, y, z)) for y in (-hy - 0.55, hy + 0.55) for x, z in ((0, eave + rise + 0.40), (side * (hx + 0.48), eave + 0.02), (side * (hx + 0.48), eave + 0.10), (0, eave + rise + 0.48))])
    # Gattersäge: Rahmen quer, Blatt senkrecht in der Mitte
    iron_wood = hs.Wood("planks_painted", hs.paint(0.25, 0.32, 0.33))
    for x in (-0.55, 0.55):
        hs.wood_beam(part, NONE, (x, 0, 0), (x, 0, 2.30), (0.18, 0.22), iron_wood, rng, AHEAD, 0.016, 2)
        hs.box(part, (0.05, 0.05, 1.7), at(x * 0.80, 0.0, 1.20), WARM, rng, "stahl")
    hs.wood_beam(part, NONE, (-0.75, 0, 2.28), (0.75, 0, 2.28), (0.20, 0.20), WARM, rng, AHEAD, 0.016, 1)
    for z in (0.35, 1.95):
        hs.wood_beam(part, NONE, (-0.46, 0, z), (0.46, 0, z), (0.12, 0.10), WARM, rng, AHEAD, 0.012, 1)
    teeth = [(-0.055, 0.40), (0.05, 0.40)] + [p for k in range(17) for p in ((0.05, 0.42 + k * 0.088), (0.075, 0.46 + k * 0.088))] + [(0.05, 1.92), (-0.055, 1.92)]
    pp.shape(part, Matrix.Rotation(math.pi / 2, 4, "Z"), teeth, 0.012, "@stahl")
    wheel(part, Vector((0.95, -0.45, 0.95)), 0.62, rng)
    hs.pipe(part, [Vector((0.45, -0.45, 0.95)), Vector((1.15, -0.45, 0.95))], 0.035, "eisen", 8)
    hs.wood_beam(part, NONE, (1.12, -0.45, 0), (1.12, -0.45, 1.12), (0.16, 0.12), WARM, rng, SIDEWAYS, 0.014, 1)
    pp.leather(part, [(0.80, -0.45 + 0.62, 0.95), (0.80, -0.05, 2.12)], 0.09, SIDEWAYS)
    # Schienen und Schlitten mit Stamm
    for x in (-0.32, 0.32):
        hs.wood_beam(part, NONE, (x, -1.7, 0.10), (x, 3.0, 0.10), (0.14, 0.16), WARM, rng, SIDEWAYS, 0.014, 3)
        hs.box(part, (0.03, 4.6, 0.025), at(x, 0.65, 0.192), WARM, rng, "eisen")
    for y in (-1.4, 0.4, 1.7, 2.9):
        hs.wood_beam(part, NONE, (-0.52, y, 0.05), (0.52, y, 0.05), (0.14, 0.10), WARM, rng, AHEAD, 0.012, 1)
    for x in (-0.24, 0.24):
        hs.wood_beam(part, NONE, (x, 0.15, 0.38), (x, 2.75, 0.38), (0.12, 0.12), WARM, rng, SIDEWAYS, 0.014, 2)
        for y in (0.6, 2.3):
            pp.lathe(part, at(x + math.copysign(0.09, x), y, 0.29) @ Matrix.Rotation(math.pi / 2, 4, "Y"), [(0.0, -0.03), (0.095, -0.03), (0.095, 0.03), (0.0, 0.03)], "@eisen", 12)
    for y in (0.45, 2.45):
        hs.wood_beam(part, NONE, (-0.42, y, 0.49), (0.42, y, 0.49), (0.14, 0.10), WARM, rng, AHEAD, 0.012, 1)
        for x in (-0.33, 0.33):
            hs.wood_beam(part, NONE, (x, y, 0.52), (x * 0.92, y, 0.80), (0.05, 0.05), WARM, rng, AHEAD, 0.006, 1)
    trunk = ms.Part()
    ms.tube(trunk, [Vector((0, y, 0.78)) for y in (0.10, 1.0, 2.0, 2.85)], [0.235, 0.24, 0.245, 0.25], 14, "bark_fir", tile=1.2, repeat=2, caps=("wood_end", "wood_end"), bumps=0.04, rng=rng)
    hs.merge(part, trunk, NONE)
    # Bretterstapel rechts (von vorne gesehen) und Sägemehl
    for layer in range(6):
        for k in range(4):
            if layer == 5 and k in (0, 3):
                continue
            hs.box(part, (0.20, 2.9 + rng.uniform(-0.15, 0.15), 0.055), at(-1.52 + 0.215 * k - 0.15, rng.uniform(-0.06, 0.06), 0.22 + layer * 0.115), FRESH, rng)
        for y in (-1.0, 0.0, 1.0):
            hs.box(part, (0.86, 0.06, 0.055), at(-1.345, y, 0.165 + layer * 0.115), WARM, rng)
    for y in (-1.0, 1.0):
        hs.box(part, (0.95, 0.14, 0.14), at(-1.345, y, 0.07), WARM, rng)
    for center, r, tall in ((Vector((0.0, -0.75, 0)), 0.75, 0.28), (Vector((0.35, 0.35, 0)), 0.45, 0.12)):
        dust = [[center + Vector((math.cos(k / 12 * math.tau) * r * s * rng.uniform(0.92, 1.08), math.sin(k / 12 * math.tau) * r * 0.8 * s * rng.uniform(0.92, 1.08), tall * h)) for k in range(12)]
                for s, h in ((1.0, 0.0), (0.72, 0.42), (0.36, 0.82), (0.05, 1.0))]
        pp.surface(part, dust, "plaster", 0.5, hs.paint(0.86, 0.70, 0.42), closed=True)
    stage.box((-0.70, -0.14, 0), (0.70, 0.14, 2.4))
    stage.box((-0.45, -1.7, 0), (0.45, 3.0, 0.20))
    stage.box((-0.42, 0.1, 0.2), (0.42, 2.85, 1.02))
    stage.box((0.80, -1.08, 0), (1.18, 0.18, 1.58))
    stage.box((-1.80, -1.5, 0), (-0.90, 1.5, 0.86))
    pp.finish(stage, "places")


def oven_bakery() -> None:
    """Holzbackofen mit Kuppel und Kamin; Ofentür vorne auf 1.05 m."""
    rng = random.Random(161)
    stage = bs.Stage("oven_bakery")
    part = stage.part
    w, d, base = 0.78, 0.74, 0.78
    niche = 0.27
    for x0, x1, y0, y1, z0, z1 in ((-w, -niche, -d, d, 0, base), (niche, w, -d, d, 0, base), (-niche, niche, -d, 0.05, 0, base), (-niche, niche, 0.05, d, 0.50, base), (-niche, niche, 0.05, d, 0, 0.05)):
        size = (x1 - x0, y1 - y0, z1 - z0)
        source = ms.Part()
        hs.box(source, size, at((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), WARM, rng, "stein")
        pp.recolor(part, source, (1.12, 1.06, 0.98), "rubble", 1.5)
    for k, (x, y) in enumerate((a * w, b * d) for a in (-1, 1) for b in (-1, 1)):       # Eckquader
        for r in range(4):
            ms.slab(part, (0.30 if r % 2 else 0.22, 0.22 if r % 2 else 0.30, 0.18), at(x * 0.88, y * 0.88, 0.095 + r * 0.19), rng, 0.025, moss=0.4 if r == 0 else 0.0, color=hs.STONE, jitter=0.014)
    for k in range(4):
        for side in (-1, 1):
            ms.slab(part, (0.42, 0.24, 0.09), at(-0.63 + 0.42 * k, side * (d - 0.06), base + 0.04), rng, 0.02, color=hs.STONE, jitter=0.012)
            if abs(k - 1.5) < 1:
                ms.slab(part, (0.24, 0.52, 0.09), at(side * (w - 0.06), -0.26 + 0.52 * (k - 1), base + 0.04), rng, 0.02, color=hs.STONE, jitter=0.012)
    for x, z in ((-0.15, 0.13), (0.0, 0.13), (0.15, 0.13), (-0.08, 0.26), (0.08, 0.26), (0.0, 0.38)):
        hs.merge(part, _log_piece(rng), at(x, 0.10 + rng.uniform(0, 0.05), z))
    clay = hs.paint(0.84, 0.76, 0.63)
    rows = []
    for i in range(8):                          # Lehmkuppel, fast quadratischer Grundriss
        a = i / 7 * math.pi / 2
        r, z = math.cos(a) ** 0.62, base + 0.06 + math.sin(a) ** 0.95 * 0.92
        rows.append([Vector((math.copysign(abs(math.cos(t)) ** 0.78, math.cos(t)) * r * 0.70, math.copysign(abs(math.sin(t)) ** 0.78, math.sin(t)) * r * 0.66, z)) for t in [math.tau * k / 24 for k in range(24)]])

    def soot(i: int, j: int) -> float:
        p = rows[i][j]
        near = max(0.0, 1.0 - ((p.x / 0.42) ** 2 + ((p.z - base - 0.70) / 0.26) ** 2)) if p.y > 0.1 else 0.0
        return 1.0 - 0.62 * near
    pp.surface(part, rows, "plaster", 1.6, clay, closed=True, shade=soot)
    # Ofentür mit Backsteinbogen, steht etwas vor der Kuppel
    front, sill, r_in, r_out, straight = 0.70, base + 0.085, 0.27, 0.40, 0.16
    arch = [(math.cos(a), math.sin(a)) for a in [math.pi * k / 10 for k in range(11)]]
    tunnel_in = [(r_in, sill)] + [(c * r_in, sill + straight + s * r_in) for c, s in arch] + [(-r_in, sill)]
    tunnel_out = [(r_out, sill)] + [(c * r_out, sill + straight + s * r_out) for c, s in arch] + [(-r_out, sill)]
    pp.surface(part, [[Vector((x, y, z)) for x, z in tunnel_out] for y in (0.40, front - 0.004)], "plaster", 0.6, hs.paint(0.55, 0.30, 0.22), flip=True)
    for k in range(15):                         # einzelne Backsteine
        if 2 <= k <= 12:
            a = math.pi * (k - 1.5) / 11
            place = at(math.cos(a) * 0.335, front - 0.05, sill + straight + math.sin(a) * 0.335) @ Matrix.Rotation(math.pi / 2 - a, 4, "Y")
        else:
            side = 1 if k < 2 else -1
            place = at(side * 0.335, front - 0.05, sill + 0.04 + 0.09 * (k if k < 2 else k - 13)) @ Matrix.Rotation(math.pi / 2, 4, "Y")
        tone = rng.uniform(0.85, 1.1)
        pp.painted_box(part, (0.082, 0.14, 0.135), place, tuple(v * tone for v in hs.paint(0.72, 0.35, 0.24)))
    door = [(x, z) for x, z in tunnel_in]
    pp.shape(part, at(0, front - 0.02, 0) @ FRONT, [(-x, z) for x, z in door][::-1], 0.03, "@eisen")
    for x in (0.12, -0.12):
        for z in (sill + 0.07, sill + 0.30):
            hs.box(part, (0.17, 0.010, 0.030), at(0.16 if x > 0 else 0.16, front, z), WARM, rng, "stoff_schwarz")
    for z in (sill + 0.02, sill + 0.20, sill + 0.36):
        for x in (-0.23, 0.23):
            cs.bolt(part, (x * (1.0 if z < sill + 0.3 else 0.75), front - 0.005, z), AHEAD, 0.012)
    for x in (-0.20, -0.05):
        hs.pipe(part, [Vector((x, front - 0.01, sill + 0.20)), Vector((x, front + 0.055, sill + 0.20))], 0.009, "eisen", 5)
    hs.pipe(part, [Vector((-0.22, front + 0.055, sill + 0.20)), Vector((-0.03, front + 0.055, sill + 0.20))], 0.020, "holz_hell", 8)
    # Kamin hinten
    for r in range(6):
        for k in range(4):
            turn = Matrix.Rotation(k * math.pi / 2, 4, "Z")
            for j in range(2):
                tone = rng.uniform(0.85, 1.12)
                shift = 0.09 * (j * 2 - 1) + (0.03 if r % 2 else -0.03)
                pp.painted_box(part, (0.165, 0.09, 0.084), at(0, -0.36, 1.50 + r * 0.095) @ turn @ at(shift, 0.115, 0), tuple(v * tone for v in hs.paint(0.72, 0.35, 0.24)))
    hs.box(part, (0.30, 0.30, 0.55), at(0, -0.36, 1.68), WARM, rng, "stein_hell")
    ms.slab(part, (0.46, 0.46, 0.10), at(0, -0.36, 2.02), rng, 0.02, color=hs.STONE, jitter=0.012)
    hs.box(part, (0.20, 0.20, 0.01), at(0, -0.36, 2.073), WARM, rng, "stoff_schwarz")
    stage.box((-w, -d, 0), (w, d, base + 0.09))
    stage.hulls.append([p for row in (rows[0], rows[4], rows[7]) for p in row[::3]])
    stage.box((-0.2, -0.56, 1.3), (0.2, -0.16, 2.07))
    pp.finish(stage)


def _log_piece(rng: random.Random) -> ms.Part:
    source = ms.Part()
    ms.tube(source, [Vector((0, 0, 0)), Vector((0, 0.48, 0))], [0.072] * 2, 8, "bark_beech", tile=0.8, caps=("wood_end", "wood_end"), bumps=0.05, rng=rng)
    return source


def dough_table() -> None:
    """Teigtisch: Platte mit Mehl, Teig, Wallholz, Mehlsack-Schüssel und Broten. Arbeitshöhe 0.90 m."""
    rng = random.Random(162)
    stage = bs.Stage("dough_table")
    part, top = stage.part, 0.90
    for k in range(4):
        hs.wood_beam(part, NONE, (-0.75, -0.27 + 0.18 * k, top - 0.03), (0.75, -0.27 + 0.18 * k, top - 0.03), (0.176, 0.06), HONEY, rng, UP, 0.010, 1)
    for x in (-0.62, 0.62):
        for y in (-0.27, 0.27):
            hs.wood_beam(part, NONE, (x, y, 0), (x, y, top - 0.06), (0.09, 0.09), WARM, rng, AHEAD, 0.012, 1)
        hs.wood_beam(part, NONE, (x, -0.30, 0.22), (x, 0.30, 0.22), (0.08, 0.05), WARM, rng, SIDEWAYS, 0.008, 1)
    for y in (-0.27, 0.27):
        hs.wood_beam(part, NONE, (-0.66, y, top - 0.12), (0.66, y, top - 0.12), (0.11, 0.04), WARM, rng, AHEAD, 0.008, 1)
    for k in range(3):
        hs.wood_beam(part, NONE, (-0.66, -0.16 + 0.16 * k, 0.27), (0.66, -0.16 + 0.16 * k, 0.27), (0.15, 0.03), WARM, rng, UP, 0.006, 1)
    flour = [Vector((-0.12 + math.cos(a) * 0.36 * rng.uniform(0.8, 1.1), math.sin(a) * 0.25 * rng.uniform(0.8, 1.05), top + 0.002)) for a in [math.tau * k / 14 for k in range(14)]]
    part.face(flour, [mx.swatch_uv("papier")] * 14, mx.PALETTE_MATERIAL_NAME)
    pp.lathe(part, at(-0.16, 0.02, top), [(0.13, 0.0), (0.150, 0.03), (0.135, 0.07), (0.08, 0.098), (0.0, 0.104)], "plaster", 12, 0.6, hs.paint(0.95, 0.87, 0.70))
    pin = at(0.16, 0.10, top + 0.036) @ Matrix.Rotation(math.radians(24), 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "Y")
    pp.lathe(part, pin, [(0.0, -0.20), (0.012, -0.20), (0.014, -0.135), (0.034, -0.13), (0.034, 0.13), (0.014, 0.135), (0.012, 0.20), (0.0, 0.20)], "planks_fresh", 8, 0.8, (1.0, 0.85, 0.66))
    bowl = at(0.52, -0.10, top)
    pp.lathe(part, bowl, [(0.07, 0.0), (0.13, 0.05), (0.155, 0.10)], "planks", 12, 0.8, WARM.color)
    pp.lathe(part, bowl, [(0.0, 0.03), (0.115, 0.055), (0.140, 0.10), (0.155, 0.10)], "planks", 12, 0.8, (0.8, 0.68, 0.55), flip=True)
    pp.lathe(part, bowl, [(0.135, 0.088), (0.08, 0.105), (0.0, 0.118)], "@papier", 10)
    for x, y in ((-0.55, 0.14), (-0.50, -0.14)):
        hs.ball(part, Vector((x, y, top + 0.05)), (0.26, 0.17, 0.12), "stroh", 8, 5)
    for x in (-0.38, 0.0, 0.36):                # unten: Kiste und Säcke
        hs.box(part, (0.30, 0.34, 0.20), at(x, 0, 0.385), HONEY, rng)
        for dx in (-0.07, 0.07):
            hs.ball(part, Vector((x + dx, 0, 0.49)), (0.13, 0.26, 0.09), "holz_hell", 7, 4)
    stage.box((-0.75, -0.36, 0), (0.75, 0.36, top))
    pp.finish(stage)


for make in (sawmill, oven_bakery, dough_table):
    mx.new_scene()
    make()
