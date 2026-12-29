# Baut Tierkörper aus «Schläuchen»: Jeder Schlauch ist eine Reihe von Querschnitten, abgelesen aus dem Konzeptblatt.
# Alle Schläuche verschmelzen zu einer glatten Haut. Läuft IN Blender. Farbe: animal_coat.py, Bewegung: animal_moves.py
#
# Masse in Bildpunkten des Blattes: s nach rechts in der Seitenansicht (= vorn beim Tier), y nach unten,
# l seitlich ab Körpermitte. In allen drei Ansichten hat dieselbe Stelle dasselbe y.

import math
import random
from dataclasses import dataclass, field

import bmesh
import bpy
import numpy as np
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

VOXEL: float = 2.2              # Feinheit der Haut in Bildpunkten
BETWEEN: int = 8                # Zwischenschritte von Querschnitt zu Querschnitt
SIDES: int = 24


@dataclass
class Tube:
    """rows: je Querschnitt Mitte, halbe Höhe und halbe Breite als Vektoren (s, y, l), also 9 Zahlen."""
    rows: np.ndarray
    bones: list[str]            # Knochenkette entlang des Schlauchs; * steht für L und R
    mirrored: bool = False      # auch auf der anderen Seite (Beine, Ohren)
    faces_front: bool = False   # Farbe nur aus der Vorder- und Rückansicht (Ohren)
    borders: list[float] = field(default_factory=list)      # ab diesem Querschnitt übernimmt der nächste Knochen
    like: int = -1              # zählt für die Farbe als dieser andere Schlauch (Zehen zum Bein, Muskeln zum Rumpf)

    @property
    def is_apart(self) -> bool:
        """Schwänze bekommen eine eigene Haut, sonst wachsen sie mit den Beinen zusammen."""
        return self.bones[0].startswith("Tail")

    def find_borders(self, joints: dict[str, tuple[float, float]]) -> None:
        """Legt fest, wo ein Knochen in den nächsten übergeht: beim Querschnitt, der dem Gelenk am nächsten liegt."""
        fine = refine(self.rows)
        self.borders = [float(np.hypot(fine[:, 0] - joints[bone][0], fine[:, 1] - joints[bone][1]).argmin()) / BETWEEN
                        for bone in self.bones[1:]]


def side(stations: list[tuple], bones: list[str], at: float | None = None) -> Tube:
    """Querschnitte in der Seitenansicht: von (s0, y0) bis (s1, y1), halbe Breite w, optional Abstand l von der Mitte."""
    rows = [[(s0 + s1) / 2, (y0 + y1) / 2, rest[0] if rest else (at or 0.0), (s1 - s0) / 2, (y1 - y0) / 2, 0, 0, 0, w]
            for s0, y0, s1, y1, w, *rest in stations]
    return Tube(np.array(rows, dtype=float), list(bones), at is not None)


def front(stations: list[tuple], bones: list[str]) -> Tube:
    """Querschnitte in der Vorderansicht: von (l0, y0) bis (l1, y1), an der Stelle s mit halber Dicke d. Für Ohren."""
    rows = [[s, (y0 + y1) / 2, (l0 + l1) / 2, 0, (y1 - y0) / 2, (l1 - l0) / 2, d, 0, 0] for l0, y0, l1, y1, s, d in stations]
    return Tube(np.array(rows, dtype=float), list(bones), True, True)


def path(points: list[tuple], bones: list[str], mirrored: bool = True) -> Tube:
    """Runder Schlauch entlang von Punkten (s, y, l, Radius). Für Hörner, Zehen, dünne Beine."""
    data = np.array(points, dtype=float)
    along = np.gradient(data[:, :3], axis=0)
    along /= np.linalg.norm(along, axis=1, keepdims=True)
    helper = np.where(np.abs(along[:, 2:3]) > 0.8, [[0.0, 1.0, 0.0]], [[0.0, 0.0, 1.0]])
    first = np.cross(along, helper)
    first /= np.linalg.norm(first, axis=1, keepdims=True)
    second = np.cross(along, first)
    return Tube(np.hstack([data[:, :3], first * data[:, 3:], second * data[:, 3:]]), list(bones), mirrored)


def knob(s: float, y: float, l: float, size: tuple[float, float, float], bone: str, like: int, tilt: float = 0.0) -> Tube:
    """Eine Wölbung unter der Haut, beidseitig: Muskel oder Knochen. size: halbe Ausdehnung nach vorn, hoch und seitlich."""
    turn = math.radians(tilt)
    along, up = np.array([math.cos(turn), math.sin(turn), 0.0]), np.array([-math.sin(turn), math.cos(turn), 0.0])
    rows = []
    for t in (-0.85, -0.5, 0.0, 0.5, 0.85):
        wide = math.sqrt(1 - t * t)
        rows.append(np.concatenate([np.array([s, y, l]) + along * size[0] * t, up * size[1] * wide, [0, 0, size[2] * wide]]))
    return Tube(np.array(rows), [bone], True, like=like)


