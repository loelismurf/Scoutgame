# Baupläne ganzer Pflanzen (läuft IN Blender) aus den Teilen von plant_growth.py (E-119).
# Verwendet von vegetation/make_grown_plants.py (Streupflanzen) und gathering/make_gather_*.py (Sammelstellen).
# Jede Funktion fügt einem Grower eine Pflanze hinzu; Ursprung = Mitte am Boden, Masse in Metern.

import math

import plant_growth as pg
from mathutils import Vector
from plant_growth import GOLDEN, UP, Grower, along_path, around



def spots(g: Grower, count: int, radius: float, jitter: float = 0.3) -> list[tuple[Vector, float]]:
    """Gleichmässig über eine Kreisfläche verteilte Orte und ihre Richtung nach aussen."""
    result = []
    for k in range(count):
        angle = k * GOLDEN + g.rng.uniform(-jitter, jitter)
        result.append((around(angle) * radius * math.sqrt((k + 0.5) / count), angle))
    return result


def bramble_leaf(g: Grower, at: Vector, out: Vector, size: float) -> None:
    """Drei gezähnte Blättchen an einem kurzen Stiel."""
    is_kept, grow, side = g.keeps(), g.grow_by, out.cross(UP).normalized()
    foot = at + out * size * 0.45
    for direction, long in ((out, 1.0), (out * 0.35 + side, 0.82), (out * 0.35 - side, 0.82)):
        tilt = (Vector((g.rng.gauss(0, 0.3), g.rng.gauss(0, 0.3), 1.0)) + out * 0.5).normalized()
        rise, droop = g.rng.uniform(-0.45, 0.25), g.rng.uniform(0.12, 0.42)
        if is_kept:
            g.leaf("bramble", foot, direction + UP * rise, size * long * grow, size * long * 0.80 * grow, droop, 0.12, tilt, always=True)


def blackberry(g: Grower) -> None:
    for k in range(27):
        angle = k * GOLDEN + g.rng.uniform(-0.3, 0.3)
        long = g.rng.uniform(1.35, 2.0) if k < 14 else g.rng.uniform(0.55, 1.05)
        steep = g.rng.uniform(2.2, 5.0)
        path = g.shoot(around(angle + 1.0) * g.rng.uniform(0.02, 0.22) - UP * 0.05, around(angle, steep), long, g.rng.uniform(1.0, 1.7), (0.0085, 0.0035), "stem_red", 7)
        leaves = round(long * 7.0)
        for m in range(leaves):
            at, along = along_path(path, 0.10 + 0.90 * (m + 0.5) / leaves)
            turn = m * GOLDEN + k
            side = along.cross(UP).normalized()
            out = side * math.cos(turn) + side.cross(along) * abs(math.sin(turn)) * 0.7 + along * 0.4
            bramble_leaf(g, at, out.normalized(), g.rng.uniform(0.125, 0.170))
        if k < 12:
            tip, _ = along_path(path, 0.93)
            if k % 3 == 2:
                for _ in range(4):
                    g.flower("bramble_flower", tip + Vector((g.rng.gauss(0, 0.05), g.rng.gauss(0, 0.05), 0.05)), around(angle, 1.2), 0.036, 0.1)
            else:
                for m in range(5):
                    spot = tip + Vector((g.rng.gauss(0, 0.035), g.rng.gauss(0, 0.035), 0.035 - m * 0.016))
                    g.fruit("blackberry", spot, g.rng.uniform(0.0105, 0.0135), 1.2)


def blackberry_cut(g: Grower) -> None:
    for at, angle in spots(g, 9, 0.26):
        path = [at - UP * 0.05, at + around(angle, 1.6) * g.rng.uniform(0.09, 0.2)]
        path.insert(1, path[0].lerp(path[1], 0.5))
        g.stem(path, (0.012, 0.010), "stem_brown", 5)
    for at, angle in spots(g, 34, 0.42):
        bramble_leaf(g, at + UP * g.rng.uniform(0.03, 0.10), around(angle + g.rng.uniform(-1, 1), 0.3).normalized(), g.rng.uniform(0.06, 0.09))
    for at, _angle in spots(g, 4, 0.3):
        g.mat("clover", at, 0.14, 0.03)


