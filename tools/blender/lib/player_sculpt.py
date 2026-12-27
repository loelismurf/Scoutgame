# Fein modellierte Körperteile der Spielfigur (läuft IN Blender): Hände, Ohren, Füsse, Gesichtsform und Muskeln.
#
# Hände, Ohren und Füsse entstehen wie aus Knete: Kapseln und Kugeln werden weich verschmolzen (Abstandsfunktion, «SDF»),
# OpenVDB macht daraus ein Netz, Blender verkleinert es auf die gewünschte Anzahl Dreiecke. Aus derselben Funktion kommt die
# Schattierung in Falten und Mulden (Eckenfarbe). Masse in Bildpixeln wie in player_kit.py (1 Pixel = rund 2 mm).

import math
from collections.abc import Callable

import bmesh
import bpy
import numpy as np
import openvdb
import player_shape as ps

SKIN_TILE: float = 26.0                          # so viele Pixel misst eine Wiederholung der Hautporen (player_skin_normal.png)
SKIN_UV, NAIL_UV = 4.0, 8.0                      # UV-Bereiche, an denen player_skin.gdshader Haut und Nägel erkennt
TONE_GAIN: float = 1.3                           # Eckenfarben sind durch diesen Wert geteilt, damit Stellen heller als die Haut sein können
SKIN_TONE = np.array([0.95, 0.905, 0.865])        # wie die glatte Haut am Hinterkopf in player_faces.png
RED = np.array([1.02, 0.84, 0.79])               # Knöchel, Fingerkuppen, Ohrränder, Knie und Ellbogen
PALM = np.array([1.10, 1.04, 1.02])
NAIL = np.array([1.16, 1.04, 1.02])
LUNULA = np.array([1.24, 1.18, 1.16])

Field = Callable[[np.ndarray], np.ndarray]


# ------------------------------------------------------------------------------------------ Bausteine

def capsule(p: np.ndarray, a, b, ra: float, rb: float | None = None) -> np.ndarray:
    """Abstand zu einem Stab von a nach b mit rundem Querschnitt (Radius ra → rb)."""
    a, b = np.asarray(a, dtype=float), np.asarray(b, dtype=float)
    along = b - a
    t = np.clip(((p - a) @ along) / max(float(along @ along), 1e-9), 0, 1)
    return np.linalg.norm(p - a - t[..., None] * along, axis=-1) - (ra + ((ra if rb is None else rb) - ra) * t)


def ellipsoid(p: np.ndarray, middle, radii) -> np.ndarray:
    scaled = (p - np.asarray(middle, dtype=float)) / np.asarray(radii, dtype=float)
    length = np.linalg.norm(scaled, axis=-1)
    slope = np.linalg.norm(scaled / np.asarray(radii, dtype=float), axis=-1)
    return length * (length - 1) / np.maximum(slope, 1e-6)


def join(a: np.ndarray, b: np.ndarray, soft: float) -> np.ndarray:
    """Weiche Vereinigung."""
    h = np.clip(0.5 + 0.5 * (b - a) / soft, 0, 1)
    return b + (a - b) * h - soft * h * (1 - h)


def cut(a: np.ndarray, b: np.ndarray, soft: float) -> np.ndarray:
    """Nimmt b weich aus a heraus."""
    return -join(-a, b, soft)


def curve(p: np.ndarray, points: list, radii: list[float]) -> np.ndarray:
    parts = [capsule(p, a, b, ra, rb) for a, b, ra, rb in zip(points, points[1:], radii, radii[1:])]
    return np.minimum.reduce(parts)


def spline(points: list, count: int) -> np.ndarray:
    """Weiche Kurve durch die Punkte (Catmull-Rom)."""
    p = np.array(points, dtype=float)
    p = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]])
    result = []
    for s in np.linspace(0, len(points) - 1 - 1e-6, count):
        i, t = int(s), s - int(s)
        a, b, c, d = p[i:i + 4]
        result.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(result)


