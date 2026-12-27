# Farben der Tiere: Je Tierart eine Funktion, die auf der Leinwand (lib/animal_coat.py, Coat) malt.
# Farben sind sRGB 0–255. Orte sind dieselben Bildpunkte wie in make_animals.py; am Kopf gelten hs, hy, hl.
#   c.paint(Farbe, Maske, soft=0 für nackte Haut, hair=Länge der Haare gegenüber der Tierart)

import numpy as np
from animal_coat import Coat, bump, ramp

HORN = (58, 50, 44)
NOSE = (24, 20, 19)
MOUTH = (30, 20, 18)


def _hooves(c: Coat, ground: float, high: float, legs: tuple[int, int], color=HORN) -> None:
    """Klauen: dunkles Horn mit dem Spalt in der Mitte."""
    hoof = c.of(*legs) * ramp(c.y + c.noise(6, 2) * 2, ground - high - 2, ground - high + 2)
    c.paint(color, hoof, soft=0.0, hair=0.0)
    c.paint((22, 18, 16), hoof * ramp(-np.abs((c.l - np.sign(c.l) * np.median(c.side[c.of(*legs) > 0]))), -3.0, -1.0) * ramp(c.normals[:, 0], 0.2, 0.6), soft=0.0)


def _ear_inside(c: Coat, part: int, color, hair: float = 0.5) -> None:
    c.paint(color, c.of(part) * ramp(c.normals[:, 0], 0.15, 0.6), hair=hair)


def _around_eye(c: Coat, color, wide: float = 1.7) -> None:
    """Haarloser Lidrand. Ort und Grösse des Auges stehen in make_animals.py."""
    radius = c.eye_radius * wide
    c.paint(color, c.spot(*c.eye_spot, radius, radius * 0.85, 0.25), soft=0.0, hair=0.0)


def cow(c: Coat) -> None:
    """Braunvieh: graubraun, Vorderteil dunkler, heller Aalstrich, schwarzes Flotzmaul mit weissem Rand."""
    trunk, neck, head, front, hind, udder, tail, horn, ear = range(9)
    c.fill((126, 103, 84))
    c.paint((92, 74, 61), np.maximum(ramp(c.s + c.noise(90, 1) * 40, 760, 950), c.of(front) * 0.8))
    c.paint((94, 76, 63), c.of(hind) * ramp(c.y + c.noise(50, 2) * 30, 560, 700) * 0.8)
    c.paint((160, 140, 118), ramp(-c.y, -345, -318) * c.of(trunk) * ramp(-c.side, -34, -8) * 0.8)
    c.paint((168, 150, 130), ramp(c.y + c.noise(40, 3) * 14, 575, 625) * c.of(trunk, udder) * 0.75)
    c.paint((146, 124, 103), c.of(hind) * ramp(-c.side, -52, -22) * 0.7)
    c.paint((84, 68, 57), c.of(head) * ramp(c.hs + c.noise(30, 4) * 12, 1010, 1075) * 0.75)
    c.paint((150, 128, 106), c.of(head) * ramp(-c.hs, -1035, -1005) * ramp(-c.hy, -250, -205) * 0.8, hair=2.0)
    c.paint((205, 192, 176), c.of(head) * bump(c.hs + (c.hy - 340) * 0.25 + c.noise(16, 5) * 4, 1114, 34) * 0.92)
    nose = c.of(head) * ramp(c.hs + (c.hy - 340) * 0.30 + c.noise(14, 6) * 3, 1128, 1134)
    c.paint((30, 27, 28), nose, soft=0.0, hair=0.0)
    c.paint((8, 7, 7), c.of(head) * c.spot(1150, 333, 9, 7), soft=0.0)
    c.paint(MOUTH, c.of(head) * c.line([(1160, 366), (1125, 368), (1090, 361)], 3.0), soft=0.0, hair=0.2)
    c.paint((196, 158, 140), c.of(udder), soft=0.25, hair=0.25)
    c.paint((74, 60, 51), c.of(tail) * ramp(c.y + c.noise(12, 7) * 10, 560, 600), hair=3.5)
    c.paint((206, 192, 164), c.of(horn), soft=0.0, hair=0.0)
    c.paint((52, 44, 39), c.of(horn) * ramp(-c.y, -192, -172), soft=0.0)
    _ear_inside(c, ear, (190, 170, 150), 2.2)
    _around_eye(c, (32, 26, 24))
    _hooves(c, 826, 22, (front, hind))