def grass(g: Grower, count: int, radius: float, height: tuple[float, float], width: float = 0.007) -> None:
    for at, angle in spots(g, count, radius, 0.8):
        long = g.rng.uniform(*height)
        g.leaf("blade", at - UP * 0.01, around(angle + g.rng.uniform(-0.8, 0.8), g.rng.uniform(1.6, 4.0)), long, width, g.rng.uniform(0.15, 0.5), 0, around(angle, 0.4), 3)


def meadow(g: Grower, flowers: int = 19, tall: float = 1.0) -> None:
    """Wiesenblumen. tall: Faktor für die Höhe der Blumen (Sammelstellen sollen über das Gras ragen)."""
    grass(g, 80, 0.24, (0.12, 0.30))
    for at, _angle in spots(g, 3, 0.12):
        g.mat("clover", at, g.rng.uniform(0.08, 0.12), 0.025)
    for at, angle in spots(g, 14, 0.19):
        g.leaf("basal", at, around(angle, 0.5), 0.085, 0.045, 0.2, 0.1)
    for number, (at, angle) in enumerate(spots(g, flowers, 0.21)):
        kind = number % 5
        lean = around(angle + g.rng.uniform(-0.6, 0.6), g.rng.uniform(3.5, 6.0))
        if kind in (0, 2):                                    # Margerite
            path = g.shoot(at, lean, g.rng.uniform(0.26, 0.42) * tall, 0.15, (0.0016, 0.0012), "stem_green", 4, 3)
            g.flower("daisy", path[-1], (path[-1] - path[-2]).normalized() + around(angle, 0.3) * 0.45, g.rng.uniform(0.040, 0.052), -0.05)
            for t in (0.25, 0.5):
                spot, _ = along_path(path, t)
                g.leaf("basal", spot, around(angle + t * 9, 0.9), 0.045, 0.014, 0.2, 0)
        elif kind in (1, 3):                                  # Hahnenfuss
            path = g.shoot(at, lean, g.rng.uniform(0.20, 0.36) * tall, 0.15, (0.0014, 0.0009), "stem_green", 4, 3)
            for m in range(2):
                tip = path[-1] if m == 0 else along_path(path, 0.7)[0] + around(angle + 2, 1.5) * 0.045
                if m:
                    g.stem([along_path(path, 0.7)[0], tip], (0.0009, 0.0008), "stem_green", 3)
                g.flower("buttercup", tip, around(angle + m * 2, 2.0), g.rng.uniform(0.024, 0.031), 0.22)
        else:                                                 # Glockenblume
            path = g.shoot(at, lean, g.rng.uniform(0.32, 0.46) * tall, 0.75, (0.0012, 0.0007), "stem_green", 6, 3)
            for t in (0.72, 0.86, 1.0):
                spot, _ = along_path(path, t)
                hang = spot + around(angle + t * 11) * 0.014 - UP * 0.012
                g.stem([spot, hang], (0.0007, 0.0007), "stem_green", 3)
                g.bell("harebell", hang, around(angle + t * 11, -2.2), 0.026, (0.003, 0.0095, 0.014))


def alpine(g: Grower) -> None:
    # Alpenrose: niedriger, dichter Strauch mit Blattrosetten und Blütenbüscheln an den Triebspitzen
    middle = Vector((-0.09, 0.05, 0.0))
    for number, (at, angle) in enumerate(spots(g, 46, 0.17)):
        away = at.length / 0.17
        path = g.shoot(middle + at * 0.35 - UP * 0.02, around(angle, 3.4 - 2.9 * away), g.rng.uniform(0.19, 0.26) * (1 - 0.12 * away), -0.25, (0.0035, 0.002), "stem_brown", 3, 3)
        for m in range(9):
            spot, along = along_path(path, 0.35 + 0.65 * m / 8)
            g.leaf("alpenrose", spot, around(m * GOLDEN + number, 0.75) + along * 0.4, g.rng.uniform(0.048, 0.064), 0.038, 0.2, 0.1)
        if number % 5 in (0, 1, 3):
            for m in range(7):                                # runder Blütenball
                turn, high = m * GOLDEN + number, 1.6 - 1.9 * m / 6
                g.flower("alpenrose_flower", path[-1] + UP * 0.008 + around(turn, high).normalized() * 0.017, around(turn, high + 0.25), g.rng.uniform(0.023, 0.029), 0.32)
    # Enziane daneben, dazu kurzes Gras
    for number, (at, angle) in enumerate(spots(g, 10, 0.10)):
        spot = at + Vector((0.16, -0.10, 0.0))
        for m in range(6):
            g.leaf("gentian_leaf", spot, around(m * math.tau / 6 + number, 0.35), 0.042, 0.018, 0.15, 0.1)
        g.stem([spot, spot + UP * 0.03], (0.0018, 0.0018), "stem_green", 3)
        g.bell("gentian", spot + UP * 0.028, around(angle, 3.5), g.rng.uniform(0.045, 0.055), (0.005, 0.009, 0.020))
    grass(g, 46, 0.26, (0.05, 0.12), 0.005)