def refine(rows: np.ndarray) -> np.ndarray:
    """Weiche Kurve durch alle Querschnitte (Catmull-Rom)."""
    ends = np.vstack([2 * rows[0] - rows[1], rows, 2 * rows[-1] - rows[-2]])
    result = []
    for i in range(len(rows) - 1):
        a, b, c, d = ends[i:i + 4]
        for t in np.linspace(0, 1, BETWEEN, endpoint=False):
            result.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(result + [rows[-1]])


def mirror(rows: np.ndarray) -> np.ndarray:
    return rows * np.array([1, 1, -1] * 3)


def _capped(rows: np.ndarray) -> np.ndarray:
    """Runde Enden: hinter dem letzten Querschnitt noch zwei kleinere."""
    def cap(row: np.ndarray, inner: np.ndarray) -> list[np.ndarray]:
        out = row[:3] - inner[:3]
        out /= max(np.linalg.norm(out), 1e-6)
        length = 0.35 * min(np.linalg.norm(row[3:6]), np.linalg.norm(row[6:]))
        return [np.concatenate([row[:3] + out * length * step, row[3:] * size]) for step, size in ((0.6, 0.78), (0.95, 0.35))]
    start, end = cap(rows[0], rows[1]), cap(rows[-1], rows[-2])
    return np.vstack([start[::-1], rows, end])


def _add_tube(mesh: bmesh.types.BMesh, rows: np.ndarray) -> None:
    rings = []
    for row in _capped(rows):
        rings.append([mesh.verts.new((row[:3] + row[3:6] * math.cos(a) + row[6:] * math.sin(a)) / 100.0)
                      for a in np.linspace(0, 2 * math.pi, SIDES, endpoint=False)])
    for low, high in zip(rings, rings[1:]):
        for k in range(SIDES):
            mesh.faces.new([low[k], low[(k + 1) % SIDES], high[(k + 1) % SIDES], high[k]])
    mesh.faces.new(rings[0][::-1])
    mesh.faces.new(rings[-1])


@dataclass
class Skin:
    """Fertige Haut: Netz in Bildpunkten und je Ecke der nächste Schlauch und die Knochengewichte."""
    points: np.ndarray                                  # (n, 3) als s, y, l
    normals: np.ndarray
    triangles: np.ndarray
    tube_of: np.ndarray
    weights: list[dict[str, float]]
    source: np.ndarray = field(default=None)            # Stelle in der Seitenansicht, falls nicht am eigenen Ort (Flügel)


def all_tubes(tubes: list[Tube]) -> list[tuple[int, np.ndarray, list[str], list[float]]]:
    """Alle Schläuche fein unterteilt, gespiegelte doppelt, mit den richtigen Knochennamen."""
    result = []
    for index, tube in enumerate(tubes):
        fine = refine(tube.rows)
        if not tube.mirrored:
            result.append((index, fine, tube.bones, tube.borders))
            continue
        for letter, rows in (("R", fine), ("L", mirror(fine))):
            result.append((index, rows, [b.replace("*", letter) for b in tube.bones], tube.borders))
    return result


def build_skin(tubes: list[Tube], triangle_count: int, wool: int | None = None) -> Skin:
    """Verschmilzt die Schläuche. wool: Nummer des Schlauchs, der Locken bekommt (Schaf)."""
    parts = all_tubes(tubes)
    together = [part for part in parts if not tubes[part[0]].is_apart]
    apart = [[part] for part in parts if tubes[part[0]].is_apart]
    for_tail = 0.13
    skin = _melt(together, round(triangle_count * (1 - for_tail * len(apart))), wool)
    for group in apart:
        tail = _melt(group, round(triangle_count * for_tail), None)
        skin = Skin(np.vstack([skin.points, tail.points]), np.vstack([skin.normals, tail.normals]),
                    np.vstack([skin.triangles, tail.triangles + len(skin.points)]),
                    np.concatenate([skin.tube_of, tail.tube_of]), skin.weights + tail.weights)
    skin.source = skin.points[:, :2].copy()
    skin.tube_of = np.array([tube.like if tube.like >= 0 else i for i, tube in enumerate(tubes)])[skin.tube_of]
    return skin


