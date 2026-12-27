# Bäume und Büsche für das Profil Ultra (E-100). Zweige: Bilder echter Zweige (bake_twigs.py), Aufbau: wie gewachsen.
#
# - Nadelbäume: Äste in lockeren Stockwerken. Jeder Ast hat eine liegende Karte (von oben und unten gesehen) und eine
#   stehende mit hängenden Seitenzweigen (von der Seite gesehen).
# - Laubbäume und Büsche: Der Stamm verzweigt sich dreimal, an jeder Astspitze sitzen Laubzweige.
# Höhe und Umfang entsprechen den Bäumen der anderen Profile, damit Kollision, Fällen und Pfade gleich bleiben.
#
# Ausführen: blender --background --factory-startup --python tools/blender/scans/make_scan_trees.py -- <Name>
# Namen: siehe TREES unten.

import math
import random
import sys
from dataclasses import dataclass
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
import grown_wood  # noqa: E402
import impostor  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import plant_shapes as ps  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

AREA: str = "scans"
UP: Vector = Vector((0, 0, 1))
FAR_FROM: float = 85.0
# Mittlere Stufe: dieselben Zweige, aber flach und ohne feine Äste. Ab so vielen Metern. Gemessen wird ab der Mitte eines
# 32-m-Blocks (ZoneBuilder.NEAR_CHUNK_SIZE): Weniger als 30 (× Faktor des Profils) würde man direkt vor der Kamera sehen.
MID_FROM: float = 34.0


@dataclass
class Fir:
    height: float
    trunk_radius: float
    crown_start: float
    crown_radius: float
    boughs: int                 # Anzahl Äste
    droop: float
    far_width: float
    leaves: str = "scan_fir"    # Material des Laubs
    shade: tuple[float, float] = (0.45, 1.1)
    gap: float = 0.0            # Anteil fehlender Äste (Lärche: licht)


@dataclass
class Leafy:
    height: float
    trunk_radius: float
    fork: float                 # Höhe der ersten Äste
    spread: float               # Radius der Krone
    limbs: int
    card: float                 # Grösse eines Laubzweigs in Metern
    far_width: float
    leaves: str
    cells: tuple[str, ...] = ("leaf_a", "leaf_b", "leaf_a")
    bark: str = "bark_beech"
    bark_color: ms.Color = (0.85, 0.82, 0.76)
    hang: float = 0.0           # hängende Zweige (Birke)
    far_from: float = FAR_FROM


TREES: dict[str, Fir | Leafy] = {
    "scan_tree_pine": Fir(14.0, 0.27, 1.8, 3.1, 150, 0.42, 7.8),
    "scan_tree_pine_tall": Fir(22.0, 0.42, 4.4, 4.0, 200, 0.52, 10.0),
    "scan_tree_larch": Fir(18.0, 0.30, 3.6, 3.2, 125, 0.30, 8.6, "scan_larch", (0.6, 1.15), 0.12),
    "scan_tree_leaf": Leafy(16.0, 0.38, 3.8, 5.6, 14, 1.65, 14.0, "scan_beech"),
    "scan_tree_maple": Leafy(15.0, 0.42, 3.2, 6.6, 15, 1.75, 16.0, "scan_maple", ("oval_a", "oval_b"), far_from=100.0),
    "scan_tree_birch": Leafy(10.0, 0.13, 2.4, 3.0, 13, 1.0, 7.6, "scan_birch", bark="bark_birch", bark_color=ms.WHITE, hang=0.9),
    "scan_sapling": Fir(2.4, 0.03, 0.12, 0.75, 46, 0.30, 0.0),
    "scan_bush_round": Leafy(1.5, 0.035, 0.08, 0.85, 7, 0.62, 0.0, "scan_beech"),
    "scan_bush_hazel": Leafy(2.6, 0.045, 0.10, 1.15, 8, 0.85, 0.0, "scan_maple", ("oval_a", "oval_b")),
}