def reeds(g: Grower, stalks: int = 30, blades: int = 64) -> None:
    for number, (at, angle) in enumerate(spots(g, stalks, 0.27, 0.6)):
        tall = g.rng.uniform(1.15, 1.72)
        lean = around(angle + g.rng.uniform(-0.6, 0.6), g.rng.uniform(7, 16))
        kind = number % 4
        path = g.shoot(at - UP * 0.10, lean, tall, 0.05, (0.0045, 0.0022), "stem_green", 5, 4)
        if kind == 0:                                         # Rohrkolben
            low, along = along_path(path, 0.88)
            g.rod("cattail", low, low + along * 0.16, 0.0125)
        elif kind in (1, 2):                                  # Schilf mit Rispe
            tip = path[-1]
            for turn in (0.0, math.pi / 2):
                g.leaf("panicle_reed", tip - UP * 0.05, around(angle, 3.0), 0.30, 0.15, 0.28, 0, around(angle + turn, 0.1), 2, True)
        for m in range(5 if kind else 2):
            spot, _ = along_path(path, 0.16 + 0.15 * m)
            g.leaf("reed", spot, around(m * math.pi + angle + g.rng.uniform(-0.6, 0.6), g.rng.uniform(1.0, 2.0)), g.rng.uniform(0.38, 0.58), 0.026, g.rng.uniform(0.35, 0.8), 0.12,
                   UP, 4)
    for at, angle in spots(g, blades, 0.34, 0.8):
        g.leaf("reed", at - UP * 0.08, around(angle + g.rng.uniform(-0.7, 0.7), g.rng.uniform(3.0, 8.0)), g.rng.uniform(0.8, 1.45), g.rng.uniform(0.016, 0.026),
               g.rng.uniform(0.08, 0.35), 0.12, around(angle, 0.3), 5)


def balsam(g: Grower) -> None:
    for number, (at, angle) in enumerate(spots(g, 5, 0.16)):
        tall = g.rng.uniform(1.05, 1.42)
        path = g.shoot(at - UP * 0.04, around(angle, 9.0), tall, 0.05, (0.0115, 0.0045), "stem_red", 7, 6)
        whorls = 9
        for m in range(whorls):
            t = 0.20 + 0.66 * m / (whorls - 1)
            spot, _ = along_path(path, t)
            size = 0.235 * math.sin(math.pi * (0.25 + 0.62 * (m + 1) / whorls))
            for k in range(3):
                turn = k * math.tau / 3 + m * 1.05 + number
                g.leaf("balsam", spot, around(turn, 0.35), size, size * 0.50, g.rng.uniform(0.25, 0.5), 0.13)
        for m in range(11):
            t = 0.80 + 0.20 * m / 10
            spot, _ = along_path(path, t)
            turn = m * GOLDEN
            hang = spot + around(turn, 0.9) * (0.10 - 0.05 * m / 10)
            g.stem([spot, spot.lerp(hang, 0.5) + UP * 0.012, hang], (0.0016, 0.0012), "stem_red", 3)
            if m < 8:
                g.flower("balsam_flower", hang, around(turn, -0.05), g.rng.uniform(0.038, 0.048), 0.35)
                g.bell("balsam_flower", hang - around(turn) * 0.022, around(turn), 0.022, (0.003, 0.009, 0.011))
            else:
                g.fruit("stem_red", hang, 0.006, 1.6)
    grass(g, 16, 0.24, (0.10, 0.22))


