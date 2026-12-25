# Zeichnet die Bilder der Stufen-Abzeichen nach assets/icons/stages/ (ein Bild pro Abzeichen, 512 px).
#
#   python tools/textures/build_stage_badges.py      (braucht Pillow)
#   danach Godot einmal mit «--headless --import» starten
#
# Form = Stufe (Wolf rund, Pfadi Rechteck, Pio Sechseck, Rover Raute), Farbe = Beziehung, Motiv = Bilder, die es im
# Spiel schon gibt. Es sind eigene Zeichnungen: Die Abzeichen der PBS dienten nur als Vorbild für Farbe und Form.
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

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
STEP_COLORS = {"wolf": ((74, 150, 178), (30, 84, 110)), "pfadi": ((190, 140, 84), (108, 70, 36)),
               "pio": ((190, 62, 50), (112, 30, 30)), "rover": ((60, 122, 84), (26, 66, 46))}
STEP_MOTIFS = {"wolf": "badges/pfote", "pfadi": "badges/wegweiser", "pio": "badges/bruecke", "rover": "badges/berge"}
WOLF_MOTIFS = {
    "turnen": "badges/wanderschuh", "schwimmen": "badges/ente", "velo": "badges/velo", "spielen": "badges/pfeife",
    "schnee": "badges/schneeflocke", "basteln": "items/hammer", "malen": "badges/malkasten", "theater": "ui/emote_dance",
    "fotografie": "items/kamera", "musik": "items/gitarre", "garten": "badges/blatt", "sammeln": "items/pilze",
    "feuer": "badges/lagerfeuer", "entdecken": "badges/feldstecher", "tierfreund": "badges/fuchs", "umweltschutz": "badges/biene",
    "kochen": "badges/kochtopf", "lagerleben": "badges/zelt", "unterhaltung": "ui/emote_clap", "samariter": "badges/sanitaetstasche",
    "reporter": "badges/notizbuch", "uebermittler": "items/taschenlampe", "troubadour": "badges/laterne", "sackmesser": "items/taschenmesser",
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
            build("%s_etappe_%d" % (stage, number), stage, STEP_COLORS[stage], STEP_MOTIFS[stage], number)
            count += 1
    for stage, rows in content.SPEZ.items():
        motifs = WOLF_MOTIFS if stage == "wolf" else THEME_MOTIFS
        for key, _name, relation, _description, _tasks in rows:
            build("%s_%s" % (stage, key), stage, COLORS[relation], motifs[key])
            count += 1
    print("%d Bilder" % count)


if __name__ == "__main__":
    main()