def fir(part: ms.Part, tree: Fir, rng: random.Random, coarse: bool = False) -> None:
    fine = ms.Part() if coarse else part     # Teile, die in der mittleren Stufe fehlen, landen in einem leeren Modell
    height = tree.height
    lean = [rng.uniform(-0.12, 0.12) for _ in range(4)]

    def trunk(z: float) -> Vector:
        t = z / height
        return Vector((math.sin(t * 5.1 + lean[0] * 9) * lean[1], math.sin(t * 4.3 + lean[2] * 9) * lean[3], z))

    marks = [0.0, 0.02, 0.07, 0.18, 0.34, 0.5, 0.66, 0.82, 0.985]
    ms.tube(part, [trunk(m * height) for m in marks],
            [tree.trunk_radius * f for f in (1.6, 1.2, 1.0, 0.9, 0.76, 0.6, 0.42, 0.22, 0.04)], 12, "bark_fir", tile=1.6, repeat=2,
            colors=[(0.7, 0.72, 0.6)] + [ms.WHITE] * 4 + [(0.75, 0.75, 0.75)] * 4, bumps=0.07, rng=rng)
    is_young = height < 4.0
    ps.roots(fine, tree.trunk_radius * 1.15, 7, tree.trunk_radius * 2.2, "bark_fir", rng, color=(0.66, 0.74, 0.54))
    for _ in range(0 if is_young else 14):     # dürre Aststummel unter der Krone
        z = rng.uniform(1.6, tree.crown_start + 2.0)
        out = ps.around(rng.uniform(0, math.tau))
        reach = rng.uniform(0.3, 1.1)
        ms.tube(fine, [trunk(z), trunk(z) + out * reach * 0.6 + UP * 0.02, trunk(z) + out * reach - UP * 0.12 * reach], [0.022, 0.013, 0.004], 4,
                "bark_fir", tile=1.0, colors=[(0.6, 0.6, 0.58)] * 3)

    for i in range(tree.boughs):
        if rng.random() < tree.gap:
            continue
        t = (i + rng.uniform(-0.4, 0.4)) / (tree.boughs - 1)
        t = min(max(t, 0.0), 1.0) ** 0.86                    # unten etwas dichter
        z = tree.crown_start + (height * (0.9 if is_young else 1.0) - (0.0 if is_young else 0.5) - tree.crown_start) * t
        out = ps.around(i * 2.39996 + rng.uniform(-0.3, 0.3))
        # Umriss: unterste Äste schon kürzer, breiteste Stelle bei einem Achtel der Krone.
        outline = min(0.72 + t * 2.4, 1.0) * (1.0 - t) ** 0.82
        reach = (tree.crown_radius * outline + (0.12 if is_young else 0.45)) * rng.uniform(0.74, 1.14)
        lift = 0.10 + 0.55 * t
        path = [trunk(z) + out * reach * s + UP * reach * (lift * s - tree.droop * (1.25 - t) * s * s + 0.16 * max(s - 0.7, 0.0))
                for s in ((0.0, 0.55, 1.0) if coarse else (0.0, 0.35, 0.7, 1.0))]
        across = out.cross(UP)
        light = (tree.shade[0] + 0.18 * t, tree.shade[1] * rng.uniform(0.88, 1.06))
        sway = (0.0, 0.25 + 0.5 * t)

        def outward(point: Vector, out=out) -> Vector:
            return (Vector((point.x, point.y, 0.0)).normalized() * 0.5 + UP * 0.65 + out * 0.15).normalized()

        ms.leaf_card(part, rng.choice(("fir_top_a", "fir_top_b")), path, across, reach * 1.02, outward, sway, light, fold=0.0 if coarse else reach * 0.10)
        # Stehende Karte: Links im Bild hängt nach unten, darum zeigt «across» nach oben. Der Ast liegt 12 % neben der Mitte.
        tilt = rng.uniform(-0.45, 0.45)
        upright = (UP * math.cos(tilt) + across * math.sin(tilt)).normalized()
        shifted = [p - upright * reach * 0.12 for p in path]
        ms.leaf_card(part, rng.choice(("fir_side_a", "fir_side_b")), shifted, upright, reach, outward, sway, (light[0] * 0.9, light[1] * 0.95))
    for k in range(3):   # Wipfel
        turn = ps.around(k * math.pi / 3)
        ms.leaf_card(part, "fir_top_a", [trunk(height * 0.72 if is_young else height - 1.9), trunk(height)], turn, 0.42 if is_young else 1.15, lambda p: UP, (0.5, 0.8), (0.8, tree.shade[1]))