def lily(g: Grower) -> None:
    """Ursprung = Wasseroberfläche."""
    pads = [(0.0, 0.0, 0.21), (0.40, 0.17, 0.19), (-0.38, 0.20, 0.23), (0.17, -0.40, 0.22), (-0.27, -0.30, 0.17), (0.54, -0.23, 0.15), (-0.06, 0.45, 0.17), (-0.62, -0.11, 0.14),
            (0.32, 0.53, 0.13)]
    rim = {2: 16, 1: 10, 0: 6}[g.stage.fine]
    for number, (x, y, radius) in enumerate(pads):
        center, turn = Vector((x, y, 0.010 + 0.0025 * (number % 3))), g.rng.uniform(0, math.tau)
        lift = [0.010 * max(math.sin(k / rim * math.tau * 2 + number), 0.0) + 0.004 for k in range(rim)]
        points = [center + around(turn + k / rim * math.tau) * radius + UP * lift[k] for k in range(rim)]
        tint = g.rng.uniform(0.86, 1.12)
        for k in range(rim):
            n = (k + 1) % rim
            uv = [(0.5 + 0.49 * math.sin(a / rim * math.tau), 0.5 - 0.49 * math.cos(a / rim * math.tau)) for a in (k, n)]
            g.part.face([center, points[k], points[n]], [g._uv("lily_pad", 0.5, 0.5), g._uv("lily_pad", *uv[0]), g._uv("lily_pad", *uv[1])], pg.MATERIAL,
                        (0.04, tint, 1.0), [UP, (UP * 4 + around(turn + k / rim * math.tau)).normalized(), (UP * 4 + around(turn + n / rim * math.tau)).normalized()])
    for x, y, size in ((0.22, 0.06, 1.0), (-0.18, -0.12, 0.78)):
        at = Vector((x, y, 0.018))
        for count, long, steep, wide in ((9, 0.075, 0.28, 0.034), (8, 0.066, 0.95, 0.031), (6, 0.050, 2.2, 0.024)):
            for k in range(count):
                direction = around(k / count * math.tau + long * 40, steep)
                g.leaf("lily_petal", at, direction, long * size, wide * size, -0.22, 0.14, -around(k / count * math.tau + long * 40, -0.8), always=True)
        g.flower("buttercup", at + UP * 0.022 * size, UP, 0.040 * size, 0.1)


# ---------------------------------------------------------------------------------------------- Sammelstellen

def berry_bush(g: Grower, with_berries: bool) -> None:
    """Beerenstrauch (Johannisbeere): steife Ruten, gezähnte Blätter, hängende Trauben roter Beeren."""
    for k in range(20):
        angle = k * GOLDEN + g.rng.uniform(-0.3, 0.3)
        long = g.rng.uniform(0.75, 1.25)
        path = g.shoot(around(angle + 0.8) * g.rng.uniform(0.02, 0.12) - UP * 0.05, around(angle, g.rng.uniform(1.5, 4.5)), long, 0.25, (0.009, 0.004), "stem_brown", 5)
        for m in range(round(long * 13)):
            spot, along = along_path(path, 0.14 + 0.86 * (m + 0.5) / round(long * 13))
            turn = m * GOLDEN + k
            size = g.rng.uniform(0.135, 0.19)
            g.leaf("geranium_leaf" if m % 9 == 8 else "bramble", spot, around(turn, 0.35) + along * 0.4, size, size * 0.92, g.rng.uniform(0.15, 0.4), 0.12,
                   (UP + around(turn) * 0.4).normalized())
        for t in (0.42, 0.62, 0.80, 0.94):
            spot, _ = along_path(path, t)
            turn = t * 17 + k
            top = spot + around(turn) * 0.045
            low = top + around(turn) * 0.01 - UP * 0.075
            count = 8
            if with_berries and (k + round(t * 10)) % 3:
                g.stem([spot, top, low], (0.0012, 0.0010), "stem_green", 3)
                for b in range(count):
                    at = top.lerp(low, (b + 0.6) / count) + around(b * GOLDEN) * 0.009 * (1.2 - 0.6 * b / count)
                    g.fruit("berry", at, 0.0098 * (1.1 - 0.35 * b / count), simple=True)


