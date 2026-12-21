# Lagertor, Fahnenmast und Wimpelkette aus Rundholz und Seil
# (Auftrag 6, Bilder documentation/grafik/bilder/bauten/camp_gate_concept.png, flagpole_concept.png, pennant_line_concept.png).
# Kollision in scenes/buildings/camp/. Die Fahne besteht aus zwei färbbaren Objekten (Eigenschaft «swatch»):
# Godot macht daraus PaletteMeshes «FlagTop» und «FlagBottom», damit jede Abteilung ihre Farben bekommt.
#
# Ausführen: python tools/blender/build_models.py camp_poles --import

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import camp_shapes as cs  # noqa: E402
import model_export as mx  # noqa: E402
import model_shapes as ms  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

AREA: str = "buildings"

# --- Lagertor
GATE_HALF: float = 1.95         # Abstand der Pfosten von der Mitte
GATE_POST: float = 0.16
BEAM_HEIGHT: float = 3.35       # Querbalken: hier passt ein Namensschild hin
GATE_APEX: float = 4.72

# --- Fahnenmast
MAST_HEIGHT: float = 8.0
FLAG_SIZE: tuple[float, float] = (1.8, 1.2)
FLAG_TOP: float = 7.75

# --- Wimpelkette
LINE_HALF: float = 2.5
LINE_HEIGHT: float = 2.5
PENNANTS: int = 9
## Farben der Wimpel (sRGB) in fester Reihenfolge.
PENNANT_COLORS: tuple = ((0.72, 0.20, 0.18), (0.90, 0.80, 0.60), (0.38, 0.48, 0.20), (0.28, 0.45, 0.58))


def linear(color: tuple) -> ms.Color:
    return tuple(c ** 2.2 for c in color)


def camp_gate(part: ms.Part, rng: random.Random) -> None:
    r = GATE_POST
    eave = Vector((GATE_HALF, 0, BEAM_HEIGHT + 0.10))
    for side in (-1, 1):
        x = side * GATE_HALF
        cs.log(part, (x, 0, 0), (x, 0, BEAM_HEIGHT + 0.12), r, rng, 12, foot=0.5)
    cs.log(part, (-GATE_HALF - 0.05, 0, BEAM_HEIGHT - 0.12), (GATE_HALF + 0.05, 0, BEAM_HEIGHT - 0.12), 0.115, rng, 10)
    for side in (-1, 1):
        x = side * GATE_HALF
        slope = (Vector((0, 0, GATE_APEX)) - Vector((x, 0, eave.z))).normalized()
        foot = Vector((x, 0, eave.z)) - slope * 0.62
        head = Vector((0, 0, GATE_APEX)) + slope * 0.10
        cs.log(part, foot + Vector((0, side * 0.02, 0.12)), head + Vector((0, side * 0.02, 0.0)), 0.135, rng, 10)
        brace_low, brace_high = Vector((x - side * 0.05, 0, 2.35)), Vector((side * 0.98, 0, BEAM_HEIGHT - 0.14))
        cs.log(part, brace_low, brace_high, 0.075, rng, 8)
        cs.cross(part, (x, 0, BEAM_HEIGHT - 0.05), (0, 0, 1), (1, 0, 0), 0.30, 0.165, 4, 0.018)
        cs.wrap(part, (x, 0, BEAM_HEIGHT - 0.42), (0, 0, 1), r, 5, 0.018)
        cs.cross(part, (x - side * 0.02, 0, 2.38), (0, 0, 1), (-side * 0.7, 0, 0.7), 0.24, 0.165, 2, 0.016)
        cs.wrap(part, (x, 0, 2.20), (0, 0, 1), r, 3, 0.018)
        cs.wrap(part, brace_high - (brace_high - brace_low).normalized() * 0.12, brace_high - brace_low, 0.075, 3, 0.014)
    cs.log(part, (0, -0.24, GATE_APEX + 0.13), (0, 0.24, GATE_APEX + 0.13), 0.13, rng, 12)
    cs.cross(part, (0, 0, GATE_APEX - 0.03), (GATE_HALF, 0, GATE_APEX - eave.z), (-GATE_HALF, 0, GATE_APEX - eave.z), 0.24, 0.165, 4, 0.018)


def flag_half(name: str, swatch: str, low: float, high: float) -> None:
    """Eine Hälfte der Fahne als eigenes Objekt, im Wind leicht gewellt."""
    width, height = FLAG_SIZE

    def shape(s: float, t: float) -> Vector:
        v = low + (high - low) * t
        wave = 0.10 * s * math.sin(s * 7.5 + v * 0.9) + 0.03 * s * math.sin(v * 6.0)
        return Vector((-(0.11 + width * s), wave, FLAG_TOP - height * v - 0.10 * s * s - 0.02 * math.sin(s * 6.0)))
    flag = ms.Part()
    cs.sheet(flag, shape, 14, 5, (width, height * (high - low)), material=mx.PALETTE_MATERIAL_NAME)
    flag.uvs = [mx.swatch_uv(swatch)] * len(flag.uvs)
    obj = flag.build(name, smooth_angle=80.0)
    obj["swatch"] = swatch