def mesh_of(field: Field, low, high, step: float, triangles: int) -> tuple[np.ndarray, np.ndarray]:
    """Oberfläche der Abstandsfunktion als Dreiecke (Punkte, Ecken), aussen herum gegen den Uhrzeigersinn."""
    low, high = np.asarray(low, dtype=float), np.asarray(high, dtype=float)
    axes = [np.arange(a, b + step, step) for a, b in zip(low, high)]
    values = np.stack([field(np.stack(np.meshgrid([x], axes[1], axes[2], indexing="ij"), axis=-1))[0] for x in axes[0]])
    grid = openvdb.FloatGrid(4.0)
    grid.copyFromArray(np.clip(values, -4.0, 4.0).astype(np.float32))
    points, quads = grid.convertToQuads(0.0)
    points = low + points * step
    work = bmesh.new()
    corners = [work.verts.new(p) for p in points]
    for quad in quads:
        work.faces.new([corners[i] for i in quad])
    bmesh.ops.triangulate(work, faces=work.faces)
    mesh = bpy.data.meshes.new("Sculpt")
    work.to_mesh(mesh)
    work.free()
    obj = bpy.data.objects.new("Sculpt", mesh)
    bpy.context.scene.collection.objects.link(obj)
    modifier = obj.modifiers.new("Decimate", "DECIMATE")
    modifier.ratio = min(triangles / len(mesh.polygons), 1.0)
    done = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    points = np.array([v.co for v in done.vertices])
    faces = np.array([tuple(f.vertices) for f in done.polygons if len(f.vertices) == 3])
    bpy.data.objects.remove(obj)
    a, b, c = (points[faces[:, i]] for i in range(3))
    if float((a * np.cross(b, c)).sum()) < 0:
        faces = faces[:, ::-1]
    return points, faces


def normals_of(field: Field, points: np.ndarray, step: float = 0.3) -> np.ndarray:
    result = np.stack([field(points + np.eye(3)[i] * step) - field(points - np.eye(3)[i] * step) for i in range(3)], axis=1)
    return result / np.maximum(np.linalg.norm(result, axis=1, keepdims=True), 1e-6)


def hollow_shade(field: Field, points: np.ndarray, normals: np.ndarray, reach: tuple[float, ...] = (1.0, 2.5, 5.0),
                 strength: float = 0.75) -> np.ndarray:
    """Umgebungsverdeckung: In Mulden und Spalten ist die nächste Fläche näher, als es bei einer Ebene wäre."""
    closed = sum(np.clip(1 - field(points + normals * r) / r, 0, 1) for r in reach) / len(reach)
    return np.clip(1 - strength * closed, 0.25, 1)


def tinted(shade: np.ndarray, *layers: tuple[np.ndarray, np.ndarray]) -> np.ndarray:
    """Hautton je Punkt: Grundton, darüber Farbschichten (Anteil 0–1, Farbe). Schatten werden rötlich statt grau."""
    tone = np.repeat(SKIN_TONE[None, :], len(shade), axis=0)
    for amount, color in layers:
        tone = tone + (color - tone) * np.clip(amount, 0, 1)[:, None]
    return np.clip(tone * shade[:, None] ** np.array([0.75, 1.0, 1.1]) / TONE_GAIN, 0, 1)


def near(points: np.ndarray, middle, reach: float) -> np.ndarray:
    return np.exp(-(np.linalg.norm(points - np.asarray(middle, dtype=float), axis=1) / reach) ** 2)


def skin_uvs(corners: np.ndarray, base: float = SKIN_UV) -> list[tuple[float, float]]:
    """Poren-Textur auf eine Fläche: von der Seite, in die sie schaut. Ganze Wiederholungen fallen weg, das hält die Zahlen klein."""
    normal = np.abs(np.cross(corners[1] - corners[0], corners[2] - corners[0]))
    flat = np.delete(corners, int(np.argmax(normal)), axis=1) / SKIN_TILE
    flat = flat - np.floor(flat.min(axis=0)) + base
    return [(float(u), float(v)) for u, v in flat]


# ------------------------------------------------------------------------------------------ Hand

