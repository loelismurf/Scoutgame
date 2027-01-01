# Brillen der Spielfigur und der Dorfleute (läuft IN Blender), gebaut wie echte: zwei Ränder mit feinem Querschnitt, Steg, Nasenpads,
# Scharniere, Bügel, die hinter dem Ohr nach unten gehen, und gewölbte Gläser.
#
# Anders als die Kleider entsteht eine Brille direkt am Körper (human.Body): Sie richtet sich nach Augen, Nase und Ohren.
# Masse in Metern für einen Augenabstand von 62 mm, sie wachsen mit dem Gesicht mit. x nach links (Sicht der Figur: rechts), y nach vorn, z nach oben.
# Neue Brille: eine Zeile in GLASSES und ein Kleidungsstück in data/looks/garments/.

import math
from dataclasses import dataclass

import bpy
import human as hm
import model_shapes as ms
import numpy as np
from house_shapes import paint
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from player_sculpt import spline

GLOSS, METAL, LENS = "player_gloss", "player_metal", "player_lens"
STEEL: ms.Color = paint(0.50, 0.51, 0.53)
PAD: ms.Color = paint(0.86, 0.84, 0.78)              # Nasenpads aus hellem Silikon
TEMPLE_STEPS: int = 26                               # Abschnitte eines Bügels; die letzten zehn sind bei Metallbrillen ein Kunststoffende
EYES_APART: float = 0.0312                           # halber Augenabstand, für den die Masse gelten


@dataclass
class Glasses:
    """half: halbe Breite und Höhe eines Glases; corner: 1 = Ellipse, kleiner = eckiger; brow: oben flacher (0–1); lift: äussere obere Ecke
    höher (Katzenauge); drop: unten länger (Pilotenbrille); cut: unten zur Nase hin schräg; rim: Dicke des Rands oben und unten;
    wrap: so stark biegt sie sich ums Gesicht; metal: Draht statt Kunststoff; temple: Höhe des Bügels am Scharnier."""
    color: ms.Color
    half: tuple[float, float] = (0.0252, 0.0180)
    corner: float = 0.72
    brow: float = 0.15
    lift: float = 0.0
    drop: float = 0.0
    cut: float = 0.20
    rim: tuple[float, float] = (0.0023, 0.0015)
    middle: float = 0.0336
    wrap: float = 1.7
    metal: bool = False
    bridges: int = 1
    temple: float = 0.0062
    tip: ms.Color | None = None                      # Farbe der Bügelenden (Metallbrillen)


GLASSES: dict[str, Glasses] = {
    "brille": Glasses(paint(0.25, 0.15, 0.10)),
    "sonnenbrille": Glasses(paint(0.07, 0.07, 0.08), (0.0268, 0.0198), 0.70, brow=0.25, rim=(0.0030, 0.0021), middle=0.0350, wrap=2.1, temple=0.0085),
    "brille_rund": Glasses(paint(0.66, 0.50, 0.27), (0.0228, 0.0222), 1.0, brow=0.0, cut=0.0, rim=(0.0008, 0.0008), middle=0.0330, metal=True,
                           tip=paint(0.22, 0.13, 0.08)),
    "brille_eckig": Glasses(paint(0.06, 0.06, 0.07), (0.0268, 0.0172), 0.48, brow=0.30, cut=0.14, rim=(0.0029, 0.0019), middle=0.0350, temple=0.0078),
    "brille_pilot": Glasses(paint(0.70, 0.71, 0.73), (0.0272, 0.0205), 0.80, brow=0.45, drop=0.0062, cut=0.30, rim=(0.0008, 0.0008), middle=0.0352,
                            metal=True, bridges=2, tip=paint(0.10, 0.10, 0.11)),
    "brille_katzenauge": Glasses(paint(0.45, 0.09, 0.14), (0.0262, 0.0165), 0.78, brow=0.0, lift=0.0125, cut=0.28, rim=(0.0027, 0.0016), middle=0.0344),
    "brille_sport": Glasses(paint(0.82, 0.30, 0.08), (0.0318, 0.0172), 0.66, brow=0.1, lift=0.0035, cut=0.34, rim=(0.0019, 0.0012), middle=0.0378,
                            wrap=3.6, temple=0.0105),
}


