# Sammelgüter, die es nur in bestimmten Gebieten gibt (E-106): Schilf am See, Tannzapfen im Wald, Heublumen auf der Alp,
# Bergkristalle bei der Schlucht, Harz im Nebeltal.
#
# Objekte jeder Sammelstelle (wie in make_gather_plants.py):
#   Full      nur sichtbar, wenn es etwas zu sammeln gibt
#   Depleted  nur sichtbar, wenn abgesammelt ist
#   Base      immer sichtbar
#
# Ausführen: python tools/blender/build_models.py gather_regional --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import house_shapes as hs  # noqa: E402
import item_shapes as it  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
import prop_shapes as pp  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

AREA: str = "gathering"
SCALES: ms.Color = hs.paint(0.74, 0.50, 0.29)  # hell genug für den dunklen Waldboden
QUARTZ: ms.Color = hs.paint(0.95, 1.10, 1.25)
RESIN: ms.Color = hs.paint(0.86, 0.55, 0.14)
STRAW: ms.Color = hs.paint(0.72, 0.66, 0.40)


def cone(part: ms.Part, frame: Matrix, long: float, wide: float, scale_rows: int = 6) -> None:
    """Tannzapfen: Reihen von Schuppen übereinander, liegt entlang der Z-Achse von frame."""
    core = tuple(c * 0.45 for c in SCALES)
    it.turned(part, [(0.0005, 0.0), (wide * 0.62, long * 0.22), (wide * 0.66, long * 0.55), (wide * 0.45, long * 0.90), (0.0005, long * 1.04)], core, 7, frame)
    for row in range(scale_rows + 1):             # Schuppen: jede ein nach aussen gebogenes Blättchen, Reihe um Reihe versetzt
        low = row / (scale_rows + 1)
        size = wide * math.sin(math.pi * (0.20 + 0.70 * low))
        for k in range(7):
            a, half = (k + 0.5 * (row % 2)) / 7 * math.tau, 0.55 * math.tau / 7
            def at_ring(angle: float, r: float, z: float) -> Vector:
                return frame @ Vector((math.cos(angle) * r, math.sin(angle) * r, z))
            left, right = at_ring(a - half, size * 0.72, long * (low + 0.09)), at_ring(a + half, size * 0.72, long * (low + 0.09))
            foot, tip = at_ring(a, size * 0.50, long * low), at_ring(a, size * 1.08, long * (low + 0.21))
            light = tuple(c * (0.85 + 0.25 * ((k + row) % 3) / 2) for c in SCALES)
            for corners in ((foot, right, tip), (foot, tip, left)):
                part.face(list(corners), [(0.1, 0.1), (0.2, 0.1), (0.15, 0.2)], "plaster", [core, light, tuple(c * 1.35 for c in light)] if corners[1] is right else [core, tuple(c * 1.35 for c in light), light])


def crystal(part: ms.Part, foot: Vector, out: Vector, long: float, radius: float) -> None:
    """Sechseckige Säule mit Spitze, flache Kanten."""
    frame = Matrix.Translation(foot) @ out.normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()
    for k in range(6):
        a, b = (Vector((math.cos(t) * radius, math.sin(t) * radius, 0)) for t in (k / 6 * math.tau, (k + 1) / 6 * math.tau))
        up, tip = Vector((0, 0, long * 0.72)), frame @ Vector((0, 0, long))
        light = tuple(c * (0.72 + 0.30 * ((k * 2) % 3) / 2) for c in QUARTZ)
        part.face([frame @ a, frame @ b, frame @ (b + up), frame @ (a + up)], [(0.1, 0.1), (0.2, 0.1), (0.2, 0.3), (0.1, 0.3)], "plaster", light)
        part.face([frame @ (a + up), frame @ (b + up), tip], [(0.1, 0.1), (0.2, 0.1), (0.15, 0.2)], "plaster", tuple(min(c * 1.12, 1.0) for c in light))


def reeds() -> None:
    full, cut = ms.Part(), ms.Part()
    rng = random.Random(1)
    for k in range(5):
        ps.crossed(full, [("reeds_a", "reeds_b")[k % 2]], 1, 1.55 * rng.uniform(0.92, 1.05), 0.08, 0.5, turn=k * 0.7, at=ps.around(k * 2.4) * 0.22 * math.sqrt(k / 4), bend=0.08)
    for k in range(26):
        place = ps.around(k * 2.4) * 0.34 * math.sqrt(k / 25)
        high = rng.uniform(0.14, 0.24)
        pp.painted_tube(cut, [place + Vector((0, 0, -0.08)), place + Vector((rng.uniform(-0.02, 0.02), 0, high))], 0.008, tuple(c * rng.uniform(0.8, 1.1) for c in STRAW), 4)
    full.build("Full")
    cut.build("Depleted")


