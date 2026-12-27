# Gewachsene Pflanzen (läuft IN Blender): Stängel, einzelne Blätter, Blüten und Früchte als richtige Formen (E-119).
# Die Bilder dazu liegen im Atlas «plant_parts» (tools/textures/build_plant_parts.py), Felder siehe atlas_cells.PLANT_PARTS.
#
# Jede Pflanze ist eine Funktion mit einem «Grower». Sie wird für jede Entfernungsstufe einmal ausgeführt: weiter weg behält der
# Grower nur einen Teil der Blätter, macht sie etwas grösser und nimmt weniger Flächen pro Blatt.
# Verwendet von vegetation/make_grown_plants.py, gathering/make_gather_plants.py und für Geranien von den Häusern.

import math
import random
from dataclasses import dataclass

import atlas_cells
import bpy
import model_shapes as ms
from mathutils import Vector

MATERIAL: str = "plant_parts"
UP: Vector = Vector((0, 0, 1))


@dataclass
class Stage:
    """Entfernungsstufe: Anteil der Blätter, Feinheit (2 = gewölbt, 1 = geknickt, 0 = flach), sichtbar ab … bis (Meter, 0 = offen)."""
    name: str
    share: float
    fine: int
    begin: float
    end: float


BUSH_STAGES: list[Stage] = [Stage("Near", 1.0, 2, 0, 11), Stage("Mid", 0.62, 1, 11, 30), Stage("Far", 0.24, 0, 30, 0)]
FLOWER_STAGES: list[Stage] = [Stage("Near", 1.0, 2, 0, 8), Stage("Mid", 0.7, 1, 8, 20), Stage("Far", 0.34, 0, 20, 0)]
ONE_STAGE: list[Stage] = [Stage("", 1.0, 2, 0, 0)]


def around(angle: float, up: float = 0.0) -> Vector:
    return Vector((math.cos(angle), math.sin(angle), up))


