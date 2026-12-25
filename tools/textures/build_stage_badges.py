# Zeichnet die Bilder der Stufen-Abzeichen nach assets/icons/stages/ (ein Bild pro Abzeichen, 512 px).
#
#   python tools/textures/build_stage_badges.py      (braucht Pillow)
#   danach Godot einmal mit «--headless --import» starten
#
# Spezabzeichen von Wolfs- und Pfadistufe: die echten Abzeichen der PBS, ausgeschnitten aus den Vorlagen in
# documentation/grafik/abzeichen/ (Verwendung erlaubt, siehe E-091). Etappen dieser Stufen: den echten nachgezeichnet.
# Liegt dort ein Foto mit dem Namen des Abzeichens (z. B. wolf_etappe_3.jpg), nimmt das Skript stattdessen das Foto.
# Pio und Rover haben keine echten Spezabzeichen; diese sind eigene Zeichnungen: Form = Stufe (Sechseck, Raute),
# Farbe = Beziehung, Motiv = Bilder, die es im Spiel schon gibt.
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "data"))
import stage_badges_content as content  # noqa: E402

ICONS = ROOT / "assets" / "icons"
OUT = ICONS / "stages"
SIZE = 512
BIG = SIZE * 4      # gross zeichnen, dann verkleinern: glatte Kanten
CREAM = (246, 232, 206, 255)
STITCH = (255, 246, 222, 255)
# Beziehung: (Fläche, Rand)
COLORS = {
    "koerper": ((44, 126, 186), (22, 74, 122)),
    "persoenlichkeit": ((236, 168, 44), (176, 100, 20)),
    "umwelt": ((104, 160, 66), (48, 94, 40)),
    "mitmenschen": ((206, 70, 54), (134, 34, 32)),
    "spirituelles": ((122, 84, 164), (70, 44, 108)),
}
STEP_COLORS = {"pio": ((190, 62, 50), (112, 30, 30)), "rover": ((60, 122, 84), (26, 66, 46))}
STEP_MOTIFS = {"pio": "badges/bruecke", "rover": "badges/berge"}
ORIGINALS = ROOT / "documentation" / "grafik" / "abzeichen"
WOLF_SHEET = "1_wolfstufe_faehigkeitsabzeichen_alle_2.jpg"
PFADI_SHEET = "2_Pfadistufe_spezialabzeichen_alle_1.jpg"
# Mitte jedes Abzeichens auf der Vorlage, in der Nummerierung der PBS (1–24).
WOLF_CENTERS = {
    "turnen": (45, 55), "schwimmen": (137, 55), "velo": (231, 55), "spielen": (45, 150), "schnee": (138, 150),
    "malen": (50, 253), "basteln": (144, 253), "theater": (238, 253), "fotografie": (52, 345), "musik": (144, 345),
    "garten": (44, 447), "sammeln": (139, 447), "feuer": (230, 447),
    "entdecken": (45, 542), "tierfreund": (139, 542), "umweltschutz": (229, 542),
    "kochen": (46, 645), "lagerleben": (141, 645), "unterhaltung": (230, 645),
    "samariter": (46, 738), "reporter": (141, 738), "uebermittler": (230, 738), "troubadour": (96, 832), "sackmesser": (200, 832),
}
# Mitte jedes Streifens auf der Vorlage.
PFADI_CENTERS = {
    "kueche": (118, 43), "kunst": (120, 130), "musik": (120, 215), "schauspielerei": (120, 300), "zeichnen": (120, 385),
    "karte": (122, 489), "meteorologie": (122, 577), "natur": (122, 665), "pionier": (122, 750), "umwelt": (122, 837),
    "spiele": (470, 43), "sport": (470, 130), "ueberleben": (470, 217), "velo": (470, 306), "wasser": (470, 394), "winter": (470, 482),
    "animation": (461, 596), "astronomie": (461, 677), "kultur": (461, 758), "zeremonie": (461, 838),
    "computer": (812, 42), "fotografie": (812, 126), "journalismus": (812, 208), "samariterei": (812, 291), "uebermittlung": (812, 375),
}
THEME_MOTIFS = {
    "kueche": "items/kochloeffel", "kunst": "items/garn", "musik": "badges/mundharmonika", "schauspielerei": "ui/emote_shrug",
    "zeichnen": "badges/malkasten", "spiele": "badges/pfeife", "sport": "items/bogen", "ueberleben": "items/beil", "velo": "badges/velo",
    "wasser": "badges/kanu", "winter": "badges/schneeflocke", "computer": "badges/liste", "fotografie": "items/kamera",
    "journalismus": "badges/notizbuch", "samariterei": "badges/sanitaetstasche", "uebermittlung": "items/taschenlampe",
    "karte": "badges/kompass", "meteorologie": "badges/regenwolke", "natur": "badges/eichenblatt", "pionier": "badges/pfahlbau",
    "umwelt": "badges/biene", "animation": "badges/sonnenaufgang", "astronomie": "badges/mond", "kultur": "badges/handschlag",
    "zeremonie": "badges/halstuch",
}


