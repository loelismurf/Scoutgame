# Baupläne für Fische und Gitarre (reines Python): Masse und Umrisse, die sowohl das Modell (items/make_gear.py) als auch das Bild
# dazu (tools/textures/item_drawings.py) brauchen, damit beide zusammenpassen (E-120).

from dataclasses import dataclass, field


def curve(marks: list[tuple[float, ...]], at: float) -> tuple[float, ...]:
    """Weiche Linie durch Stützwerte (Ort, Wert …); gibt die Werte an der Stelle «at»."""
    i = 0
    while i < len(marks) - 2 and at > marks[i + 1][0]:
        i += 1
    a, b = marks[i], marks[i + 1]
    before, after = marks[max(i - 1, 0)], marks[min(i + 2, len(marks) - 1)]
    span = b[0] - a[0]
    t = min(max((at - a[0]) / span, 0.0), 1.0)
    result = []
    for k in range(1, len(a)):
        m0 = (b[k] - before[k]) / (b[0] - before[0]) * span
        m1 = (after[k] - a[k]) / (after[0] - a[0]) * span
        result.append((2 * t ** 3 - 3 * t * t + 1) * a[k] + (t ** 3 - 2 * t * t + t) * m0 + (3 * t * t - 2 * t ** 3) * b[k] + (t ** 3 - t * t) * m1)
    return tuple(result)


@dataclass
class Fin:
    """Flosse. tile: Bildfeld (FIN_TILES), begin und end: Ansatz am Körper (0 = Maul, 1 = Schwanzwurzel), high: Höhe, sweep: so weit
    liegt die Spitze weiter hinten; alles als Anteil der Körperlänge."""
    tile: str
    begin: float
    end: float
    high: float
    sweep: float


FIN_TILES: tuple[str, ...] = ("dorsal", "tail", "pair", "anal", "small")


@dataclass
class Fish:
    """long: Länge mit Schwanz in Metern. body: (Ort, Höhe über der Mitte, Tiefe darunter, halbe Breite) als Anteil der Körperlänge."""
    long: float
    body: list[tuple[float, float, float, float]]
    back: list[Fin]
    belly: list[Fin]
    pairs: list[Fin] = field(default_factory=list)
    eye: tuple[float, float, float] = (0.085, 0.36, 0.013)      # Ort, Winkel (0 = Rücken, 1 = Bauch), Radius
    mouth: tuple[float, float] = (0.085, 0.60)                   # Ende des Mauls: Ort, Winkel
    gill: float = 0.215
    tail: tuple[float, float] = (0.17, 0.125)                    # Länge und halbe Höhe der Schwanzflosse

    @property
    def body_long(self) -> float:
        return self.long / (1 + self.tail[0])

    def at(self, s: float) -> tuple[float, float, float]:
        return curve(self.body, s)


SALMON: list[tuple[float, float, float, float]] = [
    (0.0, 0.014, 0.012, 0.010), (0.03, 0.034, 0.030, 0.024), (0.08, 0.056, 0.050, 0.038), (0.16, 0.079, 0.074, 0.052), (0.28, 0.097, 0.098, 0.060), (0.42, 0.103, 0.110, 0.062),
    (0.56, 0.096, 0.103, 0.057), (0.70, 0.074, 0.077, 0.044), (0.82, 0.050, 0.051, 0.029), (0.92, 0.040, 0.040, 0.019), (1.0, 0.046, 0.046, 0.009)]


def slimmer(body: list, high: float, wide: float = 1.0) -> list[tuple[float, float, float, float]]:
    return [(s, up * high, low * high, half * wide) for s, up, low, half in body]


