# Ein ganzes Haus aus Wänden, Öffnungen und Satteldach (läuft IN Blender).
# Einzelteile: house_shapes.py (Wände, Fenster, Türen, Dach) und annex_shapes.py (Balkon, Vordach, Markise …).
#
# Reihenfolge beim Bauen: zuerst window() und door() anmelden, dann wall() je Stockwerk (lässt die Öffnungen frei),
# fill_holes(), roof(), zum Schluss Anbauten. Beispiel: tools/blender/places/make_village_houses.py

import math
import random

import annex_shapes as ax
import building_shapes as bs
import camp_shapes as cs
import house_shapes as hs
import model_export as mx
import model_shapes as ms
from house_shapes import STONE, WARM, Opening, WindowStyle, Wood
from mathutils import Matrix, Vector

Look = tuple[str, ms.Color] | Wood
ALL_SIDES: tuple[str, ...] = ("front", "right", "back", "left")


class House(bs.Stage):
    """Haus um den Nullpunkt. half: halbe Breite (x) und Tiefe (y), eave: Traufhöhe, ridge: Firsthöhe der Wand.
    across=False: Der Giebel schaut nach vorne; across=True: die Traufe schaut nach vorne."""

    def __init__(self, name: str, seed: int, half: tuple[float, float], eave: float, ridge: float, across: bool = False,
                 covering: cs.Covering = cs.ROOF_TILES, overhang: tuple[float, float] = (0.6, 0.5)) -> None:
        super().__init__(name)
        self.rng = random.Random(seed)
        self.half, self.eave, self.ridge, self.across, self.covering, self.overhang = half, eave, ridge, across, covering, overhang
        self.windows: list[tuple[str, Opening, WindowStyle]] = []
        self.doors: list[tuple[str, Opening, dict]] = []
        self.gaps: list[tuple[str, Opening]] = []           # Öffnungen, die jemand anders füllt (Schaufenster)
        self.box((-half[0], -half[1], 0), (half[0], half[1], eave))

    # ------------------------------------------------------------------------------------------ Masse

    @property
    def gable_half(self) -> float:
        return self.half[1] if self.across else self.half[0]

    def length(self, side: str) -> float:
        """Halbe Länge einer Wand."""
        return self.half[0] if side in ("front", "back") else self.half[1]

    def frame(self, side: str) -> Matrix:
        """Lage einer Wand (Wand-Koordinaten, siehe house_shapes.py)."""
        return hs.wall_frame(side, self.half[1] if side in ("front", "back") else self.half[0])

    def is_gable(self, side: str) -> bool:
        return (side in ("left", "right")) == self.across

    def roof_line(self, x: float) -> float:
        """Oberkante der Giebelwand an der Stelle x."""
        return self.ridge - abs(x) / self.gable_half * (self.ridge - self.eave)

    def roof_height(self, x: float, y: float) -> float:
        """Höhe der Dachfläche über einem Punkt (für Kamine und Gauben)."""
        return self.roof_line(y if self.across else x) + 0.12

    # ------------------------------------------------------------------------------------------ Öffnungen

    def window(self, side: str, x: float, z: float, width: float, height: float, style: WindowStyle) -> None:
        self.windows.append((side, Opening(x, z, width, height), style))

    def door(self, side: str, x: float, width: float, height: float, z: float = 0.10, **look) -> None:
        """look: Angaben für house_shapes.door (rise, surround, leaves, wood, trim)."""
        self.doors.append((side, Opening(x, z, width, height), look))

    def holes(self, side: str, low: float, high: float) -> list[Opening]:
        """Öffnungen einer Wand zwischen zwei Höhen, auf diesen Bereich gekürzt."""
        every = [(entry[0], entry[1]) for entry in self.windows + self.doors] + self.gaps
        found = []
        for where, o in every:
            bottom, top = max(o.z, low), min(o.top, high)
            if where == side and top - bottom > 0.02:
                found.append(Opening(o.x, bottom, o.width, top - bottom))
        return found

    def fill_holes(self, wall: tuple[str, ms.Color] = ("plaster", ms.WHITE)) -> None:
        """Setzt Fenster und Türen ein; vor jede Tür kommt eine Schwelle. wall: Wand rund um Türbogen."""
        for side, opening, style in self.windows:
            hs.window(self.part, self.frame(side), opening, style, self.rng)
        for side, opening, look in self.doors:
            hs.door(self.part, self.frame(side), opening, self.rng, **{"wall": wall, **look})
            if opening.z <= 0.2:
                sill = Matrix.Translation((opening.x, -0.10, opening.z / 2))
                ms.slab(self.part, (opening.width + 0.24, 0.52, opening.z), self.frame(side) @ sill, self.rng, 0.02, moss=0.4, color=STONE, jitter=0.01)

    # ------------------------------------------------------------------------------------------ Wände

    def wall(self, low: float, high: float, look: Look, sides: tuple[str, ...] = ALL_SIDES, upright: bool = False, moss: float = 0.8,
             out: float = 0.0) -> None:
        """Ein Stockwerk. look: Holz (Bretterwand) oder (Material, Farbe). Reicht es bis zur Traufe, gehen die Giebelwände bis
        unter das Dach. out: so viel steht dieses Stockwerk vor."""
        for side in sides:
            frame, half = self.frame(side) @ Matrix.Translation((0, -out, 0)), self.length(side) + out
            to_roof = high >= self.eave - 0.01
            top = self.roof_line if to_roof and self.is_gable(side) else None
            holes = self.holes(side, low, 99.0 if top else high)
            if isinstance(look, Wood):
                hs.board_wall(self.part, frame, (-half, half), (low, high), look, self.rng, holes, top, upright)
            else:
                hs.flat_wall(self.part, frame, (-half, half), (low, high), look[0], holes, look[1], top, moss)

    def plinth(self, height: float) -> None:
        doors = {side: [o for s, o, _look in self.doors if s == side] for side in ALL_SIDES}
        hs.plinth(self.part, self.half, height, doors)

    def posts(self, low: float, high: float, wood: Wood, width: float = 0.2, sides: tuple[str, ...] = ALL_SIDES, out: float = 0.0) -> None:
        """Eckpfosten an allen Hausecken."""
        for side in sides:
            x = self.length(side) + out - width * 0.45
            hs.timbers(self.part, self.frame(side) @ Matrix.Translation((0, -out, 0)), [(-x, low, -x, high), (x, low, x, high)], wood, self.rng, width, 0.12)

    def belt(self, z: float, wood: Wood, width: float = 0.24, sides: tuple[str, ...] = ALL_SIDES, thickness: float = 0.16) -> None:
        """Balken rund ums Haus zwischen zwei Stockwerken."""
        for side in sides:
            x = self.length(side) + 0.06
            hs.timbers(self.part, self.frame(side), [(-x, z, x, z)], wood, self.rng, width, thickness)

    # ------------------------------------------------------------------------------------------ Dach

    def roof(self, wood: Wood = WARM, rafters: float = 0.9, gutters: bool = True) -> None:
        """Satteldach mit Pfetten, Sparrenköpfen, Dachrinnen und Kollision."""
        half, reach = self.gable_half, self.half[0] if self.across else self.half[1]
        over, front = self.overhang
        slope = (self.ridge - self.eave) / half
        low, high = self.eave - over * slope + 0.12, self.ridge + 0.12
        turn = Matrix.Rotation(-math.pi / 2, 4, "Z") if self.across else Matrix()
        roof = ms.Part()
        ends = (-reach - front, reach + front)
        hs.gable_roof(roof, half + over, ends, low, high, self.rng, self.covering, wood, half, rafters=rafters)
        if gutters:
            for side in (-1, 1):
                x = side * (half + over + 0.05)
                ax.gutter(roof, (x, ends[0] + 0.05, low - 0.05), (x, ends[1] - 0.05, low - 0.05), (side * (half + 0.12), reach - 0.35))
        hs.merge(self.part, roof, turn)
        hs.roof_hull(self, half + over, ends, low, high, turn)
        for side in ALL_SIDES:
            if self.is_gable(side):
                spots = [(0.0, self.ridge - 0.20)] + [(s * half * 0.52, self.roof_line(half * 0.52) - 0.18) for s in (-1, 1)]
                hs.purlins(self.part, self.frame(side), spots, front - 0.06, wood, self.rng)
                corners = [(s * (half - 0.10), self.eave - 0.14) for s in (-1, 1)]
                hs.purlins(self.part, self.frame(side), corners, front - 0.06, wood, self.rng, brace=False)

    def chimney(self, x: float, y: float, above: float = 0.55, size: float = 0.66) -> None:
        base = self.roof_height(abs(x) + size / 2, abs(y) + size / 2) - 0.25
        hs.chimney(self.part, self, (x, y), base, self.ridge + above, self.rng, size)

    def dormer(self, x: float, width: float, wood: Wood, style: WindowStyle, side: str = "front", setback: float = 0.75, height: float = 1.15,
               trim: Wood = WARM) -> None:
        """Dachgaube auf der Traufseite. setback: Abstand ihrer Vorderwand von der Hauswand nach innen."""
        distance = self.gable_half - setback
        base = self.roof_line(distance) + 0.02
        slope = (self.ridge - self.eave) / self.gable_half
        frame = self.frame(side) @ Matrix.Translation((x, setback, 0))
        depth = min((height + width * 0.36 + 0.1) / slope, distance)
        hs.dormer(self.part, frame, width, (base, base + height), depth, wood, style, self.rng, self.covering, trim)

    def export(self, area: str = "places") -> None:
        self.build()
        mx.export_model(self.name, area)
