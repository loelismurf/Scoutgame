# Sammelstellen auf dem Bauernhof (E-063): Hühnernest, Melkplatz und Schurplatz. Kein Konzeptbild, nach Beschreibung.
# Beim Melk- und Schurplatz steht das Tier selbst nicht im Modell; es kommt aus AnimalStand (scenes/world/common/).
#
# Objekte jeder Sammelstelle (scripts/world/gather_point.gd schaltet sie um):
#   Full      nur sichtbar, wenn es etwas zu holen gibt (Eier im Nest, leerer Eimer, leerer Korb)
#   Depleted  nur sichtbar, wenn man es geholt hat (voller Eimer, Korb mit Wolle)
#   Base      immer sichtbar
#
# Ausführen: python tools/blender/build_models.py gather_farm --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import camp_shapes as cs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import prop_shapes as pp  # noqa: E402
from house_shapes import WARM  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from prop_shapes import NONE, STRAW, at  # noqa: E402

AREA: str = "gathering"
EGG: ms.Color = hs.paint(0.90, 0.74, 0.58)
MILK: ms.Color = hs.paint(0.97, 0.95, 0.90)
SEAT_X: float = 0.12                       # hier sitzt man beim Melken
FLEECE: ms.Color = hs.paint(0.93, 0.89, 0.80)


def oval(part: ms.Part, place: Matrix, radius: float, tall: float, color: ms.Color) -> None:
    """Ei: unten rund, oben spitzer."""
    rows = [(0.001, 0.0), (radius * 0.72, tall * 0.10), (radius, tall * 0.38), (radius * 0.82, tall * 0.70), (radius * 0.42, tall * 0.93), (0.001, tall)]
    pp.lathe(part, place, rows, "tinted", 10, 0.3, color)


def wisps(part: ms.Part, middle: Vector, wide: float, count: int, rng: random.Random) -> None:
    """Lose Strohhalme."""
    for _ in range(count):
        turn, far = rng.uniform(0, math.tau), wide * math.sqrt(rng.random())
        spot = middle + Vector((math.cos(turn) * far, math.sin(turn) * far, rng.uniform(0.0, 0.02)))
        along = Vector((math.cos(turn + 1.4), math.sin(turn + 1.4), rng.uniform(-0.1, 0.45))) * rng.uniform(0.05, 0.10)
        pp.painted_tube(part, [spot - along, spot + along], 0.004, hs.paint(0.86, 0.70, 0.36), 3)


def fleece(part: ms.Part, middle: Vector, wide: float, count: int, rng: random.Random) -> None:
    """Bauschige Wolle: Haufen aus weichen Ballen."""
    for k in range(count):
        turn, far = k * 2.4, wide * math.sqrt(k / count)
        spot = middle + Vector((math.cos(turn) * far, math.sin(turn) * far, (1 - k / count) * wide * 0.55))
        size = wide * rng.uniform(0.8, 1.0)
        ball = ms.Part()
        ms.stone(ball, (size, size * 0.95, size * 0.75), Matrix.Translation(spot) @ Matrix.Rotation(rng.uniform(0, 3), 4, "Z"), rng, detail=2, cuts=0)
        pp.recolor(part, ball, tuple(c * rng.uniform(0.92, 1.0) for c in FLEECE), "tinted", 0.3)


def tub(part: ms.Part, place: Matrix, radius: float, tall: float) -> None:
    """Holzeimer mit Eisenreifen und Bügel."""
    pp.lathe(part, place, [(radius * 0.78, 0), (radius, tall)], "planks", 14, 0.6, WARM.color)
    pp.lathe(part, place, [(radius * 0.88, tall), (radius, tall)], "planks", 14, 0.6, (1.2, 1.05, 0.86), flip=True)
    pp.lathe(part, place, [(radius * 0.68, 0.02), (radius * 0.88, tall)], "planks", 14, 0.6, (0.72, 0.62, 0.52), flip=True)
    pp.disc(part, place @ at(0, 0, 0.02), radius * 0.70, "planks", 14, 0.6, (0.6, 0.5, 0.42))
    for share in (0.16, 0.82):
        pp.hoop(part, place, radius * (0.78 + 0.22 * share) + 0.003, tall * share, 0.026, 14, 0.004)
    hs.pipe(part, [place @ Vector((math.cos(a) * radius * 1.03, 0.0, tall * 0.92 + math.sin(a) * radius * 0.35)) for a in [math.pi * k / 8 for k in range(9)]], 0.006, "eisen", 5)


def nest() -> None:
    """Legekiste mit Stroh; davor sitzt ein Brett zum Hineinhüpfen."""
    rng = random.Random(31)
    base, full = ms.Part(), ms.Part()
    wide, deep, tall = 0.36, 0.28, 0.46
    for x in (-1, 1):
        hs.box(base, (0.03, deep * 2, tall), at(x * wide, 0, tall / 2 + 0.05), WARM, rng)
        for y in (-1, 1):
            hs.box(base, (0.05, 0.05, tall + 0.02), at(x * (wide - 0.02), y * (deep - 0.02), tall / 2 - 0.01), WARM, rng)
    hs.box(base, (wide * 2, 0.03, tall), at(0, -deep, tall / 2 + 0.05), WARM, rng)
    hs.box(base, (wide * 2, deep * 2, 0.03), at(0, 0, 0.08), WARM, rng)
    hs.box(base, (wide * 2, 0.03, 0.13), at(0, deep, 0.13), WARM, rng)
    hs.box(base, (wide * 1.7, 0.14, 0.025), at(0, deep + 0.09, 0.09), WARM, rng)
    roof = at(0, 0.02, tall + 0.10) @ Matrix.Rotation(-0.24, 4, "X")
    hs.box(base, (wide * 2 + 0.14, deep * 2 + 0.16, 0.03), roof, WARM, rng)
    pp.lathe(base, at(0, 0, 0.09), [(0.31, 0.0), (0.27, 0.09), (0.18, 0.10), (0.10, 0.055), (0.001, 0.045)], "straw", 14, 0.5, STRAW)
    wisps(base, Vector((0, 0.05, 0.17)), 0.25, 26, rng)
    for x, y, turn in ((-0.055, 0.02, 0.4), (0.05, 0.05, 1.9), (0.0, -0.055, 3.0), (0.01, 0.11, 4.4)):
        oval(full, at(x, y, 0.165) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(1.25, 4, "X") @ at(0, 0, -0.035), 0.034, 0.088, EGG)
    base.build("Base")
    full.build("Full", smooth_angle=75.0)


