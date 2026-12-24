# Tafeln und Pfosten (Auftrag 8, Bilder documentation/grafik/bilder/requisiten/): Infotafel mit Talkarte, Anschlagbrett
# (vier Fassungen: Gute Taten, Knoten, Lager, Abteilungen), OL-Posten und Sammelstelle für Abfall.
# Die Schrift auf den Tafeln setzt das Spiel (Label3D in den Szenen), die Titelleiste ist darum leer.
#
# Ausführen: python tools/blender/build_models.py make_boards --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import building_shapes as bs  # noqa: E402
import camp_shapes as cs  # noqa: E402
import house_shapes as hs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
import prop_shapes as pp  # noqa: E402
from house_shapes import HONEY, OUT, SIDEWAYS, UP, WARM  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from prop_shapes import NONE, at  # noqa: E402

FRONT: Matrix = Matrix.Rotation(math.pi, 4, "Z")     # pp.shape schaut nach −Y; so schaut es nach vorne (+Y)
TEAL: hs.Wood = hs.Wood("planks_painted", hs.paint(0.24, 0.36, 0.38))
PIN: float = 0.100         # so weit vorne (y) liegen die Zettel auf der Brettfläche
PAPER: ms.Color = hs.paint(0.93, 0.86, 0.72)


def front_shape(part: ms.Part, x: float, y: float, z: float, outline: list, material: str, color: ms.Color = ms.WHITE, turn: float = 0.0) -> None:
    """Flache Form vorne auf einer Tafel; outline in Metern um (x, z), x nach rechts von vorne gesehen."""
    pp.shape(part, at(-x, y, z) @ FRONT @ Matrix.Rotation(turn, 4, "Y"), outline, 0.002, material, color, 0.6, back=False)


def rect(width: float, height: float) -> list[tuple[float, float]]:
    return [(-width / 2, -height / 2), (width / 2, -height / 2), (width / 2, height / 2), (-width / 2, height / 2)]