class Hand:
    """Hand in eigenen Achsen: a entlang des Arms, b zur Daumenseite (vorn), c zur Handfläche. size: Handlänge, w: halbe Breite."""

    def __init__(self, size: float, w: float) -> None:
        self.size, self.w = size, w
        self.fingers: list[tuple[np.ndarray, list[float]]] = []
        for offset, start, long, thick in ((0.76, 0.500, 0.45, 1.0), (0.26, 0.525, 0.50, 1.04), (-0.25, 0.510, 0.46, 1.0), (-0.73, 0.465, 0.365, 0.88)):
            spot, angle = np.array([size * start, w * offset, 0.6 if abs(offset) < 0.5 else 1.4]), 0.0
            joints = [spot]
            for share, bend in ((0.44, 9), (0.31, 17), (0.25, 13)):
                angle += math.radians(bend + (3 if offset < 0 else 0))
                spot = spot + size * long * share * np.array([math.cos(angle), 0.09 * offset, math.sin(angle)])
                joints.append(spot)
            self.fingers.append((np.array(joints), [r * thick * w / 17.6 for r in (4.15, 3.85, 3.45, 2.75)]))
        thumb = np.array([(0.10 * size, 0.42 * w, 2.0), (0.30 * size, 1.10 * w, 5.0), (0.445 * size, 1.38 * w, 7.5), (0.565 * size, 1.46 * w, 9.0)])
        self.thumb = (thumb, [r * w / 17.6 for r in (6.4, 4.7, 4.25, 3.2)])

    def _finger(self, p: np.ndarray, joints: np.ndarray, radii: list[float], palm_side: np.ndarray) -> np.ndarray:
        result = curve(p, list(joints), radii)
        for i in (1, 2):                                      # Gelenke etwas dicker, innen eine Beugefalte
            result = join(result, np.linalg.norm(p - joints[i], axis=-1) - radii[i] * 1.07, 0.8)
        middle = joints[2] + (joints[3] - joints[2]) * 0.72    # Fingerbeere
        result = join(result, np.linalg.norm(p - middle - palm_side * radii[3] * 0.35, axis=-1) - radii[3] * 1.02, 1.4)
        across = np.cross(joints[2] - joints[1], palm_side)
        across /= np.linalg.norm(across)
        for i in (1, 2):
            fold = joints[i] + palm_side * (radii[i] * 1.12)
            result = cut(result, capsule(p, fold - across * 3.2, fold + across * 3.2, 0.42), 0.7)
        return result

    def field(self, p: np.ndarray) -> np.ndarray:
        size, w = self.size, self.w
        palm = capsule(p * np.array([1, 0.80, 1]), (-9, 0, 0), (0.12 * size, 0, 0.3), 7.5, 7.3)     # Handgelenk, oval
        for joints, radii in self.fingers:
            root = joints[0]
            palm = join(palm, capsule(p, (0.12 * size, root[1] * 0.50, 0.2), root - (1.5, 0, 0.3), 6.9, 4.9), 4.5)
        palm = join(palm, ellipsoid(p, (0.23 * size, 0.60 * w, 3.6), (0.17 * size, 7.0, 5.6)), 4.0)     # Daumenballen
        palm = join(palm, ellipsoid(p, (0.27 * size, -0.62 * w, 3.0), (0.19 * size, 5.8, 5.2)), 4.0)    # Kleinfingerballen
        palm = cut(palm, ellipsoid(p, (0.33 * size, -0.02 * w, 11.0), (0.17 * size, 6.5, 5.0)), 4.0)    # hohle Hand
        for joints, radii in self.fingers:                    # Sehnen und Knöchel auf dem Handrücken
            root = joints[0]
            palm = join(palm, capsule(p, (0.20 * size, root[1] * 0.52, -6.3), root + (-3, 0, -3.9), 0.65, 0.95), 1.6)
            palm = join(palm, np.linalg.norm(p - root - (0, 0, -1.7), axis=-1) - radii[0] * 0.98, 2.0)
        digits = np.minimum.reduce([self._finger(p, joints, radii, np.array([-0.25, 0, 0.97])) for joints, radii in self.fingers])
        thumb = self._finger(p, *self.thumb, np.array([0.05, -0.62, 0.78]))
        return join(join(palm, digits, 1.5), thumb, 3.0)

    def build(self, triangles: int) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
        points, faces = mesh_of(self.field, (-7, -1.35 * self.w, -13), (1.10 * self.size, 1.95 * self.w, 0.42 * self.size), 0.55, triangles)
        normals = normals_of(self.field, points)
        shade = hollow_shade(self.field, points, normals, (0.8, 2.0, 3.5), 0.60)
        back = np.clip(-normals[:, 2] * 1.6, 0, 1)
        inside = np.clip(normals[:, 2] * 1.5, 0, 1)
        red, pads = np.zeros(len(points)), np.zeros(len(points))
        for joints, radii in self.fingers + [self.thumb]:
            red = np.maximum(red, near(points, joints[0], 6.5) * back * 0.75)
            red = np.maximum(red, near(points, joints[1], 4.6) * back * 0.85)
            red = np.maximum(red, near(points, joints[2], 3.6) * back * 0.6)
            pads = np.maximum(pads, near(points, joints[3], 6.0) * 0.6)
            for i, count in ((1, 3), (2, 2)):                 # Hautfältchen über den Gelenken
                along = (joints[i + 1] - joints[i - 1]) / np.linalg.norm(joints[i + 1] - joints[i - 1])
                where = (points - joints[i]) @ along
                for n in range(count):
                    shade *= 1 - 0.20 * back * np.exp(-((where - (n - (count - 1) / 2) * 1.5) / 0.45) ** 2) * near(points, joints[i], 5.0)
        size, w = self.size, self.w
        for line in ([(0.42, 0.98), (0.36, 0.45), (0.27, 0.12), (0.13, 0.10)], [(0.42, 0.95), (0.36, 0.30), (0.30, -0.35), (0.27, -0.75)],
                     [(0.49, 0.42), (0.44, 0.05), (0.42, -0.45), (0.42, -1.0)]):       # Lebens-, Kopf- und Herzlinie
            path = spline([(a * size, b * w, 0) for a, b in line], 14)
            distance = curve(points * np.array([1, 1, 0]), list(path), [0.0] * 14)
            shade *= 1 - 0.28 * inside * np.exp(-(distance / 0.75) ** 2)
        colors = tinted(shade, (inside * 0.75, PALM), (red, RED), (pads, RED))
        return points, faces, colors

    def nails(self) -> list[np.ndarray]:
        """Nägel als kleine gewölbte Platten (Reihen × Spalten × 3), letzte Reihe = freier Rand."""
        plates = []
        for number, (joints, radii) in enumerate(self.fingers + [self.thumb]):
            out = np.array([0.05, 0.62, -0.78]) if number == 4 else np.array([0.25, 0, -0.97])
            plates.append(nail_plate(joints[2], joints[3], radii[2], radii[3], out, 1.12 if number == 4 else 1.0))
        return plates