@dataclass
class Face:
    """Was eine Brille vom Gesicht wissen muss (Meter)."""
    eyes: np.ndarray                                 # Mitte zwischen den Augen
    size: float                                      # Gesicht im Vergleich zur Spielfigur
    nose: float                                      # so weit vorn ist die Nasenwurzel
    ear_top: np.ndarray                              # wo der linke Bügel aufliegt (x > 0)
    ear_back: float                                  # hinterer Rand des Ohrs
    skin: BVHTree                                    # Haut ohne Ohren


def measure(body: hm.Body, noses: list[np.ndarray] | None = None) -> Face:
    """noses: weitere Gesichter derselben Figur (verschobene Hautpunkte). Die Brille passt auf die längste Nase."""
    points, eyes = body.points["body"], body.points["eyes"]
    middle = eyes.mean(0)
    size = float(np.abs(eyes[:, 0]).mean()) / EYES_APART
    bridge = (np.abs(points[:, 0]) < 0.004 * size) & (np.abs(points[:, 2] - middle[2] - 0.003 * size) < 0.008 * size) & (points[:, 1] > middle[1])
    ears = points[hm.TOPOLOGY["ears"] & (points[:, 0] > 0)]
    faces = [tuple(int(i) for i in row if i >= 0) for row in hm.TOPOLOGY["body_faces"]]
    plain = [face for face in faces if not hm.TOPOLOGY["ears"][list(face)].all()]
    top = ears[ears[:, 2] > ears[:, 2].max() - 0.006 * size]
    return Face(middle, size, max(float(p[bridge, 1].max()) for p in [points, *(noses or [])]), np.array([ears[:, 0].min(), float(np.median(top[:, 1])), ears[:, 2].max()]),
                float(ears[:, 1].min()), BVHTree.FromPolygons([Vector(p) for p in points], plain))


def sweep(part: ms.Part, line: np.ndarray, up: np.ndarray, tall: np.ndarray, deep: np.ndarray, material: str, color: ms.Color,
          closed: bool = False, soft: float = 0.62, sides: int = 8) -> None:
    """Stab mit abgerundet rechteckigem Querschnitt entlang einer Linie. up: Richtung der Höhe je Punkt; tall, deep: halbe Höhe und Dicke."""
    along = np.gradient(line, axis=0)
    if closed:
        along[0] = along[-1] = line[1] - line[-2]
    along /= np.maximum(np.linalg.norm(along, axis=1, keepdims=True), 1e-9)
    up = up - along * (up * along).sum(1, keepdims=True)
    up /= np.maximum(np.linalg.norm(up, axis=1, keepdims=True), 1e-9)
    side = np.cross(along, up)
    turns = np.linspace(0, math.tau, sides, endpoint=False) + math.pi / sides
    u, v = (np.sign(f(turns)) * np.abs(f(turns)) ** soft for f in (np.cos, np.sin))
    rings = [line + up * (tall * a)[:, None] + side * (deep * b)[:, None] for a, b in zip(u, v)]
    for i in range(len(line) - 1):
        for k in range(sides):
            n = (k + 1) % sides
            corners = [rings[k][i], rings[n][i], rings[n][i + 1], rings[k][i + 1]]
            part.face([Vector(c) for c in corners], [(0.5, 0.5)] * 4, material, color)
    if not closed:
        for i, order in ((0, range(sides - 1, -1, -1)), (len(line) - 1, range(sides))):
            part.face([Vector(rings[k][i]) for k in order], [(0.5, 0.5)] * sides, material, color)


def ball(part: ms.Part, middle: np.ndarray, axes: np.ndarray, half: tuple[float, float, float], material: str, color: ms.Color) -> None:
    """Flaches Kissen (Nasenpad, Niete)."""
    rows, sides = 6, 12
    grid = [[middle + axes[0] * half[0] * math.sin(a) * math.cos(b) + axes[1] * half[1] * math.sin(a) * math.sin(b) + axes[2] * half[2] * math.cos(a)
             for b in np.linspace(0, math.tau, sides, endpoint=False)] for a in np.linspace(0.02, math.pi - 0.02, rows + 1)]
    for i in range(rows):
        for k in range(sides):
            n = (k + 1) % sides
            part.face([Vector(grid[i][k]), Vector(grid[i + 1][k]), Vector(grid[i + 1][n]), Vector(grid[i][n])], [(0.5, 0.5)] * 4, material, color)