class Grower:
    """Sammelt die Teile einer Pflanze. height: Höhe der Pflanze in Metern (für Wind und Licht)."""

    def __init__(self, seed: int, height: float, stage: Stage | None = None, sway: float = 0.6, part: ms.Part | None = None,
                 middle: Vector = Vector((0, 0, 0)), shade: tuple[float, float] = (0.52, 1.08), reach: float = 0.5) -> None:
        self.rng, self.thin = random.Random(seed), random.Random(seed + 1)
        self.stage = stage or ONE_STAGE[0]
        self.height, self.sway, self.middle, self.shade, self.reach = height, sway, middle, shade, reach
        self.part = part or ms.Part()
        self.grow_by = self.stage.share ** -0.45                # weniger Blätter, dafür grössere

    # ------------------------------------------------------------------ Hilfen

    def _uv(self, cell: str, u: float, v: float) -> tuple[float, float]:
        _material, (u0, v0, u1, v1) = atlas_cells.cell(cell)
        inset = 0.006
        return u0 + (u1 - u0) * (inset + u * (1 - 2 * inset)), v0 + (v1 - v0) * (inset + v * (1 - 2 * inset))

    def _color(self, p: Vector, tint: float = 1.0) -> ms.Color:
        """Rot = Wind (nach oben mehr), Grün = Helligkeit (innen und unten im Schatten der Pflanze dunkler), Blau = keine Karte."""
        away = p - self.middle
        high = min(max(away.z / self.height, 0.0), 1.2)
        outside = min(math.hypot(away.x, away.y) / self.reach, 1.0)
        light = min(max(0.62 * high + 0.42 * outside, 0.0), 1.0)
        return self.sway * high ** 1.5, (self.shade[0] + (self.shade[1] - self.shade[0]) * light) * tint, 1.0

    def _normal(self, p: Vector, face: Vector) -> Vector:
        away = p - self.middle
        out = Vector((away.x, away.y, 0.0)) / max(self.reach, 0.05)
        return (face * 0.75 + out * 0.35 + UP * 0.45).normalized()

    def _sheet(self, grid: list[list[Vector]], cell: str, uvs: list[list[tuple[float, float]]], tint: float) -> None:
        """Netz aus Reihen von Punkten; Licht wie eine weiche Fläche."""
        rows, columns = len(grid), len(grid[0])
        normals = []
        for i in range(rows):
            line = []
            for k in range(columns):
                along = grid[min(i + 1, rows - 1)][k] - grid[max(i - 1, 0)][k]
                across = grid[i][min(k + 1, columns - 1)] - grid[i][max(k - 1, 0)]
                face = across.cross(along)
                face = face.normalized() if face.length > 1e-9 else UP.copy()
                line.append(self._normal(grid[i][k], face if face.z >= -0.15 else -face))
            normals.append(line)
        for i in range(rows - 1):
            for k in range(columns - 1):
                corners = [(i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k)]
                self.part.face([grid[a][b] for a, b in corners], [self._uv(cell, *uvs[a][b]) for a, b in corners], MATERIAL,
                               [self._color(grid[a][b], tint) for a, b in corners], [normals[a][b] for a, b in corners])

    def keeps(self) -> bool:
        """Behält diese Stufe das nächste Blatt?"""
        return self.thin.random() < self.stage.share

    # ------------------------------------------------------------------ Teile

    def leaf(self, cell: str, at: Vector, along: Vector, length: float, width: float, droop: float = 0.25, fold: float = 0.16, face: Vector = UP,
             steps: int = 2, always: bool = False) -> None:
        """Blatt ab «at» in Richtung «along». droop: so stark hängt die Spitze (Anteil der Länge), fold: Mittelrippe tiefer als der Rand.
        face: Richtung der Oberseite."""
        tint = self.rng.uniform(0.86, 1.10)                   # vor dem Weglassen, damit alle Stufen dieselbe Pflanze zeigen
        if not always and not self.keeps():
            return
        size = 1.0 if always else self.grow_by
        length, width = length * size, width * size
        along = along.normalized()
        across = along.cross(face)
        across = across.normalized() if across.length > 1e-4 else along.orthogonal().normalized()
        top = across.cross(along)
        fine = self.stage.fine
        steps = steps if fine == 2 else max(steps - 1, 1) if fine == 1 else max(steps - 2, 1)
        sides = (-1.0, 0.0, 1.0) if fine == 2 and fold else (-1.0, 1.0)
        grid, uvs = [], []
        for i in range(steps + 1):
            t = i / steps
            center = at + along * length * t * (1 - 0.18 * droop * t) - UP * length * droop * t * t
            grid.append([center + across * width / 2 * s + top * width * fold * abs(s) for s in sides])
            uvs.append([(0.5 + s / 2, t) for s in sides])
        self._sheet(grid, cell, uvs, tint)

    def stem(self, path: list[Vector], thick: tuple[float, float], cell: str = "stem_green", sides: int = 4) -> None:
        """Stängel oder Zweig entlang einer Linie, unten «thick[0]» und oben «thick[1]» Meter dick (Radius)."""
        fine = self.stage.fine
        if fine < 2:
            sides = 3
            path = path[::2] + ([path[-1]] if len(path) % 2 == 0 else [])
        wider = 1.0 if fine == 2 else 1.25 if fine == 1 else 1.7
        rings = []
        for i, center in enumerate(path):
            t = i / (len(path) - 1)
            direction = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            side = direction.cross(Vector((0.3, 1, 0.1))).normalized()
            other = side.cross(direction)
            radius = (thick[0] + (thick[1] - thick[0]) * t) * wider
            rings.append([(center + d * radius, d) for d in (side * math.cos(k / sides * math.tau) + other * math.sin(k / sides * math.tau) for k in range(sides + 1))])
        for i in range(len(path) - 1):
            v0, v1 = (i % 4) / 4, (i % 4 + 1) / 4
            for k in range(sides):
                corners = [rings[i][k], rings[i][k + 1], rings[i + 1][k + 1], rings[i + 1][k]]
                uvs = [(k / sides, v0), ((k + 1) / sides, v0), ((k + 1) / sides, v1), (k / sides, v1)]
                self.part.face([p for p, _ in corners], [self._uv(cell, *uv) for uv in uvs], MATERIAL, [self._color(p, 0.95) for p, _ in corners],
                               [(d + UP * 0.25).normalized() for _, d in corners])

    def flower(self, cell: str, at: Vector, facing: Vector, size: float, cup: float = 0.15) -> None:
        """Blüte von vorn (ganzes Feld auf ein Quadrat). cup: so weit stehen die Ränder vor der Mitte (negativ = gewölbter Schirm)."""
        facing = facing.normalized()
        size *= 1.0 if self.stage.fine == 2 else 1.12
        right = facing.cross(UP if abs(facing.z) < 0.9 else Vector((0, 1, 0))).normalized()
        turn = self.rng.uniform(0, math.tau)
        right, other = right * math.cos(turn) + facing.cross(right) * math.sin(turn), facing.cross(right) * math.cos(turn) - right * math.sin(turn)
        corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        points = [at + (right * x + other * y) * size / 2 + facing * size * cup for x, y in corners]
        normal = (facing * 0.7 + UP * 0.5).normalized()
        tint = self.rng.uniform(0.94, 1.08)
        color = (self._color(at)[0], tint, 1.0)               # Blüten liegen im Licht
        uv = [self._uv(cell, (x + 1) / 2, (y + 1) / 2) for x, y in corners]
        if self.stage.fine == 0:
            self.part.face(points, uv, MATERIAL, color, [normal] * 4)
            return
        for k in range(4):
            n = (k + 1) % 4
            edge = [((points[a] - at).normalized() * -0.5 * (1 if cup > 0 else -1) + facing + UP * 0.4).normalized() for a in (k, n)]
            self.part.face([at, points[k], points[n]], [self._uv(cell, 0.5, 0.5), uv[k], uv[n]], MATERIAL, color, [normal, edge[0], edge[1]])

    def bell(self, cell: str, at: Vector, along: Vector, length: float, widths: tuple[float, float, float]) -> None:
        """Glockenblüte ab «at»: Radius am Kelch, in der Mitte und am Saum."""
        along = along.normalized()
        side = along.orthogonal().normalized()
        other = along.cross(side)
        sides = {2: 10, 1: 6, 0: 4}[self.stage.fine]
        rows = [0.0, 0.5, 1.0] if self.stage.fine else [0.0, 1.0]
        for i in range(len(rows) - 1):
            for k in range(sides):
                corners = [(rows[i], k), (rows[i], k + 1), (rows[i + 1], k + 1), (rows[i + 1], k)]
                points, normals = [], []
                for t, c in corners:
                    out = side * math.cos(c / sides * math.tau) + other * math.sin(c / sides * math.tau)
                    radius = widths[1] if t == 0.5 else widths[0] if t == 0.0 else widths[2]
                    points.append(at + along * length * t + out * radius)
                    normals.append((out + UP * 0.35).normalized())
                self.part.face(points, [self._uv(cell, c / sides, t) for t, c in corners], MATERIAL, (self._color(at)[0], 1.0, 1.0), normals)

    def fruit(self, cell: str, at: Vector, radius: float, tall: float = 1.0, simple: bool = False) -> None:
        """Runde Frucht. simple: weniger Flächen, für Trauben aus vielen kleinen Beeren."""
        sides, rows = {2: (6, 4), 1: (4, 3), 0: (3, 2)}[min(self.stage.fine, 1) if simple else self.stage.fine]
        tone = self.thin.uniform(0.85, 1.1)                     # eigene Zufallsfolge: mit und ohne Beeren bleibt der Strauch gleich

        def spot(i: int, k: int) -> tuple[Vector, tuple[float, float], Vector]:
            b, a = -math.pi / 2 + i / rows * math.pi, k / sides * math.tau
            out = Vector((math.cos(b) * math.cos(a), math.cos(b) * math.sin(a), math.sin(b)))
            return at + Vector((out.x, out.y, out.z * tall)) * radius, (k / sides, i / rows), out

        for i in range(rows):
            for k in range(sides):
                corners = [spot(i, k), spot(i, k + 1), spot(i + 1, k + 1), spot(i + 1, k)]
                corners = corners[1:] if i == 0 else corners[:3] if i == rows - 1 else corners
                self.part.face([c[0] for c in corners], [self._uv(cell, *c[1]) for c in corners], MATERIAL, (self._color(at)[0], tone, 1.0), [c[2] for c in corners])

    def rod(self, cell: str, low: Vector, high: Vector, radius: float) -> None:
        """Walze mit runden Enden (Rohrkolben)."""
        sides = {2: 8, 1: 5, 0: 3}[self.stage.fine]
        rings = [(0.0, 0.25), (0.05, 0.92), (0.95, 1.0), (1.0, 0.3)] if self.stage.fine else [(0.0, 0.9), (1.0, 0.9)]
        direction = (high - low).normalized()
        side = direction.orthogonal().normalized()
        other = direction.cross(side)
        for (t0, r0), (t1, r1) in zip(rings, rings[1:]):
            for k in range(sides):
                corners = [(t0, r0, k), (t0, r0, k + 1), (t1, r1, k + 1), (t1, r1, k)]
                outs = [side * math.cos(c / sides * math.tau) + other * math.sin(c / sides * math.tau) for _, _, c in corners]
                self.part.face([low.lerp(high, t) + out * radius * r for (t, r, _), out in zip(corners, outs)], [self._uv(cell, c / sides, t) for t, _, c in corners],
                               MATERIAL, (self._color(low)[0], 1.0, 1.0), [(out + UP * 0.2).normalized() for out in outs])

    def mat(self, cell: str, at: Vector, radius: float, lift: float = 0.02) -> None:
        """Flache Matte aus vielen kleinen Blättern am Boden."""
        turn = self.rng.uniform(0, math.tau)
        rim = [at + around(turn + k / 4 * math.tau) * radius * 1.41 - UP * 0.03 for k in range(4)]
        for k in range(4):
            n = (k + 1) % 4
            square = [(0, 0), (1, 0), (1, 1), (0, 1)]
            self.part.face([at + UP * lift, rim[k], rim[n]], [self._uv(cell, 0.5, 0.5), self._uv(cell, *square[k]), self._uv(cell, *square[n])], MATERIAL,
                           [(0.05, 0.85, 1.0), (0.0, 0.7, 1.0), (0.0, 0.7, 1.0)], [UP] * 3)

    # ------------------------------------------------------------------ Zusammengesetztes

    def shoot(self, at: Vector, direction: Vector, length: float, arch: float, thick: tuple[float, float], cell: str, steps: int = 6, sides: int = 4) -> list[Vector]:
        """Trieb, der sich unter seinem Gewicht neigt. Zurück: seine Punkte."""
        direction = direction.normalized()
        path = [at]
        heading = direction
        for _ in range(steps):
            heading = (heading + Vector((self.rng.gauss(0, 0.05), self.rng.gauss(0, 0.05), -arch / steps))).normalized()
            path.append(path[-1] + heading * length / steps)
        self.stem(path, thick, cell, sides)
        return path