def cones() -> None:
    rng = random.Random(2)
    base, full = ms.Part(), ms.Part()
    for x, y, r in ((0, 0, 0.21), (0.14, 0.08, 0.13), (-0.13, -0.06, 0.13)):
        ps.cushion(base, Vector((x, y, -0.02)), r, 0.035, rng, (1.0, 0.92, 0.62))
    ps.crossed(base, ["fern"], 2, 0.24, sway=0.3, at=Vector((-0.19, 0.12, 0.0)))
    for x, y, turn, tilt in ((-0.10, -0.05, 0.4, 1.45), (0.06, -0.09, 2.2, 1.5), (0.10, 0.08, 4.0, 1.35), (-0.04, 0.10, 5.2, 1.5), (0.0, 0.0, 3.1, 0.5)):
        cone(full, Matrix.Translation((x, y, 0.045)) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(tilt, 4, "Y"), 0.125, 0.034)
    base.build("Base")
    full.build("Full", smooth_angle=30.0)


def hay_flowers() -> None:
    full, cut = ms.Part(), ms.Part()
    rng = random.Random(3)
    cells = ["alpine_a", "meadow_a", "alpine_b", "meadow_b"]
    for k in range(8):
        ps.crossed(full, [cells[k % 4]], 1, 0.52 * rng.uniform(0.9, 1.1), 0.04, 0.45, turn=k * 0.8, at=ps.around(k * 2.4) * 0.24 * math.sqrt(k / 7), bend=0.08)
    for k in range(8):
        ps.crossed(cut, ["herbs_cut"], 1, 0.30, 0.02, 0.15, turn=k * 0.8, at=ps.around(k * 2.4) * 0.25 * math.sqrt(k / 7))
    full.build("Full")
    cut.build("Depleted")


def crystals() -> None:
    rng = random.Random(4)
    base, full = ms.Part(), ms.Part()
    ms.stone(base, (0.62, 0.48, 0.30), Matrix.Translation((0, 0, 0.09)), rng, 2, 16, 0.6, 0.25)
    ms.stone(base, (0.26, 0.22, 0.20), Matrix.Translation((0.32, -0.12, 0.05)), rng, 2, 10, 0.6)
    ms.stone(base, (0.22, 0.26, 0.17), Matrix.Translation((-0.30, 0.16, 0.04)), rng, 2, 10, 0.6)
    for x, y, lean_x, lean_y, long, radius in ((0, 0, 0.05, 0.1, 0.24, 0.036), (0.09, 0.03, 0.5, 0.1, 0.17, 0.027), (-0.08, 0.04, -0.45, 0.25, 0.18, 0.028),
                                               (0.03, -0.09, 0.15, -0.6, 0.15, 0.024), (-0.06, -0.07, -0.4, -0.45, 0.12, 0.020), (0.15, -0.05, 0.8, -0.3, 0.10, 0.018), (0.04, 0.11, 0.2, 0.7, 0.12, 0.020)):
        crystal(full, Vector((x, y, 0.19)), Vector((lean_x, lean_y, 1.0)), long, radius)
    base.build("Base")
    full.build("Full", smooth_angle=5.0)


def resin() -> None:
    """Abgebrochener Tannenstamm, aus dessen Rinde Harz läuft."""
    rng = random.Random(5)
    base, full = ms.Part(), ms.Part()
    ms.tube(base, [Vector((0, 0, -0.1)), Vector((0, 0, 0.12)), Vector((0.01, 0, 0.55)), Vector((0.02, 0.01, 1.05))], [0.25, 0.20, 0.17, 0.155], 12, "bark_fir", tile=0.8, repeat=1,
            caps=("", "wood_end"), bumps=0.05, rng=rng)
    ps.roots(base, 0.19, 5, 0.34, "bark_fir", rng)
    for turn, high, size in ((0.0, 0.78, 1.0), (0.5, 0.58, 0.8), (-0.45, 0.50, 0.9), (2.3, 0.70, 1.0), (4.1, 0.62, 0.9)):
        out = Vector((math.sin(turn), -math.cos(turn), 0))
        for step in range(4):
            r = 0.026 * size * (1.0 - 0.17 * step)
            it.blob(full, out * (0.166 + 0.006 * (3 - step)) + Vector((0.01, 0, high - step * 0.045 * size)), (r * 2, r * 2, r * 3.0), tuple(c * (1.15 - 0.1 * step) for c in RESIN), 7, 5, 0.8)
    base.build("Base")
    full.build("Full", smooth_angle=60.0)


for name, make in {"gather_schilf": reeds, "gather_tannzapfen": cones, "gather_heublumen": hay_flowers, "gather_bergkristall": crystals, "gather_harz": resin}.items():
    mx.new_scene()
    make()
    mx.export_model(name, AREA)