def leafy(part: ms.Part, tree: Leafy, rng: random.Random, coarse: bool = False) -> None:
    fine = ms.Part() if coarse else part     # wie bei fir()
    height = tree.height
    is_bush = height < 4.0
    middle = Vector((0, 0, tree.fork + (height - tree.fork) * 0.42))
    crown_top = height - tree.card * (0.95 if not is_bush else 0.45)

    def dome(point: Vector) -> float:
        """Höchster Punkt der Krone über dieser Stelle: rund gewölbt statt flach."""
        away = min(math.hypot(point.x, point.y) / (tree.spread * 1.12), 0.97)
        return tree.fork + (crown_top - tree.fork) * math.sqrt(1.0 - away * away) if not is_bush else crown_top

    def branch(start: Vector, end: Vector, thick: float, thin: float, sides: int, bow: float, into: ms.Part) -> list[Vector]:
        """Ast mit leichtem Knick und Bogen; gibt seine Punkte zurück."""
        length = (end - start).length
        points = [start]
        for s in (0.33, 0.68):
            points.append(start.lerp(end, s) + UP * bow * length * math.sin(s * math.pi)
                          + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.5, 0.5))) * length * 0.07)
        points.append(end)
        radii = [thick + (thin - thick) * (i / 3) ** 0.8 for i in range(4)]
        shade = tuple(c * 0.8 for c in tree.bark_color)
        ms.tube(into, points, radii, sides, tree.bark, tile=1.4, colors=[tree.bark_color, tree.bark_color, shade, shade])
        return points

    if is_bush:
        trunk = [Vector((0, 0, -0.05)), Vector((0, 0, tree.fork))]
    else:
        bend = [Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0)) * tree.trunk_radius * 0.7 for _ in range(5)]
        steps = [0.0, 0.03, 0.12, 0.3, 0.5, 0.7, 0.86]
        trunk = [Vector((0, 0, s * height)) + (bend[min(i, 4)] if i > 2 else Vector()) for i, s in enumerate(steps)]
        ms.tube(part, trunk, [tree.trunk_radius * f for f in (1.55, 1.15, 1.0, 0.86, 0.6, 0.34, 0.1)], 14, tree.bark, tile=1.8, repeat=2,
                colors=[tuple(c * 0.75 for c in tree.bark_color)] + [tree.bark_color] * 6, bumps=0.08, rng=rng)
        ps.roots(fine, tree.trunk_radius * 1.1, 7, tree.trunk_radius * 2.4, tree.bark, rng, color=tuple(c * 0.8 for c in tree.bark_color),
                 height=tree.trunk_radius * 1.3)

    def on_trunk(z: float) -> Vector:
        for a, b in zip(trunk, trunk[1:]):
            if b.z >= z:
                return a.lerp(b, (z - a.z) / max(b.z - a.z, 0.001))
        return trunk[-1]

    tips: list[tuple[Vector, Vector]] = []
    for i in range(tree.limbs):
        t = i / (tree.limbs - 1)
        out = ps.around(i * 2.39996 + rng.uniform(-0.3, 0.3))
        start = on_trunk(tree.fork + (height * 0.80 - tree.fork) * t ** 1.1) if not is_bush else out * 0.05
        # Krone: eiförmig. Untere Äste laden aus, obere steigen.
        reach = tree.spread * (math.sin(math.pi * (0.30 + 0.62 * t)) ** 0.8) * rng.uniform(0.55, 0.95)
        top = start.z + reach * (0.22 + 0.7 * t) + 0.06 * height if not is_bush else height * rng.uniform(0.45, 0.88)
        end = Vector((out.x * reach, out.y * reach, top))
        end.z = min(end.z, dome(end) - rng.uniform(0.0, 0.08) * height)
        thick = tree.trunk_radius * (0.42 - 0.24 * t) if not is_bush else tree.trunk_radius * 0.7
        limb = branch(start, end, thick, thick * 0.35, 5 if is_bush or coarse else 7, 0.10, fine if is_bush else part)
        tips.append((end, out))
        for k in range(6 if not is_bush else 3):
            s = 0.36 + 0.125 * k if not is_bush else 0.45 + 0.2 * k
            base = limb[1].lerp(limb[2], (s - 0.33) / 0.35) if s < 0.68 else limb[2].lerp(limb[3], min((s - 0.68) / 0.32, 1.0))
            away = (out.lerp(ps.around(rng.uniform(0, math.tau)), 0.62) + UP * rng.uniform(-0.15, 0.75)).normalized()
            length = tree.spread * rng.uniform(0.26, 0.46)
            tip = base + away * length
            tip.z = min(tip.z, dome(tip))
            twig = branch(base, tip, thick * 0.30, thick * 0.10, 3, 0.05, fine)
            tips.append((tip, away))
            tips.append((twig[2] + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.3, 0.8))) * length * 0.35, away))
    if not is_bush:
        tips.append((Vector((trunk[-1].x, trunk[-1].y, crown_top)), UP))
        tips.append((trunk[-2], ps.around(1.0)))

    lowest = min(tip.z for tip, _ in tips)
    for tip, away in tips:
        for k in range(3 if not is_bush else 4):
            facing = ((tip - middle).normalized() * 0.7 + Vector((rng.gauss(0, 0.6), rng.gauss(0, 0.6), rng.gauss(0.25, 0.4)))).normalized()
            up = (UP * (0.8 - tree.hang * 1.6) + away * 0.6 + Vector((rng.gauss(0, 0.35), rng.gauss(0, 0.35), 0))).normalized()
            across = up.cross(facing).normalized()
            size = tree.card * rng.uniform(0.75, 1.2)
            place = tip + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.7, 0.7))) * tree.card * 0.42
            if is_bush:
                place.z = max(place.z, size * 0.42)
            depth = min((place - middle).length / tree.spread, 1.0)          # innen dunkler
            high = (place.z - lowest) / max(height - lowest, 0.1)            # unten dunkler
            light = (0.50 + 0.34 * depth + 0.26 * high) * rng.uniform(0.9, 1.08)
            normal = ((place - middle).normalized() * 0.65 + UP * 0.45 + facing * 0.15).normalized()
            wind = 0.25 + 0.35 * depth
            ms.leaf_card(part, rng.choice(tree.cells), [place - up * size / 2, place + up * size / 2], across, size, lambda _p, n=normal: n,
                         (wind * 0.7, wind), (light * 0.9, light * 1.05), fold=0.0 if coarse else size * 0.12)


def build(name: str) -> None:
    grown_wood.install()
    tree = TREES[name]
    mx.new_scene()
    far_from = getattr(tree, "far_from", FAR_FROM)
    has_far = tree.far_width > 0.0

    def stage(coarse: bool):
        grown_wood.is_fine = not coarse
        part = ms.Part()    # gleicher Startwert: Beide Stufen haben dieselben Äste
        (fir if isinstance(tree, Fir) else leafy)(part, tree, random.Random(name), coarse)
        part.materials = [tree.leaves if m in ("scan_fir", "scan_leaf") else m for m in part.materials]
        return part.build("Mid" if coarse else "Near")

    near = stage(False)
    if has_far:
        impostor.add_round_far_stage([near], name, width=tree.far_width, height=tree.height, far_from=far_from, bark_shade=0.35)
    middle = stage(True)
    near["visible_to"] = middle["visible_from"] = MID_FROM
    if has_far:
        middle["visible_to"] = far_from
    mx.export_model(name, AREA, lods=False)


build(sys.argv[-1])
