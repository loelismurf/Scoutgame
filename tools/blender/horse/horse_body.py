# Der Körper des Pferdes, nach der Anatomie gebaut: Rumpf, Hals, Kopf und Beine aus Querschnitten, darauf Muskeln, Sehnen,
# Rippen, Nüstern und Maulspalte. Hufe, Augen, Ohren, Mähne, Schopf, Schweif und Behang sind eigene Teile.
# Benutzt von make_horse.py (das Pferd) und make_horse_tack.py (Sattelzeug, das genau auf dieser Haut liegt).
#
# Masse in Bildpunkten zu 2,5 mm: s nach vorn, y nach unten (Boden = 860), l seitlich ab Körpermitte.
# Skelett und Gelenke kommen aus lib/farm_shapes.py (HORSE), damit alle Bewegungen passen.
#
# Muskeln ändern: Listen MUSCLES und FRONT_MUSCLES (Linie, Breite, Höhe; negativ = Rinne).

import math
import random
from dataclasses import dataclass, field

import animal
import animal_body as body
import bmesh
import bpy
import farm_shapes
import numpy as np
from animal_body import Tube, path, side
from animal_moves import Style
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

VOXEL = 2.2
SMOOTHING = 5
BODY_TRIANGLES = 14500
GROUND = 860.0
# Teile, unterschieden im zweiten Wert des ersten UV (assets/materials/horse_coat.gdshader).
COAT, HOOF, EYE, EAR = 0.0, 0.25, 0.5, 0.75

TRUNK = ["Hips", "Chest"]
NECK = ["Chest", "Neck", "Head"]
FRONT = ["Front*Upper", "Front*Lower", "Front*Foot"]
HIND = ["Hind*Upper", "Hind*Lower", "Hind*Foot"]
EYE_AT = (1147.0, 131.0)

TUBES = [
    side([(466, 318, 470, 402, 44), (486, 272, 490, 470, 84), (528, 246, 532, 512, 103), (582, 239, 588, 528, 107), (640, 251, 642, 533, 104),
          (700, 262, 702, 546, 112), (762, 267, 768, 556, 118), (822, 262, 834, 562, 114), (872, 250, 894, 560, 101), (914, 241, 940, 548, 88),
          (956, 256, 988, 528, 84), (994, 306, 1020, 498, 72), (1024, 362, 1036, 458, 46)], TRUNK),
    side([(560, 236, 562, 300, 34), (640, 247, 642, 300, 38), (760, 262, 762, 310, 42), (850, 250, 852, 310, 36), (905, 234, 915, 300, 27), (950, 232, 965, 300, 24)],
         TRUNK),
    side([(868, 250, 990, 505, 78), (906, 216, 1014, 440, 60), (944, 176, 1038, 374, 48), (984, 132, 1062, 306, 41), (1022, 94, 1088, 246, 37),
          (1054, 70, 1106, 208, 36)], NECK),
    side([(1062, 70, 1086, 190, 33), (1088, 58, 1104, 219, 41), (1118, 69, 1127, 229, 45), (1148, 100, 1148, 229, 43), (1176, 141, 1168, 234, 33),
          (1204, 182, 1188, 250, 27), (1231, 221, 1206, 274, 24.5), (1252, 250, 1222, 294, 27), (1268, 273, 1238, 308, 24), (1273, 289, 1252, 311, 16)],
         ["Head"]),
    side([(1200, 236, 1188, 262, 13), (1220, 264, 1204, 287, 15), (1240, 288, 1219, 311, 17), (1251, 300, 1234, 319, 12)], ["Head"]),
    side([(934, 268, 984, 272, 12, 34), (916, 318, 1016, 326, 26, 48), (904, 372, 1034, 382, 36, 55), (902, 424, 1036, 430, 39, 58), (904, 470, 1028, 474, 38, 58), (906, 508, 1012, 512, 33, 56),
          (923, 560, 1002, 562, 26, 53), (936, 606, 990, 608, 19.5, 51), (936, 636, 990, 637, 20, 50), (937, 660, 991, 660, 20.5, 50),
          (944, 682, 984, 682, 15.5, 50), (946, 710, 980, 710, 12.5, 50), (946, 752, 979, 752, 12.5, 50), (939, 779, 984, 779, 16.5, 50),
          (941, 795, 990, 795, 16, 50), (952, 812, 996, 812, 14.5, 50), (956, 827, 1005, 827, 19, 50), (957, 842, 1010, 842, 19, 50)], FRONT, at=52),
    side([(520, 262, 590, 262, 14, 44), (492, 300, 616, 300, 36, 54), (472, 352, 640, 354, 50, 58), (471, 420, 656, 422, 52, 60), (479, 478, 654, 482, 46, 62), (487, 528, 632, 532, 39, 62),
          (490, 570, 590, 574, 30, 60), (484, 604, 556, 612, 21, 58), (468, 630, 534, 648, 18.5, 57), (472, 662, 526, 666, 18, 57), (479, 688, 518, 690, 14, 57),
          (483, 716, 514, 716, 12, 57), (483, 752, 514, 752, 12, 57), (477, 779, 519, 779, 16.5, 57), (479, 795, 524, 795, 16, 57), (490, 812, 532, 812, 14.5, 57),
          (494, 827, 541, 827, 19, 57), (495, 842, 546, 842, 19, 57)], HIND, at=58),
]
TAIL_CORE = path([(478, 284, 0, 13), (460, 312, 0, 15), (446, 372, 0, 17), (440, 450, 0, 19), (442, 540, 0, 17), (448, 620, 0, 11), (452, 668, 0, 4)],
                 ["Tail1", "Tail2"], mirrored=False)