def goat(c: Coat) -> None:
    """Gämsfarbige Gebirgsziege: rehbraun mit schwarzem Aalstrich, schwarzen Beinen und dunklen Streifen im Gesicht."""
    trunk, neck, head, front, hind, udder, tail, beard, horn, ear = range(10)
    c.fill((132, 84, 52))
    c.paint((104, 64, 40), ramp(c.noise(60, 1), 0.0, 0.8) * 0.5)
    c.paint((28, 22, 20), c.of(trunk, neck, tail) * ramp(-c.side + c.noise(14, 2) * 4, -20, -9) * ramp(c.normals[:, 1] * -1, 0.2, 0.6), hair=1.5)
    c.paint((30, 24, 21), c.of(trunk) * ramp(c.y + c.noise(20, 3) * 10, 606, 632))
    c.paint((26, 21, 19), c.of(front, hind) * ramp(c.y + c.noise(24, 4) * 16, 610, 690))
    c.paint((26, 21, 19), c.of(front) * bump(c.s, 905, 24) * ramp(c.y, 540, 640) * 0.7)
    c.paint((34, 26, 23), c.of(head) * np.maximum(c.line([(1000, 238), (1055, 262), (1112, 318), (1140, 340)], 13) * 0.95, ramp(-c.hy, -226, -206) * 0.8))
    c.paint((150, 104, 68), c.of(head) * c.line([(1040, 246), (1090, 282), (1124, 306)], 6) * 0.7)
    c.paint((60, 46, 40), c.of(head) * ramp(c.hs + c.noise(12, 5) * 5, 1116, 1134))
    c.paint((52, 42, 40), c.of(head) * ramp(c.hs, 1137, 1143), soft=0.15, hair=0.1)
    c.paint((10, 8, 8), c.of(head) * c.line([(1133, 326), (1142, 332)], 3.6), soft=0.0)
    c.paint(MOUTH, c.of(head) * c.line([(1146, 346), (1118, 350), (1092, 344)], 2.6), soft=0.0, hair=0.2)
    c.paint((200, 160, 142), c.of(udder), soft=0.2, hair=0.2)
    c.paint((40, 32, 29), c.of(beard), hair=3.0)
    c.paint((86, 76, 66), c.of(horn), soft=0.0, hair=0.0)
    c.paint((52, 45, 39), c.of(horn) * ramp(np.sin((c.s + c.y * 0.6) * 0.62), 0.2, 0.9) * 0.7, soft=0.0)
    _ear_inside(c, ear, (120, 90, 74))
    _around_eye(c, (22, 17, 16))
    _hooves(c, 880, 28, (front, hind))


def sheep(c: Coat) -> None:
    """Weisses Alpenschaf: gekrauste, unten vergilbte Wolle, kurzes weisses Haar an Kopf und Beinen."""
    trunk, neck, head, front, hind, tail, ear = range(7)
    c.fill((214, 202, 178))
    c.paint((176, 156, 122), ramp(c.y + c.noise(60, 1) * 50, 520, 680) * 0.6)
    c.paint((150, 134, 108), ramp(c.noise(26, 2, 3), 0.35, 0.95) * 0.35)
    short = np.maximum(c.of(head) * ramp(c.hs + c.noise(18, 3) * 8, 984, 1010), c.of(front, hind) * ramp(c.y + c.noise(20, 4) * 12, 672, 700))
    short = np.maximum(short, c.of(ear))
    c.paint((206, 192, 174), short, hair=0.12)
    c.paint((186, 160, 142), c.of(head) * ramp(c.hs, 1085, 1118) * 0.6)
    c.paint((168, 124, 112), c.of(head) * ramp(c.hs + c.noise(8, 5) * 2, 1123, 1128), soft=0.0, hair=0.0)
    c.paint((52, 34, 32), c.of(head) * c.line([(1116, 330), (1127, 338)], 3.4), soft=0.0)
    c.paint((70, 46, 42), c.of(head) * c.line([(1130, 356), (1104, 364), (1080, 356)], 2.6), soft=0.0, hair=0.0)
    _ear_inside(c, ear, (196, 158, 144), 0.1)
    c.paint((176, 160, 138), c.of(front, hind) * ramp(c.y + c.noise(16, 6) * 14, 760, 815) * 0.6)
    _around_eye(c, (92, 68, 60))
    _hooves(c, 844, 27, (front, hind), (86, 74, 62))