def along_path(path: list[Vector], t: float) -> tuple[Vector, Vector]:
    """Ort und Richtung beim Anteil t (0–1) einer Linie."""
    where = min(max(t, 0.0), 0.9999) * (len(path) - 1)
    i = int(where)
    return path[i].lerp(path[i + 1], where - i), (path[i + 1] - path[i]).normalized()


def build_stages(seed: int, height: float, plant, stages: list[Stage], **settings) -> list[bpy.types.Object]:
    """Baut die Pflanze für jede Stufe. plant(grower) fügt die Teile hinzu."""
    objects = []
    for stage in stages:
        grower = Grower(seed, height, stage, **settings)
        plant(grower)
        obj = grower.part.build(stage.name)
        if stage.begin:
            obj["visible_from"] = stage.begin
        if stage.end:
            obj["visible_to"] = stage.end
        objects.append(obj)
    return objects


# ---------------------------------------------------------------------------------------------- Kleine Pflanzen für Häuser, Gärten und Wege
# plant_shapes.crossed() ruft tuft() auf: dieselben Namen wie die gemalten Felder, aber gewachsen statt Karten.

TUFT: Stage = Stage("", 1.0, 1, 0, 0)
GOLDEN: float = 2.39996


def _blades(g: Grower, count: int, side: float, spread: float, high: tuple[float, float], cell: str = "blade", width: float = 0.011) -> None:
    for k in range(count):
        angle = k * GOLDEN + g.rng.uniform(-0.6, 0.6)
        foot = g.middle + around(angle) * spread * side * math.sqrt((k + 0.5) / count)
        g.leaf(cell, foot, around(angle + g.rng.uniform(-0.7, 0.7), g.rng.uniform(1.4, 3.6)), side * g.rng.uniform(*high), width * (1 + side), g.rng.uniform(0.15, 0.5), 0,
               around(angle, 0.4), 3)