FISH: dict[str, Fish] = {
    "fish_trout": Fish(0.38, SALMON, [Fin("dorsal", 0.42, 0.56, 0.095, 0.07), Fin("small", 0.80, 0.835, 0.035, 0.04)], [Fin("anal", 0.72, 0.81, 0.085, 0.06)],
                       [Fin("pair", 0.22, 0.27, 0.13, 0.09), Fin("pair", 0.52, 0.57, 0.10, 0.07)], tail=(0.16, 0.115)),
    "fish_char": Fish(0.38, slimmer(SALMON, 0.92), [Fin("dorsal", 0.43, 0.56, 0.095, 0.07), Fin("small", 0.80, 0.835, 0.035, 0.04)], [Fin("anal", 0.72, 0.81, 0.085, 0.06)],
                      [Fin("pair", 0.22, 0.27, 0.14, 0.09), Fin("pair", 0.52, 0.57, 0.11, 0.07)]),
    "fish_whitefish": Fish(0.36, slimmer(SALMON, 1.0, 0.86), [Fin("dorsal", 0.40, 0.50, 0.115, 0.09), Fin("small", 0.80, 0.835, 0.035, 0.04)], [Fin("anal", 0.72, 0.83, 0.075, 0.06)],
                           [Fin("pair", 0.21, 0.25, 0.12, 0.09), Fin("pair", 0.47, 0.52, 0.10, 0.07)], eye=(0.070, 0.38, 0.014), mouth=(0.035, 0.56), gill=0.195, tail=(0.19, 0.135)),
    "fish_perch": Fish(0.30, [(0.0, 0.014, 0.012, 0.010), (0.04, 0.044, 0.036, 0.028), (0.10, 0.082, 0.060, 0.044), (0.18, 0.124, 0.084, 0.058), (0.28, 0.152, 0.108, 0.064), (0.40, 0.150, 0.120, 0.063),
                              (0.54, 0.126, 0.114, 0.055), (0.68, 0.090, 0.088, 0.041), (0.80, 0.056, 0.058, 0.027), (0.91, 0.042, 0.043, 0.018), (1.0, 0.048, 0.048, 0.009)],
                       [Fin("dorsal", 0.27, 0.56, 0.145, 0.06), Fin("small", 0.59, 0.77, 0.095, 0.06)], [Fin("anal", 0.66, 0.77, 0.095, 0.05)],
                       [Fin("pair", 0.25, 0.29, 0.13, 0.09), Fin("pair", 0.31, 0.36, 0.14, 0.07)], eye=(0.100, 0.36, 0.019), mouth=(0.085, 0.60), gill=0.255),
    "fish_pike": Fish(0.62, [(0.0, 0.010, 0.010, 0.016), (0.05, 0.020, 0.020, 0.026), (0.12, 0.031, 0.032, 0.031), (0.20, 0.050, 0.050, 0.039), (0.30, 0.064, 0.066, 0.047), (0.48, 0.072, 0.075, 0.052),
                             (0.66, 0.068, 0.070, 0.047), (0.78, 0.050, 0.050, 0.034), (0.89, 0.033, 0.033, 0.018), (1.0, 0.038, 0.038, 0.008)],
                      [Fin("dorsal", 0.70, 0.84, 0.080, 0.06)], [Fin("anal", 0.72, 0.84, 0.072, 0.06)],
                      [Fin("pair", 0.26, 0.29, 0.09, 0.05), Fin("pair", 0.52, 0.55, 0.08, 0.05)], eye=(0.125, 0.30, 0.0095), mouth=(0.115, 0.56), gill=0.260, tail=(0.14, 0.095)),
}

BODY_SHARE: float = 0.60        # so viel der Höhe eines Fischfelds zeigt den Körper, darunter liegen die Flossen
FIN_TOP: float = 0.62

# Gitarre: rechte Hälfte des Umrisses (x, Höhe) in Metern, von unten nach oben.
GUITAR_HALF: list[tuple[float, float]] = [
    (0.0, 0.030), (0.055, 0.033), (0.108, 0.050), (0.146, 0.086), (0.165, 0.138), (0.158, 0.200), (0.131, 0.262), (0.113, 0.318), (0.113, 0.364), (0.122, 0.410), (0.121, 0.456),
    (0.098, 0.496), (0.055, 0.518), (0.0, 0.524)]
GUITAR_AREA: tuple[float, float, float, float] = (-0.18, 0.015, 0.18, 0.540)       # Ausschnitt im Bildfeld: links, unten, rechts, oben
GUITAR_HOLE: tuple[float, float] = (0.350, 0.048)       # Höhe der Mitte und Radius des Schalllochs
GUITAR_BRIDGE: float = 0.185
GUITAR_NUT: float = 0.790


def guitar_outline(steps: int = 4) -> list[tuple[float, float]]:
    """Ganzer Umriss gegen den Uhrzeigersinn (von vorne gesehen), weich gerundet."""
    half = [(k, x, z) for k, (x, z) in enumerate(GUITAR_HALF)]
    right = [curve(half, k / steps) for k in range((len(half) - 1) * steps + 1)]
    return right + [(-x, z) for x, z in right[-2:0:-1]]


# Kompass: Platte (Breite, Länge) und Dose (Mitte vom hinteren Rand, Radius) in Metern
COMPASS: tuple[float, float, float, float] = (0.056, 0.110, 0.0405, 0.0235)