def nail_plate(start: np.ndarray, end: np.ndarray, r0: float, r1: float, out: np.ndarray, wide: float = 1.0) -> np.ndarray:
    along = (end - start) / np.linalg.norm(end - start)
    out = out - along * (out @ along)
    out /= np.linalg.norm(out)
    side = np.cross(along, out)
    long = float(np.linalg.norm(end - start))
    rows = []
    for t in np.linspace(0, 1, 7):
        reach = long * 0.52 + t * (long * 0.48 + r1 * 0.86)
        radius = float(np.interp(reach, [0, long, long + r1], [r0, r1, r1 * 0.80])) * 1.055
        half = math.radians(50) * wide * float(np.interp(t, [0, 0.16, 0.5, 0.9, 1], [0.62, 0.90, 1.0, 1.0, 0.86]))
        row = []
        for u in np.linspace(-1, 1, 9):
            lift = -0.45 if t == 0 or abs(u) == 1 else 0.0          # Ränder stecken in der Haut
            a = u * half
            bow = long * 0.05 * (u * u) * (1 if t < 0.5 else -1)     # Nagelbett und freier Rand sind gerundet
            row.append(start + along * (reach + bow) + (out * math.cos(a) + side * math.sin(a)) * (radius + lift))
        rows.append(row)
    return np.array(rows)


