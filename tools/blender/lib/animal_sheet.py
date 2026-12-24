# Farbe der Tiere: holt sie für jede Stelle der Haut aus der Ansicht des Konzeptblatts, die diese Stelle am besten zeigt
# (Seite, vorn oder hinten), und schreibt sie in eine eigene Textur. Läuft IN Blender.

from pathlib import Path

import bpy
import numpy as np
from animal_body import Skin, Tube, tree_of
from mathutils import Vector
from person_sheet import BACKGROUND_DIFFERENCE, flood, mt, runs


def ramp(values: np.ndarray, start: float, end: float) -> np.ndarray:
    t = np.clip((values - start) / (end - start), 0.0, 1.0)
    return t * t * (3 - 2 * t)


class AnimalSheet:
    """Drei Ansichten eines Tiers. center: Körpermitte in der Vorder- und Rückansicht (x im Bild)."""

    def __init__(self, picture: Path, center: tuple[float, float], covers: list[tuple], belly: float,
                 cut: int = 0, fringe: int = 3) -> None:
        self.rgb = mt.load(picture)[..., :3]
        similar = (1.0 - self.rgb).max(axis=2) < BACKGROUND_DIFFERENCE
        border = np.zeros_like(similar)
        border[0], border[-1], border[:, 0], border[:, -1] = True, True, True, True
        figure = ~flood(border, similar)
        if cut:                                                     # Ansichten berühren sich fast (Adler): hier trennen
            figure[:, cut] = False
        found = sorted(sorted(runs(figure.sum(axis=0) > 1, 30), key=lambda run: run[0] - run[1])[:3])
        # Heller Hintergrund, den zwei Beine ganz umschliessen, gehört auch nicht zum Tier.
        gaps = self.rgb.min(axis=2) > 0.955
        gaps[:int(belly)] = False
        figure &= ~mt.grow(gaps, 3)
        self.center = center
        self.views = []
        for number, (a, b) in enumerate(found):
            start, end = max(a - 6, 0), min(b + 6, figure.shape[1])
            known = ~mt.grow(~figure[:, start:end], fringe if number == 1 else 3) & (self.rgb[:, start:end].min(axis=2) < 0.965)
            if number == 1:                                         # Ohren vor dem Kopf übermalen (sie sind eigene Teile)
                y, x = np.mgrid[0:known.shape[0], start:end]
                for s, high, wide, tall in covers:
                    known &= ((x - s) / wide) ** 2 + ((y - high) / tall) ** 2 > 1.0
            self.views.append((mt.fill(self.rgb[:, start:end], known), start))

    def color(self, view: int, x: np.ndarray, y: np.ndarray) -> np.ndarray:
        pixels, start = self.views[view]
        return mt.sample(pixels, np.clip(x - start, 0, pixels.shape[1] - 1.01), np.clip(y, 0, pixels.shape[0] - 1.01))


def visibility(skin: Skin) -> np.ndarray:
    """Je Ecke: sieht man sie von vorn, von hinten, von der Seite (0 oder 1)?"""
    tree = tree_of(skin)
    seen = np.ones((len(skin.points), 3))
    for i, (point, normal) in enumerate(zip(skin.points, skin.normals)):
        start = Vector(point + normal * 2.5)
        for k, direction in enumerate(((1, 0, 0), (-1, 0, 0), (0, 0, 1 if point[2] >= 0 else -1))):
            seen[i, k] = tree.ray_cast(start, Vector(direction))[0] is None
    return seen


def make_uvs(skin: Skin) -> np.ndarray:
    """Wickelt die Haut ab (Smart UV Project). Ergebnis: (Dreiecke, 3, 2)."""
    mesh = bpy.data.meshes.new("Unwrap")
    mesh.from_pydata([tuple(p / 100.0) for p in skin.points], [], [tuple(int(v) for v in t) for t in skin.triangles])
    obj = bpy.data.objects.new("Unwrap", mesh)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    mesh.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.003, area_weight=0.3)
    bpy.ops.object.mode_set(mode="OBJECT")
    values = np.empty(len(mesh.loops) * 2)
    mesh.uv_layers[0].data.foreach_get("uv", values)
    bpy.data.objects.remove(obj)
    return values.reshape(-1, 3, 2)


