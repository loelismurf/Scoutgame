# Zeichnet die Kartenmarkierungen und die Symbole der Abteilungslogos als Vektorgrafik (SVG).
#
#   python tools/icons/build_vector_icons.py      (nur Standard-Python)
#   danach Godot einmal mit «--headless --import» starten
#
# Ergebnis: assets/icons/map/<name>.svg und assets/icons/logo/<name>.svg
# Vektorgrafik besteht aus Formen statt Bildpunkten: Für noch grössere Bildschirme genügt es, PIXELS zu erhöhen.
# Jede Form steht in einem Feld von 128 × 128; y zeigt nach unten.
from pathlib import Path

ICONS = Path(__file__).resolve().parents[2] / "assets" / "icons"
PIXELS = 512            # so gross rechnet Godot die Bilder beim Import
CREAM = "#fbeccb"

# Name → (Grundform, helle Farbe, dunkle Farbe, Randfarbe)
MARKERS = {
    "ziel": ('<path d="M64 7C40 7 21 26 21 50c0 28 26 44 43 71 17-27 43-43 43-71C107 26 88 7 64 7z"/>', "#d9573a", "#a93421", "#6e1f16"),
    "fundort": ('<path d="M64 8L112 60 64 120 16 60z" stroke-linejoin="round"/>', "#eab03a", "#c07f16", "#7d4d0b"),
    "wald": ('<path d="M64 12L120 108Q121 114 114 114H14Q7 114 8 108z" stroke-linejoin="round"/>', "#7f9f58", "#4f7038", "#33491f"),
    "wasser": ('<circle cx="64" cy="64" r="55"/>', "#5589bd", "#315f93", "#1e3d63"),
    "lager": ('<rect x="9" y="9" width="110" height="110" rx="20"/>', "#2c7a78", "#175352", "#0c3535"),
    "berg": ('<path d="M64 7L114 35V93L64 121 14 93V35z" stroke-linejoin="round"/>', "#87598f", "#5d3768", "#3b2044"),
    "feuer": ('<path d="M13 13Q13 9 17 9H111Q115 9 115 13V118L64 97 13 118z" stroke-linejoin="round"/>', "#e26f3c", "#b5441f", "#742810"),
    "aussicht": ('<path d="M64 5Q70 44 78 50 84 58 123 64 84 70 78 78 70 84 64 123 58 84 50 78 44 70 5 64 44 58 50 50 58 44 64 5z" '
                 'stroke-linejoin="round"/>', "#fdf3d8", "#e2cfa0", "#5a4a2c"),
}
FLAME = "M66 24c4 15 23 24 23 45 0 15-11 25-25 25S39 84 39 69c0-9 5-15 8-22 3 4 4 7 5 11 9-8 15-20 14-34z"
MOUNTAINS = "M18 92L52 42 68 66 82 50 110 92z"
PINE = "M64 26L84 55H75L92 78H80L97 100H69V110H59V100H31L48 78H36L53 55H44z"
# Zeichen auf der Markierung.
SIGNS = {
    "ziel": f'<circle cx="64" cy="50" r="17" fill="{CREAM}"/>',
    "fundort": f'<path d="M64 34Q67 56 88 61 67 66 64 88 61 66 40 61 61 56 64 34z" fill="{CREAM}"/>',
    "wald": f'<path d="{PINE}" fill="{CREAM}" transform="translate(12 22) scale(0.81)"/>',
    "wasser": "".join(f'<path d="M25 {y}q13-15 26 0t26 0 26 0" fill="none" stroke="{CREAM}" stroke-width="8" stroke-linecap="round"/>'
                      for y in (47, 66, 85)),
    "lager": f'<path d="M58 25L64 34 70 25 74 28 68 40 105 98H76L64 66 52 98H23L60 40 54 28z" fill="{CREAM}"/>',
    "berg": f'<path d="{MOUNTAINS}" fill="{CREAM}"/><path d="M52 42L62 57 56 63 51 57 45 64 41 58zM82 50L91 63 85 67 81 62 76 67 73 60z" fill="#ffffff"/>',
    "feuer": f'<path d="{FLAME}" fill="{CREAM}"/><path d="M65 60c2 8 10 12 10 20 0 7-5 11-11 11s-11-4-11-11c0-7 9-11 12-20z" fill="#f2b04a"/>',
    "aussicht": '<circle cx="64" cy="64" r="21" fill="#24594a"/><circle cx="64" cy="64" r="21" fill="none" stroke="#143a30" stroke-width="2.5"/>'
                f'<path d="M64 47L70 64 64 81 58 64z" fill="{CREAM}"/><path d="M64 47L70 64H58z" fill="#e0633f"/>',
}