def deer(c: Coat) -> None:
    """Reh im Sommerkleid: rotbraun, helle Kehle und Innenseiten, schwarze Nase mit weissem Kinn, heller Spiegel hinten."""
    trunk, neck, head, front, hind, tail, ear = range(7)
    c.fill((146, 86, 46))
    c.paint((116, 68, 38), ramp(-c.normals[:, 1] + c.noise(40, 1) * 0.2, 0.35, 0.95) * 0.6)
    c.paint((170, 112, 66), ramp(c.noise(50, 2), 0.1, 0.9) * 0.4)
    c.paint((194, 160, 118), c.of(trunk) * ramp(c.y + c.noise(20, 3) * 10, 548, 590) * 0.9)
    c.paint((186, 146, 102), c.of(front, hind) * ramp(-c.side + c.noise(10, 4) * 4, -38, -22) * 0.75)
    c.paint((222, 206, 178), np.maximum(c.of(trunk, hind) * ramp(-c.s + c.noise(14, 5) * 5, -470, -452) * ramp(-c.y, -560, -530), c.of(tail)), hair=1.8)
    c.paint((126, 104, 88), c.of(head) * ramp(c.hs, 1010, 1070) * 0.65)
    c.paint((104, 70, 46), c.of(head) * ramp(-c.hy, -186, -166) * 0.6)
    c.paint((220, 208, 190), c.of(head) * np.maximum(ramp(c.hy, 277, 284) * ramp(c.hs, 1010, 1050), bump(c.hs - c.hy * 0.2, 1040, 13) * ramp(c.hy, 246, 258)))
    c.paint((206, 178, 142), c.of(neck) * ramp(c.normals[:, 0], 0.45, 0.8) * bump(c.y, 318, 40) * 0.8)
    c.paint(NOSE, c.of(head) * ramp(c.hs - (c.hy - 262) * 0.3 + c.noise(6, 6), 1091, 1095), soft=0.0, hair=0.0)
    c.paint((6, 5, 5), c.of(head) * c.spot(1101, 262, 5, 4), soft=0.0)
    c.paint(MOUTH, c.of(head) * c.line([(1108, 278), (1086, 283), (1062, 276)], 2.2), soft=0.0, hair=0.2)
    _ear_inside(c, ear, (186, 164, 140), 1.6)
    c.paint((52, 36, 28), c.of(ear) * ramp(-c.y + c.side * 0.5, -58, -30) * 0.8)
    c.paint((92, 66, 48), c.of(front, hind) * ramp(c.y, 760, 900) * 0.4)
    _around_eye(c, (22, 16, 14), 1.55)
    _hooves(c, 938, 30, (front, hind), (34, 28, 26))


def fox(c: Coat) -> None:
    """Rotfuchs: rostrot, weisse Kehle und Backen, schwarze Läufe und Ohren, buschiger Schwanz mit weisser Spitze."""
    trunk, neck, head, front, hind, tail, ear = range(7)
    c.fill((158, 90, 46))
    c.paint((134, 66, 28), ramp(-c.normals[:, 1] + c.noise(40, 1) * 0.2, 0.40, 0.95) * 0.7)
    c.paint((188, 122, 68), c.of(trunk, hind) * ramp(c.y + c.noise(40, 2) * 20, 490, 570) * 0.7)
    c.paint((116, 100, 86), c.of(trunk, hind) * ramp(c.noise(40, 3) + (640 - c.s) / 300, 0.35, 1.2) * 0.45)
    c.paint((206, 194, 176), c.of(trunk) * ramp(c.y + c.noise(16, 4) * 8, 574, 598))
    c.paint((212, 202, 186), c.of(neck, trunk) * ramp(c.normals[:, 0] + c.normals[:, 1] * 0.7 + c.noise(26, 5) * 0.2, 0.55, 0.9) * ramp(c.s, 880, 940), hair=1.5)
    cheek = ramp(c.hy + c.noise(12, 6) * 4 - np.maximum(c.hs - 1050, 0) * 0.10, 326, 338)
    c.paint((218, 210, 196), c.of(head) * cheek, hair=1.2)
    c.paint((222, 214, 200), c.of(head) * c.line([(1060, 332), (1138, 342)], 9) * ramp(c.hs, 1050, 1080))
    c.paint((108, 58, 32), c.of(head) * c.line([(1062, 306), (1100, 328)], 6) * 0.75)
    c.paint(NOSE, c.of(head) * ramp(c.hs - (c.hy - 340) * 0.35 + c.noise(5, 7), 1138, 1141), soft=0.0, hair=0.0)
    c.paint(MOUTH, c.of(head) * c.line([(1143, 359), (1112, 364), (1080, 356)], 2.4), soft=0.0, hair=0.2)
    c.paint((26, 21, 20), c.of(front) * ramp(c.y + c.noise(20, 8) * 16 - c.normals[:, 0] * 30, 620, 690), hair=0.7)
    c.paint((28, 22, 20), c.of(hind) * ramp(c.y + c.noise(20, 9) * 14 - c.normals[:, 0] * 20, 690, 750), hair=0.7)
    c.paint((22, 18, 17), c.of(ear) * ramp(-c.normals[:, 0], -0.1, 0.25))
    _ear_inside(c, ear, (170, 150, 130), 1.2)
    c.paint((122, 66, 34), c.of(tail) * ramp(c.noise(26, 10), 0.0, 0.8) * 0.6, hair=3.4)
    c.paint((60, 40, 30), c.of(tail) * ramp(c.y + c.noise(24, 11) * 14, 700, 735) * 0.5, hair=3.4)
    c.hair = np.where(c.of(tail) > 0, 3.4, c.hair)
    c.paint((222, 214, 200), c.of(tail) * ramp(c.y + c.noise(20, 12) * 10, 748, 768), hair=3.0)
    _around_eye(c, (20, 15, 13), 1.6)
    c.paint((30, 25, 23), c.of(front, hind) * ramp(c.y, 838, 844), soft=0.2)