# Von der Seite gesehen: (Punkte der Linie, Breite, Höhe nach aussen). Wirkt links und rechts gleich.
MUSCLES = [
    ([(948, 268), (985, 345), (1008, 410)], 30, 6.0),               # Schulterblatt
    ([(925, 268), (948, 340), (962, 392)], 8, -2.6),                 # Rinne auf dem Schulterblatt
    ([(930, 430), (962, 455)], 30, 6.5),                             # Trizeps
    ([(908, 330), (898, 400), (902, 470), (912, 505)], 13, -6.0),    # hinter der Schulter
    ([(968, 262), (1000, 325), (1026, 392)], 9, -4.0),               # vor der Schulter
    ([(1028, 408), (1022, 438)], 18, 4.0),                           # Buggelenk
    ([(918, 500), (926, 520)], 12, 4.0),                             # Ellbogen
    ([(1046, 368), (1076, 305), (1100, 240)], 9, -5.0),              # Drosselrinne
    ([(1000, 350), (1050, 260), (1080, 200)], 20, 3.0),              # Halsmuskel
    ([(935, 255), (990, 180), (1040, 115)], 15, 2.6),                # Kammmuskel
    ([(930, 300), (990, 228), (1045, 150)], 8, -2.2),
    ([(652, 392), (662, 440), (668, 476)], 24, -7.0),                # Hungergrube und Flanke
    ([(632, 300), (638, 312)], 14, 3.0),                             # Hüfthöcker
    ([(560, 292), (590, 330)], 36, 5.0),                             # Kruppenmuskel
    ([(528, 330), (530, 430), (560, 510)], 26, 4.0),                 # Hosenmuskel
    ([(556, 318), (548, 400), (572, 480), (600, 540)], 8, -3.6),     # Rinne zum Oberschenkel
    ([(500, 330), (496, 430), (508, 530)], 7, -3.4),
    ([(630, 470), (646, 500)], 18, 5.0),                             # Knie
    ([(560, 560), (540, 595)], 14, 3.0),                             # Unterschenkel
    ([(512, 570), (496, 612)], 7, -5.0),                             # vor der Achillessehne
    ([(474, 634), (482, 640)], 8, 3.0),                              # Fersenhöcker
    ([(505, 640), (508, 660)], 8, 2.0),
    ([(494, 690), (494, 768)], 4.5, -2.6),                           # Sehne hinten
    ([(972, 520), (980, 580)], 14, 3.0),                             # Unterarm
    ([(950, 525), (954, 610)], 6, -2.6),
    ([(972, 640), (974, 660)], 10, 2.0),                             # Vorderknie
    ([(958, 688), (958, 768)], 4.5, -2.6),                           # Sehne vorn
    ([(1110, 176), (1112, 200)], 24, 4.0),                           # Ganasche
    ([(1082, 178), (1086, 212)], 8, -4.0),
    ([(1138, 178), (1166, 194), (1198, 214)], 6, 3.2),               # Gesichtsleiste
    ([(1150, 208), (1186, 230)], 9, -2.4),
    ([(1134, 114), (1147, 116), (1160, 122)], 7, 5.5),               # Augenbogen
    ([(1120, 100), (1126, 104)], 8, -4.5),                           # Grube über dem Auge
    ([(1138, 148), (1156, 149)], 7, 1.6),
    ([(1182, 176), (1216, 222), (1236, 250)], 6, -2.6),              # neben dem Nasenbein
    ([(1247, 256), (1258, 250), (1267, 262), (1262, 277), (1252, 272)], 6, 3.8),   # Rand der Nüster
    ([(1256, 262), (1259, 269)], 4.6, -11.0),                        # Nüster
    ([(1216, 291), (1236, 296), (1256, 303)], 2.8, -4.0),            # Maulspalte
    ([(1222, 306), (1234, 312)], 8, 2.0),                            # Kinn
] + [([(s, 318), (s + 14, 400), (s - 2, 486)], 6.5, 1.1) for s in range(716, 890, 24)]      # Rippen