def outline(spec: Glasses, count: int = 44) -> np.ndarray:
    """Umriss eines Glases (u nach aussen, w nach oben, um seine Mitte), gleichmässig verteilt. Der letzte Punkt ist wieder der erste."""
    turns = np.linspace(0, math.tau, 721)
    c, s = np.cos(turns), np.sin(turns)
    u, w = np.sign(c) * np.abs(c) ** spec.corner, np.sign(s) * np.abs(s) ** spec.corner
    below, above = np.maximum(-w, 0), np.maximum(w, 0)
    x = u * spec.half[0] * (1 - spec.cut * below * (u < 0)) * (1 + 0.04 * above)
    z = w * spec.half[1] * np.where(w > 0, 1 - spec.brow * 0.35 * above ** 3, 1.0)
    z = z + spec.lift * ((u + 1) / 2) ** 1.7 * np.clip((w + 0.35) / 1.35, 0, 1) - spec.drop * below * (0.75 + 0.25 * u)
    length = np.concatenate([[0], np.cumsum(np.hypot(np.diff(x), np.diff(z)))])
    even = np.linspace(0, length[-1], count + 1)
    return np.stack([np.interp(even, length, x), np.interp(even, length, z)], axis=1)


def build(name: str, body: hm.Body, noses: list[np.ndarray] | None = None) -> list[bpy.types.Object]:
    """Gestell und Gläser als zwei Netze: Die Gläser sind durchsichtig und bekommen ihre Farbe im Spiel (player_lens.gdshader)."""
    spec, face = GLASSES[name], measure(body, noses)
    m = face.size
    material, thick = (METAL, 0.0008) if spec.metal else (GLOSS, 0.0019)
    front = face.nose + (0.0030 if spec.metal else 0.0024) * m + thick * m
    tilt = math.tan(math.radians(7))                 # unten näher am Gesicht

    def place(x: float, z: float, out: float = 0.0) -> np.ndarray:
        """Stelle auf der gebogenen Ebene der Brille; x, z in Metern ab Nasenwurzel auf Augenhöhe."""
        return np.array([x * m, front - spec.wrap * x * x * m + (z * tilt + out) * m, face.eyes[2] + (z + 0.0005) * m])

    frame, panes = ms.Part(), ms.Part()
    edge = outline(spec)
    share = np.clip((edge[:, 1] / spec.half[1] + 1) / 2, 0, 1)
    for side in (-1, 1):
        rim = np.array([place(side * (spec.middle + u), w) for u, w in edge])
        away = np.array([[side * u / spec.half[0], 0, w / spec.half[1]] for u, w in edge])
        tall = (spec.rim[1] + (spec.rim[0] - spec.rim[1]) * share ** 1.5) * m
        sweep(frame, rim + away / np.linalg.norm(away, axis=1, keepdims=True) * (tall * 0.5)[:, None], away, tall, np.full(len(rim), thick * m), material, spec.color, True)
        _pane(panes, spec, edge, side, place)
        _pad(frame, spec, face, side, place, edge, material)
        _temple(frame, spec, face, side, place, edge, material, thick)
    _bridge(frame, spec, place, edge, material, thick, m)
    objects = []
    for part, title, angle in ((frame, name, 50.0), (panes, name + "_glas", 80.0)):
        obj = part.build(title, angle)
        weights = np.zeros((len(obj.data.vertices), len(hm.BONES)))
        weights[:, hm.BONES.index("Head")] = 1
        hm.set_weights(obj, weights)
        objects.append(obj)
    return objects


