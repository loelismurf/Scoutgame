# Formen für Gegenstände in der Hand (läuft IN Blender): Stiele, geschliffene Köpfe, Bildflächen, runde Formen.
# Baut auf prop_shapes.py auf. Verwendet von tools/blender/items/make_*.py.
#
# Pivot: Werkzeuge haben ihn an der Griffstelle (+Z = Richtung Werkzeugkopf, +Y = Schneide oder Vorderseite),
# alle anderen Gegenstände unten in der Mitte.

import math

import building_shapes as bs
import camp_shapes as cs
import house_shapes as hs
import model_export as mx
import model_shapes as ms
import prop_shapes as pp
from mathutils import Matrix, Vector

AREA: str = "items"
# Felder im Bild item_pictures.png, gleiche Reihenfolge wie CELLS in tools/textures/build_item_pictures.py.
PICTURES: list[str] = ["fish_trout", "fish_perch", "fish_pike", "fish_whitefish", "fish_char", "postkarte", "dankeskarte", "abzeichen",
                       "karte_a", "karte_b", "karte_c", "kompass", "lagerbuch", "wimpel", "gitarre", "holz_dunkel"]
PAD: float = 6 / 512
BROWN_WOOD: ms.Color = hs.paint(0.88, 0.80, 0.70)
STEEL: ms.Color = hs.paint(0.78, 0.79, 0.80)
DARK: ms.Color = hs.paint(0.17, 0.17, 0.18)
RED: ms.Color = hs.paint(0.66, 0.13, 0.13)
GREEN: ms.Color = hs.paint(0.24, 0.38, 0.17)
FRONT: Matrix = Matrix.Rotation(math.pi, 4, "Z")        # dreht eine Fläche, die nach −Y schaut, nach vorne (+Y)


class Item(bs.Stage):
    """Ein Gegenstand: Modell ohne Kollision (er liegt in der Hand oder auf einem Tisch)."""

    def save(self) -> None:
        self.build()
        mx.export_model(self.name, AREA)


def picture_uv(cell: str, u: float, v: float) -> tuple[float, float]:
    """Stelle im Feld (u nach rechts, v nach unten, je 0–1) als UV."""
    k = PICTURES.index(cell)
    x, y = k % 4 + PAD + u * (1 - 2 * PAD), k // 4 + PAD + v * (1 - 2 * PAD)
    return x / 4, 1.0 - y / 4


def picture(part: ms.Part, cell: str, corners: list[Vector], color: ms.Color = ms.WHITE) -> None:
    """Bild auf ein Viereck: Ecken oben links, oben rechts, unten rechts, unten links (von vorne gesehen)."""
    uvs = [picture_uv(cell, *uv) for uv in ((0, 0), (1, 0), (1, 1), (0, 1))]
    part.face([Vector(p) for p in reversed(corners)], uvs[::-1], "item_pictures", color)


def cutout(part: ms.Part, cell: str, frame: Matrix, size: tuple[float, float], outline: list[tuple[float, float]], thickness: float,
           side: ms.Color, back: ms.Color | None = None, material: str = "tinted") -> None:
    """Platte mit dem Bild vorne; outline: Umriss im Bild (u, v), im Uhrzeigersinn gesehen. frame: Mitte der Unterkante,
    das Bild schaut nach −Y der Lage."""
    material = ms.tinted(side) if material == "tinted" else material
    flat = [((u - 0.5) * size[0], (1 - v) * size[1]) for u, v in outline]
    flat_ccw, outline_ccw = flat[::-1], outline[::-1]
    for a, b, c in pp._triangles(flat_ccw):
        part.face([frame @ Vector((flat_ccw[i][0], -thickness / 2 - 0.0002, flat_ccw[i][1])) for i in (a, b, c)],
                  [picture_uv(cell, *outline_ccw[i]) for i in (a, b, c)], "item_pictures")
        part.face([frame @ Vector((flat_ccw[i][0], thickness / 2, flat_ccw[i][1])) for i in (c, b, a)],
                  [(flat_ccw[i][0] * 2, flat_ccw[i][1] * 2) for i in (c, b, a)], material, back or side)
    for (x0, z0), (x1, z1) in zip(flat_ccw, flat_ccw[1:] + flat_ccw[:1]):
        points = [Vector((x0, thickness / 2, z0)), Vector((x1, thickness / 2, z1)), Vector((x1, -thickness / 2, z1)), Vector((x0, -thickness / 2, z0))]
        part.face([frame @ p for p in points], [(z0, 0), (z1, 0), (z1, thickness), (z0, thickness)], material, side)