# ------------------------------------------------------------------------------------------ Ohr

def ear_field(p: np.ndarray) -> np.ndarray:
    """Ohrmuschel. Achsen: u nach hinten, v nach unten, w vom Kopf weg."""
    helix = spline([(5.0, 1.5, 0.6), (1.6, -3.5, 1.6), (1.6, -10, 2.4), (6.0, -15.0, 2.8), (12, -15.4, 3.2), (17, -11, 3.6), (18.2, -4, 3.6),
                    (16.6, 3.5, 3.2), (13, 9.5, 2.6), (9.5, 13.5, 2.0)], 26)
    result = curve(p, list(helix), list(np.interp(np.linspace(0, 1, 26), [0, 0.15, 0.4, 0.75, 1], [1.0, 1.7, 2.1, 1.8, 1.5])))
    shell = ellipsoid(p, (9.2, -1.5, -1.4), (9.2, 14.2, 3.8))
    result = join(result, shell, 1.6)
    result = join(result, ellipsoid(p, (6.0, 13.6, 1.4), (4.6, 5.0, 2.1)), 2.2)                    # Ohrläppchen
    fold = spline([(7.6, 9.0, 2.0), (11.6, 5.0, 2.9), (13.0, -1.0, 3.2), (11.8, -6.5, 3.0), (8.0, -10.0, 2.4)], 12)
    result = join(result, curve(p, list(fold), [1.5] * 12), 1.3)                                    # innere Falte
    result = join(result, capsule(p, (12.2, -6.0, 2.8), (13.2, -11.0, 2.4), 1.2), 1.2)
    result = join(result, ellipsoid(p, (5.0, -1.0, -4.5), (6.5, 12.0, 6.5)), 2.5)                   # Ansatz am Kopf
    result = cut(result, ellipsoid(p, (6.9, 2.6, 3.6), (4.3, 5.6, 4.6)), 1.4)                       # Muschel
    result = cut(result, ellipsoid(p, (6.6, -4.8, 3.6), (4.0, 3.2, 3.4)), 1.2)
    result = join(result, ellipsoid(p, (1.6, 3.6, 2.4), (2.0, 3.4, 2.3)), 1.2)                      # vor dem Gehörgang
    result = join(result, ellipsoid(p, (6.2, 9.4, 2.4), (2.4, 1.5, 1.6)), 1.0)
    return result


def ear(triangles: int) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    points, faces = mesh_of(ear_field, (-4, -20, -8), (22, 21, 9), 0.42, triangles)
    normals = normals_of(ear_field, points)
    shade = hollow_shade(ear_field, points, normals, (1.0, 2.5, 4.5), 0.85)
    shade *= 1 - 0.55 * near(points, (4.6, 3.4, 0.0), 3.4)                                          # Gehörgang
    rim = np.clip((points[:, 0] - 10) / 8, 0, 1) * 0.55 + near(points, (6, 14, 2), 6.0) * 0.6 + np.clip((-10 - points[:, 1]) / 6, 0, 1) * 0.4
    return points, faces, tinted(shade, (rim, RED))


# ------------------------------------------------------------------------------------------ Fuss

TOES: list[tuple[float, float, float, float]] = [(-14.5, 68.5, 6.1, 1.0), (-4.2, 69.0, 4.4, 0.9), (4.2, 66.0, 4.1, 0.9), (11.6, 61.5, 3.8, 0.9),
                                                 (18.4, 55.5, 3.6, 0.9)]