def _geranium(g: Grower, side: float, many: int) -> None:
    for k in range(14 * many):
        angle, t = k * GOLDEN + g.rng.uniform(-0.3, 0.3), (k + 0.5) / (14 * many)
        out = around(angle)
        spot = g.middle + out * side * 0.27 * math.sqrt(t) + UP * side * (0.45 - 0.40 * t) * g.rng.uniform(0.75, 1.1)
        long = side * g.rng.uniform(0.17, 0.22)
        g.leaf("geranium_leaf", spot, out + UP * g.rng.uniform(-0.25, 0.35), long, long * 1.05, 0.2, 0, (UP + out * 0.6).normalized(), 2)
    for k in range(2 * many + 1):
        angle = k * GOLDEN + 0.7
        head = g.middle + around(angle) * side * g.rng.uniform(0.08, 0.27) + UP * side * g.rng.uniform(0.44, 0.60)
        g.stem([g.middle + around(angle) * side * 0.06 + UP * side * 0.15, head], (0.0022, 0.0016), "stem_green", 3)
        size = side * g.rng.uniform(0.13, 0.17)
        for facing in (UP, around(angle, 0.5), around(angle + 2.1, 0.5), around(angle + 4.2, 0.5)):
            g.flower("geranium", head + facing.normalized() * size * 0.16, facing, size, -0.12)