def stick(part: ms.Part, points: list, radii: list[float], color: ms.Color = BROWN_WOOD, sides: int = 14, material: str = "planks_fresh",
          tile: float = 0.8, ends: str = "wood_end") -> None:
    """Stiel oder Ast entlang einer Linie."""
    points = [Vector(p) for p in points]
    ms.tube(part, points, radii, sides, material, tile=tile, colors=[color] * len(points), caps=(ends, ends))


def rod(part: ms.Part, points: list, radius: float, color: ms.Color, sides: int = 6) -> None:
    pp.painted_tube(part, points, radius, color, sides)


def turned(part: ms.Part, rows: list[tuple[float, float]], color: ms.Color, sides: int = 12, frame: Matrix = Matrix(), material: str = "tinted",
           flip: bool = False, tile: float = 0.8) -> None:
    pp.lathe(part, frame, rows, material, sides, tile, color, flip)


def blob(part: ms.Part, at, size: tuple[float, float, float], color: ms.Color, sides: int = 8, rings: int = 5, dark: float = 0.7,
         material: str = "tinted", frame: Matrix = Matrix()) -> None:
    """Runde Form (Beere, Kartoffel, Brot), unten dunkler."""
    sides, rings = sides * pp.ROUND, rings * pp.ROUND
    material = ms.tinted(color) if material == "tinted" else material
    rows = []
    for i in range(rings + 1):
        lift = math.pi * i / rings
        r = max(math.sin(lift), 0.02)
        rows.append([frame @ (Vector(at) + Vector((math.cos(k / sides * math.tau) * r * size[0] / 2, math.sin(k / sides * math.tau) * r * size[1] / 2,
                                                   -math.cos(lift) * size[2] / 2))) for k in range(sides)])
    pp.surface(part, rows, material, 0.4, color, closed=True, shade=lambda i, _j: dark + (1 - dark) * i / rings, fine=False)


def head(part: ms.Part, sections: list[tuple[float, float, float, float]], material: str = "rock", color: ms.Color = ms.WHITE, tile: float = 0.45,
         frame: Matrix = Matrix()) -> None:
    """Werkzeugkopf quer zum Stiel: Querschnitte (y, z, halbe Breite, halbe Höhe) von hinten nach vorne, achteckig."""
    rows = []
    for y, z, wide, high in sections:
        rows.append([frame @ Vector((a * wide, y, z + b * high)) for a, b in
                     ((1, -0.45), (1, 0.45), (0.5, 1), (-0.5, 1), (-1, 0.45), (-1, -0.45), (-0.5, -1), (0.5, -1))][::-1])
    source = ms.Part()
    pp.surface(source, rows, material, tile, color, closed=True, fine=False)
    source.face(rows[0][::-1], [(p.x / tile, p.z / tile) for p in rows[0][::-1]], material, color)
    source.face(rows[-1], [(p.x / tile, p.z / tile) for p in rows[-1]], material, color)
    outward(part, source, color)


def outward(part: ms.Part, source: ms.Part, color: ms.Color) -> None:
    """Übernimmt einen geschlossenen Körper und dreht ihn, falls seine Flächen nach innen schauen (Volumen negativ)."""
    volume = 0.0
    for corners in source.faces:
        points = [source.points[i] for i in corners]
        for b, c in zip(points[1:], points[2:]):
            volume += points[0].dot(b.cross(c))
    for corners, number in zip(source.faces, source.face_materials):
        order = corners if volume > 0 else corners[::-1]
        part.face([source.points[i] for i in order], [source.uvs[i] for i in order], source.materials[number], color)


def lashing(part: ms.Part, z: float, radius: float, reach: float, turns: int = 5, thickness: float = 0.006) -> None:
    """Schnur, die einen Kopf an den Stiel bindet: Wicklungen darüber und darunter und ein Kreuz."""
    cs.wrap(part, (0, 0, z + reach), (0, 0, 1), radius + 0.002, turns, thickness, 1.0)
    cs.wrap(part, (0, 0, z - reach), (0, 0, 1), radius + 0.002, turns, thickness, 1.0)