def foot_field(p: np.ndarray) -> np.ndarray:
    """Fuss: x nach aussen (Grosszehe negativ), y nach unten wie im Bild, z nach vorn."""
    result = capsule(p, (0, 756, -19), (0, 786, -20), 15.2, 14.5)
    result = join(result, ellipsoid(p, (0, 806, -31), (15.0, 17.5, 18.0)), 6)
    result = join(result, capsule(p, (0, 790, -10), (-3, 813, 40), 14.0, 9.0), 8)
    result = join(result, ellipsoid(p, (0, 815.5, 40), (23.0, 8.5, 15.0)), 7)
    result = join(result, capsule(p, (10, 813, -22), (15, 816, 36), 9.5, 8.0), 6)
    result = cut(result, ellipsoid(p, (-20, 826, 4), (12.0, 9.0, 24.0)), 6)                         # Längsgewölbe
    for x in (-13.5, 13.5):                                   # Knöchel
        result = join(result, np.linalg.norm(p - (x, 775 + (x > 0) * 3, -19), axis=-1) - 5.6, 4)
    result = join(result, capsule(p, (0, 756, -36), (0, 792, -43), 4.2, 5.0), 6)                    # Achillessehne
    toes = []
    for x, end, radius, _ in TOES:
        toe = curve(p, [(x * 0.93, 814.5, 42), (x, 814.0, end - radius * 2.6), (x, 818.4, end - radius)], [radius * 0.95, radius * 0.92, radius])
        toes.append(toe)
    result = join(result, np.minimum.reduce(toes), 2.4)
    return np.maximum(result, p[..., 1] - 824.0)                                                      # Sohle ist flach


def foot(triangles: int) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    points, faces = mesh_of(foot_field, (-32, 757, -56), (32, 828, 76), 0.8, triangles)
    normals = normals_of(foot_field, points)
    shade = hollow_shade(foot_field, points, normals, (1.0, 2.5, 5.0), 0.6)
    red = np.maximum.reduce([near(points, (x, 811, end - radius), 7.0) for x, end, radius, _ in TOES]) * 0.7
    red = np.maximum(red, near(points, (0, 808, -48), 14.0) * 0.6)
    red = np.maximum(red, np.maximum(near(points, (-19, 775, -19), 6.0), near(points, (19, 778, -19), 6.0)) * 0.5)
    return points, faces, tinted(shade, (red, RED), (np.clip(normals[:, 1], 0, 1) * 0.6, PALM))


def toe_nails() -> list[np.ndarray]:
    return [nail_plate(np.array([x, 814.0, end - radius * 2.6]), np.array([x, 818.4, end - radius]), radius * 0.92, radius,
                       np.array([0, -0.95, 0.3]), wide * 0.95) for x, end, radius, wide in TOES]


# ------------------------------------------------------------------------------------------ Gesicht

def _bump(x: np.ndarray, y: float, at: tuple[float, float], reach: tuple[float, float], power: float = 2.0) -> np.ndarray:
    return np.exp(-(np.abs((x - at[0]) / reach[0]) ** power + abs((y - at[1]) / reach[1]) ** power))


