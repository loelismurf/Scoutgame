# Wo liegt welche Pflanze in den beiden Laub-Atlanten? Einzige Stelle für diese Einteilung – die Textur-Skripte
# (tools/textures/) und die Modellskripte (tools/blender/) lesen sie hier. Braucht kein Blender.

## Kantenlänge eines Feldes in Pixeln.
CELL: int = 512

## foliage_atlas.png (Material «foliage», 2 × 2 grosse Felder): Name → (u0, v0, u1, v1), v zählt von unten (Blender).
FOLIAGE: dict[str, tuple[float, float, float, float]] = {
    "fir": (0.0, 0.5, 0.5, 1.0),
    "birch": (0.5, 0.5, 1.0, 1.0),
    "fern": (0.0, 0.0, 0.5, 0.5),
    "grass": (0.5, 0.0, 1.0, 0.5),
}

## plants_atlas.png (Material «plants», 8 × 4 Felder): Name → (Spalte, Zeile von oben, Breite in Feldern).
PLANTS_GRID: tuple[int, int] = (8, 4)
PLANTS: dict[str, tuple[int, int, int]] = {
    "beech": (0, 0, 2), "maple": (2, 0, 2), "larch": (4, 0, 2),
    "blackberry_a": (6, 0, 1), "blackberry_b": (7, 0, 1), "blackberry_cut": (6, 1, 1), "reeds_a": (7, 1, 1),
    "hazel_a": (0, 2, 1), "hazel_b": (1, 2, 1), "round_a": (2, 2, 1), "round_b": (3, 2, 1),
    "meadow_a": (4, 2, 1), "meadow_b": (5, 2, 1), "alpine_a": (6, 2, 1), "alpine_b": (7, 2, 1),
    "dry_a": (0, 3, 1), "dry_b": (1, 3, 1), "reeds_b": (2, 3, 1), "balsam_a": (3, 3, 1), "balsam_b": (4, 3, 1),
    "lily_top": (5, 3, 1), "lily_flower": (6, 3, 1), "mushroom": (7, 3, 1),
}


def cell(name: str) -> tuple[str, tuple[float, float, float, float]]:
    """Material und UV-Rechteck (u0, v0, u1, v1) eines Feldes."""
    if name in FOLIAGE:
        return "foliage", FOLIAGE[name]
    column, row, span = PLANTS[name]
    columns, rows = PLANTS_GRID
    return "plants", (column / columns, 1.0 - (row + span) / rows, (column + span) / columns, 1.0 - row / rows)
