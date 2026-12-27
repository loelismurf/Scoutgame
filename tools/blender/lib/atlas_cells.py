# Wo liegt welche Pflanze in den Laub-Atlanten? Einzige Stelle für diese Einteilung – die Textur-Skripte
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

## gathering_atlas.png (Material «gathering», 4 × 2 Felder): Sammelstellen, voll und abgesammelt.
GATHERING_GRID: tuple[int, int] = (4, 2)
GATHERING: dict[str, tuple[int, int, int]] = {
    "berries_full_a": (0, 0, 1), "berries_full_b": (1, 0, 1), "berries_empty_a": (2, 0, 1), "berries_empty_b": (3, 0, 1),
    "nettles_full": (0, 1, 1), "nettles_cut": (1, 1, 1), "herbs_full": (2, 1, 1), "herbs_cut": (3, 1, 1),
}

## decor_atlas.png (Material «decor», 1 Feld): Blumen und Schmuck an Gebäuden. Für mehr Felder das Raster vergrössern
## und die Modelle, die es benutzen, neu bauen.
DECOR_GRID: tuple[int, int] = (1, 1)
DECOR: dict[str, tuple[int, int, int]] = {"geraniums": (0, 0, 1)}

## scan_fir_atlas.png und scan_leaf_atlas.png (Profil Ultra, tools/blender/scans/bake_twigs.py): echte Zweige, je 2 × 2 Felder.
SCAN_GRID: tuple[int, int] = (2, 2)
SCAN_FIR: dict[str, tuple[int, int, int]] = {"fir_top_a": (0, 0, 1), "fir_top_b": (1, 0, 1), "fir_side_a": (0, 1, 1), "fir_side_b": (1, 1, 1)}
SCAN_LEAF: dict[str, tuple[int, int, int]] = {"leaf_a": (0, 0, 1), "leaf_b": (1, 0, 1), "oval_a": (0, 1, 1), "oval_b": (1, 1, 1)}

## plant_parts_atlas.png (Material «plant_parts», 8 × 4 Felder, doppelt so hoch wie breit): einzelne Blätter, Blüten, Stängel und
## Früchte (tools/textures/build_plant_parts.py). Daraus wachsen die Pflanzen in lib/plant_growth.py.
PLANT_PARTS_GRID: tuple[int, int] = (8, 4)
PLANT_PARTS: dict[str, tuple[int, int, int]] = {name: (k % 8, k // 8, 1) for k, name in enumerate((
    "bramble", "nettle", "shrub", "balsam", "alpenrose", "gentian_leaf", "basal", "yarrow",
    "reed", "geranium_leaf", "lily_pad", "stem_green", "stem_brown", "stem_red", "cattail", "blade",
    "daisy", "buttercup", "harebell", "gentian", "alpenrose_flower", "geranium", "balsam_flower", "bramble_flower",
    "umbel", "lily_petal", "berry", "blackberry", "panicle_reed", "panicle_grass", "thyme", "clover"))}

## Wandbilder im Heim (tools/textures/build_wall_pictures.py): Motive, 3 pro Reihe, Rand je Feld in Bildpunkten von 680 × 488
WALL_PICTURES: tuple[str, ...] = ("berge", "see", "wald", "zelt", "sonne", "gruppe", "karte", "blume", "fuchs", "eule")
WALL_PICTURES_GRID: tuple[int, int] = (3, 4)
WALL_PICTURES_PAD: int = 4

## Eingefärbte Materialien ohne eigenen Atlas: Material → Atlas, dessen Bild sie benutzen.
SHARED_ATLAS: dict[str, str] = {"scan_larch": "scan_fir", "scan_beech": "scan_leaf", "scan_maple": "scan_leaf", "scan_birch": "scan_leaf"}

## Materialname → (Raster, Felder). Der Atlas heisst immer <Materialname>_atlas.png.
SHEETS: dict[str, tuple[tuple[int, int], dict[str, tuple[int, int, int]]]] = {
    "plants": (PLANTS_GRID, PLANTS),
    "gathering": (GATHERING_GRID, GATHERING),
    "decor": (DECOR_GRID, DECOR),
    "plant_parts": (PLANT_PARTS_GRID, PLANT_PARTS),
    "scan_fir": (SCAN_GRID, SCAN_FIR),
    "scan_leaf": (SCAN_GRID, SCAN_LEAF),
}


def cell(name: str) -> tuple[str, tuple[float, float, float, float]]:
    """Material und UV-Rechteck (u0, v0, u1, v1) eines Feldes."""
    if name in FOLIAGE:
        return "foliage", FOLIAGE[name]
    for material, ((columns, rows), cells) in SHEETS.items():
        if name in cells:
            column, row, span = cells[name]
            return material, (column / columns, 1.0 - (row + span) / rows, (column + span) / columns, 1.0 - row / rows)
    raise ValueError(f"Atlas-Feld «{name}» gibt es nicht in atlas_cells.py")