def _flowers(g: Grower, side: float, many: int, kinds: tuple[str, ...]) -> None:
    _blades(g, 9 * many, side, 0.24, (0.30, 0.68))
    for k in range(3 * many + 1):
        angle = k * GOLDEN + 0.4
        foot = g.middle + around(angle) * side * 0.20 * math.sqrt((k + 0.5) / (3 * many + 1))
        tip = foot + around(angle) * side * 0.08 + UP * side * g.rng.uniform(0.50, 0.82)
        kind = kinds[k % len(kinds)]
        g.stem([foot, tip], (0.0018, 0.0013), "stem_green", 3)
        size = {"daisy": 0.055, "buttercup": 0.034, "alpenrose_flower": 0.036, "umbel": 0.085, "thyme": 0.045}.get(kind, 0.04) * (0.6 + 0.7 * side)
        if kind in ("harebell", "gentian"):
            up = kind == "gentian"
            g.bell(kind, tip, around(angle, 2.5 if up else -1.8), size, (size * 0.12, size * 0.28, size * 0.46))
        else:
            g.flower(kind, tip, around(angle, 1.3), size, 0.15)


def _dry(g: Grower, side: float, many: int) -> None:
    _blades(g, 7 * many, side, 0.20, (0.35, 0.70))
    for k in range(4 * many):
        angle = k * GOLDEN
        g.leaf("panicle_grass", g.middle + around(angle) * side * 0.12 + UP * side * 0.18, around(angle, 3.0), side * g.rng.uniform(0.55, 0.75), side * 0.14, 0.15, 0, around(angle, 0.3), 2)


def _twigs(g: Grower, side: float, many: int) -> None:
    for k in range(3 * many):
        angle = k * GOLDEN + g.rng.uniform(-0.4, 0.4)
        path = [g.middle, g.middle + around(angle, 1.6).normalized() * side * 0.35, g.middle + around(angle, 1.2).normalized() * side * g.rng.uniform(0.62, 0.82)]
        g.stem(path, (0.006 * side, 0.003 * side), "stem_brown", 3)
        for m in range(7):
            spot, along = along_path(path, 0.25 + 0.75 * m / 6)
            size = side * g.rng.uniform(0.16, 0.22)
            g.leaf("shrub", spot, around(angle + m * GOLDEN, 0.4) + along * 0.4, size, size * 0.62, 0.25, 0, UP, 2)