def dog_blaess(c: Coat) -> None:
    """Appenzeller Sennenhund: schwarz, rostbraun und weiss, weisse Blesse, Brust, Pfoten und Schwanzspitze."""
    trunk, neck, head, front, hind, tail, ear = range(7)
    black, rust, white = (24, 21, 20), (142, 74, 32), (222, 216, 206)
    c.fill(black)
    c.paint((52, 40, 34), ramp(c.noise(70, 1), 0.2, 1.0) * 0.35)
    leg = np.maximum(c.of(front) * ramp(c.y + c.noise(22, 2) * 12, 590, 625), c.of(hind) * ramp(c.y + c.noise(22, 3) * 14 + c.normals[:, 0] * -30, 615, 660))
    c.paint(rust, leg)
    c.paint(rust, c.of(trunk, neck) * ramp(c.normals[:, 0] + c.noise(24, 4) * 0.15, 0.30, 0.55) * bump(c.side, 74, 40) * ramp(c.y, 420, 470))
    c.paint(white, c.of(trunk, neck) * ramp(-c.side + c.noise(22, 5) * 9 + np.clip(c.y - 420, 0, 90) * 0.25, -40, -28) * ramp(c.normals[:, 0] + c.normals[:, 1] * 0.8, 0.35, 0.6) * ramp(c.s, 800, 880), hair=1.3)
    c.paint(white, c.of(front) * ramp(c.y + c.noise(16, 6) * 10, 742, 762))
    c.paint(white, c.of(hind) * ramp(c.y + c.noise(16, 7) * 8, 792, 810))
    c.paint(white, c.of(tail) * ramp(c.s + c.noise(20, 8) * 10, 560, 590))
    c.hair = np.where(c.of(tail) > 0, 2.2, c.hair)
    muzzle = c.of(head) * ramp(c.hs + c.noise(16, 9) * 6 - np.abs(c.hy - 290) * 0.15, 1066, 1084)
    c.paint(rust, c.of(head) * ramp(c.hy + c.noise(18, 10) * 6, 252, 272) * ramp(-np.abs(c.hs - 1050), -60, -36))
    c.paint(white, muzzle, hair=0.6)
    side = np.abs(c.hl)
    c.paint(white, c.of(head) * ramp(-side + c.noise(14, 11) * 2.5 + ramp(c.hs, 1010, 1090) * 10, -15, -9) * ramp(c.hs + c.noise(10, 12) * 5, 965, 985), hair=0.6)
    c.paint(rust, c.of(head) * c.spot(1046, 204, 11, 8) * ramp(side, 18, 24))
    c.paint(NOSE, c.of(head) * ramp(c.hs - (c.hy - 262) * 0.45 + c.noise(6, 13) * 1.5, 1139, 1144), soft=0.0, hair=0.0)
    c.paint((6, 5, 5), c.of(head) * c.spot(1156, 270, 6, 4), soft=0.0)
    c.paint(MOUTH, c.of(head) * c.line([(1158, 296), (1140, 312), (1100, 318), (1072, 308)], 3.0), soft=0.0, hair=0.2)
    _around_eye(c, (16, 13, 12), 1.55)
    c.paint((38, 32, 30), c.of(front, hind) * ramp(c.y, 849, 856), soft=0.2)


def hedgehog(c: Coat) -> None:
    """Igel: hell-dunkel geringelte Stacheln, graubraunes Gesicht, dunkle Nase."""
    trunk, neck, head, front, hind, ear = range(6)
    c.fill((122, 102, 82))
    c.paint((150, 130, 106), ramp(c.y + c.noise(30, 1) * 16, 600, 670) * 0.8, hair=1.4)
    c.paint((62, 48, 38), (c.part == -1) * 1.0, hair=0.0)
    c.paint((58, 44, 35), c.of(trunk, neck) * ramp(-(c.y + np.maximum(c.s - 640, 0) * 0.42), -640, -620), hair=0.0)
    c.paint((204, 188, 158), (c.part == -1) * ramp(c.noise(9, 3, 1), 0.0, 0.5), hair=0.0)
    c.paint((74, 56, 45), c.of(head) * ramp(c.hs + c.noise(20, 4) * 10, 985, 1040) * 0.8, hair=0.6)
    c.paint((160, 140, 116), c.of(head, neck) * bump(c.hs, 962, 30) * 0.6)
    c.paint(NOSE, c.of(head) * ramp(c.hs, 1082, 1086), soft=0.0, hair=0.0)
    c.paint(MOUTH, c.of(head) * c.line([(1084, 556), (1050, 566)], 3.0), soft=0.0, hair=0.2)
    c.paint((96, 74, 62), c.of(front, hind) * ramp(c.y, 690, 712), soft=0.3, hair=0.2)
    c.paint((92, 70, 58), c.of(ear), soft=0.4, hair=0.3)
    _around_eye(c, (20, 16, 15), 1.3)


