# Formen für die Bauelemente der Pfadiheime (läuft IN Blender). Jede Funktion mit @shape ist eine Bauart, die in
# data/heim/elements/*.json unter «shape» genannt werden kann, z. B. ["table", {"w": 2.0, "wood": "warm"}].
#
# Masse in Metern. Ursprung = Mitte unten, Vorderseite nach +Y (in Godot −Z), Rückseite nach −Y (dort steht die Wand).
# Farben: "warm", "hell", "dunkel" … = Holz (WOODS) · "stoff:rot" = Stoff · "putz:weiss" = Verputz · sonst ein Farbfeld
# der Palette (data/art/palette.tres), z. B. "eisen".

import math
import random
from typing import Callable

import building_shapes as bs
import camp_shapes as cs
import house_shapes as hs
import model_export as mx
import model_shapes as ms
import plant_shapes as ps
import soft_shapes as soft
from house_shapes import OUT, SIDEWAYS, UP, Opening, WindowStyle, Wood, paint
from mathutils import Matrix, Vector

CELL: float = 2.0           # Kantenlänge eines Feldes
STOREY: float = 3.0         # Geschosshöhe
RISE: float = 1.5           # So viel steigt das Dach pro Feld (halbes Geschoss)
WALL: float = 0.2           # Wandstärke
SLAB: float = 0.15          # Dicke eines Bodens

WOODS: dict[str, Wood] = {
    "warm": hs.WARM, "hell": Wood("planks_fresh", (1.0, 0.97, 0.90)), "honig": hs.HONEY, "braun": hs.BROWN, "dunkel": hs.DARK, "grau": hs.GRAY,
    "rot": hs.RED, "blau": hs.BLUE, "gruen": hs.GREEN, "gelb": hs.YELLOW,
    "weiss": Wood("planks_painted", paint(0.90, 0.88, 0.82)), "schwarz": Wood("planks_painted", paint(0.17, 0.17, 0.18)),
}
# Echte Farben und Stoffe sind matter als reine Farbtöne (E-118).
MUTED: float = 0.80
COLORS: dict[str, ms.Color] = {
    "rot": paint(0.66, 0.18, 0.17), "orange": paint(0.86, 0.47, 0.18), "gelb": paint(0.90, 0.72, 0.28), "gruen": paint(0.32, 0.47, 0.24),
    "blau": paint(0.24, 0.40, 0.62), "violett": paint(0.46, 0.30, 0.55), "rosa": paint(0.85, 0.55, 0.60), "braun": paint(0.44, 0.31, 0.22),
    "grau": paint(0.55, 0.55, 0.56), "weiss": paint(0.90, 0.88, 0.83), "beige": paint(0.80, 0.71, 0.55), "schwarz": paint(0.14, 0.14, 0.16),
    "tuerkis": paint(0.25, 0.60, 0.60), "beton": paint(0.62, 0.61, 0.58),
}
COLORS = {name: tuple(sum(color) / 3 + (part - sum(color) / 3) * MUTED for part in color) for name, color in COLORS.items()}
SHAPES: dict[str, Callable] = {}


def shape(function: Callable) -> Callable:
    SHAPES[function.__name__] = function
    return function


class Model:
    """Ein Element im Bau: sichtbares Teil, Kollision, eigener Zufall (jedes Mal gleich) und auf Wunsch ein Türblatt."""

    def __init__(self, name: str) -> None:
        self.stage = bs.Stage(name)
        self.part = self.stage.part
        self.rng = random.Random(name)
        self.leaves: list[tuple[ms.Part, Vector]] = []      # Türblätter mit der Lage ihrer Angel

    def box(self, size, at, color: str, turn: float = 0.0, tilt: float = 0.0) -> None:
        """Quader; at = Mitte der Unterseite."""
        frame = Matrix.Translation(Vector(at) + UP * size[2] / 2) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(tilt, 4, "X")
        wood = material_of(color)
        hs.box(self.part, size, frame, wood or hs.WARM, self.rng, "" if wood else color)

    def beam(self, a, b, size: tuple[float, float], wood: str, face: Vector = OUT) -> None:
        hs.wood_beam(self.part, Matrix(), a, b, size, WOODS[wood], self.rng, face, segments=1)

    def board(self, w: float, d: float, top: float, wood: str, thick: float = 0.05, at=(0, 0), count: int = 0) -> None:
        """Waagrechte Platte aus Brettern; Oberseite auf «top»."""
        count = count or max(1, round(d / 0.24))
        for i in range(count):
            y = at[1] - d / 2 + d * (i + 0.5) / count
            self.beam((at[0] - w / 2, y, top - thick / 2), (at[0] + w / 2, y, top - thick / 2), (d / count - 0.006, thick), wood, UP)

    def cyl(self, r: float, h: float, at, color: str, sides: int = 10, r2: float | None = None) -> None:
        """Stehender Zylinder oder Kegelstumpf; at = Mitte der Unterseite. Ab 5 sides rund, also mit genug Ecken (E-119)."""
        sides = sides if sides < 5 else max(sides, 24 if r > 0.12 else 16 if r > 0.02 else 10)
        wood, at = material_of(color), Vector(at)
        r2 = r if r2 is None else r2
        if wood is None:
            hs.turned(self.part, at, [(r, 0.0), (max(r2, 0.002), h)], color, sides)
            return
        ms.tube(self.part, [at, at + UP * h], [r, max(r2, 0.002)], sides, wood.material, colors=[wood.color] * 2, caps=(wood.material,) * 2)

    def ball(self, size, at, color: str, sides: int = 10, rings: int = 6) -> None:
        if max(size) > 0.05:
            sides, rings = (max(sides, 22), max(rings, 12)) if max(size) > 0.18 else (max(sides, 14), max(rings, 8))
        wood = material_of(color)
        if wood is None:
            hs.ball(self.part, Vector(at), size, color, sides, rings)
            return
        source = ms.Part()
        hs.ball(source, Vector(at), size, "papier", sides, rings)
        for corners in source.faces:
            points = [source.points[i] for i in corners]
            self.part.face(points, [((p.x - p.y) / 1.2, (p.z + p.y * 0.3) / 1.2) for p in points], wood.material, wood.color)

    def cushion(self, size, at, color: str, turn: float = 0.0, tilt: float = 0.0, puff: float = 0.10, round_edge: float = 0.45, seam: bool = True) -> None:
        """Polster statt Quader; at = Mitte der Unterseite."""
        frame = Matrix.Translation(Vector(at) + UP * size[2] / 2) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(tilt, 4, "X")
        soft.cushion(self.part, size, frame, material_of(color), self.rng, puff, round_edge, seam)

    def pillow(self, size, at, color: str, turn: float = 0.0, tilt: float = 0.0) -> None:
        """Kissen; size: Breite, Tiefe, Dicke; at = Mitte. tilt: 0 = liegt flach, 90° = steht aufrecht."""
        frame = Matrix.Translation(Vector(at)) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Rotation(tilt, 4, "X")
        soft.pillow(self.part, size, frame, material_of(color), self.rng)

    def sheet(self, w: float, h: float, top, color: str, turn: float = 0.0, amount: float = 0.012, folds: float = 22.0, phase: float = 0.0, fall: float = 0.0) -> None:
        """Hängende Stoffbahn; top = Mitte der Oberkante."""
        soft.sheet(self.part, w, h, Matrix.Translation(Vector(top)) @ Matrix.Rotation(turn, 4, "Z"), material_of(color), amount, folds, phase, 0.004, fall)

    def garment(self, top, color: str, turn: float = 0.0, width: float = 0.42, height: float = 0.72, deep: float = 0.11) -> None:
        """Hemd oder Jacke; top = Mitte des Kragens."""
        soft.garment(self.part, Matrix.Translation(Vector(top)) @ Matrix.Rotation(turn, 4, "Z"), material_of(color), self.rng, width, height, deep, height * 0.70)

    def pipe(self, points, r: float, color: str, sides: int = 6) -> None:
        sides = max(sides, 24) if r > 0.08 else max(sides, 10) if r > 0.012 else sides
        hs.pipe(self.part, points, r, color, sides)

    def quad(self, points, color: str) -> None:
        """Ebenes Vieleck aus der Palette oder aus Stoff, von vorne (gegen den Uhrzeigersinn) sichtbar."""
        wood = material_of(color)
        points = [Vector(p) for p in points]
        if wood is None:
            self.part.face(points, [mx.swatch_uv(color)] * len(points), mx.PALETTE_MATERIAL_NAME)
        else:
            self.part.face(points, [((p.x + p.y) / 1.2, p.z / 1.2) for p in points], wood.material, wood.color)

    def solid(self, low, high) -> None:
        self.stage.box(low, high)


def material_of(color: str) -> Wood | None:
    """Holz, Stoff oder Verputz zu einem Farbnamen; None = Farbfeld der Palette."""
    kind, _, name = color.partition(":")
    if name:
        return Wood({"stoff": "cloth", "putz": "plaster"}[kind], COLORS[name], (0,))
    return WOODS.get(color)


def bounds(part: ms.Part) -> tuple[Vector, Vector]:
    return (Vector([min(p[i] for p in part.points) for i in range(3)]), Vector([max(p[i] for p in part.points) for i in range(3)]))


# ---------------------------------------------------------------------------------------------- Rohbau

class WallStyle:
    """Aussehen einer Wand: Füllung (Bretter, Bruchstein, Verputz), Balken und Fensterrahmen."""

    def __init__(self, fill: str, wood: str = "", trim: str = "warm", upright: bool = True, board: float = 0.25, tint: ms.Color = ms.WHITE, frame: bool = False) -> None:
        self.fill, self.wood, self.trim, self.upright, self.board, self.tint, self.frame = fill, wood, trim, upright, board, tint, frame


WALL_STYLES: dict[str, WallStyle] = {
    "natur": WallStyle("boards", "warm"), "hell": WallStyle("boards", "hell", "honig"), "dunkel": WallStyle("boards", "dunkel", "dunkel"),
    "rot": WallStyle("boards", "rot", "weiss"), "blau": WallStyle("boards", "blau", "weiss"), "gruen": WallStyle("boards", "gruen", "warm"),
    "block": WallStyle("boards", "braun", "braun", upright=False, board=0.30), "stein": WallStyle("rubble", trim="warm"),
    "putz": WallStyle("plaster", trim="braun", tint=COLORS["weiss"]), "fachwerk": WallStyle("plaster", trim="braun", tint=paint(0.93, 0.86, 0.70), frame=True),
}