def polygon(sides, radius, turn, center):
    return [(center + radius * math.sin(turn + 2 * math.pi * i / sides), center - radius * math.cos(turn + 2 * math.pi * i / sides))
            for i in range(sides)]


def shape(draw, stage, scale, fill):
    """Die Grundform der Stufe, «scale» = Grösse (1 = ganzes Bild)."""
    middle, half = BIG / 2, BIG / 2 * scale
    if stage == "wolf":
        draw.ellipse((middle - half, middle - half, middle + half, middle + half), fill=fill)
    elif stage == "pfadi":
        high = half - BIG * 0.09
        draw.rounded_rectangle((middle - half, middle - high, middle + half, middle + high), radius=BIG * 0.07, fill=fill)
    else:
        sides, turn = (6, 0.0) if stage == "pio" else (4, 0.0)
        draw.polygon(polygon(sides, half, turn, middle), fill=fill)


def star(draw, x, y, radius):
    points = [(x + r * math.sin(i * math.pi / 5), y - r * math.cos(i * math.pi / 5))
              for i in range(10) for r in [radius if i % 2 == 0 else radius * 0.45]]
    draw.polygon(points, fill=(255, 214, 74, 255), outline=(120, 76, 16, 255), width=round(BIG * 0.009))


def motif(path, size):
    picture = Image.open(ICONS / (path + ".png")).convert("RGBA")
    if path.startswith("badges/"):      # nur das Innere, ohne den grünen Stickrand
        edge = round(picture.width * 0.115)
        picture = picture.crop((edge, edge, picture.width - edge, picture.height - edge))
        mask = Image.new("L", (picture.width * 4, picture.height * 4), 0)
        ImageDraw.Draw(mask).ellipse((0, 0, mask.width - 1, mask.height - 1), fill=255)
        picture.putalpha(mask.resize(picture.size, Image.LANCZOS))
        return picture.resize((size, size), Image.LANCZOS)
    inner = round(size * 0.80)
    picture = picture.crop(picture.getbbox())
    picture = picture.resize([max(1, round(side * inner / max(picture.size))) for side in picture.size], Image.LANCZOS)
    disc = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    ImageDraw.Draw(disc).ellipse((0, 0, size - 1, size - 1), fill=CREAM)
    disc.alpha_composite(picture, ((size - picture.width) // 2, (size - picture.height) // 2))
    return disc


def build(name, stage, colors, motif_path, stars=0):
    face, rim = colors
    image = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    shape(draw, stage, 0.98, rim + (255,))
    shape(draw, stage, 0.88, STITCH)
    shape(draw, stage, 0.86, face + (255,))
    size = round(BIG * {"wolf": 0.72, "pfadi": 0.62, "pio": 0.62, "rover": 0.54}[stage])
    left = (BIG - size) // 2
    image.alpha_composite(motif(motif_path, size), (left, left))
    for index in range(stars):
        star(draw, BIG / 2 + (index - (stars - 1) / 2) * BIG * 0.17, BIG * 0.80, BIG * 0.09)
    image.resize((SIZE, SIZE), Image.LANCZOS).save(OUT / (name + ".png"))
    write_import(OUT / (name + ".png"))


def background_mask(picture):
    """Alles, was zum Abzeichen gehört (nicht weiss), als Maske."""
    gray = ImageChops.darker(ImageChops.darker(*picture.split()[:2]), picture.split()[2])
    return gray.point(lambda value: 255 if value < 200 else 0)


def save_original(name, picture, mask):
    """Vergrössern, sticken lassen: Kanten schärfen, Hintergrund durchsichtig, im Seitenverhältnis des Originals."""
    scale = SIZE / max(picture.size)
    size = (round(picture.width * scale), round(picture.height * scale))
    big = picture.resize(size, Image.LANCZOS)
    if scale > 3:       # sehr kleine Vorlage: die Treppchen des JPEG glätten, danach die Kanten wieder schärfen
        big = big.filter(ImageFilter.MedianFilter(7)).filter(ImageFilter.UnsharpMask(8, 170, 2))
    else:
        big = big.filter(ImageFilter.UnsharpMask(3, 80, 2))
    big = big.convert("RGBA")
    big.putalpha(mask.resize(size, Image.LANCZOS))
    big.save(OUT / (name + ".png"))
    write_import(OUT / (name + ".png"))


def cut_wolf(name, center):
    """Rundes Abzeichen aus der Vorlage: genaue Lage am bunten Rand messen, dann als Kreis ausschneiden."""
    sheet = Image.open(ORIGINALS / WOLF_SHEET).convert("RGB")
    left, top = center[0] - 47, center[1] - 47
    window = sheet.crop((left, top, left + 94, top + 94))
    colored = window.convert("HSV").split()[1].point(lambda value: 255 if value > 110 else 0).filter(ImageFilter.MedianFilter(3))
    box = colored.getbbox()
    middle_x, middle_y = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
    radius = min(box[2] - box[0], box[3] - box[1]) / 2 - 0.5
    picture = window.transform((86, 86), Image.EXTENT, (middle_x - radius, middle_y - radius, middle_x + radius, middle_y + radius), Image.BICUBIC)
    mask = Image.new("L", (SIZE * 2, SIZE * 2), 0)
    ImageDraw.Draw(mask).ellipse((4, 4, SIZE * 2 - 5, SIZE * 2 - 5), fill=255)
    save_original(name, picture, mask)


def cut_pfadi(name, center):
    """Streifen aus der Vorlage: an der schwarzen Einfassung ausschneiden."""
    sheet = Image.open(ORIGINALS / PFADI_SHEET).convert("RGB")
    half_wide = 121 if center[0] < 800 else 116
    window = sheet.crop((max(center[0] - half_wide, 0), max(center[1] - 41, 0), center[0] + half_wide, center[1] + 41))
    # Nur Spalten und Zeilen, die fast ganz gefüllt sind: So fallen die Beschriftungen daneben weg.
    columns = background_mask(window).resize((window.width, 1), Image.BOX).point(lambda value: 255 if value > 150 else 0).getbbox()
    window = window.crop((columns[0], 0, columns[2], window.height))
    rows = background_mask(window).resize((1, window.height), Image.BOX).point(lambda value: 255 if value > 110 else 0).getbbox()
    window = window.crop((0, rows[1], window.width, rows[3]))
    mask = background_mask(window).filter(ImageFilter.MedianFilter(5))
    ImageDraw.Draw(mask).rectangle((6, 6, mask.width - 7, mask.height - 7), fill=255)     # Weisses im Bild bleibt
    mask.putpixel((0, 0), 0)
    save_original(name, window, mask)


def cut_photo(name, path):
    """Ein einzelnes Foto vor weissem Hintergrund."""
    picture = Image.open(path).convert("RGB")
    mask = background_mask(picture)
    ImageDraw.floodfill(mask, (0, 0), 128)
    mask = mask.point(lambda value: 0 if value == 128 else 255)
    box = mask.getbbox()
    save_original(name, picture.crop(box), mask.crop(box))


def turned(points, degrees, scale, x, y):
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    return [(x + (px * c - py * s) * scale, y + (px * s + py * c) * scale) for px, py in points]


def stitched_star(draw, x, y, size):
    """Der goldene Stern mit gelbem Schweif vom Abzeichen «Sternwolf»."""
    black = (18, 18, 30, 255)
    for index in range(5):      # Schweif: gelbe Bänder nach links unten
        offset = (index - 2) * size * 0.19
        start = (x - size * 0.25 + offset * 0.75, y + size * 0.25 + offset * 0.65)
        end = (start[0] - size * 1.02, start[1] + size * (0.98 - index * 0.03))
        middle = ((start[0] + end[0]) / 2 - size * 0.06, (start[1] + end[1]) / 2 - size * 0.10)
        draw.line([start, middle, end], fill=black, width=round(size * 0.24), joint="curve")
        draw.line([start, middle, end], fill=(248, 236, 46, 255), width=round(size * 0.15), joint="curve")
    points = [(r * math.sin(i * math.pi / 5), -r * math.cos(i * math.pi / 5)) for i in range(10) for r in [1.0 if i % 2 == 0 else 0.46]]
    draw.polygon(turned(points, 6, size * 1.05, x + size * 0.09, y + size * 0.03), fill=black)
    draw.polygon(turned(points, 6, size * 1.05, x, y), fill=black)
    draw.polygon(turned(points, 6, size * 0.94, x, y), fill=(236, 168, 30, 255))
    for row in range(-7, 8):    # Stiche
        wide = size * (0.62 if row < -2 else 0.42) * (1 - abs(row) / 11)
        for part in range(-3, 4):
            px = x + part * wide / 3.4
            draw.line([(px, y + row * size * 0.075), (px + size * 0.07, y + row * size * 0.075 + size * 0.02)], fill=(176, 112, 14, 255), width=round(size * 0.018))


def wolf_head(draw, x, y, u):
    """Der rote Wolfskopf vom Abzeichen «Jungwolf», u = Grösse."""
    black, red, brown = (18, 16, 26, 255), (204, 72, 30, 255), (112, 62, 38, 255)
    body = [(-2.3, -0.35), (-1.5, -0.5), (-0.7, -0.75), (-0.3, 0.2), (-0.2, 1.0), (-0.5, 1.6), (-0.8, 2.3), (-2.3, 1.45)]
    draw.polygon(turned(body, 0, u, x, y), fill=brown)
    for index in range(8):
        level = -0.35 + index * 0.27
        draw.line(turned([(-2.3, level + 0.35), (-1.4, level + 0.05), (-0.45, level - 0.2)], 0, u, x, y), fill=black, width=round(u * 0.05), joint="curve")
    head = [(-0.55, -1.75), (-0.2, -1.05), (0.15, -1.15), (0.55, -1.15), (0.85, -1.0), (1.3, -1.7), (1.45, -0.95), (1.7, -0.45), (1.62, 0.1),
            (1.25, 0.6), (0.95, 0.85), (0.8, 1.45), (0.45, 1.72), (0.05, 1.5), (-0.15, 0.95), (-0.75, 0.55), (-1.05, 0.0), (-1.1, -0.6), (-0.75, -1.0)]
    draw.polygon(turned(head, 0, u * 1.06, x, y), fill=black)
    draw.polygon(turned(head, 0, u, x, y), fill=red)
    for ear in ([(-0.5, -1.4), (-0.35, -1.0), (-0.6, -0.95)], [(1.22, -1.4), (1.3, -0.95), (1.05, -0.95)]):
        draw.polygon(turned(ear, 0, u, x, y), fill=black)
    for stroke in ([(0.12, -0.95), (0.05, -0.4)], [(0.5, -0.95), (0.42, -0.45)], [(-0.02, -0.1), (0.08, 0.75)], [(0.72, -0.05), (0.7, 0.7)],
                   [(-0.75, 0.35), (-0.35, 0.55)], [(1.3, 0.3), (1.0, 0.55)], [(0.1, 1.3), (0.42, 1.38), (0.75, 1.25)]):
        draw.line(turned(stroke, 0, u, x, y), fill=black, width=round(u * 0.09), joint="curve")
    for eye_x in (-0.38, 0.95):
        draw.polygon(turned([(-0.32, -0.02), (0, -0.2), (0.32, -0.05), (0, 0.17)], 0, u, x + eye_x * u, y - 0.12 * u), fill=black)
        for radius, color in ((0.13, (244, 244, 250, 255)), (0.06, black)):
            draw.ellipse((x + (eye_x - radius) * u, y - (0.12 + radius) * u, x + (eye_x + radius) * u, y + (radius - 0.12) * u), fill=color)
    draw.polygon(turned([(0.12, 0.72), (0.72, 0.72), (0.6, 1.05), (0.42, 1.2), (0.25, 1.05)], 0, u, x, y), fill=black)


def wolf_step(name, number):
    """Etappen der Wolfsstufe: dunkelblaues Sechseck mit weissem Faden."""
    navy = (30, 34, 94, 255)
    image = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    middle = BIG / 2
    inside = Image.new("L", (BIG, BIG), 0)
    ImageDraw.Draw(inside).polygon(polygon(6, middle * 0.80, 0, middle), fill=255)
    draw = ImageDraw.Draw(image)
    draw.polygon(polygon(6, middle * 0.98, 0, middle), fill=navy)
    for line in range(0, BIG * 2, 22):      # Gewebe
        draw.line([(line, 0), (line - BIG, BIG)], fill=(38, 43, 112, 255), width=5)
    picture = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    pen = ImageDraw.Draw(picture)
    if number == 1:
        wolf_head(pen, middle * 1.02, middle * 0.98, middle * 0.28)
    elif number == 2:
        stitched_star(pen, middle * 1.03, middle * 0.92, middle * 0.46)
    else:
        stitched_star(pen, middle * 0.80, middle * 0.72, middle * 0.32)
        stitched_star(pen, middle * 1.24, middle * 1.14, middle * 0.32)
    image.paste(picture, (0, 0), ImageChops.multiply(picture.split()[3], inside))
    corners = polygon(6, middle * 0.80, 0, middle)
    draw.line(corners + corners[:2], fill=(238, 234, 244, 255), width=round(BIG * 0.009), joint="curve")
    shape_mask = Image.new("L", (BIG, BIG), 0)
    ImageDraw.Draw(shape_mask).polygon(polygon(6, middle * 0.98, 0, middle), fill=255)
    image.putalpha(shape_mask)
    image.resize((SIZE, SIZE), Image.LANCZOS).save(OUT / (name + ".png"))
    write_import(OUT / (name + ".png"))


def pfadi_step(name, number):
    """Etappen der Pfadistufe: Die Windrose füllt sich, 1/3 gelb, 2/3 orange, ganz rot. Der Rest ist noch Durcheinander."""
    color = {1: (236, 168, 40, 255), 2: (226, 82, 34, 255), 3: (214, 30, 58, 255)}[number]
    white, cloth = (236, 236, 232, 255), (62, 58, 56, 255)
    wide, high = round(BIG * 0.84), BIG
    image = Image.new("RGBA", (wide, high), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle((8, 8, wide - 9, high - 9), radius=BIG * 0.02, fill=(26, 32, 36, 255))
    draw.rounded_rectangle((36, 36, wide - 37, high - 37), radius=BIG * 0.015, fill=cloth)
    for line in range(36, high - 40, 18):
        draw.line([(40, line), (wide - 40, line)], fill=(70, 66, 63, 255), width=5)
    x, y, radius = wide / 2, high * 0.41, wide * 0.42
    until = {1: 120, 2: 240, 3: 360}[number]

    def at(degrees, share):
        angle = math.radians(degrees)
        return x + math.sin(angle) * radius * share, y - math.cos(angle) * radius * share

    if until < 360:     # was noch nicht geordnet ist: weisse Zeichen
        dice = random.Random(number)
        for _ in range(900):
            degrees, share = dice.uniform(until + 5, 356), math.sqrt(dice.uniform(0.01, 0.76))
            if share * math.sin(math.radians(min(degrees - until, 360 - degrees, 90))) < 0.06:
                continue
            px, py = at(degrees, share)
            size = radius * dice.uniform(0.03, 0.065)
            kind = dice.randrange(4)
            pen = round(radius * 0.016)
            if kind == 0:
                draw.polygon(polygon_at(px, py, size, 3, dice.random() * 6), fill=white, outline=cloth, width=pen)
            elif kind == 1:
                draw.polygon(polygon_at(px, py, size, 4, dice.random() * 6), fill=cloth, outline=white, width=pen)
            elif kind == 2:
                draw.arc((px - size, py - size, px + size, py + size), dice.randrange(360), dice.randrange(360) + 200, fill=white, width=pen)
            else:
                angle = dice.random() * math.pi
                draw.line([(px - math.cos(angle) * size, py - math.sin(angle) * size), (px + math.cos(angle) * size, py + math.sin(angle) * size)], fill=white, width=pen * 2)
    for index in range(16):     # Strahlen, abwechselnd lang und kurz, je zur Hälfte ausgefüllt
        degrees = index * 22.5
        if degrees > until + 0.1 or (until == 360 and index == 16):
            continue
        reach = 0.88 if index % 4 == 0 else 0.80 if index % 2 == 0 else 0.66
        half = 11.2
        sides = [side for side in (-1, 1) if 0 <= degrees + side * half <= until or until == 360]
        for side in sides:
            triangle = [at(degrees, reach), at(degrees + side * half, 0.30), (x, y)]
            if side == 1:
                draw.polygon(triangle, fill=color)
            else:
                draw.line(triangle + triangle[:1], fill=color, width=round(radius * 0.014), joint="curve")
        draw.line([at(degrees + half, 0.32), at(degrees + half, 0.90)] if degrees + half < until else [at(degrees, 0.3), at(degrees, 0.9)], fill=color, width=round(radius * 0.010))
    for share in (1.0, 0.90):
        draw.ellipse((x - radius * share, y - radius * share, x + radius * share, y + radius * share), outline=color, width=round(radius * 0.028))
    for tick in range(0, 360, 6):
        draw.line([at(tick, 0.90), at(tick, 0.99)], fill=color, width=round(radius * 0.02))
    # Unten: gestrichelte Naht, Lilie und Kleeblatt.
    line_y, low, box = high * 0.835, high * 0.965, wide * 0.15
    for px in range(round(wide * 0.06), round(wide * 0.94), round(wide * 0.026)):
        if abs(px - x) > box:
            draw.line([(px, line_y), (px + wide * 0.016, line_y)], fill=white, width=round(BIG * 0.007))
    for px in (x - box, x, x + box):
        draw.line([(px, line_y), (px, low)], fill=white, width=round(BIG * 0.006))
    lily(draw, x - box / 2, (line_y + low) / 2, wide * 0.055, white, cloth)
    clover(draw, x + box / 2, (line_y + low) / 2, wide * 0.055, white, cloth)
    image.resize((round(wide / 4), round(high / 4)), Image.LANCZOS).save(OUT / (name + ".png"))
    write_import(OUT / (name + ".png"))


def polygon_at(x, y, radius, sides, turn):
    return [(x + radius * math.sin(turn + 2 * math.pi * i / sides), y - radius * math.cos(turn + 2 * math.pi * i / sides)) for i in range(sides)]


def lily(draw, x, y, u, color, back):
    middle = [(0, -1.1), (0.3, -0.55), (0.2, 0.1), (0.1, 0.45), (-0.1, 0.45), (-0.2, 0.1), (-0.3, -0.55)]
    draw.polygon(turned(middle, 0, u, x, y), fill=color)
    for side in (-1, 1):
        leaf = [(side * px, py) for px, py in [(0.22, 0.4), (0.32, -0.1), (0.62, -0.5), (0.92, -0.25), (0.85, 0.12), (0.68, 0.1), (0.7, -0.12), (0.55, -0.1), (0.42, 0.4)]]
        draw.polygon(turned(leaf, 0, u, x, y), fill=color)
    draw.rectangle((x - u * 0.55, y + u * 0.42, x + u * 0.55, y + u * 0.6), fill=color)
    draw.polygon(turned([(-0.25, 0.65), (0.25, 0.65), (0, 1.1)], 0, u, x, y), fill=color)
    draw.line([(x, y - u * 0.7), (x, y + u * 0.2)], fill=back, width=round(u * 0.08))


def clover(draw, x, y, u, color, back):
    for degrees in (0, 120, 240):
        cx, cy = x + math.sin(math.radians(degrees)) * u * 0.52, y - u * 0.1 - math.cos(math.radians(degrees)) * u * 0.52
        for shift in (-0.2, 0.2):
            px, py = cx + math.cos(math.radians(degrees)) * u * shift, cy + math.sin(math.radians(degrees)) * u * shift
            draw.ellipse((px - u * 0.33, py - u * 0.33, px + u * 0.33, py + u * 0.33), fill=color)
        draw.line([(x, y - u * 0.1), (cx, cy)], fill=back, width=round(u * 0.08))
    draw.line([(x, y), (x + u * 0.12, y + u * 0.6), (x + u * 0.02, y + u * 1.1)], fill=color, width=round(u * 0.16), joint="curve")


def write_import(path):
    """Godot soll verkleinerte Fassungen (Mipmaps) anlegen, sonst flimmern kleine Bilder. Den Rest ergänzt Godot."""
    settings = path.with_name(path.name + ".import")
    if not settings.exists():
        settings.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
                            'compress/mode=2\ncompress/high_quality=true\nmipmaps/generate=true\n', encoding="utf-8")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    count = 0
    for stage, rows in content.STEPS.items():
        for number in range(1, len(rows) + 1):
            name = "%s_etappe_%d" % (stage, number)
            if not take_photo(name):
                if stage == "wolf":
                    wolf_step(name, number)
                elif stage == "pfadi":
                    pfadi_step(name, number)
                else:
                    build(name, stage, STEP_COLORS[stage], STEP_MOTIFS[stage], number)
            count += 1
    for stage, rows in content.SPEZ.items():
        for key, _name, relation, _description, _tasks in rows:
            name = "%s_%s" % (stage, key)
            if not take_photo(name):
                if stage == "wolf":
                    cut_wolf(name, WOLF_CENTERS[key])
                elif stage == "pfadi":
                    cut_pfadi(name, PFADI_CENTERS[key])
                else:
                    build(name, stage, COLORS[relation], THEME_MOTIFS[key])
            count += 1
    print("%d Bilder" % count)


def take_photo(name):
    for path in ORIGINALS.glob(name + ".*"):
        if path.suffix.lower() in (".jpg", ".jpeg", ".png"):
            cut_photo(name, path)
            return True
    return False


if __name__ == "__main__":
    main()