def _pane(part: ms.Part, spec: Glasses, edge: np.ndarray, side: int, place) -> None:
    """Gewölbtes Glas: in der Mitte etwas weiter vorn als am Rand."""
    steps = np.array([0.0, 0.30, 0.58, 0.82, 1.0])
    middle = edge[:-1].mean(0)
    rings = [[place(side * (spec.middle + middle[0] + (u - middle[0]) * r), middle[1] + (w - middle[1]) * r, 0.0016 * (1 - r * r)) for u, w in edge] for r in steps]
    low, high = edge.min(0), edge.max(0)

    def look(r: float, k: int) -> tuple[float, float]:       # v = 0 oben: Der Verlauf im Shader wird nach unten heller
        u, w = middle + (edge[k] - middle) * r
        return float((u - low[0]) / (high[0] - low[0])), float((w - low[1]) / (high[1] - low[1]))
    for i in range(len(steps) - 1):
        for k in range(len(edge) - 1):
            cells = [(i, k), (i + 1, k), (i + 1, k + 1), (i, k + 1)] if i else [(0, 0), (1, k), (1, k + 1)]
            if side > 0:
                cells = cells[::-1]
            part.face([Vector(rings[a][b]) for a, b in cells], [look(steps[a], b) for a, b in cells], LENS, ms.WHITE)


def _bridge(part: ms.Part, spec: Glasses, place, edge: np.ndarray, material: str, thick: float, m: float) -> None:
    """Steg über der Nase; Pilotenbrillen haben zwei."""
    for number in range(spec.bridges):
        level = (0.34 if spec.bridges == 1 else 0.86 - 0.66 * number) * spec.half[1]
        towards_nose = edge[edge[:, 0] < 0]
        inner = spec.middle + float(towards_nose[np.argmin(np.abs(towards_nose[:, 1] - level)), 0])
        t = np.linspace(-1, 1, 15)
        bow = 0.0034 if number == spec.bridges - 1 else 0.0008
        line = np.array([place(x * inner, level + bow * (1 - x * x), 0.0012 * (1 - x * x)) for x in t])
        half = spec.rim[0] * (1.15 if not spec.metal else 1.1) * (1 + 0.35 * np.abs(t) ** 3)
        sweep(part, line, np.tile([0.0, 0.0, 1.0], (len(line), 1)), half * m, np.full(len(line), thick * (1.0 if spec.metal else 0.95) * m), material, spec.color)


def _pad(part: ms.Part, spec: Glasses, face: Face, side: int, place, edge: np.ndarray, material: str) -> None:
    """Nasenpad: liegt seitlich an der Nase. Bei Metall sitzt es an einem feinen Arm, bei Kunststoff wächst es aus dem Rand."""
    m = face.size
    want = Vector((side * 0.0105 * m, face.nose - 0.0055 * m, face.eyes[2] - 0.0055 * m))
    spot, normal, _, _ = face.skin.find_nearest(want)
    normal = np.array(normal) if normal.x * side > 0 else np.array([side, 0.0, 0.0])
    middle = np.array(spot) + normal * 0.0016 * m
    tall = np.array([side * 0.28, 0.10, -1.0])
    tall -= normal * (tall @ normal)
    tall /= np.linalg.norm(tall)
    half = (0.0052, 0.0028, 0.0011) if spec.metal else (0.0062, 0.0032, 0.0017)
    ball(part, middle, np.array([tall, np.cross(tall, normal), normal]), tuple(h * m for h in half), GLOSS, PAD if spec.metal else spec.color)
    inner = edge[np.argmin(np.hypot(edge[:, 0] - edge[:, 0].min(), (edge[:, 1] + 0.0015) * 0.6))]
    start = place(side * (spec.middle + inner[0]), inner[1], -0.0006)
    line = np.array([start, start + (0, -0.0042 * m, -0.0006 * m), middle + normal * 0.0016 * m, middle + normal * 0.0004 * m])
    thin = 0.00045 if spec.metal else 0.0013
    sweep(part, spline(line, 9), np.tile([0.0, 0.0, 1.0], (9, 1)), np.full(9, thin * m * (1 if spec.metal else 1.5)), np.full(9, thin * m), material, spec.color, sides=6)