def squirrel(c: Coat) -> None:
    """Eichhörnchen: rotbraun mit weissem Bauch, Pinsel an den Ohren, langer buschiger Schwanz."""
    trunk, neck, head, front, hind, tail, ear = range(7)
    c.fill((130, 68, 38))
    c.paint((104, 48, 24), ramp(-c.normals[:, 1] + c.noise(30, 1) * 0.2, 0.55, 0.95) * 0.7)
    c.paint((168, 92, 48), c.of(front, hind) * 0.5)
    c.paint((226, 218, 204), np.maximum(c.of(trunk, neck) * ramp(c.normals[:, 1] * 0.9 + c.normals[:, 0] * 0.75 + c.noise(24, 2) * 0.12, 0.50, 0.70),
                                        c.of(front, hind) * ramp(-c.side, -30, -14) * 0.7))
    c.paint((222, 210, 192), c.of(head) * ramp(c.hy + c.noise(12, 3) * 5, 462, 480) * 0.95)
    c.paint((172, 104, 62), c.of(head) * ramp(c.hs, 1050, 1100) * 0.5)
    c.paint((54, 36, 30), c.of(head) * ramp(c.hs, 1123, 1127), soft=0.0, hair=0.0)
    c.paint(MOUTH, c.of(head) * c.line([(1122, 474), (1096, 484), (1072, 480)], 2.4), soft=0.0, hair=0.2)
    c.paint((214, 170, 124), c.of(head) * c.spot(1036, 412, 30, 27, 0.15) * 0.55)
    c.hair = np.where(c.of(tail) > 0, 3.2, c.hair)
    c.paint((92, 42, 22), c.of(tail) * ramp(c.noise(34, 4), -0.1, 0.7) * 0.6)
    c.paint((104, 50, 26), c.of(ear) * ramp(-c.y, -330, -260), hair=3.0)
    _ear_inside(c, ear, (150, 96, 70), 1.4)
    c.paint((100, 70, 54), c.of(front, hind) * ramp(c.y, 800, 830) * 0.7, hair=0.3)
    _around_eye(c, (24, 16, 13), 1.25)


def marmot(c: Coat) -> None:
    """Murmeltier: graubraun mit gelblichem Bauch, dunkler Scheitel, helle Schnauze."""
    trunk, neck, head, front, hind, tail, ear = range(7)
    c.fill((126, 100, 72))
    c.paint((92, 76, 60), c.of(trunk, neck) * ramp(-c.y + c.noise(44, 1) * 26, -520, -430) * 0.8)
    c.paint((158, 132, 98), ramp(c.noise(18, 2, 3), 0.15, 0.8) * 0.40)
    c.paint((164, 116, 70), np.maximum(c.of(trunk) * ramp(c.y + c.noise(30, 3) * 20, 610, 690), c.of(front, hind) * 0.6))
    c.paint((66, 56, 50), c.of(head) * ramp(-c.hy + c.noise(16, 4) * 6, -318, -286) * 0.9)
    c.paint((164, 148, 126), c.of(head) * ramp(c.hs + c.noise(12, 5) * 6, 1078, 1108) * 0.85)
    c.paint((136, 116, 94), c.of(head) * ramp(c.hy, 350, 385) * 0.7)
    c.paint((36, 30, 28), c.of(head) * ramp(c.hs - (c.hy - 340) * 0.3, 1127, 1131), soft=0.0, hair=0.0)
    c.paint(MOUTH, c.of(head) * c.line([(1130, 360), (1108, 378), (1084, 380)], 2.6), soft=0.0, hair=0.2)
    c.paint((48, 38, 32), c.of(tail) * ramp(c.y, 640, 700), hair=2.4)
    c.paint((52, 42, 37), c.of(front, hind) * ramp(c.y + c.noise(10, 6) * 4, 736, 752), soft=0.4, hair=0.3)
    _around_eye(c, (22, 17, 15), 1.5)


def pig(c: Coat) -> None:
    """Hausschwein: rosa Haut mit wenigen hellen Borsten, etwas schmutzig unten."""
    trunk, neck, head, front, hind, tail, ear = range(7)
    c.fill((206, 158, 142))
    c.soft[:] = 0.45
    c.paint((190, 134, 120), ramp(c.noise(80, 1, 3), 0.0, 0.8) * 0.5)
    c.paint((214, 176, 158), ramp(-c.y + c.noise(50, 2) * 20, -400, -330) * 0.6)
    c.paint((200, 128, 118), np.maximum(c.of(ear) * ramp(c.normals[:, 0], 0.0, 0.5), c.of(head) * ramp(c.hs, 1200, 1262)) * 0.7)
    c.paint((186, 114, 106), c.of(head) * ramp(c.hs + (c.hy - 485) * 0.06, 1261, 1265), soft=0.0, hair=0.0)
    c.paint((66, 34, 32), c.of(head) * ramp(-np.hypot((np.abs(c.hl) - 15) / 7.5, (c.hy - 484) / 11), -1.1, -0.8) * ramp(c.hs, 1255, 1260), soft=0.0)
    c.paint((110, 62, 56), c.of(head) * c.line([(1256, 528), (1210, 540), (1170, 528)], 3.0), soft=0.0)
    folds = np.sin(c.hs * 0.33 + c.noise(20, 4) * 1.6)
    c.paint((166, 108, 98), c.of(head) * ramp(folds, 0.72, 1.0) * ramp(c.hs, 1160, 1190) * ramp(-c.hs, -1254, -1246) * ramp(-c.hy, -470, -440) * 0.5)
    c.paint((122, 94, 76), ramp(c.y + c.noise(40, 5, 3) * 70, 720, 830) * 0.75)
    c.paint((122, 98, 82), ramp(c.noise(60, 6, 3) + (c.y - 560) / 500, 0.55, 1.0) * 0.35)
    _around_eye(c, (150, 96, 86), 1.7)
    _hooves(c, 830, 26, (front, hind), (84, 68, 58))