def milking(stand: float = 0.0) -> None:
    """Melkschemel, davor unter dem Euter der Eimer: leer, bis jemand gemolken hat. Die Figur sitzt auf dem Schemel
    (Knoten «WorkPlace» in scenes/world/common/gather_kuh.tscn). stand: Höhe des Podests, auf dem die Ziege steht."""
    rng = random.Random(32)
    base, full, done = ms.Part(), ms.Part(), ms.Part()
    stool = at(SEAT_X, -0.02, 0)
    pp.lathe(base, stool, [(0.001, 0.27), (0.150, 0.27), (0.158, 0.285), (0.158, 0.305), (0.150, 0.318), (0.001, 0.318)], "planks", 14, 0.5, WARM.color)
    for k in range(3):
        turn = k * math.tau / 3 + 0.4
        cs.log(base, stool @ Vector((math.cos(turn) * 0.15, math.sin(turn) * 0.15, 0.0)), stool @ Vector((math.cos(turn) * 0.09, math.sin(turn) * 0.09, 0.28)), 0.018, rng, 6)
    radius, tall = (0.120, 0.19) if stand else (0.155, 0.27)
    bucket = at(SEAT_X, 0.58, stand)
    if stand:
        for k in range(4):                  # Podest aus vier Brettern auf zwei Kanthölzern
            hs.box(base, (1.30, 0.098, 0.03), at(-0.05, 0.45 + 0.102 * k, stand - 0.015), WARM, rng)
        for x in (-0.55, 0.0, 0.45):
            hs.box(base, (0.07, 0.36, stand - 0.03), at(x, 0.60, (stand - 0.03) / 2), WARM, rng)
    for part in (full, done):
        tub(part, bucket, radius, tall)
    pp.disc(done, bucket @ at(0, 0, tall * 0.83), radius * 0.83, "tinted", 14, 0.4, MILK)
    base.build("Base")
    full.build("Full")
    done.build("Depleted")


def shearing() -> None:
    """Korb für die Wolle, daneben ein Brett mit Ölkännchen und Ersatzkamm. Die Schermaschine hat die Figur in der Hand."""
    rng = random.Random(33)
    base, full, done = ms.Part(), ms.Part(), ms.Part()
    hs.box(base, (0.34, 0.24, 0.05), at(0.68, 0.12, 0.025), WARM, rng)
    can = at(0.62, 0.12, 0.05)
    pp.lathe(base, can, [(0.001, 0), (0.036, 0), (0.038, 0.006), (0.038, 0.060), (0.012, 0.092), (0.006, 0.098), (0.003, 0.150), (0.001, 0.151)], "tinted", 14, 0.3, hs.paint(0.24, 0.38, 0.17))
    pp.shape(base, at(0.76, 0.12, 0.052) @ Matrix.Rotation(0.5, 4, "Z") @ Matrix.Rotation(-math.pi / 2, 4, "X"),
             [(-0.042, 0.0), (0.042, 0.0), (0.042, 0.03)] + [(0.042 - 0.007 * k, 0.03 + 0.03 * (k % 2)) for k in range(1, 12)] + [(-0.042, 0.03)], 0.004, "tinted", hs.paint(0.74, 0.75, 0.77))
    spot = Vector((-0.66, 0.10, 0))
    levels = 5
    for part in (full, done):
        ms.tube(part, [spot + Vector((0, 0, 0.26 * k / levels)) for k in range(levels + 1)], [0.24 * (0.74 + 0.26 * k / levels) for k in range(levels + 1)], 16, "rope", tile=0.25, repeat=10,
                colors=[(0.80, 0.60, 0.38)] * (levels + 1))
        ms.tube(part, [spot + Vector((math.cos(k / 16 * math.tau) * 0.24, math.sin(k / 16 * math.tau) * 0.24, 0.26)) for k in range(17)], [0.02] * 17, 5, "rope", tile=0.3, repeat=1, colors=[(0.85, 0.66, 0.42)] * 17)
        pp.disc(part, at(spot.x, spot.y, 0.06), 0.20, "straw", 16, 0.5, (0.55, 0.45, 0.34))
    fleece(done, spot + Vector((0, 0, 0.22)), 0.21, 9, rng)
    base.build("Base")
    full.build("Full")
    done.build("Depleted", smooth_angle=80.0)


for name, make in (("gather_nest", nest), ("gather_milking", milking), ("gather_milking_goat", lambda: milking(0.20)), ("gather_shearing", shearing)):
    mx.new_scene()
    make()
    mx.export_model(name, AREA)