def pointed_post(part: ms.Part, x: float, height: float, size: float, rng: random.Random) -> None:
    hs.wood_beam(part, NONE, (x, 0, 0), (x, 0, height), (size, size), WARM, rng, Vector((0, 1, 0)), 0.014, 3)
    half = size / 2 - 0.004
    tip = Vector((x, 0, height + size * 0.55))
    ring = [Vector((x + a * half, b * half, height)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for k in range(4):
        part.face([ring[k], ring[(k + 1) % 4], tip], [(0.3, 0.3), (0.7, 0.3), (0.5, 0.6)], "wood_end", (0.95, 0.88, 0.78))


def note(part: ms.Part, x: float, z: float, y: float, size: tuple[float, float], color: ms.Color, rng: random.Random, turn: float = 0.0) -> None:
    """Zettel mit umgeknickter Ecke, Textzeilen und Nagel."""
    w, h = size[0] / 2, size[1] / 2
    front_shape(part, x, y, z, [(-w, -h), (w - 0.05, -h), (w, -h + 0.05), (w, h), (-w, h)], "cloth", color, turn)
    front_shape(part, x, y + 0.004, z, [(w - 0.05, -h), (w, -h + 0.05), (w - 0.045, -h + 0.045)], "cloth", tuple(c * 0.7 for c in color), turn)
    for k in range(4):
        width = size[0] * rng.uniform(0.45, 0.72)
        spin = Matrix.Rotation(turn, 4, "Y")
        spot = spin @ Vector((-w + 0.03 + width / 2, 0, h - 0.09 - 0.045 * k))
        front_shape(part, x + spot.x, y + 0.002, z + spot.z, rect(width, 0.008), "@holz_dunkel", turn=turn)
    cs.bolt(part, (-x, y, z + h - 0.025), (0, 1, 0), 0.012)


def info_sign() -> None:
    rng = random.Random(120)
    stage = bs.Stage("info_sign")
    part = stage.part
    for x in (-0.66, 0.66):
        pointed_post(part, x, 1.72, 0.12, rng)
        hs.wood_beam(part, NONE, (x - math.copysign(0.03, x), 0.0, 0.72), (x - math.copysign(0.24, x), 0.02, 0.95), (0.07, 0.05), WARM, rng, Vector((0, 1, 0)), 0.01, 1)
    tilt = at(0, 0.105, 1.22) @ Matrix.Rotation(math.radians(-14), 4, "X")
    width, height = 1.24, 0.744
    frame = pp.METAL_BLUE
    hs.box(part, (width, 0.022, height), tilt, WARM, rng)
    corners = [Vector((x, 0.013, z)) for x, z in ((width / 2, -height / 2), (-width / 2, -height / 2), (-width / 2, height / 2), (width / 2, height / 2))]
    part.face([tilt @ p for p in corners], [(0, 0), (1, 0), (1, 1), (0, 1)], "valley_map")
    for z in (-1, 1):
        pp.painted_box(part, (width + 0.07, 0.045, 0.045), tilt @ at(0, 0.006, z * height / 2), frame)
    for x in (-1, 1):
        pp.painted_box(part, (0.045, 0.045, height), tilt @ at(x * width / 2, 0.006, 0), frame)
        for z in (-1, 1):
            spot = tilt @ Vector((x * width / 2, 0.028, z * height / 2))
            cs.bolt(part, spot, tilt.to_3x3() @ Vector((0, 1, 0)), 0.016)
        hs.box(part, (0.05, 0.03, 0.26), at(x * 0.60, -0.02 + 0.05, 1.2), WARM, rng, "eisen")
    hs.wood_beam(part, NONE, (-0.60, -0.02, 1.16), (0.60, -0.02, 1.16), (0.12, 0.05), WARM, rng, Vector((0, 1, 0)), 0.01, 1)
    hs.wood_beam(part, NONE, (-0.74, 0.082, 1.655), (0.74, 0.082, 1.655), (0.16, 0.035), HONEY, rng, Vector((0, 1, 0)), 0.010, 1)     # Titelleiste
    for x in (-0.66, 0.66):
        cs.bolt(part, (x, 0.10, 1.655), (0, 1, 0), 0.016)
    cs.moss(part, 0.22)
    stage.box((-0.74, -0.08, 0), (0.74, 0.18, 1.78))
    pp.finish(stage)


def board(name: str, seed: int) -> tuple[bs.Stage, random.Random]:
    """Anschlagbrett mit Dach; gibt die Etappe zurück, damit man Zettel anheften kann. Brettfläche: y = PIN, z 0.95–1.62."""
    rng = random.Random(seed)
    stage = bs.Stage(name)
    part = stage.part
    for x in (-0.76, 0.76):
        hs.wood_beam(part, NONE, (x, 0, 0), (x, 0, 2.06), (0.14, 0.14), WARM, rng, Vector((0, 1, 0)), 0.016, 3)
        side = math.copysign(1, x)
        hs.wood_beam(part, NONE, (x - side * 0.05, 0, 0.60), (x - side * 0.27, 0, 0.88), (0.08, 0.05), WARM, rng, Vector((0, 1, 0)), 0.010, 1)
        hs.wood_beam(part, NONE, (x, -0.30, 2.03), (x, 0.30, 2.03), (0.08, 0.09), WARM, rng, SIDEWAYS, 0.010, 1)
    hs.board_wall(part, at(0, 0.045, 0) @ FRONT, (-0.70, 0.70), (0.90, 1.90), WARM, rng)
    hs.box(part, (1.40, 0.02, 1.0), at(0, 0.0, 1.40), WARM, rng)
    for z in (0.95, 1.84):
        hs.wood_beam(part, NONE, (-0.72, -0.035, z), (0.72, -0.035, z), (0.09, 0.04), WARM, rng, Vector((0, 1, 0)), 0.008, 1)
    for z in (0.90, 1.66):
        hs.wood_beam(part, NONE, (-0.70, 0.075, z), (0.70, 0.075, z), (0.065, 0.045), TEAL, rng, Vector((0, 1, 0)), 0.008, 1)
    for x in (-0.68, 0.68):
        hs.wood_beam(part, NONE, (x, 0.075, 0.90), (x, 0.075, 1.66), (0.065, 0.045), TEAL, rng, Vector((0, 1, 0)), 0.008, 1)
        for z in (0.90, 1.66):
            hs.box(part, (0.12, 0.012, 0.12), at(x, 0.098, z), WARM, rng, "eisen")
            cs.bolt(part, (x, 0.103, z), (0, 1, 0), 0.016)
    # Titelleiste mit geschwungener Oberkante; die Schrift setzt das Spiel
    crest = [(-0.66, 0.0), (0.66, 0.0), (0.66, 0.11), (0.52, 0.12), (0.40, 0.19), (0.18, 0.235), (0.0, 0.245), (-0.18, 0.235), (-0.40, 0.19), (-0.52, 0.12), (-0.66, 0.11)]
    pp.shape(part, at(0, 0.088, 1.72) @ FRONT, crest, 0.03, "planks", HONEY.color, 1.2, lying=True)
    pp.small_roof(part, (0.98, 0.36), 2.02, 0.26, rng, TEAL)
    cs.moss(part, 0.26)
    stage.box((-0.83, -0.08, 0), (0.83, 0.10, 2.1))
    stage.box((-0.98, -0.34, 2.02), (0.98, 0.34, 2.30))
    return stage, rng


def bulletin_board() -> None:
    stage, rng = board("bulletin_board", 121)
    for x, z, size, color, turn in ((-0.42, 1.30, (0.36, 0.46), PAPER, 0.05), (0.0, 1.22, (0.28, 0.36), hs.paint(0.93, 0.78, 0.42), -0.06), (0.40, 1.34, (0.34, 0.42), PAPER, 0.08)):
        note(stage.part, x, z, PIN, size, color, rng, turn)
    pp.finish(stage)


def bulletin_board_knots() -> None:
    """Knotentafel: Achter, Kreuzknoten, Palstek-Schlaufe und Kreuzbund an kurzen Hölzern."""
    stage, rng = board("bulletin_board_knots", 122)
    part, y = stage.part, 0.125

    def line(points: list[tuple[float, float, float]], center: tuple[float, float]) -> None:
        cs.rope(part, [Vector((-(center[0] + x), y + depth, center[1] + z)) for x, z, depth in points], 0.014, 5)
    spots = (-0.47, -0.16, 0.16, 0.47)
    line([(0, 0.24, 0)] + [(0.075 * math.sin(2 * a), 0.11 * math.cos(a), 0.018 * math.cos(3 * a)) for a in [math.tau * k / 18 for k in range(18)]] + [(0, 0.10, 0.02), (0, -0.22, 0)], (spots[0], 1.30))
    for side in (-1, 1):                        # zwei ineinandergreifende Schlaufen
        line([(side * 0.12, 0.05, 0.0), (side * 0.03, 0.045, 0.02), (-side * 0.05, 0.03, 0.0), (-side * 0.07, 0.0, -0.005), (-side * 0.05, -0.03, 0.0), (side * 0.03, -0.045, 0.02), (side * 0.12, -0.05, 0.0)], (spots[1], 1.30))
    line([(0, 0.24, 0), (0, 0.09, 0.012), (0.04, 0.04, 0.02), (0.03, 0.0, 0.0), (-0.03, 0.01, 0.0), (-0.03, 0.05, 0.02), (0.02, 0.03, 0.03)]
         + [(0.085 * math.sin(a), -0.11 + 0.11 * math.cos(a), 0.0) for a in [math.tau * k / 12 for k in range(1, 12)]] + [(-0.01, 0.06, 0.03)], (spots[2], 1.32))
    cs.log(part, (-spots[3], y, 1.08), (-spots[3], y, 1.52), 0.024, rng, 7)
    cs.log(part, (-spots[3] - 0.13, y + 0.04, 1.30), (-spots[3] + 0.13, y + 0.04, 1.30), 0.022, rng, 7)
    cs.cross(part, (-spots[3], y + 0.02, 1.30), UP, SIDEWAYS, 0.055, 0.045, 2, 0.008)
    for x in spots:
        front_shape(part, x, PIN, 1.01, rect(0.20, 0.055), "cloth", PAPER)
        front_shape(part, x, PIN + 0.003, 1.01, rect(0.13, 0.008), "@holz_dunkel")
        if x != spots[1]:
            cs.bolt(part, (-x, PIN, 1.55), (0, 1, 0), 0.016)
    pp.finish(stage)


def bulletin_board_camp() -> None:
    """Lagerbrett: Zeltplan, Wimpel und Packliste."""
    stage, rng = board("bulletin_board_camp", 123)
    part = stage.part
    note(part, -0.42, 1.30, PIN, (0.32, 0.44), PAPER, rng, 0.04)
    front_shape(part, 0.03, PIN, 1.27, rect(0.44, 0.44), "cloth", hs.paint(0.70, 0.76, 0.50), -0.03)
    front_shape(part, 0.03, PIN + 0.003, 1.20, [(-0.13, 0), (0.13, 0), (0, 0.17)], "@zeltplane")
    front_shape(part, 0.03, PIN + 0.005, 1.20, [(-0.035, 0), (0.035, 0), (0, 0.11)], "@holz_dunkel")
    for x in (-0.13, 0.18):
        front_shape(part, x, PIN + 0.004, 1.32, [(-0.04, 0), (0.04, 0), (0, 0.13)], "@nadeln")
    cs.bolt(part, (-0.03, PIN, 1.46), (0, 1, 0), 0.012)
    note(part, 0.43, 1.33, PIN, (0.28, 0.36), hs.paint(0.93, 0.80, 0.52), rng, 0.07)
    pp.finish(stage)


def bulletin_board_guild() -> None:
    """Abteilungsbrett: drei Wimpel in Farben und ein Aushang."""
    stage, rng = board("bulletin_board_guild", 124)
    part = stage.part
    for x, color, accent in ((-0.46, "stoff_blau", "stoff_gelb"), (-0.17, "stoff_gruen", "stoff_weiss"), (0.12, "stoff_rot", "stoff_weiss")):
        front_shape(part, x, PIN, 1.52, [(-0.12, 0), (0, -0.42), (0.12, 0)], "@" + color)
        front_shape(part, x, PIN + 0.005, 1.52, [(-0.085, -0.12), (-0.07, -0.175), (0.07, -0.175), (0.085, -0.12)], "@" + accent)
        cs.log(part, (-x - 0.14, PIN + 0.012, 1.53), (-x + 0.14, PIN + 0.012, 1.53), 0.012, rng, 6)
    note(part, 0.44, 1.30, PIN, (0.32, 0.44), PAPER, rng, 0.05)
    pp.finish(stage)


def orienteering_post() -> None:
    rng = random.Random(125)
    stage = bs.Stage("orienteering_post")
    part = stage.part
    cs.log(part, (0, 0, 0), (0, 0, 1.12), 0.075, rng, 10, foot=0.28)
    pp.lathe(part, NONE, [(0.074, 1.10), (0.074, 1.12), (0.0, 1.20)], "wood_end", 8, 0.3)
    cs.wrap(part, (0, 0, 1.035), UP, 0.075, 2, 0.011)
    half, low, high = 0.115, 0.68, 0.98
    for k in range(4):                          # Stoffwürfel: jede Seite schräg geteilt, orange und weiss
        turn = Matrix.Rotation(k * math.pi / 2, 4, "Z")
        for flip, light in ((False, 1.0), (True, 0.65)):
            a, b, c, d = (Vector((half, half, low)), Vector((-half, half, low)), Vector((-half, half, high)), Vector((half, half, high)))
            for points, color in (((a, b, c), hs.paint(0.93, 0.45, 0.13)), ((a, c, d), hs.paint(0.95, 0.92, 0.86))):
                corners = list(points) if not flip else list(reversed(points))
                part.face([turn @ p for p in corners], [(p.x, p.z) for p in corners], "cloth", tuple(v * light for v in color))
        corner = turn @ Vector((half - 0.008, half - 0.008, high - 0.01))
        cs.rope(part, [corner, turn @ Vector((0.05, 0.05, 1.03))], 0.006, 4)
    red = hs.paint(0.72, 0.16, 0.13)            # Lochzange am Seil
    cs.rope(part, [Vector((0.06, 0.05, 0.70)), Vector((0.085, 0.075, 0.58)), Vector((0.09, 0.08, 0.50))], 0.007, 4)
    for side in (-1, 1):
        pp.painted_box(part, (0.018, 0.022, 0.11), at(0.09 + side * 0.017, 0.08, 0.44) @ Matrix.Rotation(side * 0.16, 4, "Y"), red)
    hs.box(part, (0.05, 0.026, 0.02), at(0.09, 0.08, 0.385), WARM, rng, "eisen")
    stage.box((-0.08, -0.08, 0), (0.08, 0.08, 1.2))
    pp.finish(stage)


def trash_bins() -> None:
    rng = random.Random(126)
    stage = bs.Stage("trash_bins")
    part = stage.part
    half, deep, eave = 0.92, 0.30, 1.42
    for x in (-half, half):
        for y in (-deep, deep):
            hs.wood_beam(part, NONE, (x, y, 0), (x, y, eave), (0.12, 0.12), WARM, rng, Vector((0, 1, 0)), 0.016, 2)
        hs.board_wall(part, at(x, 0, 0) @ Matrix.Rotation(math.copysign(math.pi / 2, x), 4, "Z"), (-deep + 0.05, deep - 0.05), (0.18, 1.0), WARM, rng)
        hs.wood_beam(part, NONE, (x, -deep, eave - 0.02), (x, deep, eave - 0.02), (0.09, 0.09), WARM, rng, SIDEWAYS, 0.010, 1)
        for y in (-deep - 0.066, deep + 0.066):
            for z in (0.2, 0.92):
                cs.bolt(part, (x, y, z), (0, y, 0), 0.016)
    for y in (-deep, deep):
        for z in (0.16, 0.95) if y > 0 else (0.16, 1.02):
            hs.wood_beam(part, NONE, (-half, y, z), (half, y, z), (0.09, 0.08), WARM, rng, Vector((0, 1, 0)), 0.010, 1)
        hs.wood_beam(part, NONE, (-half - 0.05, y, eave), (half + 0.05, y, eave), (0.08, 0.08), WARM, rng, Vector((0, 1, 0)), 0.010, 1)
    icons = {
        "paper": [[(-0.075, -0.10), (0.045, -0.10), (0.045, 0.06), (0.01, 0.10), (-0.075, 0.10)]],
        "glass": [[(-0.08, -0.11), (-0.01, -0.11), (-0.01, 0.03), (-0.03, 0.06), (-0.03, 0.12), (-0.06, 0.12), (-0.06, 0.06), (-0.08, 0.03)],
                  [(0.02, -0.11), (0.08, -0.11), (0.08, 0.0), (0.065, 0.02), (0.065, 0.045), (0.035, 0.045), (0.035, 0.02), (0.02, 0.0)]],
        "rest": [[(-0.07, -0.10), (0.07, -0.10), (0.095, -0.03), (0.06, 0.04), (0.015, 0.065), (0.05, 0.12), (-0.05, 0.12), (-0.015, 0.065), (-0.06, 0.04), (-0.095, -0.03)]],
    }
    for x, color, icon in ((-0.56, hs.paint(0.24, 0.42, 0.52), "paper"), (0.0, hs.paint(0.33, 0.44, 0.24), "glass"), (0.56, hs.paint(0.86, 0.62, 0.16), "rest")):
        width, spot = 0.53, at(-x, 0, 0)
        pp.painted_box(part, (width, 0.54, 0.70), spot @ at(0, 0.02, 0.56), color)
        pp.painted_box(part, (width, 0.62, 0.05), spot @ at(0, 0.03, 1.045) @ Matrix.Rotation(-0.30, 4, "X"), tuple(c * 1.15 for c in color))
        lid = spot @ at(0, 0.12, 1.045)
        hs.pipe(part, [lid @ Vector(p) for p in ((-0.07, 0, 0), (-0.07, 0.02, 0.05), (0.07, 0.02, 0.05), (0.07, 0, 0))], 0.009, "eisen", 5)
        for outline in icons[icon]:
            front_shape(part, x, 0.292, 0.60, [(a * 1.35, b * 1.35) for a, b in outline], "@papier")
        if icon == "paper":
            for k in range(4):
                front_shape(part, x - 0.02, 0.295, 0.52 + 0.045 * k, rect(0.11, 0.012), "@stoff_blau")
        for a in (-1, 1):
            for z in (0.26, 0.86):
                cs.bolt(part, (-x + a * 0.23, 0.29, z), (0, 1, 0), 0.010)
        hs.board_wall(part, spot @ at(0, -0.262, 0), (-width / 2 + 0.01, width / 2 - 0.01), (0.22, 0.98), WARM, rng)
        for z in (0.36, 0.84):
            hs.box(part, (0.14, 0.012, 0.045), spot @ at(0.19, -0.292, z), WARM, rng, "eisen")
        hs.ball(part, spot @ Vector((-0.20, -0.30, 0.62)), (0.035, 0.035, 0.035), "eisen", 6, 4)
    pp.small_roof(part, (1.10, 0.46), eave + 0.04, 0.30, rng, TEAL)
    cs.moss(part, 0.13)
    stage.box((-0.98, -0.36, 0), (0.98, 0.36, 1.08))
    stage.box((-1.1, -0.46, 1.42), (1.1, 0.46, 1.78))
    pp.finish(stage)


for make in (info_sign, bulletin_board, bulletin_board_knots, bulletin_board_camp, bulletin_board_guild, orienteering_post, trash_bins):
    mx.new_scene()
    make()