def cat(c: Coat) -> None:
    """Getigerte Hauskatze: graubraun mit dunklen Streifen, «M» auf der Stirn, weisse Pfoten und Kehle."""
    trunk, neck, head, front, hind, tail, ear = range(7)
    c.fill((132, 116, 98))
    c.paint((162, 144, 122), ramp(c.y + c.noise(40, 1) * 20, 560, 640) * 0.8)
    wave = c.noise(70, 2) * 16 + np.abs(c.y - 550) * 0.10
    dark = (44, 37, 32)
    c.paint(dark, c.of(trunk) * ramp(np.sin((c.s + wave) * 0.142) + c.noise(18, 3) * 0.35, 0.30, 0.85) * ramp(-c.y, -640, -560) * 0.85)
    c.paint(dark, c.of(trunk) * ramp(-c.side + c.noise(10, 4) * 2, -14, -6) * ramp(-c.normals[:, 1], 0.3, 0.7))
    c.paint(dark, c.of(front, hind) * ramp(np.sin((c.y + c.s * 0.35) * 0.17 + c.noise(30, 5)), 0.45, 0.9) * ramp(-c.y, -780, -740) * 0.75)
    along = np.where(c.y > 495, c.s * 1.0, c.y * 1.0)
    c.paint(dark, c.of(tail) * np.maximum(ramp(np.sin(along * 0.20), 0.2, 0.7), ramp(-c.y, -315, -300)))
    side = np.abs(c.hl)
    forehead = c.of(head) * ramp(-c.hy, -385, -365) * ramp(-c.hs, -1050, -1025)
    c.paint(dark, forehead * ramp(np.sin(side * 0.34 + 1.2 + c.noise(16, 6) * 0.5), 0.35, 0.8) * 0.85)
    c.paint(dark, c.of(head) * np.maximum(c.line([(1035, 398), (985, 420), (945, 428)], 5), c.line([(1040, 425), (995, 448), (950, 455)], 4.5)) * 0.85)
    c.paint((206, 196, 182), c.of(head) * np.maximum(ramp(c.hs + c.noise(10, 7) * 4 + (c.hy - 430) * 0.4, 1072, 1088), ramp(c.hy + c.noise(10, 8) * 4, 466, 480)))
    c.paint((210, 200, 186), c.of(neck, trunk) * ramp(c.normals[:, 0] + c.normals[:, 1] * 0.6 + c.noise(20, 9) * 0.15, 0.62, 0.85) * ramp(c.s, 880, 915))
    c.paint((214, 206, 194), c.of(front, hind) * ramp(c.y + c.noise(14, 10) * 8, 780, 800))
    c.paint((178, 112, 100), c.of(head) * ramp(c.hs - (c.hy - 425) * 0.45, 1106, 1109), soft=0.0, hair=0.0)
    c.paint((70, 44, 40), c.of(head) * c.line([(1106, 446), (1092, 458), (1070, 462)], 2.2), soft=0.0, hair=0.1)
    _ear_inside(c, ear, (178, 140, 124), 0.8)
    c.hair = np.where(c.of(tail) > 0, 1.5, c.hair)
    _around_eye(c, (28, 22, 20), 1.35)


# ------------------------------------------------------------------------------------------------ Vögel

def _feathers(c: Coat, size: float, mask=1.0) -> None:
    c.feather = c.feather * (1 - mask) + size * mask


def _lace(c: Coat, color, strength, mask=1.0) -> None:
    mask = np.clip(np.asarray(mask, dtype=float) * np.ones(len(c.s)), 0, 1)
    c.lace = c.lace * (1 - mask[:, None]) + np.array(color) / 255.0 * mask[:, None]
    c.laced = c.laced * (1 - mask) + strength * mask


def _legs(c: Coat, part: int, start: float, color, feet: tuple[int, ...]) -> None:
    """Nackte Vogelbeine mit Schuppen."""
    bare = np.maximum(c.of(part) * ramp(c.y, start - 3, start + 3), c.of(*feet))
    c.paint(color, bare, soft=0.0)
    c.paint(tuple(v * 0.55 for v in color), bare * ramp(np.sin(c.y * 0.9) + c.noise(5, 3), 0.4, 1.2) * 0.6, soft=0.0)
    c.paint((40, 34, 30), c.of(*feet) * ramp(c.y, 0, 1) * ramp(-c.noise(3, 4), 0.6, 1.0) * 0.3, soft=0.0)