def paint(skin: Skin, tubes: list[Tube], sheet: AnimalSheet, uvs: np.ndarray, size: int, eye: tuple | None) -> np.ndarray:
    """Die Textur. eye = (s, y in der Seitenansicht, l, y in der Vorderansicht, Radius): Dort gilt nur EINE Ansicht, und die
    Vorderansicht wird so gestreckt, dass das Auge an derselben Stelle liegt."""
    seen = visibility(skin)
    facing = np.array([tube.faces_front for tube in tubes] + [False, False])[skin.tube_of]
    direct = skin.tube_of == -2
    # Hinterbeine und Schwanz sind von vorn verdeckt, Vorderbeine von hinten: Diese Ansichten zeigen dort etwas anderes.
    seen[np.array([tube.bones[0].startswith(("Hind", "Tail")) for tube in tubes] + [False, False])[skin.tube_of], 0] = 0
    seen[np.array([tube.bones[0].startswith("Front") for tube in tubes] + [False, False])[skin.tube_of], 1] = 0
    data = np.hstack([skin.points, skin.normals, seen, facing[:, None], direct[:, None], skin.source])
    pixels, known = np.zeros((size, size, 3), dtype=np.float32), np.zeros((size, size), dtype=bool)
    stretch, use_front = 1.0, False
    if eye is not None:
        hit = tree_of(skin).ray_cast(Vector((eye[0], eye[1], 400.0)), Vector((0, 0, -1)))
        stretch, use_front = eye[2] / hit[0].z, abs(hit[1].x) > 0.62
        print(f"[animal] Auge: seitlich {hit[0].z:.0f} statt {eye[2]:.0f}, Ansicht {'vorn' if use_front else 'Seite'}")
    for corner, uv in zip(skin.triangles, uvs):
        spots = np.column_stack([uv[:, 0] * size - 0.5, (1 - uv[:, 1]) * size - 0.5])
        x0, y0 = np.floor(spots.min(axis=0) - 1).astype(int)
        x1, y1 = np.ceil(spots.max(axis=0) + 2).astype(int)
        gx, gy = np.meshgrid(np.arange(max(x0, 0), min(x1, size)), np.arange(max(y0, 0), min(y1, size)))
        (ax, ay), (bx, by), (cx, cy) = spots
        area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
        if abs(area) < 1e-6 or gx.size == 0:
            continue
        v = ((gx - ax) * (cy - ay) - (cx - ax) * (gy - ay)) / area
        w = ((bx - ax) * (gy - ay) - (gx - ax) * (by - ay)) / area
        inside = (v > -0.02) & (w > -0.02) & (v + w < 1.02)
        if not inside.any():                                        # winziges Dreieck: wenigstens den nächsten Bildpunkt
            nearest = np.argmin((gx - spots[:, 0].mean()) ** 2 + (gy - spots[:, 1].mean()) ** 2)
            inside = np.zeros_like(inside)
            inside.flat[nearest] = True
            v, w = np.full(v.shape, 1 / 3), np.full(w.shape, 1 / 3)
        v, w, gx, gy = v[inside], w[inside], gx[inside], gy[inside]
        values = data[corner[0]] * (1 - v - w)[:, None] + data[corner[1]] * v[:, None] + data[corner[2]] * w[:, None]
        pixels[gy, gx] = _colors(values, sheet, eye, stretch, use_front)
        known[gy, gx] = True
    return mt.fill(pixels, known)


def _colors(values: np.ndarray, sheet: AnimalSheet, eye: tuple | None, stretch: float, use_front: bool) -> np.ndarray:
    s, y, l = values[:, 0], values[:, 1], values[:, 2]
    normal = values[:, 3:6] / np.maximum(np.linalg.norm(values[:, 3:6], axis=1, keepdims=True), 1e-6)
    forward, facing, direct = normal[:, 0], values[:, 9], values[:, 10]
    from_front = ramp(forward, 0.48, 0.78) * ramp(values[:, 6], 0.4, 0.9)
    from_back = ramp(-forward, 0.55, 0.85) * ramp(values[:, 7], 0.4, 0.9)
    from_front = np.where(facing > 0.5, (forward > -0.15).astype(float), from_front)
    from_back = np.where(facing > 0.5, 1 - from_front, from_back)
    front_l, front_y = l.copy(), y
    if eye is not None:
        near = np.exp(-((y - eye[1]) / (eye[4] * 2.2)) ** 2) * (facing < 0.5)
        front_l = l * (1 + (stretch - 1) * near)
        front_y = y + (eye[3] - eye[1]) * near
        around = 1 - ramp(np.hypot(s - eye[0], (y - eye[1])), eye[4], eye[4] * 1.5)
        around *= facing < 0.5
        from_front = from_front * (1 - around) + around * use_front
    from_front, from_back = from_front * (1 - direct), from_back * (1 - direct)
    from_side = np.maximum(1 - from_front - from_back, 0.0)
    total = from_front + from_back + from_side
    front_x, back_x = sheet.center
    return ((sheet.color(0, front_x - front_l, front_y) * from_front[:, None] + sheet.color(2, back_x + l, y) * from_back[:, None]
             + sheet.color(1, values[:, 11], values[:, 12]) * from_side[:, None]) / total[:, None])