def nettles(g: Grower) -> None:
    """Brennnesseln: vierkantige Stängel, Blattpaare kreuzweise, hängende Blütenrispen in den Achseln."""
    for at, angle in spots(g, 18, 0.32):
        path = g.shoot(at - UP * 0.03, around(angle + g.rng.uniform(-0.6, 0.6), g.rng.uniform(6, 14)), g.rng.uniform(0.75, 1.12), 0.04, (0.0045, 0.0022), "stem_green", 5)
        for m in range(9):
            t = 0.18 + 0.80 * m / 8
            spot, _ = along_path(path, t)
            size = 0.125 * (1.0 - 0.62 * max(t - 0.45, 0.0) / 0.55)
            for k in range(2):
                turn = angle + m * math.pi / 2 + k * math.pi
                g.leaf("nettle", spot + around(turn) * 0.012, around(turn, 0.3), size, size * 0.60, g.rng.uniform(0.35, 0.65), 0.12)
                if 3 <= m <= 6:
                    g.leaf("panicle_grass", spot, around(turn + 0.6, -0.5), 0.07, 0.022, 0.4, 0, UP, 1)


def stubble(g: Grower, count: int, radius: float, cell: str = "blade", thick: float = 0.008) -> None:
    """Abgeschnittene Stoppeln."""
    for at, angle in spots(g, count, radius, 0.8):
        g.leaf(cell, at - UP * 0.01, around(angle + g.rng.uniform(-1, 1), g.rng.uniform(2, 6)), g.rng.uniform(0.05, 0.11), thick, 0.05, 0, around(angle, 0.4), 2)


def cut_stalks(g: Grower, count: int, radius: float) -> None:
    """Abgeschnittene Nesselstängel mit einzelnen Blättern."""
    for at, angle in spots(g, count, radius):
        tip = at + around(angle, 6).normalized() * g.rng.uniform(0.08, 0.18)
        g.stem([at - UP * 0.02, tip], (0.0045, 0.004), "stem_green", 4)
        for k in range(2):
            g.leaf("nettle", at.lerp(tip, 0.5), around(angle + k * math.pi, 0.5), 0.06, 0.036, 0.3, 0.12)


def herbs(g: Grower) -> None:
    """Kräuter: Schafgarbe, Thymian und Kamille."""
    for number, (at, angle) in enumerate(spots(g, 15, 0.20)):
        kind = number % 3
        if kind == 0:                                         # Schafgarbe
            path = g.shoot(at, around(angle, 6), g.rng.uniform(0.28, 0.38), 0.1, (0.0022, 0.0016), "stem_green", 4)
            g.flower("umbel", path[-1], UP + around(angle) * 0.2, g.rng.uniform(0.075, 0.10), -0.08)
            for m in range(7):
                spot, _ = along_path(path, 0.10 + 0.11 * m)
                g.leaf("yarrow", spot, around(m * GOLDEN + number, 0.7), 0.11 - 0.008 * m, 0.034, 0.25, 0.1)
        elif kind == 1:                                       # Thymian
            for m in range(6):
                turn = m * GOLDEN + number
                path = g.shoot(at, around(turn, 1.4), g.rng.uniform(0.10, 0.16), -0.3, (0.0014, 0.001), "stem_brown", 3, 3)
                g.flower("thyme", path[-1], around(turn, 2.0), 0.028, -0.2)
                for j in range(5):
                    spot, _ = along_path(path, 0.2 + 0.18 * j)
                    g.leaf("gentian_leaf", spot, around(j * GOLDEN + m, 0.6), 0.020, 0.010, 0.1, 0)
        else:                                                 # Kamille
            for m in range(3):
                path = g.shoot(at, around(angle + m * 2.1, 3.0), g.rng.uniform(0.20, 0.30), -0.1, (0.0015, 0.001), "stem_green", 4, 3)
                g.flower("daisy", path[-1], around(angle + m * 2.1, 2.0), g.rng.uniform(0.028, 0.034), -0.12)
                for j in range(3):
                    spot, _ = along_path(path, 0.2 + 0.22 * j)
                    g.leaf("yarrow", spot, around(j * GOLDEN + m, 0.9), 0.06, 0.024, 0.2, 0)
    for at, angle in spots(g, 16, 0.22):
        g.leaf("basal", at, around(angle, 0.7), 0.07, 0.034, 0.2, 0.1)