def bare_points(skin: Skin, tubes: list[Tube], wool: int, amount: np.ndarray, size: float = 0.84) -> np.ndarray:
    """Die Haut unter der Wolle: dieselben Ecken, aber ohne Locken und auf schmalerem Rumpf und Hals (Form «Shorn»).
    amount: 0 = bleibt, wo es ist (Kopf, Beine), 1 = ganz geschoren."""
    slim = [Tube(np.hstack([tube.rows[:, :3], tube.rows[:, 3:] * (size if i in (wool, wool + 1) else 1.0)]), tube.bones, tube.mirrored, tube.faces_front)
            for i, tube in enumerate(tubes)]
    under = _melt([part for part in all_tubes(slim) if not tubes[part[0]].is_apart], 10 ** 7, None)
    tree = BVHTree.FromPolygons([tuple(p) for p in under.points], [tuple(int(v) for v in t) for t in under.triangles])
    result = skin.points.copy()
    for i in np.flatnonzero(amount > 0.0):
        spot = tree.find_nearest(tuple(skin.points[i]))[0]
        result[i] += (np.array(spot) - skin.points[i]) * amount[i]
    return result


def _melt(parts: list, triangle_count: int, wool: int | None) -> Skin:
    work = bmesh.new()
    for index, rows, _bones, _borders in parts:
        _add_tube(work, rows)
        if index == wool:
            _add_curls(work, rows)
    mesh = bpy.data.meshes.new("Skin")
    work.to_mesh(mesh)
    work.free()
    obj = bpy.data.objects.new("Skin", mesh)
    bpy.context.scene.collection.objects.link(obj)
    remesh = obj.modifiers.new("Remesh", "REMESH")
    remesh.mode, remesh.voxel_size, remesh.use_smooth_shade = "VOXEL", VOXEL / 100.0, True
    smooth = obj.modifiers.new("Smooth", "SMOOTH")
    smooth.factor, smooth.iterations = 0.5, 9
    _apply(obj)
    dense = KDTree(len(obj.data.vertices))
    dense_normals = [v.normal.copy() for v in obj.data.vertices]
    for vertex in obj.data.vertices:
        dense.insert(vertex.co, vertex.index)
    dense.balance()
    decimate = obj.modifiers.new("Decimate", "DECIMATE")
    decimate.ratio = min(1.0, triangle_count / (len(obj.data.polygons) * 2))
    _apply(obj)
    work = bmesh.new()
    work.from_mesh(obj.data)
    bmesh.ops.triangulate(work, faces=work.faces)
    work.verts.ensure_lookup_table()
    work.normal_update()
    points = np.array([v.co[:] for v in work.verts]) * 100.0
    normals = np.array([dense_normals[dense.find(v.co)[1]][:] for v in work.verts])     # weiche Schattierung des feinen Netzes
    triangles = np.array([[v.index for v in f.verts] for f in work.faces])
    work.free()
    bpy.data.objects.remove(obj)
    middle = points.mean(axis=0)
    if ((points - middle) * normals).sum() < 0:
        normals, triangles = -normals, triangles[:, ::-1]
    tube_of, weights = _weigh(points, parts)
    a, b, c = (points[triangles[:, k]] for k in range(3))
    against = (np.cross(b - a, c - a) * normals[triangles].mean(axis=1)).sum(axis=1) < 0
    print(f"[animal] umgeklappte Dreiecke: {against.sum()}")
    return Skin(points, normals, triangles, tube_of, weights)


def _apply(obj: bpy.types.Object) -> None:
    graph = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(obj.evaluated_get(graph))
    obj.modifiers.clear()
    obj.data = mesh


def _add_curls(work: bmesh.types.BMesh, rows: np.ndarray) -> None:
    """Locken: viele kleine Kugeln, die halb aus dem Körper schauen."""
    rng = random.Random(4)
    for _ in range(1300):
        row = rows[rng.randrange(len(rows))]
        angle = rng.uniform(0, 2 * math.pi)
        spot = (row[:3] + (row[3:6] * math.cos(angle) + row[6:] * math.sin(angle)) * 0.95) / 100.0
        made = bmesh.ops.create_icosphere(work, subdivisions=2, radius=rng.uniform(0.10, 0.17))
        bmesh.ops.translate(work, verts=made["verts"], vec=spot)