def flagpole(part: ms.Part, rng: random.Random) -> None:
    cs.log(part, (0, 0, 0), (0, 0, MAST_HEIGHT), 0.095, rng, 12, end_radius=0.062, foot=0.3)
    joint = 1.05
    for k in range(3):
        angle = math.radians(90 + 120 * k)
        outward = Vector((math.cos(angle), math.sin(angle), 0))
        cs.log(part, outward * 0.72, outward * 0.12 + Vector((0, 0, joint + 0.12)), 0.075, rng, 10, foot=0.3)
    for z, radius, turns in ((joint - 0.02, 0.19, 4), (joint + 0.13, 0.15, 3)):
        cs.wrap(part, (0, 0, z), (0, 0, 1), radius, turns, 0.017)
    cs.cross(part, (0, 0.0, joint + 0.04), (0, 0, 1), (1, 0, 0), 0.21, 0.19, 2, 0.017)
    cs.wrap(part, (0, 0, FLAG_TOP + 0.05), (0, 0, 1), 0.064, 4, 0.012)
    cleat = 1.75                                # Klampe, an der das Seil festgemacht ist
    cs.beam(part, (0, 0.105, cleat - 0.16), (0, 0.105, cleat + 0.16), (0.045, 0.035), rng)
    cs.cross(part, (0, 0.12, cleat), (0, 0, 1), (1, 0, 0), 0.085, 0.03, 3, 0.009)
    cs.rope(part, [(-0.02, 0.12, cleat), (-0.09, 0.05, 3.2), (-0.095, 0.0, 5.5), (-0.10, 0.0, FLAG_TOP + 0.05)], 0.010)
    cs.rope(part, [(0.03, 0.12, cleat), (0.03, 0.10, 3.4), (-0.03, 0.08, 5.8), (-0.05, 0.04, FLAG_TOP + 0.08)], 0.010)
    flag_half("FlagTop", "stoff_rot", 0.0, 0.5)
    flag_half("FlagBottom", "stoff_weiss", 0.5, 1.0)


def pennant_line(part: ms.Part, rng: random.Random) -> None:
    sag = 0.45

    def line(t: float) -> Vector:
        return Vector(((t - 0.5) * 2.0 * LINE_HALF, 0, LINE_HEIGHT - 0.18 - 4.0 * sag * t * (1.0 - t)))
    for side in (-1, 1):
        cs.log(part, (side * LINE_HALF, 0, 0), (side * LINE_HALF, 0, LINE_HEIGHT), 0.085, rng, 10, foot=0.4)
        cs.wrap(part, (side * LINE_HALF, 0, LINE_HEIGHT - 0.18), (0, 0, 1), 0.086, 4, 0.014)
        tail = Vector((side * (LINE_HALF + 0.09), 0.04, LINE_HEIGHT - 0.2))
        cs.rope(part, [tail, tail + Vector((side * 0.05, 0.02, -0.10)), tail + Vector((side * 0.06, 0.02, -0.24))], 0.013)
    cs.rope(part, [line(0.015 + 0.97 * i / 18) for i in range(19)], 0.012)
    for i in range(PENNANTS):
        middle = (i + 0.5) / PENNANTS * 0.92 + 0.04
        a, b = line(middle - 0.036), line(middle + 0.036)
        tip = (a + b) * 0.5 + Vector((0, 0.05 * math.sin(i * 2.3), -0.46))

        def pennant(s: float, t: float) -> Vector:
            # Der Stoff ist oben breit und läuft nach unten spitz zu.
            edge = b.lerp(a, s)
            return edge.lerp(tip, t) + Vector((0, math.sin(s * 5.0 + i) * 0.02 * (1.0 - t) + 0.03 * math.sin(t * 3.0 + i), 0))
        cs.sheet(part, pennant, 3, 5, (0.36, 0.46), material="cloth", color=linear(PENNANT_COLORS[i % len(PENNANT_COLORS)]),
                 shade=lambda s, t: 0.8 if t < 0.1 else 1.0, inside=0.9, thickness=0.006)
        for end in (a, b):
            cs.wrap(part, end, b - a, 0.013, 1, 0.009)


for name, builder, seed in (("camp_gate", camp_gate, 64), ("flagpole", flagpole, 65), ("pennant_line", pennant_line, 66)):
    mx.new_scene()
    shape = ms.Part()
    builder(shape, random.Random(seed))
    shape.build("Model", smooth_angle=50.0)
    mx.export_model(name, AREA)