def chicken(c: Coat) -> None:
    """Rotbraune Henne mit rotem Kamm, goldenem Halsbehang und dunklem Schwanz."""
    trunk, neck, head, beak, comb = range(5)
    wattle, tail, leg = 10, 11, 12
    toes = tuple(range(13, 17))
    c.fill((134, 66, 32))
    _feathers(c, 40)
    c.fluff[:] = 0.35
    c.paint((158, 86, 42), ramp(c.noise(60, 1), 0.0, 0.8) * 0.5)
    _lace(c, (92, 42, 22), 0.55)
    c.paint((112, 52, 26), c.of(trunk) * bump(c.y, 520, 90) * bump(c.s, 760, 140) * ramp(c.side, 80, 120) * 0.7)
    _feathers(c, 66, c.of(trunk) * bump(c.y, 520, 90) * bump(c.s, 740, 160))
    c.paint((182, 112, 50), c.of(neck) * ramp(-c.y + c.noise(20, 2) * 14, -440, -380))
    _feathers(c, 40, c.of(neck))
    _feathers(c, 15, c.of(head))
    c.paint((168, 94, 42), c.of(head))
    c.paint((44, 32, 28), c.of(tail) * ramp(-c.s + c.noise(20, 3) * 16, -590, -540))
    _feathers(c, 92, c.of(tail))
    _lace(c, (86, 52, 34), 0.5, c.of(tail))
    c.paint((168, 100, 58), c.of(trunk, leg) * ramp(c.y + c.noise(30, 4) * 14, 660, 720) * 0.6)
    red = np.maximum(c.of(comb, wattle), c.of(head) * c.spot(1008, 250, 27, 33, 0.12) * ramp(c.noise(9, 5) * 6 + c.hs, 985, 991))
    c.paint((158, 30, 24), red, soft=0.0)
    c.paint((196, 58, 44), red * ramp(c.noise(7, 6, 3), 0.1, 0.8) * 0.5, soft=0.0)
    c.paint((176, 142, 92), c.of(beak) * ramp(c.hs, 1024, 1032), soft=0.0)
    c.paint((80, 54, 36), c.of(beak) * c.line([(1066, 272), (1024, 266)], 2.4), soft=0.0)
    _legs(c, leg, 742, (186, 150, 78), toes)
    _around_eye(c, (150, 44, 34), 1.5)


def duck(c: Coat) -> None:
    """Stockente, Weibchen: braun geschuppt, dunkler Strich durchs Auge, blauer Spiegel am Flügel."""
    trunk, neck, head, bill, leg, foot = range(6)
    c.fill((132, 104, 72))
    _feathers(c, 40)
    c.paint((112, 84, 58), c.of(trunk) * ramp(-c.y + c.noise(40, 1) * 20, -560, -480) * 0.8)
    c.mark[:] = 0.7
    _lace(c, (186, 158, 116), 0.75)
    wing = c.of(trunk) * c.spot(715, 545, 210, 78, 0.12, head=False) * ramp(c.side, 50, 90)
    _feathers(c, 74, wing)
    c.paint((104, 82, 62), wing)
    c.paint((38, 62, 138), wing * c.spot(640, 592, 46, 17, 0.2, head=False))
    c.paint((150, 122, 86), c.of(neck, head) * 1.0)
    c.mark = np.where(c.of(neck, head) > 0, 0.25, c.mark)
    _feathers(c, 15, c.of(neck, head))
    _lace(c, (150, 122, 86), 0.0, c.of(neck, head))
    c.paint((66, 48, 36), c.of(head) * np.maximum(ramp(-c.hy + c.noise(8, 2) * 4, -216, -200), c.line([(985, 262), (950, 254), (880, 262)], 9)) * 0.9)
    c.paint((186, 160, 122), c.of(head) * ramp(c.hy + c.noise(10, 3) * 5, 292, 320) * 0.7)
    c.paint((180, 154, 120), c.of(trunk) * ramp(c.y + c.noise(20, 4) * 10, 690, 730) * 0.6)
    c.paint((176, 108, 50), c.of(bill), soft=0.0)
    c.paint((74, 58, 44), c.of(bill) * ramp(-c.hy + (c.hs - 1000) * 0.25 + c.noise(14, 5) * 6, -300, -286) * 0.85, soft=0.0)
    c.paint((30, 22, 18), c.of(bill) * np.maximum(c.spot(1020, 290, 6, 3), c.line([(1098, 334), (1030, 328), (985, 318)], 2.4)), soft=0.0)
    _legs(c, leg, 748, (196, 104, 44), (foot,))
    _around_eye(c, (40, 30, 24), 1.35)