# Von vorn oder hinten gesehen: (Punkte (l, y), Breite, Höhe, 1 = vorn / -1 = hinten).
FRONT_MUSCLES = [
    ([(0, 392), (0, 500)], 9, -7.0, 1), ([(30, 420), (34, 470)], 22, 5.0, 1),                 # Brustmuskeln
    ([(0, 330), (0, 480)], 9, -9.0, -1), ([(42, 340), (44, 400)], 20, 4.0, -1),               # Hinterbacken
]
FORELOCK_ROOT = (1088.0, 62.0)


@dataclass
class Part:
    """Fertiges Netz: Punkte (s, y, l), je Ecke Normale, Teilnummer, Farbe (Abzeichen, Haut, Schatten) und Knochen."""
    points: np.ndarray
    normals: np.ndarray
    triangles: np.ndarray
    weights: list[dict[str, float]]
    uvs: np.ndarray
    colors: np.ndarray
    material: str = "horse_coat"
    tube_of: np.ndarray = field(default=None)


def horse() -> animal.Animal:
    """Skelett und Bewegungen; die Schläuche geben den Knochen ihre Bereiche."""
    shape = farm_shapes.HORSE
    return animal.Animal(shape["scale"], GROUND, farm_shapes.CENTERS, TUBES + [TAIL_CORE], shape["spine"], shape["joints"],
                         Style(walk_seconds=1.35, run_seconds=0.62, run=1.25, eat=(-92, 66, -5), call=16, run_tail=-32.0, extra=("trot", "canter", "leap")),
                         tail=shape["tail"], ears=shape["ears"], belly=562)