def _weigh(points: np.ndarray, parts: list) -> tuple[np.ndarray, list[dict[str, float]]]:
    """Welcher Schlauch liegt am nächsten, und welche Knochen bewegen die Stelle? Wo sich Schläuche treffen, gemischt."""
    closeness, places = [], []
    for _index, rows, _bones, _borders in parts:
        away = points[:, None, :] - rows[None, :, :3]
        high, wide = rows[:, 3:6], rows[:, 6:]
        high_size, wide_size = np.linalg.norm(high, axis=1) + 1e-6, np.linalg.norm(wide, axis=1) + 1e-6
        axis = np.cross(high, wide)
        axis /= np.linalg.norm(axis, axis=1, keepdims=True) + 1e-9
        u = (away * (high / high_size[:, None])).sum(axis=2) / high_size
        v = (away * (wide / wide_size[:, None])).sum(axis=2) / wide_size
        w = (away * axis).sum(axis=2) / np.minimum(high_size, wide_size)
        distance = u ** 2 + v ** 2 + w ** 2
        best = distance.argmin(axis=1)
        closeness.append(np.sqrt(distance[np.arange(len(points)), best]))
        places.append(best / BETWEEN)
    closeness = np.array(closeness)
    share = 1.0 / np.maximum(closeness, 0.35) ** 8
    share /= share.sum(axis=0)
    weights = []
    for i in range(len(points)):
        found: dict[str, float] = {}
        for part, (_index, _rows, bones, borders) in enumerate(parts):
            if share[part, i] < 0.03:
                continue
            for bone, weight in _along(places[part][i], bones, borders).items():
                found[bone] = found.get(bone, 0.0) + weight * share[part, i]
        top = sorted(found.items(), key=lambda item: -item[1])[:4]
        total = sum(weight for _bone, weight in top)
        weights.append({bone: weight / total for bone, weight in top})
    return np.array([parts[k][0] for k in closeness.argmin(axis=0)]), weights


def _along(place: float, bones: list[str], borders: list[float]) -> dict[str, float]:
    result, rest = {}, 1.0
    for bone, border in zip(bones, borders):
        t = min(max((place - border + 0.45) / 0.9, 0.0), 1.0)
        t = t * t * (3 - 2 * t)
        result[bone] = result.get(bone, 0.0) + rest * (1 - t)
        rest *= t
    result[bones[-1]] = result.get(bones[-1], 0.0) + rest
    return result


def add_spikes(skin: Skin, count: int, is_spiky, length: float, width: float) -> None:
    """Stacheln (Igel): kleine Pyramiden, schräg nach hinten."""
    rng = random.Random(7)
    a, b, c = (skin.points[skin.triangles[:, k]] for k in range(3))
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    middle = (a + b + c) / 3
    area *= np.array([is_spiky(*p) for p in middle])
    chosen = rng.choices(range(len(area)), weights=area, k=count)
    points, normals, triangles, weights = [], [], [], []
    for index in chosen:
        corner = skin.triangles[index]
        share = np.array([rng.random() for _ in range(3)])
        base = (skin.points[corner] * (share / share.sum())[:, None]).sum(axis=0)
        normal = skin.normals[corner].mean(axis=0)
        direction = normal + np.array([-0.75, 0.12, 0.0])
        direction /= np.linalg.norm(direction)
        across = np.cross(normal, direction)
        across /= np.linalg.norm(across) + 1e-6
        first = len(skin.points) + len(points)
        tip = base + direction * length * rng.uniform(0.8, 1.15)
        points += [base - across * width - normal * 4, base + across * width - normal * 4, base + normal * width * 1.3, tip]
        normals += [normal - across, normal + across, normal, normal]
        triangles += [[first, first + 2, first + 3], [first + 2, first + 1, first + 3]]
        weights += [skin.weights[corner[0]]] * 4
    add_points(skin, np.array(points), np.array(normals), np.array(triangles), weights)


def add_points(skin: Skin, points: np.ndarray, normals: np.ndarray, triangles: np.ndarray, weights: list,
               source: np.ndarray | None = None) -> None:
    """Hängt ein eigenes Netz an die Haut. source: von dieser Stelle der Seitenansicht kommt die Farbe."""
    normals = normals / np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-6)
    a, b, c = (points[triangles[:, k] - len(skin.points)] for k in range(3))
    flip = (np.cross(b - a, c - a) * normals[triangles[:, 0] - len(skin.points)]).sum(axis=1) < 0
    triangles = np.where(flip[:, None], triangles[:, ::-1], triangles)
    skin.points = np.vstack([skin.points, points])
    skin.normals = np.vstack([skin.normals, normals])
    skin.triangles = np.vstack([skin.triangles, triangles])
    skin.tube_of = np.concatenate([skin.tube_of, np.full(len(points), -1 if source is None else -2)])
    skin.source = np.vstack([skin.source, points[:, :2] if source is None else source])
    skin.weights += weights


def tree_of(skin: Skin) -> BVHTree:
    return BVHTree.FromPolygons([tuple(p) for p in skin.points], [tuple(t) for t in skin.triangles])