def _corner_post(m: Model, x: float, height: float, wood: str, wide: float) -> None:
    """Eckpfosten: Alle vier Seiten sind gleich, damit zwei Wände an derselben Ecke nicht flackern."""
    tone, half = WOODS[wood], wide / 2
    for turn in range(4):
        frame = Matrix.Translation((x, 0, 0)) @ Matrix.Rotation(turn * math.pi / 2, 4, "Z")
        points = [frame @ Vector(p) for p in ((half, -half, 0), (half, half, 0), (half, half, height), (half, -half, height))]
        m.part.face(points, [(0.02, 0), (0.15, 0), (0.15, height / ms.PLANK_TILE), (0.02, height / ms.PLANK_TILE)], tone.material, tone.color)
    m.part.face([Vector((x + a * half, b * half, height)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [(0.02, 0), (0.15, 0), (0.15, 0.1), (0.02, 0.1)], tone.material, tone.color)


@shape
def wall(m: Model, style: str = "natur", kind: str = "voll") -> None:
    """Wand von 2 m Breite. kind: voll, fenster, fenster_breit, tuer, tor, durchgang, knie (halbe Höhe), giebel (Dreieck, rechts hoch), spitz (First)."""
    look, rng = WALL_STYLES[style], m.rng
    height = {"knie": RISE, "giebel": RISE, "spitz": RISE / 2}.get(kind, STOREY)
    hole = {"fenster": Opening(0, 0.95, 0.95, 1.15), "fenster_breit": Opening(0, 0.85, 1.50, 1.30), "tuer": Opening(0, 0.0, 1.05, 2.15),
            "tor": Opening(0, 0.0, 1.60, 2.25), "durchgang": Opening(0, 0.0, 1.40, 2.30)}.get(kind)
    slope = {"giebel": lambda x: RISE * (x + 1.0) / 2.0, "spitz": lambda x: RISE / 2 * (1.0 - abs(x))}.get(kind)
    for side in (1, -1):                        # beide Seiten; hinten ist x gespiegelt
        frame = hs.wall_frame("front" if side > 0 else "back", WALL / 2)
        at = -side                              # Wand-Koordinate x → Modell-x
        top = (lambda x, s=at: max(slope(x * s), 0.004)) if slope else None
        holes = [hole] if hole else []
        if look.fill == "boards":
            hs.board_wall(m.part, frame, (-1, 1), (0, height), WOODS[look.wood], rng, holes, top, look.upright, look.board)
        else:
            hs.flat_wall(m.part, frame, (-1, 1), (0, height), look.fill, holes, look.tint, top, moss=0.0, depth=WALL / 2)
        if look.frame:
            _timber_frame(m, frame, kind, height)
        if hole:
            _trim(m, frame, hole, look.trim)
    if kind in ("fenster", "fenster_breit"):
        _glass(m, hole, look.trim, 2 if kind == "fenster" else 3)
    if kind in ("tuer", "tor"):
        _door_leaves(m, hole, look, 1 if kind == "tuer" else 2)
    index = list(WALL_STYLES).index(style)
    if slope is None:
        for x in (-1, 1):
            _corner_post(m, x, height, look.trim, 0.225 + index * 0.003)
        for z in (0.0, height - 0.10):
            if hole is None or hole.z > 0 or z > 0:
                m.box((2.0, WALL + 0.05, 0.10), (0, 0, z), look.trim)
        if hole and hole.z == 0:
            for x in (-1, 1):
                wide = 1 - hole.width / 2
                m.box((wide, WALL + 0.05, 0.10), (x * (1 - wide / 2), 0, 0), look.trim)
    _wall_collision(m, hole, height, slope)


def _timber_frame(m: Model, frame: Matrix, kind: str, height: float) -> None:
    trim, lines = WOODS["braun"], []
    if kind == "voll":
        lines = [(-0.9, 0.2, 0.9, 2.8), (-0.95, 1.5, 0.95, 1.5)]
    elif kind.startswith("fenster"):
        lines = [(-0.95, 0.72, 0.95, 0.72), (-0.95, 2.35, 0.95, 2.35), (-0.9, 0.15, -0.3, 0.70), (0.9, 0.15, 0.3, 0.70)]
    elif kind == "knie":
        lines = [(-0.9, 0.15, 0, 1.35), (0.9, 0.15, 0, 1.35)]
    elif kind in ("tuer", "tor", "durchgang"):
        lines = [(-0.95, 2.5, 0.95, 2.5)]
    if lines:
        hs.timbers(m.part, frame, lines, trim, m.rng, 0.14, 0.05)


def _trim(m: Model, frame: Matrix, o: Opening, wood: str) -> None:
    beam = lambda a, b: hs.wood_beam(m.part, frame, (a[0], -0.03, a[1]), (b[0], -0.03, b[1]), (0.10, 0.07), WOODS[wood], m.rng, segments=1)
    for x in (o.left - 0.04, o.right + 0.04):
        beam((x, o.z), (x, o.top + 0.05))
    beam((o.left - 0.12, o.top + 0.06), (o.right + 0.12, o.top + 0.06))
    if o.z > 0:
        beam((o.left - 0.12, o.z - 0.05), (o.right + 0.12, o.z - 0.05))


def _glass(m: Model, o: Opening, wood: str, panes: int) -> None:
    corners = [(o.left, o.z), (o.right, o.z), (o.right, o.top), (o.left, o.top)]
    m.part.face([Vector((-x, 0, z)) for x, z in corners], [(0, 0), (1, 0), (1, 1), (0, 1)], "clear_glass")
    for x in [o.left + 0.02, o.right - 0.02] + [o.left + o.width * i / panes for i in range(1, panes)]:
        m.box((0.045, 0.05, o.height), (x, 0, o.z), wood)
    for z in (o.z, o.z + o.height / 2 - 0.02, o.top - 0.045):
        m.box((o.width, 0.05, 0.045), (0, 0, z), wood)


def _door_leaves(m: Model, o: Opening, look: WallStyle, count: int) -> None:
    """Türblätter als eigene Objekte (sie drehen sich im Spiel um die Angel)."""
    wide = o.width / count
    for side in ((-1,) if count == 1 else (-1, 1)):
        leaf = Model(m.stage.name + "_leaf")
        wood = "braun" if look.trim in ("warm", "honig") else ("dunkel" if look.trim == "braun" else look.trim)
        for i in range(4):
            leaf.box((wide / 4 - 0.006, 0.045, o.height - 0.02), (-side * (i + 0.5) * wide / 4, 0, 0.01), wood)
        for z in (0.35, o.height - 0.45):
            for y in (-0.032, 0.032):
                leaf.box((wide - 0.08, 0.02, 0.11), (-side * wide / 2, y, z), wood)
        for y in (-0.06, 0.06):
            leaf.ball((0.055, 0.055, 0.055), (-side * (wide - 0.10), y, 1.02), "messing", 8, 4)
        m.leaves.append((leaf.part, Vector((side * o.width / 2, 0, 0))))


def _wall_collision(m: Model, o: Opening | None, height: float, slope) -> None:
    half = WALL / 2
    if slope is not None:
        top = [(-1, 0.02), (1, slope(1) + 0.02)] if slope(1) > 0.1 else [(-1, 0.02), (0, slope(0)), (1, 0.02)]
        m.stage.hulls.append([Vector((x, y, z)) for y in (-half, half) for x, z in [(-1, 0), (1, 0)] + top])
        return
    if o is None or o.z > 0:                    # Fenster halten wie eine Wand
        m.solid((-1, -half, 0), (1, half, height))
        return
    m.solid((-1, -half, 0), (o.left, half, height))
    m.solid((o.right, -half, 0), (1, half, height))
    m.solid((o.left, -half, o.top), (o.right, half, height))


@shape
def floor(m: Model, style: str = "warm", pattern: str = "dielen") -> None:
    """Bodenplatte 2 × 2 m, Oberseite auf 0. pattern: dielen, parkett, platten, fliesen, schach, glatt."""
    rng, part = m.rng, m.part
    low = -SLAB
    if pattern == "dielen":
        for i in range(7):
            m.box((2.0, 2.0 / 7 - 0.006, 0.04), (0, -1 + (i + 0.5) * 2 / 7, -0.04), style)
    elif pattern == "parkett":
        for i in range(4):
            for k in range(4):
                for n in range(3):
                    shift = (n - 1) / 6
                    x, y = -0.75 + i * 0.5, -0.75 + k * 0.5
                    size, at = ((0.496, 0.162, 0.04), (x, y + shift, -0.04)) if (i + k) % 2 else ((0.162, 0.496, 0.04), (x + shift, y, -0.04))
                    m.box(size, at, style)
    elif pattern in ("platten", "fliesen", "schach"):
        count = 3 if pattern == "platten" else 5
        wide = 2.0 / count
        for i in range(count):
            for k in range(count):
                x, y = -1 + (i + 0.5) * wide, -1 + (k + 0.5) * wide
                if pattern == "platten":
                    ms.slab(part, (wide - 0.012, wide - 0.012, 0.05), Matrix.Translation((x, y, -0.025)), rng, 0.008, color=hs.STONE, jitter=0.004)
                else:
                    color = style if pattern == "fliesen" or (i + k) % 2 else "stoff_schwarz"
                    m.box((wide - 0.01, wide - 0.01, 0.03), (x, y, -0.03), color)
    else:
        m.box((2.0, 2.0, 0.04), (0, 0, -0.04), style)
    m.box((2.0, 2.0, 0.02), (0, 0, -0.065), "stein_dunkel" if pattern != "dielen" else "braun")
    for i in range(4):                          # Unterseite: Decke des Raums darunter
        m.box((0.496, 2.0, 0.03), (-0.75 + i * 0.5, 0, -0.10), "honig")
    for x in (-0.5, 0.5):
        m.box((0.10, 2.0, 0.06), (x, 0, low - 0.01), "warm")
    m.solid((-1, -1, low), (1, 1, 0))


@shape
def stairs(m: Model, wood: str = "warm", stone: bool = False) -> None:
    """Treppe über zwei Felder (Tiefe 4 m), unten vorne (+Y), oben hinten (−Y), ein Geschoss hoch."""
    if stone:
        count = 16
        for i in range(count):
            y, z = 2 - (i + 0.5) * 4 / count, STOREY * (i + 1) / count
            ms.slab(m.part, (1.7, 4 / count + 0.02, 0.19), Matrix.Translation((0, y, z - 0.095)), m.rng, 0.012, color=hs.STONE, jitter=0.004)
        for x in (-0.86, 0.86):
            m.quad([(x, 2, 0), (x, -2, STOREY - 0.2), (x, -2, STOREY), (x, 2, 0.19)][:: -1 if x > 0 else 1], "stein")
        m.stage.slope((0, 2.05, 0), (0, -2, STOREY), 1.7, 0.2)
    else:
        bs.flight(m.stage, (0, 1.98, 0), (0, -2, STOREY), 1.5, m.rng)
    for side in (-1, 1):
        x = side * 0.84
        for i in range(5):
            t = 0.02 + i * 0.235
            foot = Vector((x, 2 - 4 * t, STOREY * t))
            m.beam(foot, foot + UP * 0.9, (0.07, 0.07), wood)
        m.beam((x, 1.92, 0.96), (x, -1.84, 0.96 + STOREY * 0.94), (0.08, 0.06), wood, SIDEWAYS)
        m.stage.slope((x, 1.95, 0), (x, -1.9, STOREY * 0.96), 0.06, 0.1, 0.95)


@shape
def ladder(m: Model, wood: str = "warm") -> None:
    """Leiter an der Rückseite eines Feldes, ein Geschoss hoch."""
    for x in (-0.28, 0.28):
        m.beam((x, -0.62, 0), (x, -0.86, STOREY + 0.85), (0.08, 0.06), wood)
    for i in range(12):
        z = 0.25 + i * 0.29
        cs.log(m.part, (-0.30, -0.62 - 0.24 * z / 3.85, z), (0.30, -0.62 - 0.24 * z / 3.85, z), 0.025, m.rng, 6)


COVERINGS: dict[str, tuple[cs.Covering, str]] = {
    "ziegel": (cs.ROOF_TILES, "warm"), "schindel": (cs.SHINGLES, "warm"), "schiefer": (cs.SLATE, "dunkel"),
    "stroh": (cs.Covering("straw", 1.6, 1.6, 4, 0.0, 0.4, 0.07), "warm"), "moos": (cs.Covering("moss", 1.6, 1.6, 3, 0.0, 0.5, 0.05), "braun"),
}


@shape
def roof(m: Model, style: str = "ziegel", kind: str = "schraege") -> None:
    """Dach über einem Feld: steigt von vorne (+Y, Höhe 0) nach hinten (−Y, Höhe 1,5).
    kind: schraege, fenster (mit Dachfenster), first (steigt von beiden Seiten zur Mitte), ecke (Walm: links und vorne schräg), traufe (Vordach)."""
    covering, wood = COVERINGS[style]
    part, rng = m.part, m.rng
    slope = lambda a, b, ridge, other=None: cs.shingle_slope(part, a, b, ridge, rng, covering, other)
    if kind in ("schraege", "fenster"):
        slope((1, 1, 0), (-1, 1, 0), (1, -1, RISE))
        for x in (-0.95, 0.0, 0.95):
            m.beam((x, 1, -0.09), (x, -1, RISE - 0.09), (0.09, 0.12), wood, SIDEWAYS)
        m.stage.slope((0, 1, 0.02), (0, -1, RISE + 0.02), 2.0, 0.14)
        if kind == "fenster":
            tilt = math.atan2(RISE, 2.0)
            frame = Matrix.Translation((0, 0, RISE / 2 + 0.10)) @ Matrix.Rotation(-tilt, 4, "X")
            hs.box(part, (1.05, 1.25, 0.10), frame, WOODS[wood], rng)
            for z, turn in ((0.052, 1), (-0.24, -1)):
                points = [frame @ Vector((x * turn, y, z)) for x, y in ((-0.42, -0.52), (0.42, -0.52), (0.42, 0.52), (-0.42, 0.52))]
                part.face(points, [mx.swatch_uv("eis")] * 4, mx.PALETTE_MATERIAL_NAME)
            hs.box(part, (0.05, 1.05, 0.03), frame @ Matrix.Translation((0, 0, 0.06)), WOODS[wood], rng)
    elif kind == "first":
        slope((1, 1, 0), (-1, 1, 0), (1, 0, RISE / 2))
        slope((-1, -1, 0), (1, -1, 0), (-1, 0, RISE / 2))
        hs.ridge_caps(part, Vector((-1, 0, RISE / 2)), Vector((1, 0, RISE / 2)), rng, covering)
        for x in (-0.95, 0.95):
            for side in (-1, 1):
                m.beam((x, side, -0.09), (x, 0, RISE / 2 - 0.09), (0.09, 0.12), wood, SIDEWAYS)
        for side in (-1, 1):
            m.stage.slope((0, side, 0.02), (0, 0, RISE / 2 + 0.02), 2.0, 0.14)
    elif kind == "ecke":
        top = (1, -1, RISE)
        slope((1, 1, 0), (-1, 1, 0), top, top)
        slope((-1, 1, 0), (-1, -1, 0), top, top)
        hs.ridge_caps(part, Vector((-1, 1, 0.02)), Vector(top), rng, covering, 0.10)
        m.stage.hulls.append([Vector(p) for p in ((1, 1, 0), (-1, 1, 0), (-1, -1, 0), top, (1, 1, 0.05), (-1, 1, 0.05), (-1, -1, 0.05), (1, -1, RISE + 0.03))])
    else:                                       # Traufe: 60 cm Überstand, hinten schliesst das Dach an
        drop = 0.6 * RISE / 2
        slope((1, 0.6, -drop), (-1, 0.6, -drop), (1, 0, 0))
        for x in (-0.9, -0.3, 0.3, 0.9):
            m.beam((x, 0.55, -drop - 0.07), (x, 0, -0.09), (0.09, 0.11), wood, SIDEWAYS)
        m.box((2.0, 0.03, 0.16), (0, 0.6, -drop - 0.13), wood)
        m.pipe([(-1, 0.68, -drop - 0.02), (1, 0.68, -drop - 0.02)], 0.055, "kupfer", 8)


@shape
def railing(m: Model, wood: str = "warm", kind: str = "stangen") -> None:
    """Geländer oder Zaun auf einer Feldkante, 2 m breit. kind: stangen, staebe, latten, seil, brueste (geschlossen), tor."""
    top = 1.0
    if kind == "tor":
        for x in (-0.95, 0.95):
            m.beam((x, 0, 0), (x, 0, 1.25), (0.12, 0.12), wood)
            m.solid((x - 0.06, -0.06, 0), (x + 0.06, 0.06, 1.2))
        leaf = Model(m.stage.name + "_leaf")
        for i in range(8):
            leaf.box((0.13, 0.03, 0.85), (0.14 + i * 0.22, 0, 0.12), wood)
        for z in (0.28, 0.75):
            leaf.box((1.74, 0.05, 0.09), (0.90, 0, z), wood)
        m.leaves.append((leaf.part, Vector((-0.88, 0, 0))))
        return
    for x in (-0.96, 0.96):
        m.beam((x, 0, 0), (x, 0, top + 0.03), (0.09, 0.09), wood)
    if kind == "seil":
        for z, sag in ((0.92, 0.10), (0.52, 0.10)):
            cs.rope(m.part, [Vector((-0.96 + i * 0.24, 0, z - sag * math.sin(math.pi * i / 8))) for i in range(9)], 0.02)
    else:
        m.beam((-0.96, 0, top), (0.96, 0, top), (0.10, 0.07), wood, UP)
        if kind == "stangen":
            for z in (0.35, 0.68):
                cs.log(m.part, (-0.96, 0, z), (0.96, 0, z), 0.032, m.rng, 7)
        else:
            count = {"staebe": 13, "latten": 9, "brueste": 8}[kind]
            wide = {"staebe": 0.035, "latten": 0.12, "brueste": 0.228}[kind]
            for i in range(count):
                m.box((wide, 0.03, top - 0.10), (-0.92 + 1.84 * (i + 0.5) / count, 0, 0.06), wood)
    m.solid((-1, -0.05, 0), (1, 0.05, top))


@shape
def low_wall(m: Model, kind: str = "stein") -> None:
    """Gartenmauer oder Hecke auf einer Feldkante."""
    if kind == "stein":
        ms.rubble(m.part, (2.0, 0.34, 0.8), Vector((0, 0, 0)), m.rng, step=0.28, moss=0.6, flush_ends=True)
        for i in range(3):
            ms.slab(m.part, (0.67, 0.42, 0.08), Matrix.Translation((-0.667 + i * 0.667, 0, 0.83)), m.rng, 0.015, color=hs.STONE, jitter=0.01)
    else:
        m.box((1.9, 0.26, 0.9), (0, 0, 0), "nadeln")
        for i in range(12):
            for y in (-0.10, 0.10):
                ps.crossed(m.part, ["round_a", "hazel_a", "round_b"], 2, 0.62, 0.05, 0.1, m.rng.random() * 3, at=Vector((-0.92 + i * 0.167, y, 0.10 + 0.42 * (i % 2))))
    m.solid((-1, -0.17, 0), (1, 0.17, 0.95))


@shape
def post(m: Model, wood: str = "warm", h: float = 3.0, size: float = 0.2, stone: bool = False, brace: bool = False) -> None:
    if stone:
        ms.rubble(m.part, (0.45, 0.45, h), Vector((0, 0, 0)), m.rng, step=0.24, moss=0.0)
        size = 0.45
    else:
        m.beam((0, 0, 0), (0, 0, h), (size, size), wood)
        if brace:
            for side in (-1, 1):
                m.beam((0, 0, h - 0.7), (side * 0.62, 0, h - 0.05), (0.11, 0.09), wood)
    m.solid((-size / 2, -size / 2, 0), (size / 2, size / 2, h))


@shape
def flue(m: Model, h: float = 3.0, top: bool = False) -> None:
    """Gemauerter Kaminzug; top = Kopf mit Abdeckplatte."""
    ms.rubble(m.part, (0.7, 0.7, h), Vector((0, 0, 0)), m.rng, step=0.25, moss=0.0)
    if top:
        for x in (-0.24, 0.24):
            for y in (-0.24, 0.24):
                m.box((0.14, 0.14, 0.2), (x, y, h), "stein")
        ms.slab(m.part, (0.95, 0.95, 0.09), Matrix.Translation((0, 0, h + 0.24)), m.rng, 0.02, color=hs.STONE, jitter=0.01)


# ---------------------------------------------------------------------------------------------- Möbel

@shape
def table(m: Model, w: float = 1.8, d: float = 0.8, h: float = 0.76, wood: str = "warm", top: str = "", round: bool = False, legs: str = "vier", cloth: str = "", drawer: bool = False) -> None:
    top = top or wood
    if round:
        m.cyl(w / 2, 0.05, (0, 0, h - 0.05), top, 20)
        if legs == "saeule":
            m.cyl(0.07, h - 0.09, (0, 0, 0.04), wood, 8)
            for turn in (0, math.pi / 2):
                m.box((w * 0.62, 0.09, 0.07), (0, 0, 0), wood, turn)
        else:
            for x in (-1, 1):
                for y in (-1, 1):
                    m.beam((x * w * 0.32, y * w * 0.32, 0), (x * w * 0.25, y * w * 0.25, h - 0.04), (0.07, 0.07), wood)
    else:
        m.board(w, d, h, top)
        x, y = w / 2 - 0.09, d / 2 - 0.08
        if legs == "kreuz":
            for s in (-1, 1):
                for k in (-1, 1):
                    m.beam((s * (x - 0.1), -y * k, 0), (s * (x - 0.1), y * k, h - 0.05), (0.09, 0.06), wood, SIDEWAYS)
            m.beam((-x + 0.1, 0, h * 0.48), (x - 0.1, 0, h * 0.48), (0.08, 0.06), wood)
        elif legs == "wange":
            for s in (-1, 1):
                m.box((0.05, d - 0.10, h - 0.05), (s * x, 0, 0), wood)
        else:
            for sx in (-1, 1):
                for sy in (-1, 1):
                    m.beam((sx * x, sy * y, 0), (sx * x, sy * y, h - 0.05), (0.08, 0.08), wood)
            for sy in (-1, 1):
                m.box((2 * x, 0.03, 0.09), (0, sy * y, h - 0.14), wood)
        if drawer:
            m.box((w * 0.36, d - 0.14, 0.13), (0, 0.02, h - 0.19), wood)
            m.ball((0.04, 0.04, 0.04), (0, d / 2 - 0.03, h - 0.12), "messing", 6, 4)
    if cloth:
        size = (w * 0.72, w * 0.72) if round else (w * 0.98, d * 0.45)
        m.box((*size, 0.008), (0, 0, h), "stoff:" + cloth)


@shape
def chair(m: Model, wood: str = "warm", seat: str = "", kind: str = "stuhl", h: float = 0.45) -> None:
    """kind: stuhl, sprossen, hocker, barhocker, schemel (rund), klappstuhl, thron."""
    w = 0.44 * h / 0.45 if kind != "barhocker" else 0.36
    if kind == "schemel":
        m.cyl(0.19, 0.045, (0, 0, h - 0.045), wood, 12)
        for k in range(3):
            turn = k * math.tau / 3
            m.beam((math.cos(turn) * 0.18, math.sin(turn) * 0.18, 0), (math.cos(turn) * 0.09, math.sin(turn) * 0.09, h - 0.03), (0.045, 0.045), wood)
    elif kind == "klappstuhl":
        for x in (-w / 2, w / 2):
            m.beam((x, -0.22, 0), (x, 0.2, h), (0.045, 0.025), wood, SIDEWAYS)
            m.beam((x * 0.88, 0.22, 0), (x * 0.88, -0.26, 0.86), (0.045, 0.025), wood, SIDEWAYS)
        for i in range(5):
            m.box((w, 0.07, 0.02), (0, -0.16 + i * 0.085, h - 0.01), wood)
        m.box((w * 0.9, 0.025, 0.14), (0, -0.235, 0.70), wood)
    else:
        legs = 0.05 if kind != "thron" else 0.08
        for x in (-1, 1):
            m.beam((x * w / 2, 0.19, 0), (x * w / 2, 0.19, h), (legs, legs), wood)
            back = {"stuhl": 0.90, "sprossen": 0.98, "thron": 1.45}.get(kind, h)
            m.beam((x * w / 2, -0.19, 0), (x * w / 2, -0.21 if back > h else -0.19, back * (h / 0.45 if kind in ("stuhl", "sprossen") else 1)), (legs, legs), wood)
            m.beam((x * w / 2, -0.19, h * 0.4), (x * w / 2, 0.19, h * 0.4), (0.03, 0.03), wood)
        if kind == "barhocker":
            m.beam((-w / 2, 0.19, 0.25), (w / 2, 0.19, 0.25), (0.035, 0.035), wood)
        m.box((w + 0.05, 0.44, 0.035), (0, 0, h - 0.035), wood)
        if kind == "stuhl":
            for z in (0.62, 0.80):
                m.box((w, 0.025, 0.10), (0, -0.20, z * h / 0.45), wood)
        elif kind == "sprossen":
            for i in range(5):
                m.box((0.03, 0.02, 0.42), (-w * 0.36 + i * w * 0.18, -0.20, h + 0.02), wood)
            m.box((w + 0.04, 0.035, 0.10), (0, -0.20, h + 0.43), wood)
        elif kind == "thron":
            m.cushion((w - 0.06, 0.05, 0.92), (0, -0.19, h + 0.01), "stoff:" + (seat or "rot"), puff=0.5)
            m.box((w + 0.16, 0.06, 0.10), (0, -0.20, 1.40), "messing")
            for x in (-1, 0, 1):
                m.ball((0.10, 0.10, 0.13), (x * w / 2, -0.20, 1.55), "messing", 8, 5)
                if x:
                    m.box((0.08, 0.42, 0.05), (x * w / 2, 0, 0.68), wood)
                    m.beam((x * w / 2, 0.17, h), (x * w / 2, 0.17, 0.69), (0.06, 0.06), wood)
    if seat:
        m.cushion((w * 0.94, 0.40, 0.055), (0, 0.01, h - 0.002), "stoff:" + seat, puff=0.35, round_edge=0.8)


@shape
def bench(m: Model, w: float = 1.6, wood: str = "warm", back: bool = False, cushion: str = "", chest: bool = False) -> None:
    m.board(w, 0.36, 0.45, wood, count=2)
    if chest:
        m.box((w - 0.04, 0.32, 0.38), (0, 0, 0.02), wood)
    else:
        for x in (-1, 1):
            m.box((0.06, 0.32, 0.40), (x * (w / 2 - 0.16), 0, 0), wood)
        m.beam((-w / 2 + 0.16, 0, 0.18), (w / 2 - 0.16, 0, 0.18), (0.08, 0.04), wood)
    if back:
        for x in (-1, 1):
            m.beam((x * (w / 2 - 0.08), -0.17, 0.3), (x * (w / 2 - 0.08), -0.23, 0.95), (0.06, 0.05), wood)
        for z in (0.62, 0.80):
            m.box((w, 0.03, 0.13), (0, -0.20, z), wood)
    if cushion:
        m.cushion((w - 0.06, 0.35, 0.06), (0, 0, 0.449), "stoff:" + cushion, puff=0.22, round_edge=0.8)


@shape
def sofa(m: Model, w: float = 1.9, color: str = "gruen", wood: str = "braun", pillows: tuple = (), kind: str = "") -> None:
    """Sofa oder Sessel (schmal). kind: "" gepolstert, "palette" aus Europaletten."""
    cover = "stoff:" + color
    seats = max(1, int(w / 0.75))
    if kind == "palette":
        for z in (0.0, 0.14):
            for i in range(5):
                m.box((w, 0.13, 0.03), (0, -0.36 + i * 0.18, z + 0.10), wood)
            for x in (-1, 0, 1):
                m.box((0.12, 0.8, 0.10), (x * (w / 2 - 0.07), 0, z), wood)
        base = 0.27
    else:
        for x in (-1, 1):
            for y in (-1, 1):
                m.box((0.06, 0.06, 0.10), (x * (w / 2 - 0.08), y * 0.34, 0), wood)
        m.cushion((w - 0.06, 0.80, 0.21), (0, 0, 0.10), cover, puff=0.0, round_edge=0.25, seam=False)
        m.cushion((w - 0.10, 0.15, 0.60), (0, -0.35, 0.26), cover, puff=0.05, round_edge=0.5)      # Rückwand
        for x in (-1, 1):
            m.cushion((0.15, 0.82, 0.46), (x * (w / 2 - 0.08), 0, 0.12), cover, puff=0.02, round_edge=0.35, seam=False)
            m.cushion((0.21, 0.86, 0.17), (x * (w / 2 - 0.08), 0.005, 0.52), cover, puff=0.06, round_edge=0.92, seam=False)   # Armlehne, gerollt
        base = 0.30
    inner = w - (0.32 if kind != "palette" else 0.04)
    for i in range(seats):
        x = -inner / 2 + (i + 0.5) * inner / seats
        m.cushion((inner / seats - 0.008, 0.66, 0.17), (x, 0.09, base), cover, puff=0.16, round_edge=0.55)
        m.cushion((inner / seats - 0.012, 0.17, 0.46), (x, -0.235, base + 0.14), cover, tilt=0.17, puff=0.24, round_edge=0.62)
    for i, name in enumerate(pillows):
        m.pillow((0.42, 0.42, 0.17), ((-1) ** i * inner * 0.33, -0.07, base + 0.355), "stoff:" + name, 0.22 * (-1) ** i, math.radians(70))
    m.solid((-w / 2, -0.42, 0), (w / 2, 0.10, 0.46))


@shape
def beanbag(m: Model, color: str = "rot", kind: str = "sack") -> None:
    """kind: sack (Sitzsack), kissen (flach), baumstrunk, ballen (Strohballen), moos."""
    if kind == "sack":
        soft.beanbag(m.part, Matrix.Translation((0, 0.03, 0)), material_of("stoff:" + color), m.rng)
    elif kind == "kissen":
        m.cushion((0.60, 0.60, 0.13), (0, 0, 0.012), "stoff:" + color, puff=0.30, round_edge=0.85)
        m.ball((0.045, 0.045, 0.02), (0, 0, 0.172), "stoff:weiss", 8, 4)
    elif kind == "ballen":
        m.box((0.95, 0.48, 0.42), (0, 0, 0), "stroh")
        for x in (-0.25, 0.25):
            m.box((0.025, 0.49, 0.43), (x, 0, -0.002), "seil")
    else:
        ms.tube(m.part, [Vector((0, 0, 0)), Vector((0, 0, 0.12)), Vector((0, 0, 0.42))], [0.31, 0.25, 0.23], 14, "log_peeled", caps=("wood_end", "wood_end"))


FILLS = ("leer", "buecher", "bilderbuecher", "glaeser", "geschirr", "kisten", "koerbe", "spiele", "huete", "pokale", "wolle", "schuhe", "werkzeug", "ordner", "stoffe", "lager", "gewuerze", "flaschen", "steine")


def _fill_row(m: Model, fill: str, w: float, d: float, z: float, tall: float, x0: float = 0.0) -> None:
    """Stellt Dinge auf ein Brett: von −w/2 bis w/2, Höhe z, höchstens «tall» hoch."""
    rng, x = m.rng, -w / 2 + 0.02
    cloth = ["rot", "blau", "gruen", "gelb", "orange", "violett", "braun", "weiss", "tuerkis"]
    while fill != "leer" and x < w / 2 - 0.05:
        left = w / 2 - x
        if fill in ("buecher", "bilderbuecher", "ordner"):
            wide = {"buecher": rng.uniform(0.025, 0.055), "bilderbuecher": rng.uniform(0.02, 0.03), "ordner": 0.07}[fill]
            high = min({"buecher": rng.uniform(0.18, 0.27), "bilderbuecher": rng.uniform(0.24, 0.30), "ordner": 0.30}[fill], tall - 0.03)
            if rng.random() < 0.12:
                x += 0.05
            m.box((wide - 0.003, d * 0.72, high), (x0 + x + wide / 2, 0.02, z), "stoff:" + rng.choice(cloth))
            x += wide
            continue
        wide = {"glaeser": 0.12, "geschirr": 0.17, "kisten": 0.34, "koerbe": 0.36, "spiele": 0.34, "huete": 0.30, "pokale": 0.19, "wolle": 0.14, "schuhe": 0.26,
                "werkzeug": 0.20, "stoffe": 0.30, "lager": 0.38, "gewuerze": 0.075, "flaschen": 0.11, "steine": 0.16}[fill]
        if wide > left:
            break
        at, tone = Vector((x0 + x + wide / 2, 0, z)), rng.choice(cloth)
        if fill in ("glaeser", "gewuerze"):
            r = wide * 0.40
            m.cyl(r, min(r * 2.7, tall - 0.06), at, rng.choice(("beere", "stoff_orange", "moos", "stoff_gelb", "wasser_flach", "pilz_rot")), 8)
            m.cyl(r * 1.05, 0.02, at + UP * min(r * 2.7, tall - 0.06), "messing", 8)
        elif fill == "geschirr":
            if rng.random() < 0.5:
                for k in range(4):
                    hs.turned(m.part, at + UP * k * 0.018, [(0.045, 0.0), (0.078, 0.022)], rng.choice(("papier", "wasser_flach")), 10)
            else:
                m.cyl(0.042, 0.085, at, rng.choice(("papier", "stoff_rot", "stoff_blau")), 8)
        elif fill in ("kisten", "spiele", "lager"):
            for k in range(1 if fill == "kisten" else 3):
                high = 0.20 if fill == "kisten" else 0.055
                if (k + 1) * high < tall:
                    m.box((wide - 0.04 - k * 0.01, d * 0.8, high - 0.004), at + UP * k * high, rng.choice(("warm", "honig")) if fill == "kisten" else "stoff:" + rng.choice(cloth))
        elif fill == "koerbe":
            hs.turned(m.part, at, [(0.12, 0.0), (0.155, 0.16), (0.145, 0.17)], "stroh", 10)
        elif fill == "huete":
            m.cyl(0.14, 0.015, at, "stoff:" + tone, 12)
            m.ball((0.17, 0.17, 0.20), at + UP * 0.05, "stoff:" + tone, 10, 6)
        elif fill == "pokale":
            hs.turned(m.part, at, [(0.055, 0.0), (0.05, 0.03), (0.015, 0.05), (0.018, 0.10), (0.065, 0.15), (0.07, 0.21)], rng.choice(("messing", "stahl", "kupfer")), 10)
        elif fill == "wolle":
            m.ball((0.125, 0.125, 0.12), at + UP * 0.06, "stoff:" + tone, 8, 6)
        elif fill == "schuhe":
            for s in (-1, 1):
                m.box((0.085, 0.24, 0.06), at + Vector((s * 0.055, 0, 0)), rng.choice(("holz_dunkel", "stoff_braun")))
                m.box((0.08, 0.10, 0.09), at + Vector((s * 0.055, -0.07, 0.06)), "stoff_braun")
        elif fill == "werkzeug":
            m.box((0.035, 0.03, 0.22), at + Vector((0, 0, 0)), "warm")
            m.box((0.12, 0.05, 0.05), at + UP * 0.20, "eisen")
        elif fill == "stoffe":
            for k in range(3):
                m.box((wide - 0.03, d * 0.75, 0.05), at + UP * k * 0.052, "stoff:" + rng.choice(cloth))
        elif fill == "flaschen":
            hs.turned(m.part, at, [(0.04, 0.0), (0.042, 0.15), (0.014, 0.20), (0.015, 0.25)], rng.choice(("moos", "stoff_braun", "nadeln")), 8)
        elif fill == "steine":
            m.ball((0.12, 0.10, 0.09), at + UP * 0.045, rng.choice(("stein_hell", "stein", "eis", "kupfer", "stoff_violett")), 6, 4)
        x += wide


@shape
def shelf(m: Model, w: float = 1.2, h: float = 1.9, d: float = 0.34, rows: int = 5, wood: str = "warm", fill: tuple = ("buecher",), back: bool = True, wall: bool = False) -> None:
    """Regal. fill: was auf den Brettern steht, von unten nach oben (wiederholt sich). wall: hängt an der Wand (Ursprung hinten in der Mitte)."""
    if wall:
        for r in range(rows):
            z = r * h / max(rows - 1, 1) - h / 2 if rows > 1 else 0.0
            m.box((w, d, 0.03), (0, d / 2, z - 0.03), wood)
            for x in (-w / 2 + 0.12, w / 2 - 0.12):
                m.box((0.03, d * 0.7, 0.10), (x, d * 0.35, z - 0.13), wood)
            before = len(m.part.points)
            _fill_row(m, fill[r % len(fill)], w - 0.06, d, z, 0.34)
            for i in range(before, len(m.part.points)):
                m.part.points[i].y += d / 2
        return
    for x in (-1, 1):
        m.box((0.04, d, h), (x * (w / 2 - 0.02), 0, 0), wood)
    for r in range(rows):
        z = 0.08 + r * (h - 0.12) / max(rows - 1, 1)
        m.box((w - 0.08, d, 0.03), (0, 0, z - 0.03), wood)
        if r < rows - 1 or rows <= 3:
            _fill_row(m, fill[r % len(fill)], w - 0.10, d, z, (h - 0.12) / max(rows - 1, 1) - 0.04)
    if back:
        m.box((w - 0.04, 0.015, h), (0, -d / 2 + 0.008, 0), wood)


@shape
def cabinet(m: Model, w: float = 1.0, h: float = 1.9, d: float = 0.5, wood: str = "warm", doors: int = 2, drawers: int = 0, top: str = "", paint: str = "", glass: bool = False) -> None:
    """Schrank oder Kommode: unten Schubladen, darüber Türen. paint: Farbe der Fronten."""
    front, y = paint or wood, d / 2
    m.box((w, d - 0.03, h - 0.09), (0, -0.015, 0.06), wood)
    m.box((w + 0.06, d + 0.04, 0.04), (0, 0, h - 0.04), top or wood)
    m.box((w - 0.08, d - 0.10, 0.06), (0, 0, 0), wood)
    level = 0.09
    if drawers:
        tall = 0.20 if doors else (h - 0.16) / drawers
        for i in range(drawers):
            m.box((w - 0.06, 0.025, tall - 0.02), (0, y - 0.01, level), front)
            for x in ((-0.25 * w, 0.25 * w) if w > 0.8 else (0,)):
                m.ball((0.035, 0.035, 0.035), (x, y + 0.02, level + tall / 2), "messing", 6, 4)
            level += tall
    if doors:
        wide, tall = (w - 0.05) / doors, h - 0.07 - level
        for i in range(doors):
            x = -w / 2 + 0.025 + (i + 0.5) * wide
            m.box((wide - 0.012, 0.025, tall), (x, y - 0.01, level), front)
            m.box((wide - 0.14, 0.012, tall - 0.14), (x, y + 0.004, level + 0.07), "eis" if glass else front)
            m.ball((0.035, 0.035, 0.035), (x + (wide / 2 - 0.05) * (1 if i % 2 == 0 else -1), y + 0.03, level + tall * 0.5), "messing", 6, 4)


@shape
def bed(m: Model, w: float = 0.95, wood: str = "warm", color: str = "blau", kind: str = "bett") -> None:
    """kind: bett, kajuete (Etagenbett), matratze, himmel (mit Dach), hoch (Hochbett mit Pult)."""
    length = 2.0

    def mattress(z: float) -> None:
        m.cushion((w - 0.08, length - 0.10, 0.15), (0, 0, z), "stoff:weiss", puff=0.05, round_edge=0.45)
        hang = 0.13 if kind == "matratze" else 0.02          # im Bettgestell steckt die Decke zwischen Matratze und Brett
        wide = w - 0.10 if kind != "matratze" else w - 0.06
        soft.blanket(m.part, wide, length * 0.60, Matrix.Translation((0, 0.30, z + 0.145)), material_of("stoff:" + color), m.rng, hang)
        soft.blanket(m.part, wide + 0.012, 0.17, Matrix.Translation((0, 0.30 - length * 0.30 + 0.07, z + 0.160)), material_of("stoff:weiss"), m.rng, hang)
        m.pillow((min(w * 0.72, 0.68), 0.42, 0.16), (0, -length / 2 + 0.31, z + 0.215), "stoff:weiss", 0.03, 0.10)

    if kind == "matratze":
        mattress(0.02)
        m.solid((-w / 2, -1, 0), (w / 2, 1, 0.12))
        return
    high = {"kajuete": 1.65, "himmel": 2.05, "hoch": 1.75}.get(kind, 0.0)
    for x in (-1, 1):
        for y in (-1, 1):
            m.beam((x * w / 2, y * length / 2, 0), (x * w / 2, y * length / 2, high + 0.05 if high else (0.85 if y < 0 else 0.55)), (0.08, 0.08), wood)
    levels = {"kajuete": (0.28, 1.22), "hoch": (1.35,)}.get(kind, (0.28,))
    for z in levels:
        for x in (-1, 1):
            m.box((0.04, length, 0.16), (x * w / 2, 0, z - 0.04), wood)
        for y in (-1, 1):
            m.box((w, 0.04, 0.24), (0, y * length / 2, z), wood)
        m.box((w - 0.06, length - 0.06, 0.03), (0, 0, z - 0.02), wood)
        mattress(z + 0.02)
        if z > 1.0:
            m.box((0.03, length * 0.6, 0.10), (w / 2, -0.35, z + 0.30), wood)
    if len(levels) == 2 or kind == "hoch":
        for x in (0.10, 0.46):
            m.beam((w / 2 + 0.05, x + 0.35, 0), (w / 2 + 0.05, x + 0.35, levels[-1] + 0.2), (0.05, 0.05), wood)
        for i in range(4):
            m.box((0.04, 0.36, 0.04), (w / 2 + 0.05, 0.63, 0.25 + i * 0.28), wood)
    if kind == "himmel":
        m.box((w + 0.1, length + 0.1, 0.03), (0, 0, high + 0.03), "stoff:" + color)
        for y in (-1, 1):
            for x in (-1, 1):
                m.sheet(0.34, high - 0.12, (x * (w / 2 + 0.045), y * 0.80, high + 0.03), "stoff:" + color, x * -math.pi / 2, 0.024, 58.0)
    if kind == "hoch":
        m.board(w - 0.1, 0.55, 0.74, wood, at=(0, -0.65))


@shape
def counter(m: Model, w: float = 1.0, wood: str = "weiss", top: str = "warm", kind: str = "") -> None:
    """Küchenzeile, 60 cm tief, 90 cm hoch. kind: "" Schrank, schubladen, spuele, herd, holzherd, backofen, kuehlschrank, abwasch, theke."""
    if kind == "kuehlschrank":
        m.box((w, 0.6, 1.75), (0, 0, 0.04), wood)
        for z, tall in ((0.07, 1.10), (1.20, 0.56)):
            m.box((w - 0.03, 0.03, tall), (0, 0.305, z), wood)
            m.box((0.03, 0.04, 0.3), (-w / 2 + 0.08, 0.34, z + tall / 2 - 0.15), "stahl")
        return
    if kind == "holzherd":
        m.box((w, 0.62, 0.78), (0, 0, 0.08), "stoff_schwarz")
        m.box((w + 0.06, 0.68, 0.04), (0, 0, 0.86), "eisen")
        for x in (-0.24 * w, 0.24 * w):
            m.box((w * 0.38, 0.03, 0.30), (x, 0.32, 0.40), "eisen")
            m.box((w * 0.2, 0.04, 0.03), (x, 0.35, 0.60), "messing")
            m.cyl(0.12, 0.01, (x, 0.05, 0.90), "stein_dunkel", 12)
        m.box((w * 0.3, 0.02, 0.10), (-0.24 * w, 0.325, 0.22), "stoff_orange")
        m.pipe([(w * 0.3, -0.2, 0.88), (w * 0.3, -0.2, 2.2), (w * 0.3, -0.34, 2.45)], 0.07, "eisen", 8)
        m.solid((-w / 2, -0.31, 0), (w / 2, 0.32, 0.9))
        return
    m.box((w, 0.56, 0.78), (0, -0.01, 0.08), wood)
    m.box((w - 0.02, 0.46, 0.08), (0, -0.03, 0), "holz_dunkel")
    if kind in ("herd", "backofen"):
        m.box((w - 0.04, 0.03, 0.44), (0, 0.275, 0.20), "stoff_schwarz")
        m.box((w * 0.6, 0.012, 0.22), (0, 0.292, 0.30), "stoff_orange" if kind == "backofen" else "stein_dunkel")
        m.box((w * 0.8, 0.04, 0.025), (0, 0.31, 0.62), "stahl")
        for i in range(4):
            m.cyl(0.022, 0.03, (-w * 0.3 + i * w * 0.2, 0.29, 0.73), "stahl", 8)
    elif kind == "abwasch":
        m.box((w - 0.04, 0.03, 0.70), (0, 0.275, 0.12), "stahl")
        m.box((w * 0.7, 0.05, 0.03), (0, 0.31, 0.72), "eisen")
    elif kind == "schubladen":
        for i in range(3):
            m.box((w - 0.04, 0.025, 0.235), (0, 0.275, 0.10 + i * 0.25), wood)
            m.box((0.16, 0.03, 0.02), (0, 0.30, 0.25 + i * 0.25), "eisen")
    elif kind == "theke":
        for i in range(max(2, int(w / 0.25))):
            n = max(2, int(w / 0.25))
            m.box((w / n - 0.01, 0.03, 0.76), (-w / 2 + (i + 0.5) * w / n, 0.275, 0.09), wood)
    else:
        doors = 2 if w > 0.7 else 1
        for i in range(doors):
            wide = (w - 0.03) / doors
            x = -w / 2 + 0.015 + (i + 0.5) * wide
            m.box((wide - 0.012, 0.025, 0.72), (x, 0.275, 0.11), wood)
            m.box((0.02, 0.03, 0.14), (x + (wide / 2 - 0.05) * (1 if i == 0 and doors == 2 else -1), 0.30, 0.62), "eisen")
    deep = 0.72 if kind == "theke" else 0.62
    if kind == "spuele":
        for y, d in ((-0.27, 0.09), (0.26, 0.11)):
            m.box((w, d, 0.04), (0, y, 0.86), top)
        for x in (-1, 1):
            m.box((w / 2 - 0.26, 0.45, 0.04), (x * (w / 2 + 0.26) / 2, -0.01, 0.86), top)
        m.box((0.52, 0.45, 0.01), (0, -0.01, 0.862), "blech")
        for x in (-0.25, 0.25):
            m.box((0.02, 0.45, 0.035), (x, -0.01, 0.868), "stahl")
        m.pipe([(0, -0.26, 0.9), (0, -0.26, 1.17), (0, -0.17, 1.22), (0, -0.08, 1.16)], 0.018, "stahl", 8)
    else:
        m.box((w + (0.06 if kind == "theke" else 0), deep, 0.04), (0, 0, 0.86), "stoff_schwarz" if kind == "herd" else top)
    if kind == "herd":
        for x in (-1, 1):
            for y in (-1, 1):
                m.cyl(0.085, 0.012, (x * w * 0.23, y * 0.13, 0.90), "stein_dunkel", 12)


@shape
def rug(m: Model, w: float = 1.8, d: float = 1.2, colors: tuple = ("rot", "beige"), kind: str = "streifen") -> None:
    """Teppich. kind: streifen, rand, rund, fell, karo."""
    if kind == "rund":
        for i, name in enumerate(colors):
            m.cyl(w / 2 * (1 - i / (len(colors) + 0.6)), 0.012 + i * 0.003, (0, 0, 0), "stoff:" + name, 24)
        return
    if kind == "fell":
        for at, size in (((0, 0), (1.0, 1.3)), ((-0.42, 0.5), (0.4, 0.5)), ((0.42, 0.5), (0.4, 0.5)), ((-0.40, -0.5), (0.4, 0.5)), ((0.40, -0.5), (0.4, 0.5))):
            m.ball((size[0], size[1], 0.05), (*at, 0.01), "stoff:" + colors[0], 12, 4)
        return
    m.box((w, d, 0.012), (0, 0, 0), "stoff:" + colors[0])
    if kind == "rand":
        for i, name in enumerate(colors[1:], 1):
            m.box((w - 0.22 * i, d - 0.22 * i, 0.003), (0, 0, 0.012 + 0.003 * (i - 1)), "stoff:" + name)
    elif kind == "karo":
        for i in range(6):
            for k in range(4):
                if (i + k) % 2:
                    m.box((w / 6, d / 4, 0.003), (-w / 2 + (i + 0.5) * w / 6, -d / 2 + (k + 0.5) * d / 4, 0.012), "stoff:" + colors[1])
    else:
        for i in range(1, 8, 2):
            m.box((w / 12, d, 0.003), (-w / 2 + i * w / 8, 0, 0.012), "stoff:" + colors[1 + (i // 2) % (len(colors) - 1)])
    for x in (-1, 1):
        for i in range(int(d / 0.1)):
            m.box((0.07, 0.015, 0.006), (x * (w / 2 + 0.03), -d / 2 + 0.05 + i * 0.1, 0), "stoff:beige")


# ---------------------------------------------------------------------------------------------- An der Wand (Ursprung hinten in der Mitte, y = 0 ist die Wand)

MOTIFS: dict[str, list[tuple[str, list[tuple[float, float]]]]] = {
    "berge": [("wasser_flach", [(0, 0), (1, 0), (1, 1), (0, 1)]), ("stein", [(0.0, 0.3), (0.55, 0.3), (0.28, 0.85)]), ("stein_hell", [(0.35, 0.3), (1.0, 0.3), (0.68, 0.72)]),
              ("schnee", [(0.20, 0.68), (0.36, 0.68), (0.28, 0.85)]), ("gras", [(0, 0), (1, 0), (1, 0.32), (0, 0.32)])],
    "see": [("eis", [(0, 0), (1, 0), (1, 1), (0, 1)]), ("gras_dunkel", [(0, 0.42), (1, 0.42), (1, 0.56), (0.6, 0.66), (0, 0.55)]), ("wasser", [(0, 0), (1, 0), (1, 0.44), (0, 0.44)]),
            ("stoff_rot", [(0.35, 0.22), (0.62, 0.22), (0.68, 0.30), (0.30, 0.30)]), ("stoff_weiss", [(0.49, 0.32), (0.64, 0.32), (0.49, 0.62)])],
    "wald": [("stoff_gelb", [(0, 0), (1, 0), (1, 1), (0, 1)]), ("nadeln", [(0.05, 0.2), (0.35, 0.2), (0.20, 0.85)]), ("gras_dunkel", [(0.30, 0.2), (0.68, 0.2), (0.49, 0.95)]),
             ("nadeln", [(0.64, 0.2), (0.95, 0.2), (0.80, 0.78)]), ("erde", [(0, 0), (1, 0), (1, 0.22), (0, 0.22)])],
    "zelt": [("wasser_tief", [(0, 0), (1, 0), (1, 1), (0, 1)]), ("stoff_gelb", [(0.72, 0.74), (0.80, 0.70), (0.88, 0.74), (0.86, 0.84), (0.76, 0.85)]), ("gras_dunkel", [(0, 0), (1, 0), (1, 0.28), (0, 0.28)]),
             ("zeltplane", [(0.18, 0.2), (0.72, 0.2), (0.45, 0.68)]), ("stoff_schwarz", [(0.38, 0.2), (0.52, 0.2), (0.45, 0.5)])],
    "sonne": [("stoff_orange", [(0, 0), (1, 0), (1, 1), (0, 1)]), ("stoff_gelb", [(0.5 + 0.2 * math.cos(k / 12 * math.tau), 0.52 + 0.2 * math.sin(k / 12 * math.tau)) for k in range(12)]),
              ("gras_dunkel", [(0, 0), (1, 0), (1, 0.25), (0.5, 0.42), (0, 0.3)])],
    "gruppe": [("hemd_beige", [(0, 0), (1, 0), (1, 1), (0, 1)])] + [part for i in range(4) for part in (
        ("stoff_blau" if i % 2 else "stoff_gruen", [(0.08 + i * 0.22, 0.05), (0.26 + i * 0.22, 0.05), (0.24 + i * 0.22, 0.48), (0.10 + i * 0.22, 0.48)]),
        ("haut_2" if i % 2 else "haut_4", [(0.17 + i * 0.22 + 0.06 * math.cos(k / 8 * math.tau), 0.60 + 0.10 * math.sin(k / 8 * math.tau)) for k in range(8)]))],
    "karte": [("papier", [(0, 0), (1, 0), (1, 1), (0, 1)]), ("gras", [(0.08, 0.1), (0.6, 0.08), (0.55, 0.6), (0.1, 0.7)]), ("wasser", [(0.62, 0.15), (0.92, 0.2), (0.88, 0.55), (0.66, 0.5)]),
              ("stein", [(0.3, 0.72), (0.7, 0.68), (0.5, 0.94)]), ("markierung_rot", [(0.40, 0.30), (0.46, 0.30), (0.46, 0.36), (0.40, 0.36)])],
    "blume": [("stoff_weiss", [(0, 0), (1, 0), (1, 1), (0, 1)]), ("gras", [(0.47, 0.05), (0.53, 0.05), (0.53, 0.5), (0.47, 0.5)])] + [
        ("stoff_violett", [(0.5 + math.cos(k / 6 * math.tau) * 0.10, 0.6 + math.sin(k / 6 * math.tau) * 0.10), (0.5 + math.cos(k / 6 * math.tau - 0.35) * 0.27, 0.6 + math.sin(k / 6 * math.tau - 0.35) * 0.27),
                           (0.5 + math.cos(k / 6 * math.tau + 0.35) * 0.27, 0.6 + math.sin(k / 6 * math.tau + 0.35) * 0.27)]) for k in range(6)] + [("blume_gelb", [(0.44, 0.54), (0.56, 0.54), (0.56, 0.66), (0.44, 0.66)])],
    "fuchs": [("gras", [(0, 0), (1, 0), (1, 1), (0, 1)]), ("stoff_orange", [(0.22, 0.88), (0.24, 0.45), (0.5, 0.14), (0.76, 0.45), (0.78, 0.88), (0.60, 0.70), (0.40, 0.70)]),
              ("stoff_weiss", [(0.30, 0.42), (0.5, 0.14), (0.70, 0.42), (0.5, 0.36)]), ("stoff_schwarz", [(0.45, 0.14), (0.55, 0.14), (0.55, 0.21), (0.45, 0.21)]),
              ("stoff_schwarz", [(0.36, 0.50), (0.42, 0.50), (0.42, 0.57), (0.36, 0.57)]), ("stoff_schwarz", [(0.58, 0.50), (0.64, 0.50), (0.64, 0.57), (0.58, 0.57)])],
    "eule": [("wasser_tief", [(0, 0), (1, 0), (1, 1), (0, 1)]), ("holz_mittel", [(0.25, 0.1), (0.75, 0.1), (0.82, 0.6), (0.76, 0.9), (0.5, 0.78), (0.24, 0.9), (0.18, 0.6)])] + [
        (color, [(x + r * math.cos(k / 10 * math.tau), 0.62 + r * math.sin(k / 10 * math.tau)) for k in range(10)]) for x in (0.37, 0.63) for color, r in (("stoff_gelb", 0.12), ("stoff_schwarz", 0.05))] +
        [("stoff_orange", [(0.5, 0.40), (0.55, 0.52), (0.45, 0.52)])],
}


def _picture(m: Model, motif: str, w: float, h: float, y: float, z: float = 0.0) -> None:
    for i, (color, points) in enumerate(MOTIFS[motif]):
        m.quad([(w / 2 - x * w, y + i * 0.0012, z - h / 2 + v * h) for x, v in points], color)


@shape
def picture(m: Model, motif: str = "berge", w: float = 0.7, h: float = 0.5, wood: str = "braun") -> None:
    m.box((w + 0.08, 0.03, h + 0.08), (0, 0.016, -h / 2 - 0.04), wood)
    _picture(m, motif, w, h, 0.033)


@shape
def board(m: Model, kind: str = "weiss", w: float = 1.6, h: float = 1.0, wood: str = "warm", stand: bool = False) -> None:
    """Tafel. kind: weiss (Whiteboard), kreide, kork (Pinnwand), plan (Wochenplan), aemtli. stand: auf Füssen statt an der Wand."""
    level = 1.35 if stand else 0.0
    if stand:
        for x in (-1, 1):
            m.beam((x * (w / 2 + 0.03), 0.01, 0), (x * (w / 2 + 0.03), 0.01, level + h / 2 + 0.05), (0.05, 0.05), wood)
            m.box((0.06, 0.6, 0.05), (x * (w / 2 + 0.03), 0, 0), wood)
    base = {"weiss": "stoff_weiss", "kreide": "nadeln", "kork": "seil", "plan": "papier", "aemtli": "holz_hell"}[kind]
    m.box((w + 0.08, 0.03, h + 0.08), (0, 0.016, level - h / 2 - 0.04), wood if kind != "weiss" else "stahl")
    m.box((w, 0.006, h), (0, 0.032, level - h / 2), base)
    y, left, rng = 0.036, w / 2, m.rng

    def note(x: float, z: float, a: float, b: float, color: str, lift: float = 0.0) -> None:
        m.quad([(left - x - s * a, y + lift, level - h / 2 + z + t * b) for s, t in ((0, 0), (1, 0), (1, 1), (0, 1))], color)

    if kind in ("weiss", "kreide"):
        inks = ("stoff_blau", "stoff_rot", "stoff_gruen") if kind == "weiss" else ("papier", "blume_gelb", "papier")
        for i in range(5):
            note(0.12, h * (0.82 - i * 0.15), rng.uniform(0.25, 0.5) * w, 0.02, inks[i % 3])
        note(w * 0.68, h * 0.25, w * 0.02, h * 0.5, inks[0])
        note(w * 0.68, h * 0.25, w * 0.22, 0.02, inks[0])
        for i, tall in enumerate((0.15, 0.3, 0.22, 0.4)):
            note(w * (0.71 + i * 0.05), h * 0.27, w * 0.03, h * tall, inks[i % 3])
        m.box((w * 0.5, 0.06, 0.02), (0, 0.06, level - h / 2 - 0.03), "stahl" if kind == "weiss" else wood)
    elif kind == "kork":
        for i in range(9):
            a, b = rng.uniform(0.14, 0.24), rng.uniform(0.14, 0.24)
            x, z = (i % 5) * w / 5 + 0.04, (h * 0.55 if i < 5 else h * 0.10) + rng.uniform(0, 0.08)
            note(x, z, a, b, rng.choice(("papier", "blume_gelb", "wasser_flach", "stoff_weiss", "hemd_beige")), 0.001 * i)
            m.ball((0.022, 0.022, 0.022), (left - x - a / 2, y + 0.012, level - h / 2 + z + b - 0.02), "markierung_rot", 6, 4)
    else:
        for i in range(8):
            note(0.03 + i * (w - 0.06) / 7 - 0.005, 0.04, 0.01, h - 0.08, "holz_dunkel")
        for i in range(5):
            note(0.03, 0.04 + i * (h - 0.08) / 4 - 0.005, w - 0.06, 0.01, "holz_dunkel", 0.001)
        for i in range(12):
            note(0.06 + (i * 3 % 7) * (w - 0.06) / 7, 0.07 + (i % 4) * (h - 0.08) / 4, (w - 0.06) / 7 - 0.06, (h - 0.08) / 4 - 0.07, rng.choice(("stoff_rot", "stoff_blau", "stoff_gelb", "stoff_gruen", "stoff_orange")), 0.002)


@shape
def drape(m: Model, w: float = 1.2, h: float = 1.6, color: str = "rot", kind: str = "vorhang", second: str = "weiss") -> None:
    """Stoff an der Wand. kind: vorhang (zwei Bahnen), buehne (geschlossen), banner, wimpel, fahne, quilt."""
    name, other = "stoff:" + color, "stoff:" + second
    if kind in ("vorhang", "buehne"):
        m.pipe([(-w / 2 - 0.08, 0.07, h / 2), (w / 2 + 0.08, 0.07, h / 2)], 0.016, "messing")
        for x in (-1, 1):
            m.ball((0.06, 0.06, 0.06), (x * (w / 2 + 0.09), 0.07, h / 2), "messing", 8, 4)
        wide = w * (0.26 if kind == "vorhang" else 0.5)
        for side in (-1, 1):
            m.sheet(wide + 0.01, h - 0.02, (side * (w / 2 - wide / 2), 0.07, h / 2 - 0.005), name, 0.0, 0.026, 62.0, side)
    elif kind == "wimpel":
        points = [Vector((-w / 2 + w * i / 12, 0.03, 0.10 - 0.18 * math.sin(math.pi * i / 12))) for i in range(13)]
        cs.rope(m.part, points, 0.007, 4)
        for i in range(12):
            a, b = points[i], points[i + 1]
            tone = "stoff:" + (color, second, "gelb", "blau")[i % 4]
            tip = (a + b) / 2 - UP * 0.17
            m.quad([b, a, tip], tone)
            m.quad([a, b, tip], tone)
    else:
        m.pipe([(-w / 2 - 0.05, 0.03, h / 2), (w / 2 + 0.05, 0.03, h / 2)], 0.014, "holz_dunkel")
        if kind != "quilt":
            m.sheet(w, h, (0, 0.03, h / 2), name, 0.0, 0.010, 9.0)
        else:
            m.box((w, 0.012, h), (0, 0.03, -h / 2), name)
        if kind == "banner":
            m.box((w * 1.004, 0.034, h * 0.10), (0, 0.032, -h * 0.29), other)
            m.quad([(w * 0.25 * math.sin(k / 10 * math.tau * 3) * (1 if k % 2 else 0.45), 0.045, h * 0.12 + w * 0.25 * math.cos(k / 10 * math.tau * 3) * (1 if k % 2 else 0.45)) for k in range(0)] or
                   [(0, 0.047, h * 0.32), (-w * 0.22, 0.047, h * 0.08), (0, 0.047, -h * 0.14), (w * 0.22, 0.047, h * 0.08)], other)
        elif kind == "fahne":
            m.sheet(w * 0.5, h, (w * 0.25, 0.034, h / 2), other, 0.0, 0.010, 9.0, w * 0.25 * 9.0)
        else:
            for i in range(4):
                for k in range(5):
                    m.box((w / 4 - 0.03, 0.017, h / 5 - 0.03), (-w / 2 + (i + 0.5) * w / 4, 0.03, -h / 2 + k * h / 5 + 0.015), "stoff:" + (color, second, "gelb", "blau", "gruen")[(i * 2 + k) % 5])


@shape
def mirror(m: Model, w: float = 0.6, h: float = 1.5, wood: str = "braun", round: bool = False, stand: bool = False, bulbs: bool = False) -> None:
    level = h / 2 + 0.15 if stand else 0.0
    if round:
        ring = lambda r, y, color: m.quad([(-r * math.cos(k / 20 * math.tau), y, r * math.sin(k / 20 * math.tau)) for k in range(20)], color)
        for r, y, color in ((w / 2 + 0.05, 0.02, wood), (w / 2, 0.024, "eis")):
            ring(r, y, color)
        cs.iron(m.part, _ring_part(Vector((0, 0.02, 0)), w / 2 + 0.04, 0.025), "messing")
        return
    m.box((w + 0.10, 0.04, h + 0.10), (0, 0.02, level - h / 2 - 0.05), wood)
    m.box((w, 0.006, h), (0, 0.042, level - h / 2), "eis")
    m.quad([(w * 0.3, 0.047, level - h * 0.1), (w * 0.12, 0.047, level - h * 0.1), (-w * 0.12, 0.047, level + h * 0.38), (w * 0.06, 0.047, level + h * 0.38)], "schnee")
    if stand:
        for x in (-1, 1):
            m.box((0.05, 0.5, 0.05), (x * w / 2, 0, 0), wood)
            m.beam((x * (w / 2 + 0.05), 0, 0), (x * (w / 2 + 0.05), 0, level + 0.1), (0.05, 0.05), wood)
    if bulbs:
        for x in (-1, 1):
            for i in range(4):
                m.ball((0.07, 0.07, 0.07), (x * (w / 2 + 0.03), 0.06, level - h * 0.38 + i * h * 0.25), "blume_gelb", 8, 5)


def _ring_part(center: Vector, radius: float, thick: float) -> ms.Part:
    part = ms.Part()
    cs.ring(part, center, Vector((radius, 0, 0)), Vector((0, 0, radius)), thick, 20, 6)
    return part


@shape
def hooks(m: Model, w: float = 1.0, wood: str = "warm", things: tuple = ()) -> None:
    """Hakenleiste. things: was daran hängt, z. B. "jacke:rot", "krawatte:gelb", "hut:braun", "pfanne", "kelle", "seil", "saege", "tuch:blau", "leer"."""
    m.box((w, 0.03, 0.12), (0, 0.015, -0.06), wood)
    count = max(len(things), 3)
    for i in range(count):
        x = -w / 2 + (i + 0.5) * w / count
        m.pipe([(x, 0.03, 0.0), (x, 0.09, -0.01), (x, 0.10, 0.03)], 0.009, "eisen")
        if i >= len(things):
            continue
        kind, _, color = things[i].partition(":")
        tone = "stoff:" + (color or "blau")
        if kind == "jacke":
            m.garment((x, 0.085, 0.0), tone, 0.0, 0.36, 0.66, 0.12)
        elif kind == "krawatte":
            m.quad([(x + 0.10, 0.10, 0.0), (x - 0.10, 0.10, 0.0), (x - 0.03, 0.10, -0.42), (x + 0.03, 0.10, -0.42)], tone)
            m.box((0.16, 0.04, 0.05), (x, 0.09, -0.04), tone)
        elif kind == "hut":
            m.ball((0.32, 0.05, 0.32), (x, 0.07, -0.06), tone, 14, 6)
            m.ball((0.19, 0.20, 0.19), (x, 0.11, -0.06), tone, 10, 6)
        elif kind == "pfanne":
            m.box((0.03, 0.02, 0.22), (x, 0.09, -0.22), "eisen")
            m.ball((0.24, 0.07, 0.24), (x, 0.08, -0.33), "stoff_schwarz", 14, 6)
        elif kind == "kelle":
            m.box((0.02, 0.015, 0.30), (x, 0.09, -0.30), "stahl")
            m.ball((0.09, 0.05, 0.09), (x, 0.09, -0.33), "stahl", 10, 5)
        elif kind == "seil":
            for k in range(3):
                part = ms.Part()
                cs.ring(part, Vector((x, 0.08 + k * 0.02, -0.18)), Vector((0.11, 0, 0)), Vector((0, 0, 0.19)), 0.012, 14, 5)
                hs.merge(m.part, part, Matrix())
        elif kind == "saege":
            m.quad([(x + 0.05, 0.08, -0.12), (x - 0.05, 0.08, -0.12), (x - 0.02, 0.08, -0.52), (x + 0.05, 0.08, -0.52)], "stahl")
            m.box((0.12, 0.03, 0.12), (x, 0.08, -0.12), "warm")
        elif kind == "tuch":
            m.sheet(0.20, 0.46, (x, 0.085, 0.0), tone, 0.0, 0.020, 60.0)


@shape
def mask(m: Model, color: str = "stoff_orange", kind: str = "fuchs") -> None:
    """Maske an der Wand. kind: fuchs, baer, eule, katze, mond, koenig."""
    m.ball((0.30, 0.16, 0.34), (0, 0.05, 0), color, 14, 8)
    for x in (-1, 1):
        if kind in ("fuchs", "katze"):
            m.part.face([Vector(p) for p in ((x * 0.03, 0.06, 0.12), (x * 0.14, 0.06, 0.08), (x * 0.13, 0.06, 0.26))][:: x], [mx.swatch_uv(color)] * 3, mx.PALETTE_MATERIAL_NAME)
            m.part.face([Vector(p) for p in ((x * 0.03, 0.055, 0.12), (x * 0.14, 0.055, 0.08), (x * 0.13, 0.055, 0.26))][:: -x], [mx.swatch_uv(color)] * 3, mx.PALETTE_MATERIAL_NAME)
        elif kind == "baer":
            m.ball((0.10, 0.06, 0.10), (x * 0.12, 0.05, 0.15), color, 10, 5)
        if kind == "eule":
            m.ball((0.13, 0.05, 0.13), (x * 0.07, 0.115, 0.04), "papier", 12, 5)
        m.ball((0.045, 0.03, 0.05), (x * 0.065, 0.13, 0.04), "stoff_schwarz", 8, 5)
    if kind in ("fuchs", "baer", "katze"):
        m.ball((0.12, 0.14, 0.10), (0, 0.13, -0.06), "stoff_weiss" if kind != "baer" else "holz_hell", 10, 6)
        m.ball((0.04, 0.04, 0.03), (0, 0.20, -0.04), "stoff_schwarz", 8, 4)
    elif kind == "eule":
        m.ball((0.05, 0.08, 0.08), (0, 0.14, -0.03), "stoff_orange", 6, 4)
    elif kind == "koenig":
        for i in range(5):
            m.box((0.055, 0.03, 0.10 + 0.04 * (i % 2)), (-0.12 + i * 0.06, 0.08, 0.14), "messing")
        m.box((0.16, 0.05, 0.12), (0, 0.10, -0.20), "stoff_weiss")


# ---------------------------------------------------------------------------------------------- Licht, Pflanzen, Feuer

@shape
def lamp(m: Model, kind: str = "tisch", color: str = "beige", wood: str = "braun") -> None:
    """kind: tisch, steh, haenge, laterne, haengelaterne, kerze, kerzen, wand, fackel, leuchter (Kronleuchter), lampion, kette."""
    shade, glow = "stoff:" + color, "blume_gelb"
    if kind in ("tisch", "steh"):
        high = 0.28 if kind == "tisch" else 1.35
        m.cyl(0.08 if kind == "tisch" else 0.15, 0.03, (0, 0, 0), wood, 12)
        m.cyl(0.016, high, (0, 0, 0.02), wood, 6)
        size = 0.13 if kind == "tisch" else 0.21
        m.cyl(size, size * 1.4, (0, 0, high), shade, 14, size * 0.62)
        m.ball((size, size, size * 0.7), (0, 0, high), glow, 8, 5)
    elif kind in ("haenge", "lampion", "haengelaterne"):
        m.pipe([(0, 0, 0), (0, 0, -0.45)], 0.008, "stoff_schwarz", 5)
        if kind == "haenge":
            m.cyl(0.24, 0.20, (0, 0, -0.65), shade, 16, 0.06)
            m.ball((0.12, 0.12, 0.12), (0, 0, -0.64), glow, 8, 5)
        elif kind == "lampion":
            m.ball((0.42, 0.42, 0.36), (0, 0, -0.62), shade, 14, 8)
            for z in (-0.46, -0.81):
                m.cyl(0.08, 0.03, (0, 0, z), "holz_dunkel", 10)
        else:
            _lantern(m, -0.75)
    elif kind == "laterne":
        _lantern(m, 0.0)
    elif kind in ("kerze", "kerzen"):
        for i in range(1 if kind == "kerze" else 3):
            x, tall = (i - 1) * 0.11 if kind == "kerzen" else 0.0, 0.14 + 0.05 * (i % 2)
            m.cyl(0.055, 0.015, (x, 0, 0), "messing", 10)
            m.cyl(0.026, tall, (x, 0, 0.012), "stoff:" + color, 8)
            m.ball((0.024, 0.024, 0.055), (x, 0, tall + 0.045), "stoff_orange", 6, 5)
    elif kind in ("wand", "fackel"):
        m.box((0.09, 0.03, 0.18), (0, 0.015, -0.09), wood)
        m.pipe([(0, 0.03, 0), (0, 0.14, -0.02), (0, 0.17, 0.06)], 0.012, "eisen")
        if kind == "wand":
            m.cyl(0.09, 0.14, (0, 0.17, 0.06), shade, 12, 0.055)
            m.ball((0.08, 0.08, 0.05), (0, 0.17, 0.06), glow, 8, 4)
        else:
            m.cyl(0.03, 0.35, (0, 0.17, -0.12), "warm", 8, 0.045)
            m.ball((0.12, 0.12, 0.20), (0, 0.17, 0.30), "stoff_orange", 8, 6)
    elif kind == "leuchter":
        m.pipe([(0, 0, 0), (0, 0, -0.55)], 0.012, "eisen", 5)
        part = ms.Part()
        cs.ring(part, Vector((0, 0, -0.62)), Vector((0.5, 0, 0)), Vector((0, 0.5, 0)), 0.035, 20, 6)
        hs.merge(m.part, part, Matrix())
        for k in range(6):
            turn = k / 6 * math.tau
            x, y = math.cos(turn) * 0.5, math.sin(turn) * 0.5
            m.pipe([(0, 0, -0.35), (x, y, -0.60)], 0.007, "eisen", 4)
            m.cyl(0.025, 0.12, (x, y, -0.59), "papier", 8)
            m.ball((0.024, 0.024, 0.055), (x, y, -0.44), "stoff_orange", 6, 5)
    else:
        points = [Vector((-0.95 + 1.9 * i / 12, 0.03, 0.08 - 0.20 * math.sin(math.pi * i / 12))) for i in range(13)]
        m.pipe(points, 0.007, "stoff_schwarz", 4)
        for i, p in enumerate(points[1:-1]):
            m.ball((0.07, 0.07, 0.085), p - UP * 0.05, ("blume_gelb", "stoff_orange", "stoff_rot", "wasser_flach", "stoff_gruen")[i % 5] if color == "bunt" else glow, 8, 5)


def _lantern(m: Model, z: float) -> None:
    m.box((0.18, 0.18, 0.03), (0, 0, z), "eisen")
    m.cyl(0.065, 0.17, (0, 0, z + 0.03), "blume_gelb", 8)
    for x in (-1, 1):
        for y in (-1, 1):
            m.box((0.015, 0.015, 0.20), (x * 0.075, y * 0.075, z + 0.02), "eisen")
    m.cyl(0.13, 0.07, (0, 0, z + 0.21), "eisen", 4, 0.02)
    m.pipe([(-0.05, 0, z + 0.27), (0, 0, z + 0.34), (0.05, 0, z + 0.27)], 0.008, "eisen", 5)


@shape
def plant(m: Model, cells: tuple = ("round_a",), size: float = 0.6, pot: str = "ziegel", r: float = 0.15, kind: str = "topf", count: int = 3) -> None:
    """Pflanze. kind: topf, kasten (Blumenkiste), beet (Erde mit Reihen), ampel (hängt), vase."""
    if kind == "kasten":
        hs.flower_box(m.part, Matrix.Translation((0, 0, 0.09)), 0.9, m.rng)
        return
    if kind == "beet":
        for x, y, w, d in ((0, -0.48, 1.9, 0.06), (0, 0.48, 1.9, 0.06), (-0.92, 0, 0.06, 0.9), (0.92, 0, 0.06, 0.9)):
            m.box((w, d, 0.26), (x, y, 0), pot)
        m.box((1.8, 0.92, 0.20), (0, 0, 0), "erde")
        for i in range(7):
            for y in (-0.24, 0.24):
                ps.crossed(m.part, [cells[i % len(cells)]], 2, size, 0.03, 0.2, m.rng.random() * 3, at=Vector((-0.78 + i * 0.26, y, 0.20)))
        m.solid((-0.95, -0.5, 0), (0.95, 0.5, 0.25))
        return
    z = 0.0
    if kind == "ampel":
        z = -0.85
        for k in range(3):
            turn = k * math.tau / 3
            m.pipe([(0, 0, 0), (math.cos(turn) * r, math.sin(turn) * r, z + r * 1.4)], 0.006, "seil", 4)
    if kind == "vase":
        hs.turned(m.part, Vector((0, 0, z)), [(r * 0.6, 0.0), (r, r * 0.8), (r * 0.5, r * 1.8), (r * 0.65, r * 2.1)], pot, 12)
        top = r * 1.9
    else:
        hs.turned(m.part, Vector((0, 0, z)), [(r * 0.72, 0.0), (r, r * 1.4), (r * 1.12, r * 1.4), (r * 1.12, r * 1.65), (r * 0.9, r * 1.6)], pot, 14)
        top = r * 1.45
        m.cyl(r * 0.92, 0.01, (0, 0, z + top), "erde", 12)
    ps.crossed(m.part, list(cells), count, size, 0.02, 0.2, 0.3, at=Vector((0, 0, z + top)))
    m.solid((-r, -r, z), (r, r, z + top))


@shape
def hearth(m: Model, kind: str = "kamin") -> None:
    """Feuerstelle im Haus. kind: kamin, kachelofen, schwedenofen, heizung."""
    if kind == "kamin":
        for x in (-1, 1):
            ms.rubble(m.part, (0.38, 0.7, 1.05), Vector((x * 0.66, 0, 0)), m.rng, step=0.22, moss=0.0)
        ms.rubble(m.part, (1.70, 0.7, 0.30), Vector((0, 0, 1.0)), m.rng, step=0.22, moss=0.0)
        m.box((1.9, 0.86, 0.10), (0, 0.04, 1.30), "braun")
        for i in range(4):
            ms.rubble(m.part, (1.4 - i * 0.16, 0.62 - i * 0.03, 0.42), Vector((0, -0.04, 1.40 + i * 0.40)), m.rng, step=0.22, moss=0.0)
        m.box((0.96, 0.04, 1.0), (0, -0.30, 0), "stoff_schwarz")
        ms.slab(m.part, (1.75, 1.0, 0.06), Matrix.Translation((0, 0.14, 0.03)), m.rng, 0.015, color=hs.STONE, jitter=0.01)
        for a, b in (((-0.26, -0.04, 0.12), (0.26, 0.04, 0.12)), ((-0.24, 0.06, 0.20), (0.24, -0.06, 0.22))):
            cs.log(m.part, a, b, 0.055, m.rng, 7)
        m.solid((-0.85, -0.35, 0), (0.85, 0.35, 3.0))
    elif kind == "kachelofen":
        m.box((1.2, 0.8, 0.15), (0, 0, 0), "stein")
        for r in range(6):
            for i in range(4):
                for y, d in ((0.36, 0.04), (-0.36, 0.04)):
                    m.box((0.275, d, 0.265), (-0.42 + i * 0.28, y, 0.16 + r * 0.27), "nadeln" if (r + i) % 3 else "gras_dunkel")
        m.box((1.14, 0.74, 1.62), (0, 0, 0.15), "nadeln")
        m.box((1.24, 0.84, 0.09), (0, 0, 1.77), "stein_hell")
        m.box((0.40, 0.05, 0.34), (0, 0.385, 0.32), "eisen")
        m.box((0.28, 0.02, 0.08), (0, 0.415, 0.38), "stoff_orange")
        m.solid((-0.6, -0.4, 0), (0.6, 0.4, 1.86))
    elif kind == "schwedenofen":
        m.cyl(0.28, 0.95, (0, 0, 0.12), "stoff_schwarz", 14)
        m.cyl(0.31, 0.04, (0, 0, 1.07), "eisen", 14)
        m.box((0.30, 0.06, 0.34), (0, 0.26, 0.50), "eisen")
        m.box((0.22, 0.02, 0.24), (0, 0.295, 0.55), "stoff_orange")
        m.pipe([(0, 0, 1.1), (0, 0, 2.98)], 0.07, "eisen", 8)
        for x in (-1, 1):
            m.box((0.05, 0.4, 0.12), (x * 0.16, 0, 0), "eisen")
        m.solid((-0.3, -0.3, 0), (0.3, 0.3, 1.1))
    else:
        for i in range(10):
            m.box((0.075, 0.12, 0.60), (-0.45 + i * 0.10, 0, 0.12), "stoff_weiss")
        for z in (0.18, 0.62):
            m.pipe([(-0.5, 0, z), (0.55, 0, z)], 0.025, "stoff_weiss")
        m.cyl(0.035, 0.08, (0.55, 0, 0.60), "stahl", 8)


# ---------------------------------------------------------------------------------------------- Einzelstücke aus Grundformen

@shape
def parts(m: Model, p: tuple = (), solid: tuple = ()) -> None:
    """Freies Modell aus Grundformen. Jeder Eintrag: [Form, Farbe, Masse …] mit x, y, z = Mitte der Unterseite:
    ["b", farbe, w, d, h, x, y, z, drehung°?]  Quader          ["z", farbe, r, h, x, y, z, r2?]  Zylinder / Kegel
    ["k", farbe, w, d, h, x, y, z]             Kugel (z Mitte)  ["l", farbe, r, [[x, y, z], …]]   Rohr oder Seil
    ["d", farbe, [[r, z], …], x, y, z]         gedrehte Form    ["g", [felder], grösse, x, y, z]  Grün
    ["p", farbe, w, d, h, x, y, z, drehung°?]  Polster          ["c", farbe, w, d, dicke, x, y, z, drehung°?, kipp°?]  Kissen (z Mitte)
    ["s", farbe, w, h, x, y, z, falten?, drehung°?]  Stoffbahn (z Oberkante, falten in Metern)
    ["u", farbe, w, l, h, x, y, z]             Wanne mit rundem Rand
    ["h", farbe, x, y, z, drehung°?, w?, h?]   Kleidungsstück am Bügel (z Kragen)
    ["t", [farben], w, durchhang, [x, y, z], [x, y, z]]  Hängematte zwischen zwei Punkten
    ["m", motiv, w, h, x, y, z]                Bild             ["o", farbe, r, dicke, x, y, z, "x"|"y"|"z"]  Ring um diese Achse"""
    for entry in p:
        kind, color, *v = entry
        if kind == "b":
            m.box(v[0:3], v[3:6], color, math.radians(v[6]) if len(v) > 6 else 0.0)
        elif kind == "p":
            m.cushion(v[0:3], v[3:6], color, math.radians(v[6]) if len(v) > 6 else 0.0)
        elif kind == "c":
            m.pillow(v[0:3], v[3:6], color, math.radians(v[6]) if len(v) > 6 else 0.0, math.radians(v[7]) if len(v) > 7 else 0.0)
        elif kind == "s":
            m.sheet(v[0], v[1], v[2:5], color, math.radians(v[6]) if len(v) > 6 else 0.0, v[5] if len(v) > 5 else 0.012, 40.0, v[2] * 7)
        elif kind == "u":
            _tub(m, color, v)
        elif kind == "h":
            m.garment(v[0:3], color, math.radians(v[3]) if len(v) > 3 else 0.0, *v[4:6])
        elif kind == "t":
            soft.hammock(m.part, v[0], (Vector(v[2]), Vector(v[3])), v[1], [material_of(name) for name in color])
        elif kind == "z":
            m.cyl(v[0], v[1], v[2:5], color, 14 if v[0] > 0.15 else 10, v[5] if len(v) > 5 else None)
        elif kind == "k":
            m.ball(v[0:3], v[3:6], color, 12, 7)
        elif kind == "l":
            m.pipe(v[1], v[0], color, 7)
        elif kind == "d":
            hs.turned(m.part, Vector(v[1:4]), [tuple(row) for row in v[0]], color, 14)
        elif kind == "g":
            ps.crossed(m.part, list(color), 3, v[0], 0.02, 0.2, at=Vector(v[1:4]))
        elif kind == "m":
            _picture_at(m, color, v)
        elif kind == "o":
            axes = {"x": ((0, 1, 0), (0, 0, 1)), "y": ((1, 0, 0), (0, 0, 1)), "z": ((1, 0, 0), (0, 1, 0))}[v[5]]
            part = ms.Part()
            cs.ring(part, Vector(v[2:5]), Vector(axes[0]) * v[0], Vector(axes[1]) * v[0], v[1], 18, 6)
            cs.iron(m.part, part, color)
        else:
            raise ValueError(f"Unbekannte Grundform «{kind}»")
    for low, high in solid:
        m.solid(low, high)


def _tub(m: Model, color: str, v: list) -> None:
    """Freistehende Badewanne: aussen bauchig, oben ein Wulst, innen glatt."""
    rows = [(0.0, 0.0), (0.62, 0.0), (0.80, 0.05), (0.90, 0.25), (0.95, 0.60), (0.97, 0.90), (1.03, 0.94), (1.04, 0.98), (1.01, 1.0), (0.95, 0.99), (0.90, 0.92), (0.86, 0.60), (0.76, 0.24), (0.55, 0.14), (0.0, 0.13)]
    source, sides = ms.Part(), 36
    for (r0, h0), (r1, h1) in zip(rows, rows[1:]):
        for k in range(sides):
            corners = []
            for r, h, a in ((r0, h0, k), (r0, h0, k + 1), (r1, h1, k + 1), (r1, h1, k)):
                c, s = math.cos(a / sides * math.tau), math.sin(a / sides * math.tau)
                corners.append(Vector((math.copysign(abs(c) ** 0.72, c) * r * v[0] / 2, math.copysign(abs(s) ** 0.72, s) * r * v[1] / 2, h * v[2])) + Vector(v[3:6]))
            corners = corners[1:] if r0 == 0.0 else corners[:3] if r1 == 0.0 else corners
            source.face(corners, [(0, 0)] * len(corners), "x")
    cs.iron(m.part, source, color)


def _picture_at(m: Model, motif: str, v: list) -> None:
    before = len(m.part.points)
    _picture(m, motif, v[0], v[1], v[3], v[4] + v[1] / 2)
    for i in range(before, len(m.part.points)):
        m.part.points[i].x += v[2]