def scales() -> str:
    """Tannzapfen: Schuppen in versetzten Reihen, jede eine abgerundete Raute."""
    rows = [(34, 2, 22), (48, 3, 24), (63, 4, 23), (78, 3, 25), (92, 2, 24), (104, 1, 24)]
    parts = ['<path d="M61 6h6v13h-6z"/>', '<path d="M64 15c10 0 17 5 21 12q-21 9-42 0c4-7 11-12 21-12z"/>']
    for y, count, step in rows:
        for index in range(count):
            x = 64 + (index - (count - 1) / 2) * step
            parts.append(f'<path d="M{x - 10:.1f} {y - 3}Q{x:.1f} {y - 8} {x + 10:.1f} {y - 3} {x + 9:.1f} {y + 5} {x:.1f} {y + 10} {x - 9:.1f} {y + 5} {x - 10:.1f} {y - 3}z"/>')
    return "".join(parts)


# Weisse Zeichen für die Logos; das Spiel färbt sie ein.
SYMBOLS = {
    "stern": '<path d="M64 6L78 47H122L87 73 100 115 64 90 28 115 41 73 6 47H50z" stroke="#fff" stroke-width="3" stroke-linejoin="round"/>',
    "tanne": '<path d="M64 5L90 41H78L101 71H88L112 102H72V122H56V102H16L40 71H27L50 41H38z" stroke="#fff" stroke-width="3" stroke-linejoin="round"/>',
    "berge": '<path d="M4 100L44 32 74 82 70 88 60 74 52 80 44 66 36 78 30 72 18 100zM68 100L95 56 124 100H111L103 84 97 91 91 82 80 100z"/>',
    "tannzapfen": scales(),
}


def svg(body: str) -> str:
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{PIXELS}" height="{PIXELS}" viewBox="0 0 128 128">{body}</svg>\n'


def marker(name: str) -> str:
    shape, light, dark, edge = MARKERS[name]
    fill = shape.replace("/>", ' fill="url(#face)" stroke="' + edge + '" stroke-width="5"/>')
    seam = shape.replace("/>", f' fill="none" stroke="{CREAM}" stroke-opacity="0.55" stroke-width="1.6" stroke-dasharray="5 3.5"'
                         ' transform="translate(64 64) scale(0.87) translate(-64 -64)"/>')
    face = (f'<defs><linearGradient id="face" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{light}"/>'
            f'<stop offset="1" stop-color="{dark}"/></linearGradient></defs>')
    return svg(face + fill + ("" if name in ("aussicht", "ziel") else seam) + SIGNS[name])


def write(path: Path, text: str) -> None:
    path.write_bytes(text.encode("utf-8"))
    settings = path.with_name(path.name + ".import")
    if not settings.exists():       # Den Rest ergänzt Godot.
        settings.write_bytes(('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
                            "compress/mode=0\nmipmaps/generate=true\nsvg/scale=1.0\n").encode("utf-8"))


for marker_name in MARKERS:
    write(ICONS / "map" / f"{marker_name}.svg", marker(marker_name))
for symbol_name, symbol in SYMBOLS.items():
    write(ICONS / "logo" / f"{symbol_name}.svg", svg(f'<g fill="#fff">{symbol}</g>'))