def soft(a: float, b: float, t: np.ndarray) -> np.ndarray:
    t = np.clip((t - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------------------------------------- Haut

def build_skin(tubes: list[Tube], triangle_count: int = BODY_TRIANGLES) -> Part:
    """Verschmilzt alles ausser dem Schweif, legt die Muskeln darauf und vereinfacht das Netz."""
    parts = body.all_tubes([tube for tube in tubes if not tube.is_apart])
    work = bmesh.new()
    for _index, rows, _bones, _borders in parts:
        body._add_tube(work, rows)
    mesh = bpy.data.meshes.new("Skin")
    work.to_mesh(mesh)
    work.free()
    obj = bpy.data.objects.new("Skin", mesh)
    bpy.context.scene.collection.objects.link(obj)
    remesh = obj.modifiers.new("Remesh", "REMESH")
    remesh.mode, remesh.voxel_size, remesh.use_smooth_shade = "VOXEL", VOXEL / 100.0, True
    smooth = obj.modifiers.new("Smooth", "SMOOTH")
    smooth.factor, smooth.iterations = 0.5, SMOOTHING * 3
    body._apply(obj)
    points, normals = _read(obj.data)
    if ((points - points.mean(axis=0)) * normals).sum() < 0:
        obj.data.flip_normals()
        normals = -normals
    points = points + normals * _relief(points, normals)[:, None]
    obj.data.vertices.foreach_set("co", (points / 100.0).ravel())
    obj.data.update()
    settle = obj.modifiers.new("Settle", "SMOOTH")
    settle.factor, settle.iterations = 0.5, 2
    body._apply(obj)
    points, normals = _read(obj.data)
    near = KDTree(len(points))
    for index, point in enumerate(points):
        near.insert(point, index)
    near.balance()
    # Am Kopf und an den Beinen bleiben mehr Dreiecke stehen als am glatten Bauch.
    group = obj.vertex_groups.new(name="Fine")
    fine = np.clip(0.25 + 0.75 * soft(1100, 1130, points[:, 0]) + 0.35 * soft(560, 620, points[:, 1]), 0, 1)
    for level in range(5):
        chosen = np.nonzero(np.round(fine * 4) == level)[0]
        group.add([int(i) for i in chosen], 1.0 - level / 4 * 0.85, "REPLACE")
    decimate = obj.modifiers.new("Decimate", "DECIMATE")
    decimate.ratio = triangle_count / (len(obj.data.polygons) * 2)
    decimate.vertex_group, decimate.vertex_group_factor = "Fine", 1.0
    body._apply(obj)
    work = bmesh.new()
    work.from_mesh(obj.data)
    bmesh.ops.triangulate(work, faces=work.faces)
    work.verts.ensure_lookup_table()
    low = np.array([v.co[:] for v in work.verts]) * 100.0
    faces = np.array([[v.index for v in f.verts] for f in work.faces])
    work.free()
    bpy.data.objects.remove(obj)
    low_normals = normals[[near.find(p)[1] for p in low]]
    tube_of, weights = body._weigh(low, parts)
    part = Part(low, low_normals, faces, weights, np.zeros((len(low), 2)), np.zeros((len(low), 3)), tube_of=tube_of)
    _face_out(part)
    return part


def _read(mesh: bpy.types.Mesh) -> tuple[np.ndarray, np.ndarray]:
    points, normals = np.empty(len(mesh.vertices) * 3), np.empty(len(mesh.vertices) * 3)
    mesh.vertices.foreach_get("co", points)
    mesh.vertices.foreach_get("normal", normals)
    return points.reshape(-1, 3) * 100.0, normals.reshape(-1, 3)


def _face_out(part: Part) -> None:
    a, b, c = (part.points[part.triangles[:, k]] for k in range(3))
    against = (np.cross(b - a, c - a) * part.normals[part.triangles].sum(axis=1)).sum(axis=1) < 0
    part.triangles = np.where(against[:, None], part.triangles[:, ::-1], part.triangles)


def distance(u: np.ndarray, v: np.ndarray, line: list[tuple]) -> np.ndarray:
    """Abstand aller Punkte zu einer Linie aus mehreren Stücken."""
    best = np.full(len(u), 1e9)
    for (a, b), (c, d) in zip(line, line[1:]):
        t = np.clip(((u - a) * (c - a) + (v - b) * (d - b)) / max((c - a) ** 2 + (d - b) ** 2, 1e-9), 0, 1)
        best = np.minimum(best, np.hypot(u - a - t * (c - a), v - b - t * (d - b)))
    return best


def _relief(points: np.ndarray, normals: np.ndarray) -> np.ndarray:
    s, y, l = points.T
    outward = normals[:, 2] * np.sign(l)
    beside = soft(0.15, 0.6, outward)
    height = np.zeros(len(points))
    for line, width, high in MUSCLES:
        height += high * np.exp(-(distance(s, y, line) / width) ** 2) * beside
    for line, width, high, way in FRONT_MUSCLES:
        facing = soft(0.2, 0.7, normals[:, 0] * way) * (s > 960 if way > 0 else s < 560)
        height += high * np.exp(-(distance(np.abs(l), y, line) / width) ** 2) * facing
    return height


# ---------------------------------------------------------------------------------------------- Farben

def paint(part: Part) -> None:
    """Rot: dunkle Beine. Grün: nackte dunkle Haut (Maul, Nüstern, um die Augen). Blau: Licht (1) und Schatten (0) in den Falten."""
    s, y, l = part.points.T
    legs = soft(585, 690, y)
    muzzle = soft(0, 60, (s - 1204) * 0.6 + (y - 226) * 0.8) * (s > 1150)
    hole = np.exp(-(distance(s, y, [(1256, 262), (1259, 269)]) / 5.5) ** 2) * (np.abs(l) > 10)
    mouth = np.exp(-(distance(s, y, [(1216, 291), (1236, 296), (1256, 303)]) / 2.6) ** 2)
    lids = np.exp(-(np.hypot((s - EYE_AT[0]) / 1.35, y - EYE_AT[1]) / 8.5) ** 4) * (np.abs(l) > 20)
    skin = np.clip(np.maximum.reduce([muzzle * 0.72, lids * 0.55, hole, mouth]), 0, 1)
    tree = BVHTree.FromPolygons([tuple(p) for p in part.points], [tuple(int(v) for v in t) for t in part.triangles])
    rng = random.Random(5)
    rays = []
    while len(rays) < 40:
        ray = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
        rays.append(ray)
    light = np.ones(len(part.points))
    for i, (point, normal) in enumerate(zip(part.points, part.normals)):
        start, up = Vector(point + normal * 1.5), Vector(normal)
        free, total = 0.0, 0.0
        for ray in rays:
            share = ray.dot(up)
            if share > 0.05:
                total += share
                hit = tree.ray_cast(start, ray, 90.0)
                free += share * (1.0 if hit[0] is None else min(hit[3] / 90.0, 1.0) * 0.8)
        light[i] = free / total
    light *= 1 - 0.85 * hole - 0.5 * mouth
    part.colors = np.column_stack([legs, skin, light])
    part.uvs = np.column_stack([l * farm_shapes.HORSE["scale"] + 0.5, np.full(len(l), COAT)])


# ---------------------------------------------------------------------------------------------- Hufe, Augen, Ohren

def _grid(rows: np.ndarray, around: bool) -> np.ndarray:
    high, wide = rows.shape[:2]
    steps = wide if around else wide - 1
    return np.array([t for i in range(high - 1) for k in range(steps) for t in
                     ((i * wide + k, i * wide + (k + 1) % wide, (i + 1) * wide + k),
                      (i * wide + (k + 1) % wide, (i + 1) * wide + (k + 1) % wide, (i + 1) * wide + k))])


def _normals(points: np.ndarray, faces: np.ndarray) -> np.ndarray:
    a, b, c = (points[faces[:, k]] for k in range(3))
    each = np.cross(b - a, c - a)
    result = np.zeros_like(points)
    for k in range(3):
        np.add.at(result, faces[:, k], each)
    return result / np.maximum(np.linalg.norm(result, axis=1, keepdims=True), 1e-9)


def _solid(rows: np.ndarray, center: np.ndarray, weights: dict[str, float], number: float, color: tuple, around: bool = True) -> Part:
    """Netz aus Ringen; die Aussenseite zeigt von center weg."""
    faces = _grid(rows, around)
    points = rows.reshape(-1, 3)
    normals = _normals(points, faces)
    if ((points - center) * normals).sum() < 0:
        normals = -normals
    part = Part(points, normals, faces, [weights] * len(points),
                np.column_stack([points[:, 2] * 0.0025 + 0.5, np.full(len(points), number)]), np.tile(np.array(color, float), (len(points), 1)))
    _face_out(part)
    return part


def hooves() -> list[Part]:
    """Hufkapsel: vorn schräg, hinten zwei Ballen, unten flach mit Strahl."""
    result = []
    for name, middle, at in (("Front", 980.0, 50.0), ("Hind", 518.0, 57.0)):
        for letter, sign in (("L", -1), ("R", 1)):
            rows = []
            for high, back, front, wide in ((831, -25, 24, 19.5), (834, -28, 27.5, 23.5), (838, -28.5, 29, 24), (848, -29, 34, 26), (859, -29, 39, 28.5),
                                            (860, -28, 38, 27.5), (860, -20, 28, 19), (856, -8, 12, 6)):
                ring = []
                for a in np.linspace(0, math.tau, 26, endpoint=False):
                    c, d = math.cos(a), math.sin(a)
                    reach = front if c > 0 else -back
                    notch = 1 - 0.20 * math.exp(-((a - math.pi) / 0.28) ** 2)
                    bulge = 1 + 0.10 * math.exp(-((abs(a - math.pi) - 0.55) / 0.35) ** 2)
                    ring.append((middle + reach * math.copysign(abs(c) ** 0.92, c) * notch * bulge, high, sign * at + wide * d * (1.02 if c > 0 else 0.92)))
                rows.append(ring)
            part = _solid(np.array(rows), np.array([middle, 848, sign * at]), {f"{name}{letter}Foot": 1.0}, HOOF, (0, 0, 1))
            part.colors[-26:, 2] = 0.35
            result.append(part)
    return result


def eyes(skin: Part) -> list[Part]:
    """Augapfel, der sich hinter zwei Lidern wölbt, mit Wimpern am Oberlid."""
    tree = BVHTree.FromPolygons([tuple(p) for p in skin.points], [tuple(int(v) for v in t) for t in skin.triangles])
    result = []
    for sign in (-1, 1):
        hit, normal = tree.ray_cast(Vector((*EYE_AT, 300.0 * sign)), Vector((0, 0, -sign)))[:2]
        out = np.array(normal) if normal.z * sign > 0 else -np.array(normal)
        along = np.array([0.86, 0.5, 0.0])
        along -= out * along.dot(out)
        along /= np.linalg.norm(along)
        up = np.cross(out, along)
        up *= -np.sign(up[1])
        ball = np.array(hit) - out * 5.6
        radius = 10.6

        def spot(turn: float, lift: float, size: float) -> np.ndarray:
            return ball + (along * math.sin(turn) * math.cos(lift) * 1.18 + up * math.sin(lift) + out * math.cos(turn) * math.cos(lift)) * size
        rows = np.array([[spot(t, h, radius) for t in np.linspace(-1.45, 1.45, 15)] for h in np.linspace(-1.2, 1.2, 11)])
        eye = _solid(rows, ball, {"Head": 1.0}, EYE, (0, 0, 1), False)
        eye.uvs[:, 0] = 0.5 + (rows.reshape(-1, 3) - ball).dot(along) / radius * 0.4         # Lage auf dem Auge: quer
        eye.colors[:, 0] = 0.5 + (rows.reshape(-1, 3) - ball).dot(up) / radius * 0.4         # und hoch
        result.append(eye)
        for start, edge, thick in ((1.35, 0.60, 1.2), (-1.35, -0.62, 0.9)):                  # Ober- und Unterlid
            lid = []
            for h, size in ((0.0, -1.0), (0.0, thick), (0.25, thick + 0.9), (0.6, thick + 0.4), (1.0, thick - 2.6)):
                line = []
                for t in np.linspace(-1.5, 1.5, 17):
                    rim = edge * (math.cos(t * 1.02) ** 0.75 if abs(t) < 1.5 else 0.0) if edge > 0 else edge * math.cos(t * 1.02) ** 0.9
                    line.append(spot(t, rim + (start - rim) * h, radius + size))
                lid.append(line)
            part = _solid(np.array(lid), ball, {"Head": 1.0}, COAT, (0, 0.9, 0.7), False)
            part.colors[17 * 2:, 1] = 0.5
            part.colors[17 * 3:, 1] = 0.2
            result.append(part)
        lashes = []
        for k, t in enumerate(np.linspace(-0.85, 1.0, 11)):
            root = spot(t, 0.60 * math.cos(t) ** 0.75, radius + 1.2)
            tip = root + (out * 0.9 - up * 0.35 + along * 0.35 * t) * 7.0
            wide = along * 0.6
            lashes.append((np.array([root - wide, root + wide, tip]), np.array([[0, 1, 2]])))
        points = np.vstack([p for p, _f in lashes])
        faces = np.vstack([f + 3 * k for k, (_p, f) in enumerate(lashes)])
        faces = np.vstack([faces, faces[:, ::-1]])
        result.append(Part(points, np.tile(up, (len(points), 1)), faces, [{"Head": 1.0}] * len(points),
                           np.column_stack([points[:, 2] * 0.0025 + 0.5, np.zeros(len(points))]), np.tile([0.0, 1.0, 0.4], (len(points), 1))))
    return result


def ears() -> list[Part]:
    """Tütenförmige Ohren, vorn offen, innen dunkel."""
    result = []
    for letter, sign in (("L", -1), ("R", 1)):
        root, tip = np.array([1080.0, 82.0, 25.0 * sign]), np.array([1091.0, 14.0, 34.0 * sign])
        up = (tip - root) / np.linalg.norm(tip - root)
        out = np.array([0.80, 0.0, 0.60 * sign])                              # dorthin öffnet sich das Ohr
        out -= up * out.dot(up)
        out /= np.linalg.norm(out)
        across = np.cross(up, out)
        shells = []
        for inset in (0.0, 1.8):
            rows = []
            for t in np.linspace(0, 1, 13):
                wide = 14.5 * (0.70 + 0.30 * math.sin(min(t / 0.42, 1.0) * math.pi / 2)) * max(1 - max(t - 0.42, 0) / 0.58, 0) ** 0.72 + 0.4
                opening = math.radians(172 - 62 * float(soft(0.02, 0.32, np.array(t))) + 20 * max(t - 0.6, 0))
                bend = -out * 6.0 * math.sin(t * math.pi) + across * 0
                center = root + (tip - root) * t + bend + across * (-sign) * 4.0 * t * t
                rows.append([center + (across * math.sin(a) * max(wide - inset, 0.1) - out * math.cos(a) * max(wide - inset, 0.1) * 0.92)
                             for a in np.linspace(-opening, opening, 17)])
            shells.append(np.array(rows))
        outer, inner = shells
        center = (root + tip) / 2
        back = _solid(outer, center + out * 10, {f"Ear{letter}": 1.0}, COAT, (0, 0.0, 0.95), False)
        front = _solid(inner, center + out * 10, {f"Ear{letter}": 1.0}, EAR, (0, 0.8, 0.45), False)
        front.normals, front.triangles = -front.normals, front.triangles[:, ::-1]
        front.colors[:, 2] = np.repeat(np.linspace(0.12, 0.85, 13), 17)
        rim = np.stack([np.vstack([outer[:, 0], outer[::-1, -1]]), np.vstack([inner[:, 0], inner[::-1, -1]])])
        edge = _solid(rim, center - out * 30, {f"Ear{letter}": 1.0}, COAT, (0.5, 0.35, 0.9), False)
        for part in (back, front, edge):
            for i, point in enumerate(part.points):                           # Ansatz bleibt am Kopf
                t = float(soft(0.0, 0.25, np.array((point - root).dot(up) / np.linalg.norm(tip - root))))
                part.weights[i:i + 1] = [{f"Ear{letter}": t, "Head": 1 - t} if t < 1 else {f"Ear{letter}": 1.0}]
        result += [back, front, edge]
    return result


# ---------------------------------------------------------------------------------------------- Haar

class Hair:
    """Mähne, Schopf, Schweif und Behang aus einzelnen Strähnen. Die feinen Haare darin malt horse_hair.gdshader."""

    def __init__(self, skin: Part, tail: Tube) -> None:
        self.rng = random.Random(11)
        self.skin = skin
        self.tree = BVHTree.FromPolygons([tuple(p) for p in skin.points], [tuple(int(v) for v in t) for t in skin.triangles])
        self.near = KDTree(len(skin.points))
        for index, point in enumerate(skin.points):
            self.near.insert(point, index)
        self.near.balance()
        self.tail = body.refine(tail.rows)
        self.tail_parts = body.all_tubes([tail])
        self.points: list[np.ndarray] = []
        self.normals: list[np.ndarray] = []
        self.faces: list[np.ndarray] = []
        self.uvs: list[np.ndarray] = []
        self.colors: list[np.ndarray] = []
        self.weights: list[dict[str, float]] = []
        self.count = 0

    def push_out(self, point: np.ndarray, gap: float) -> tuple[np.ndarray, np.ndarray]:
        """Hält einen Punkt mindestens «gap» über der Haut."""
        place, normal, _i, _d = self.tree.find_nearest(Vector(point))
        place, normal = np.array(place), np.array(normal)
        height = (point - place).dot(normal)
        return (point + normal * (gap - height) if height < gap else point), normal

    def strand(self, line: list[np.ndarray], normals: list[np.ndarray], wide: float, bones, light: float = 1.0, fine: float = 1.0) -> None:
        """Ein Band mit drei Punkten quer, zur Spitze schmaler. bones: Funktion Punkt → Gewichte."""
        count, seed = len(line), self.rng.random()
        points, sides, uvs, colors = [], [], [], []
        for i, (point, normal) in enumerate(zip(line, normals)):
            t = i / (count - 1)
            along = line[min(i + 1, count - 1)] - line[max(i - 1, 0)]
            across = np.cross(along, normal)
            across /= max(np.linalg.norm(across), 1e-6)
            half = wide * 0.5 * (0.75 + 0.25 * math.sin(min(t * 2.5, 1) * math.pi / 2)) * (1 - 0.55 * t ** 2.5)
            for u in (-1.0, 0.0, 1.0):
                points.append(point + across * half * u + normal * (0.9 if u == 0 else -half * 0.16))
                sides.append(normal + across * u * 0.55)
                uvs.append((0.5 + u * 0.5, t))
                colors.append((seed, fine, light * (0.62 + 0.38 * float(soft(0.0, 0.35, np.array(t))))))
        points = np.array(points)
        sides = np.array(sides)
        self.points.append(points)
        self.normals.append(sides / np.linalg.norm(sides, axis=1, keepdims=True))
        self.faces.append(_grid(points.reshape(count, 3, 3), False) + self.count)
        self.uvs.append(np.array(uvs))
        self.colors.append(np.array(colors))
        self.weights += [bones(p) for p in points]
        self.count += len(points)

    def skin_bones(self, point: np.ndarray) -> dict[str, float]:
        return self.skin.weights[self.near.find(Vector(point))[1]]

    def tail_bones(self, point: np.ndarray) -> dict[str, float]:
        best = np.linalg.norm(self.tail[:, :3] - point, axis=1).argmin() / body.BETWEEN
        _index, _rows, bones, borders = self.tail_parts[0]
        return body._along(best, bones, borders)

    def crest(self, t: float) -> np.ndarray:
        """Oberkante des Halses vom Genick (0) zum Widerrist (1)."""
        line = np.array([(1078, 66), (1048, 74), (1016, 100), (980, 137), (942, 180), (912, 214), (892, 236)], dtype=float)
        at = t * (len(line) - 1)
        low = min(int(at), len(line) - 2)
        s, y = line[low] + (line[low + 1] - line[low]) * (at - low)
        hit = self.tree.ray_cast(Vector((s - 40, y - 45, 0)), Vector((0.66, 0.75, 0)))[0]
        return np.array(hit) if hit is not None else np.array([s, y, 0.0])

    def fall(self, root: np.ndarray, push: np.ndarray, length: float, gap: float, steps: int, wave: float) -> tuple[list, list]:
        """Lässt eine Strähne über die Haut fallen: erst weg vom Kamm, dann nach unten."""
        line, normals = [], []
        point, way = root.copy(), push / np.linalg.norm(push)
        phase = self.rng.uniform(0, math.tau)
        for i in range(steps):
            t = i / (steps - 1)
            placed, normal = self.push_out(point, gap * (0.35 + 0.65 * min(t * 3, 1)))
            line.append(placed)
            normals.append(normal)
            point = placed + way * length / (steps - 1)
            point[0] += math.sin(phase + t * 5.0) * wave
            way = way * 0.45 + np.array([0.0, 1.0, 0.0]) * 0.55
            way /= np.linalg.norm(way)
        return line, normals

    def add_mane(self) -> None:
        rng = self.rng
        for layer, (count, gap, wide) in enumerate(((44, 1.6, 17), (52, 3.6, 12), (56, 5.6, 8))):
            for k in range(count):
                t = (k + rng.uniform(0.1, 0.9)) / count
                root = self.crest(t)
                sign = 1.0 if layer < 2 or rng.random() < 0.94 else -1.0       # die Mähne fällt nach rechts
                length = (84 + 78 * math.sin(math.pi * min(0.18 + t * 0.80, 1.0))) * rng.uniform(0.66, 1.12)
                push = np.array([-0.12 + rng.uniform(-0.12, 0.12), -0.18 + 0.10 * layer, sign])
                line, normals = self.fall(root + np.array([0, 1.0, -3.0 * sign]), push, length, gap, 8, rng.uniform(0.6, 2.4))
                self.strand(line, normals, wide * rng.uniform(0.8, 1.2), self.skin_bones, 0.72 + 0.14 * layer)
        for k in range(40):                                                     # kurzes Haar auf der anderen Seite deckt den Kamm
            root = self.crest((k + rng.uniform(0.2, 0.8)) / 40)
            line, normals = self.fall(root + np.array([0, 0, 3.0]), np.array([-0.1, -0.2, -1.0]), rng.uniform(34, 70), 1.4, 5, 1.0)
            self.strand(line, normals, 14, self.skin_bones, 0.75)

    def add_forelock(self) -> None:
        rng = self.rng
        for k in range(22):
            side_way = rng.uniform(-1, 1)
            root = np.array([FORELOCK_ROOT[0] + rng.uniform(-8, 8), FORELOCK_ROOT[1] - 1, side_way * 9.0])
            root, _normal = self.push_out(root, 0.5)
            line, normals = self.fall(root, np.array([1.0, 0.35, side_way * 0.55]), rng.uniform(58, 92), 1.4 + 0.14 * k, 8, 0.8)
            self.strand(line, normals, rng.uniform(9, 14), lambda _p: {"Head": 1.0}, 0.75 + 0.01 * k)

    def add_tail(self) -> None:
        rng = self.rng
        for layer, (count, spread, wide) in enumerate(((34, 0.55, 20), (44, 0.90, 15), (48, 1.15, 10))):
            for k in range(count):
                angle = math.tau * (k + rng.uniform(0.0, 0.8)) / count
                start = rng.uniform(0.0, 0.30) if layer else rng.uniform(0.0, 0.42)
                end = rng.uniform(0.86, 1.08)
                phase, wave = rng.uniform(0, math.tau), rng.uniform(0.5, 2.6)
                line, normals = [], []
                for i in range(9):
                    t = i / 8
                    at = start + (end - start) * t
                    row = self._tail_row(at)
                    full = 1.0 + 0.9 * math.sin(min(at, 1.0) * math.pi * 0.86) * spread
                    size = (0.45 + 0.55 * min(t * 5, 1)) * spread * full * (np.linalg.norm(row[6:]))
                    turn = angle + 0.22 * math.sin(phase + t * 3.0)
                    out = np.array([math.cos(turn) * 0.82, 0.0, math.sin(turn)])
                    line.append(row[:3] + out * size + np.array([math.sin(phase + t * 6) * wave, 0, math.cos(phase + t * 5) * wave]))
                    normals.append(out / np.linalg.norm(out))
                self.strand(line, normals, wide * rng.uniform(0.8, 1.2), self.tail_bones, 0.62 + 0.18 * layer)

    def _tail_row(self, at: float) -> np.ndarray:
        """Querschnitt des Schweifs an dieser Stelle, unten etwas verlängert und nicht ganz spitz."""
        place = min(at, 1.0) * (len(self.tail) - 1)
        low = min(int(place), len(self.tail) - 2)
        row = self.tail[low] + (self.tail[low + 1] - self.tail[low]) * (place - low)
        row = row.copy()
        row[1] += max(at - 1.0, 0.0) * 380.0
        size = max(np.linalg.norm(row[6:]), 8.0)
        row[6:] = np.array([0, 0, size])
        return row

    def add_feathers(self) -> None:
        """Behang hinter den Fesseln."""
        rng = self.rng
        for s, l, letter_bone in ((942, 50, "Front"), (481, 57, "Hind")):
            for letter, sign in (("L", -1), ("R", 1)):
                for k in range(9):
                    aside = (k - 4) / 4
                    root = np.array([s + 5 + 7 * abs(aside), 774 + rng.uniform(-6, 6), sign * l + aside * 12])
                    root, _n = self.push_out(root, 0.4)
                    line, normals = self.fall(root, np.array([-0.55, 0.8, aside * 0.35]), rng.uniform(24, 36), 1.2, 4, 0.3)
                    self.strand(line, normals, 8, lambda _p, bone=f"{letter_bone}{letter}Foot": {bone: 1.0}, 0.8)

    def finish(self) -> Part:
        return Part(np.vstack(self.points), np.vstack(self.normals), np.vstack(self.faces), self.weights, np.vstack(self.uvs), np.vstack(self.colors), "horse_hair")


def tail_core(tail: Tube) -> Part:
    """Fester Kern im Schweif, damit man nicht hindurchsieht."""
    rows = body.refine(tail.rows)[::4]
    grid = np.array([[row[:3] + np.array([math.cos(a) * 0.8, 0, math.sin(a)]) * np.linalg.norm(row[6:]) * 0.72 for a in np.linspace(0, math.tau, 10, endpoint=False)]
                     for row in rows])
    part = _solid(grid, rows[len(rows) // 2][:3], {"Tail1": 1.0}, 0.0, (0.5, 0.0, 0.5))
    _index, _rows, bones, borders = body.all_tubes([tail])[0]
    part.weights = [body._along(i * 4 / body.BETWEEN, bones, borders) for i in range(len(rows)) for _k in range(10)]
    part.uvs = np.column_stack([np.tile(np.linspace(0, 1, 10), len(rows)), np.repeat(np.linspace(0, 0.4, len(rows)), 10)])
    part.material = "horse_hair"
    return part


def all_parts(tubes: list[Tube]) -> list[Part]:
    skin = build_skin(tubes)
    paint(skin)
    hair = Hair(skin, tubes[-1])
    hair.add_mane()
    hair.add_forelock()
    hair.add_tail()
    hair.add_feathers()
    return [skin, *hooves(), *eyes(skin), *ears(), tail_core(tubes[-1]), hair.finish()]