def face_relief(x: np.ndarray, y: float) -> np.ndarray:
    """Wie weit das Gesicht an der Stelle (x, y) vor oder hinter der glatten Kopfform liegt. Augen bei x ±19, y 78, Mund bei y 113."""
    ax = np.abs(x)
    # Nase: Rücken, Spitze, Flügel; unten fällt sie steil zur Oberlippe ab
    drop = 1 / (1 + math.exp((y - 102.2) / 0.75))
    ridge = float(np.interp(y, [66, 74, 82, 90, 96, 100, 103], [0.8, 2.0, 4.2, 7.0, 9.6, 9.0, 7.0]))
    wide = float(np.interp(y, [66, 74, 84, 92, 97, 102], [4.5, 3.9, 4.4, 5.2, 6.0, 5.6]))
    z = ridge * np.exp(-(ax / wide) ** 2.3) * drop
    z = z + 1.9 * _bump(ax, y, (0, 96.8), (4.0, 3.6))
    z = z + 4.0 * np.exp(-((ax - 7.6) / 2.5) ** 2) * math.exp(-((y - 98.6) / 3.3) ** 2) * drop
    z = z - 0.9 * np.exp(-((ax - 10.6) / 1.3) ** 2) * math.exp(-((y - 98.5) / 4.0) ** 2)            # Kerbe hinter dem Nasenflügel
    z = z - 2.4 * _bump(ax, y, (4.0, 102.6), (2.0, 1.1))                                              # Nasenlöcher
    # Mund: Rinne, Lippen, Mundspalte und Winkel
    z = z + 1.5 * _bump(ax, y, (0, 112), (17, 9))
    z = z - 0.7 * _bump(ax, y, (0, 106.5), (1.6, 2.6)) + 0.45 * _bump(ax, y, (2.7, 106.8), (1.1, 2.8))
    bow = 111.2 + 0.7 * np.exp(-(ax / 2.0) ** 2) + 0.010 * ax ** 2
    z = z + 1.35 * np.exp(-((y - bow) / 1.35) ** 2) * np.exp(-(ax / 9.5) ** 4)
    z = z + 1.75 * math.exp(-((y - 116.0) / 1.8) ** 2) * np.exp(-(ax / 8.0) ** 4)
    z = z - 1.15 * np.exp(-((y - 113.3 + 0.004 * ax ** 2) / 0.7) ** 2) * np.exp(-(ax / 12.5) ** 6)
    z = z - 0.9 * _bump(ax, y, (13.2, 112.8), (1.7, 1.9))
    z = z - 1.2 * _bump(ax, y, (0, 120.3), (9, 1.9)) + 1.7 * _bump(ax, y, (0, 127.5), (8.5, 4.6))   # Kinn
    # Augen: Höhle, Augapfel, Lider und Lidfalte
    z = z - 3.0 * _bump(ax, y, (17.5, 77.5), (11.5, 7.5), 2.4)
    brow_y = y
    ax, y = ps.eye_source(ax, y)
    ex = ax - 19.0
    inside = (ex / 10.2) ** 2 + ((y - 78.2) / 5.6) ** 2
    z = z + 2.5 * np.sqrt(np.clip(1 - inside, 0, 1))
    upper, lower = 74.1 + 0.045 * ex ** 2, 82.6 - 0.033 * ex ** 2
    open_x = np.exp(-(ex / 9.8) ** 6)
    z = z + 0.95 * np.exp(-((y - upper + 0.6) / 0.95) ** 2) * open_x + 0.55 * np.exp(-((y - lower - 0.5) / 0.9) ** 2) * open_x
    z = z - 0.75 * np.exp(-((y - upper + 2.7) / 0.8) ** 2) * open_x
    z = z - 0.5 * np.exp(-((y - lower - 2.8) / 1.2) ** 2) * open_x
    z = z - 0.9 * _bump(ax, y, (9.6, 79.2), (1.5, 1.5))                                               # Tränenkarunkel
    ax, y = np.abs(x), brow_y
    # Brauenbogen, Schläfen, Wangenknochen, Wangen
    z = z + 1.5 * np.exp(-((ax - 19) / 13.0) ** 4) * np.exp(-((y - 66.5 - 0.004 * (ax - 19) ** 2) / 3.6) ** 2)
    z = z - 0.8 * _bump(ax, y, (0, 67), (4.5, 4.5))
    z = z + 1.7 * _bump(ax, y, (28, 92), (8.5, 6.5)) + 0.9 * _bump(ax, y, (24, 104), (8, 7))
    z = z - 0.7 * np.exp(-((ax - 14.5 - 0.30 * (y - 101)) / 1.7) ** 2) * math.exp(-((y - 104.5) / 4.5) ** 2)   # Falte neben dem Mund
    return z


def face_shade(x: np.ndarray, y: float) -> np.ndarray:
    """Schatten in den tiefsten Stellen des Gesichts (Nasenlöcher, Kerben, Mundwinkel)."""
    ax = np.abs(x)
    dark = 0.45 * _bump(ax, y, (4.0, 102.8), (2.0, 1.1)) + 0.14 * np.exp(-((ax - 10.6) / 1.4) ** 2) * math.exp(-((y - 98.5) / 4.0) ** 2)
    dark = dark + 0.12 * _bump(ax, y, (0, 104.2), (7, 1.5)) + 0.10 * _bump(ax, y, (0, 120.0), (8, 1.8))
    return np.clip(1 - dark, 0, 1)


# ------------------------------------------------------------------------------------------ Hals, Arme und Beine

def _bell(value, middle: float, reach: float):
    return np.exp(-((value - middle) / reach) ** 2)