def _balsam(g: Grower, side: float, many: int) -> None:
    for k in range(many):
        foot = g.middle + around(k * GOLDEN) * side * 0.12 * k
        tip = foot + around(k * GOLDEN, 7.0).normalized() * side * 0.85
        g.stem([foot, tip], (0.008 * side, 0.004 * side), "stem_red", 4)
        for m in range(12):
            spot = foot.lerp(tip, 0.22 + 0.16 * (m // 3))
            size = side * (0.20 - 0.025 * (m // 3))
            g.leaf("balsam", spot, around(m * math.tau / 3 + m // 3, 0.35), size, size * 0.46, 0.35, 0, UP, 2)
        for m in range(5):
            g.flower("balsam_flower", foot.lerp(tip, 0.86 + 0.035 * m) + around(m * GOLDEN) * side * 0.06, around(m * GOLDEN, 0.3), 0.045 * side, 0.25)


def _fern(g: Grower, side: float, many: int) -> None:
    """Farn: gebogene Wedel mit zwei Reihen gefiederter Blättchen. many = 1: sparsam für viele Farne in einem Modell."""
    count, pairs, bends = 4 + 2 * many if many > 1 else 4, 12 if many > 1 else 7, 2 if many > 1 else 1
    for k in range(count):
        out = around(k / count * math.tau + g.rng.uniform(-0.3, 0.3))
        long, rise = side * g.rng.uniform(0.62, 0.86), g.rng.uniform(1.5, 2.3)
        path = [g.middle + out * long * (0.06 + 0.78 * t) + UP * long * (rise * t - rise * 0.82 * t * t) for t in (0.0, 0.2, 0.4, 0.6, 0.8, 1.0)]
        g.stem(path, (0.008 * side, 0.002 * side), "stem_green", 3)
        across = out.cross(UP)
        for m in range(pairs):
            t = 0.16 + 0.80 * m / (pairs - 1)
            size = long * (0.33 if many > 1 else 0.38) * math.sin(math.pi * min(0.30 + 0.72 * t, 0.985)) ** 0.8
            for way in (-1, 1):
                spot, along = along_path(path, min(t + 0.012 * way, 1.0))
                g.leaf("yarrow", spot, across * way + along * 0.42, size, size * 0.42, 0.18, 0, UP, bends, always=m > pairs - 3)
        spot, along = along_path(path, 0.97)
        g.leaf("yarrow", spot, along, long * 0.10, long * 0.04, 0.1, 0, UP, 1)


def _reeds(g: Grower, side: float, many: int) -> None:
    for k in range(2 * many):
        angle = k * GOLDEN
        foot = g.middle + around(angle) * side * 0.12
        tip = foot + around(angle, 9.0).normalized() * side * g.rng.uniform(0.70, 0.90)
        g.stem([foot, tip], (0.005, 0.003), "stem_green", 3)
        if k % 2:
            g.rod("cattail", foot.lerp(tip, 0.82), tip, 0.012)
        else:
            g.leaf("panicle_reed", tip - UP * side * 0.04, around(angle, 3.0), side * 0.2, side * 0.10, 0.25, 0, around(angle, 0.1), 2)
    _blades(g, 8 * many, side, 0.18, (0.5, 0.85), "reed", 0.014)


TUFTS: dict[str, object] = {
    "geraniums": _geranium, "dry_a": _dry, "dry_b": _dry, "balsam_a": _balsam, "balsam_b": _balsam, "reeds_a": _reeds, "reeds_b": _reeds,
    "fern": _fern, "round_a": _twigs, "round_b": _twigs, "hazel_a": _twigs, "hazel_b": _twigs,
    "grass": lambda g, side, many: _blades(g, 12 * many, side, 0.26, (0.45, 0.95)),
    "meadow_a": lambda g, side, many: _flowers(g, side, many, ("daisy", "buttercup", "harebell")),
    "meadow_b": lambda g, side, many: _flowers(g, side, many, ("buttercup", "daisy", "umbel")),
    "alpine_a": lambda g, side, many: _flowers(g, side, many, ("alpenrose_flower", "gentian", "daisy")),
    "alpine_b": lambda g, side, many: _flowers(g, side, many, ("gentian", "thyme", "buttercup")),
}


def tuft(part: ms.Part, cell: str, count: int, side: float, sink: float, sway: float, turn: float, at: Vector) -> None:
    """Kleine Pflanze statt «count» gekreuzter Karten. side: Kantenlänge der früheren Karte, die Pflanze ist etwa 0,8-mal so hoch."""
    middle = at - UP * sink
    seed = hash((round(at.x * 1000), round(at.y * 1000), round(at.z * 1000), round(turn * 100)))
    TUFTS[cell](Grower(seed, side * 0.85, TUFT, sway * 0.7, part, middle, reach=side * 0.35), side, max(1, min(count, 3)))