def bird_small(c: Coat) -> None:
    """Rotkehlchen: olivbraun, orange Kehle und Brust mit grauem Rand, heller Bauch."""
    trunk, neck, beak, tail, leg = range(5)
    toes = tuple(range(5, 9))
    c.fill((104, 88, 62))
    _feathers(c, 30)
    c.fluff[:] = 0.85
    _lace(c, (84, 70, 50), 0.2)
    c.paint((208, 198, 178), c.of(trunk, leg) * ramp(c.y - (c.s - 780) * 0.35 + c.noise(30, 1) * 16, 560, 610))
    c.paint((150, 150, 142), c.of(trunk, neck) * ramp((c.s - 860) + (c.y - 420) * 0.20 + c.noise(24, 2) * 14, -20, 14) * ramp(-c.y, -590, -540) * 0.8)
    c.paint((172, 90, 46), c.of(trunk, neck) * ramp((c.s - 896) + (c.y - 420) * 0.22 + c.noise(20, 3) * 10, -8, 12) * ramp(-c.y + c.noise(20, 4) * 14, -575, -545) * ramp(c.y, 246, 262))
    c.paint((84, 70, 50), c.of(trunk) * c.spot(715, 520, 180, 62, 0.15, head=False) * ramp(c.side, 60, 100))
    _feathers(c, 88, c.of(trunk) * c.spot(700, 530, 190, 62, 0.15, head=False) * ramp(c.side, 60, 100))
    c.fluff *= 1 - 0.7 * np.maximum(c.of(tail), c.of(trunk) * c.spot(700, 530, 190, 62, 0.15, head=False) * ramp(c.side, 60, 100))
    _feathers(c, 18, c.of(neck))
    _feathers(c, 110, c.of(tail))
    c.paint((82, 66, 46), c.of(tail))
    c.paint((52, 44, 38), c.of(beak) * ramp(c.s, 1006, 1014), soft=0.0)
    _legs(c, leg, 690, (112, 78, 60), toes)
    _around_eye(c, (44, 34, 26), 1.25)


def eagle(c: Coat) -> None:
    """Steinadler: dunkelbraun, goldener Nacken, gelbe Fänge und Wachshaut, dunkler Hakenschnabel."""
    trunk, neck, head, beak, tail, leg = range(6)
    toes = tuple(range(6, 10))
    c.fill((70, 50, 36))
    _feathers(c, 50)
    c.paint((94, 70, 48), ramp(c.noise(50, 1), 0.0, 0.8) * 0.5)
    _lace(c, (118, 92, 64), 0.5)
    c.paint((58, 42, 32), c.of(trunk) * c.spot(760, 540, 210, 100, 0.15, head=False) * ramp(c.side, 90, 130) * 0.9)
    _feathers(c, 92, c.of(trunk) * c.spot(740, 550, 220, 100, 0.15, head=False) * ramp(c.side, 90, 130))
    c.paint((152, 112, 64), ramp(-c.y + c.noise(40, 2) * 30, -400, -330) * ramp(-c.normals[:, 0] + c.noise(24, 5) * 0.2, -0.35, 0.25))
    c.paint((104, 76, 50), c.of(head) * ramp(c.hs, 985, 1020) * 0.8)
    c.fluff[:] = 0.3
    _feathers(c, 32, c.of(neck))
    _feathers(c, 18, c.of(head))
    _feathers(c, 120, c.of(tail))
    c.paint((74, 58, 46), c.of(tail))
    c.paint((48, 38, 32), c.of(tail) * ramp(-c.s, -500, -470))
    c.paint((112, 84, 56), c.of(leg) * 0.7)
    c.paint((188, 150, 52), c.of(beak) * ramp(-c.hs, -1062, -1052) * ramp(c.hs, 1032, 1038), soft=0.0)
    c.paint((44, 42, 44), c.of(beak) * ramp(c.hs, 1052, 1062), soft=0.0)
    c.paint((40, 30, 24), c.of(beak) * c.line([(1080, 232), (1040, 226), (1018, 222)], 2.4), soft=0.0)
    _legs(c, leg, 836, (190, 152, 56), toes)
    c.paint((28, 25, 25), c.of(*toes) * ramp(c.s, 884, 892), soft=0.0)
    _around_eye(c, (72, 56, 34), 1.5)


DUCK_WING: dict = {"flight": (92, 78, 66), "cover": (118, 94, 70),
                   "bands": ((0.50, 0.74, (34, 58, 140), 0.05, 0.46), (0.74, 0.79, (24, 22, 24), 0.05, 0.46), (0.79, 0.86, (214, 208, 198), 0.05, 0.46),
                             (0.45, 0.50, (214, 208, 198), 0.05, 0.46))}
ROBIN_WING: dict = {"flight": (82, 68, 50), "cover": (102, 86, 60), "bands": ((0.40, 0.45, (150, 122, 80), 0.0, 0.6),)}
EAGLE_WING: dict = {"flight": (62, 48, 38), "cover": (92, 68, 46), "cover_to": 0.50, "bands": ((0.62, 0.70, (96, 80, 64), 0.0, 0.7),)}