def arm_muscles(s: float, angles: np.ndarray, side: int) -> tuple[np.ndarray, np.ndarray]:
    """Radius-Faktor rund um den Arm und Rötung. Winkel 90° = vorn; s: 0 = Schulter, 1 = Handgelenk."""
    front, back = np.clip(np.sin(angles), 0, 1), np.clip(-np.sin(angles), 0, 1)
    outer, inner = np.clip(np.cos(angles) * side, 0, 1), np.clip(-np.cos(angles) * side, 0, 1)
    size = 1 + 0.11 * _bell(s, 0.30, 0.12) * front ** 1.4 + 0.08 * _bell(s, 0.27, 0.13) * back ** 1.4 + 0.10 * _bell(s, 0.10, 0.10) * outer
    size = size + 0.15 * _bell(s, 0.505, 0.030) * back ** 5 - 0.05 * _bell(s, 0.47, 0.035) * front ** 2           # Ellbogen, Armbeuge
    size = size + 0.12 * _bell(s, 0.62, 0.09) * outer ** 1.3 + 0.07 * _bell(s, 0.64, 0.10) * inner ** 1.3
    size = size * (1 - 0.10 * _bell(s, 1.0, 0.13) * np.abs(np.cos(angles)) ** 2)                                    # Handgelenk oval
    size = size + 0.12 * _bell(s, 0.955, 0.022) * outer ** 6                                                          # Elle
    return size, 0.75 * _bell(s, 0.505, 0.04) * back ** 3 + 0.25 * _bell(s, 0.47, 0.03) * front ** 3


def leg_muscles(y: float, angles: np.ndarray, side: int) -> tuple[np.ndarray, np.ndarray]:
    front, back = np.clip(np.sin(angles), 0, 1), np.clip(-np.sin(angles), 0, 1)
    outer, inner = np.clip(np.cos(angles) * side, 0, 1), np.clip(-np.cos(angles) * side, 0, 1)
    size = 1 + 0.13 * _bell(y, 602, 11) * front ** 3 - 0.06 * _bell(y, 620, 6) * front ** 3 - 0.05 * _bell(y, 584, 7) * front ** 2     # Kniescheibe
    size = size + 0.06 * _bell(y, 627, 6) * front ** 8 - 0.09 * _bell(y, 604, 12) * back ** 3                        # Kniekehle
    size = size + 0.11 * _bell(y, 648, 24) * (back * (0.6 + 0.6 * inner)) + 0.08 * _bell(y, 640, 22) * outer * 0.8
    size = size + 0.05 * _bell(y, 690, 40) * front ** 6 - 0.06 * _bell(y, 735, 25) * back ** 0.5 * (1 - back ** 6)
    return size, 0.75 * _bell(y, 604, 13) * front ** 2


def neck_muscles(y: float, angles: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Zusatz in Pixeln und Schatten: Kopfwender von hinter dem Ohr zum Brustbein, Kehlkopf, Schlüsselbeine."""
    turn = np.degrees(np.abs((angles - math.pi / 2 + math.pi) % math.tau - math.pi))
    muscle = float(np.interp(y, [108, 130, 158, 170], [92, 62, 21, 16]))
    lift = -0.8 + 1.7 * np.exp(-((turn - muscle) / 13.0) ** 2) - 1.2 * np.exp(-((turn - muscle * 0.52) / 11.0) ** 2) * float(np.interp(y, [112, 135], [0, 1]))
    lift = lift + 1.2 * np.exp(-(turn / 9.0) ** 2) * math.exp(-((y - 137) / 6.0) ** 2)
    lift = lift - 2.4 * np.exp(-(turn / 9.0) ** 2) * math.exp(-((y - 160) / 5.0) ** 2)
    lift = lift * float(np.interp(y, [136, 146], [1, 0])) - float(np.interp(y, [136, 146], [0, 1.6]))      # unter dem Kragen schmal
    shade = 1 - 0.10 * np.exp(-((turn - muscle * 0.52) / 11.0) ** 2) * float(np.interp(y, [112, 135], [0, 1]))
    return lift, shade