def _temple(part: ms.Part, spec: Glasses, face: Face, side: int, place, edge: np.ndarray, material: str, thick: float) -> None:
    """Backe, Scharnier und Bügel: gerade bis zum Ohr, dann hinter ihm hinunter."""
    m = face.size
    corner = edge[np.argmax(edge[:, 0] + edge[:, 1] * 0.55)]
    level = float(corner[1]) * 0.72 + 0.0008
    outer = spec.middle + float(edge[:, 0].max())
    lug = np.array([place(side * (outer - 0.0005), level), place(side * (outer + 0.0030), level, -0.0006), place(side * (outer + 0.0044), level, -0.0040)])
    high = spec.temple / 2 if not spec.metal else 0.0011
    sweep(part, spline(lug, 7), np.tile([0.0, 0.0, 1.0], (7, 1)), np.linspace(high * 0.85, high, 7) * m, np.full(7, thick * 0.9 * m), material, spec.color)
    hinge = lug[-1] + np.array([-side * 0.0032, -0.0012, 0]) * m
    sweep(part, np.array([hinge + (0, 0, h * m) for h in (-0.0020, 0.0, 0.0020)]), np.tile([0.0, 1.0, 0.0], (3, 1)), np.full(3, 0.0011 * m), np.full(3, 0.0011 * m),
          METAL, STEEL, soft=1.0, sides=8)
    if not spec.metal:                                        # zwei Nieten vorn auf der Backe
        axes = np.array([[1.0, 0, 0], [0, 0, 1.0], [0, 1.0, 0]])
        for step in (-0.0011, 0.0011):
            ball(part, place(side * (outer + 0.0012), level + step, thick + 0.0001), axes, (0.00075 * m, 0.00075 * m, 0.0003 * m), METAL, STEEL)

    def beside(y: float, z: float, least: float, gap: float = 0.0022) -> np.ndarray:
        """Knapp neben dem Kopf, aber nicht weiter innen als «least»."""
        hit = face.skin.ray_cast(Vector((side * 0.3, y, z)), Vector((-side, 0, 0)), 0.3)[0]
        return np.array([side * max(abs(hit.x) + gap * m if hit is not None else 0.0, least), y, z])
    start, ear = lug[-1] + np.array([0, -0.0006 * m, 0]), face.ear_top
    rest = ear[2] + 0.0012 * m                                # Auflage oben auf dem Ohransatz
    path = [start]
    for t in (0.25, 0.5, 0.75):
        y = start[1] + (ear[1] + 0.012 * m - start[1]) * t
        straight = abs(start[0]) + (ear[0] + 0.0045 * m - abs(start[0])) * t
        path.append(beside(y, start[2] + (rest - start[2]) * t ** 1.5, straight))
    path += [beside(ear[1] + 0.010 * m, rest, ear[0] + 0.003 * m), beside(ear[1] - 0.006 * m, rest - 0.002 * m, 0),
             beside(face.ear_back + 0.004 * m, ear[2] - 0.012 * m, 0), beside(face.ear_back - 0.001 * m, ear[2] - 0.028 * m, 0)]
    line = spline(np.array(path), TEMPLE_STEPS)
    t = np.linspace(0, 1, len(line))
    if spec.metal:
        sweep(part, line, np.tile([0.0, 0.0, 1.0], (TEMPLE_STEPS, 1)), np.full(TEMPLE_STEPS, 0.0009 * m), np.full(TEMPLE_STEPS, 0.0006 * m), METAL, spec.color, sides=8)
        sweep(part, line[16:], np.tile([0.0, 0.3, 1.0], (TEMPLE_STEPS - 16, 1)), np.interp(t[16:], [0.62, 0.72, 0.95, 1], [0.0013, 0.0019, 0.0024, 0.0015]) * m, np.full(TEMPLE_STEPS - 16, 0.0013 * m),
              GLOSS, spec.tip or spec.color)
        return
    tall = np.interp(t, [0, 0.12, 0.55, 0.78, 0.95, 1], [1.0, 0.92, 0.66, 0.74, 0.86, 0.55]) * spec.temple / 2 * m
    sweep(part, line, np.tile([0.0, 0.25, 1.0], (TEMPLE_STEPS, 1)), tall, np.interp(t, [0, 0.6, 1], [0.0016, 0.0013, 0.0015]) * m, GLOSS, spec.color)
