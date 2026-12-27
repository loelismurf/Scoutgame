# Leute im Tannental. Körper und Gesicht: tools/blender/humans/people.py. Kleider und Frisuren kommen aus dem Baukasten der
# Spielfigur (lib/player_clothes.py, player_hair.py), werden auf jeden Körper übertragen (lib/human.py) und umgefärbt.
#
# Ausführen: python tools/blender/build_models.py npcs --import      Einzelne: Umgebungsvariable PEOPLE=npc_luca,npc_ayla

import os
import sys
from dataclasses import dataclass, field
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "humans"))
import bpy  # noqa: E402
import figure as fg  # noqa: E402
import human as hm  # noqa: E402
import model_export as mx  # noqa: E402
import numpy as np  # noqa: E402
import people  # noqa: E402
import person_gear as gear  # noqa: E402
import player_clothes as clothes  # noqa: E402
import player_hair as hair  # noqa: E402
import player_shape as ps  # noqa: E402
from house_shapes import paint  # noqa: E402
from player_kit import CLOTHES, HAIR, WHITE_CELL, Piece, PlayerKit  # noqa: E402

Color = tuple[float, float, float]
DYE_GAIN: float = 6.0                            # wie in player_clothes.gdshader
SCARF, WOLF_SCARF = paint(0.82, 0.42, 0.08), paint(0.92, 0.70, 0.12)      # Abteilung Falkennest, Wölfli
# Höchstens so viele Dreiecke je Teil: Im Dorf stehen viele Leute zugleich.
MOST: dict[str, int] = {"hair": 9000, "tops": 9500, "bottoms": 5000, "shoes": 3000, "hats": 5000, "scarf": 4000, "gear": 1000, "small": 700}
GAPS: dict[str, float] = {"tops": 0.007, "bottoms": 0.005, "shoes": 0.004, "hats": 0.009, "gear": 0.015, "scarf": 0.016, "small": 0.003,
                          "hair": 0.003}

FAIR, ROSY, TAN, BROWN, DARK = paint(0.93, 0.74, 0.61), paint(0.88, 0.66, 0.53), paint(0.80, 0.57, 0.42), paint(0.62, 0.41, 0.27), paint(0.40, 0.25, 0.16)
BLACK_HAIR, DARK_HAIR, BROWN_HAIR = paint(0.10, 0.08, 0.07), paint(0.24, 0.16, 0.11), paint(0.38, 0.25, 0.15)
BLOND, SILVER, WHITE_HAIR = paint(0.74, 0.58, 0.34), paint(0.55, 0.54, 0.52), paint(0.78, 0.77, 0.74)


@dataclass
class Outfit:
    height: float
    skin: Color
    hair: str
    hair_color: Color
    # Kleidungsstück (data/looks/garments) → Farbe. None = wie gemalt. Zwei Farben: Stück und Ärmel (Weste) oder Hemd (Schürze).
    wears: dict[str, Color | tuple[Color, Color] | None]
    scarf: Color | None = None
    beard: str = ""                              # "moustache" (Schnauz) oder "full" (Vollbart)
    beard_color: Color | None = None
    baker_cap: bool = False
    elder: bool = False
    extras: list[str] = field(default_factory=list)


BOOTS = {"wanderschuhe": None}
SNEAKERS = {"turnschuhe": None}
OUTFITS: dict[str, Outfit] = {
    "npc_luca": Outfit(1.76, ROSY, "wuschel", BROWN_HAIR, {"windjacke": paint(0.16, 0.36, 0.42), "wanderhose_lang": None, **BOOTS}, SCARF),
    "npc_ayla": Outfit(1.67, TAN, "pferdeschwanz", DARK_HAIR, {"faserpelz": paint(0.52, 0.13, 0.11), "jeans": None, **BOOTS}, SCARF),
    "npc_eule": Outfit(1.60, FAIR, "seitenzopf", SILVER, {"faserpelz": paint(0.36, 0.12, 0.18), "wanderhose_lang": paint(0.40, 0.35, 0.28),
                                                          "brille": None, **BOOTS}, paint(0.60, 0.10, 0.09), elder=True),
    "npc_vreni": Outfit(1.58, FAIR, "dutt", WHITE_HAIR, {"pulli_strick": paint(0.36, 0.40, 0.26), "wanderrock": paint(0.22, 0.25, 0.32),
                                                         "brille": None, **BOOTS}, elder=True),
    "npc_imhof": Outfit(1.63, ROSY, "bob", SILVER, {"baeckerschuerze": (paint(0.42, 0.48, 0.34), paint(0.48, 0.16, 0.20)), "jeans": paint(0.17, 0.18, 0.22),
                                                    **BOOTS}),
    "npc_gisler": Outfit(1.76, ROSY, "kurz", DARK_HAIR, {"baeckerschuerze": (paint(0.80, 0.78, 0.74), paint(0.84, 0.83, 0.80)),
                                                         "trainerhose": paint(0.30, 0.31, 0.34), **SNEAKERS}, beard="full", baker_cap=True),
    "npc_rueegg": Outfit(1.82, TAN, "kurz", SILVER, {"gilet": (paint(0.24, 0.28, 0.17), paint(0.66, 0.58, 0.44)), "wanderhose_lang": paint(0.24, 0.20, 0.15),
                                                     "pfadihut_breit": paint(0.22, 0.26, 0.16), "fernglas": None, **BOOTS}, beard="moustache"),
    "npc_gubler": Outfit(1.78, FAIR, "gescheitelt", WHITE_HAIR, {"pulli_strick": paint(0.15, 0.24, 0.30), "wanderhose_lang": paint(0.33, 0.25, 0.18),
                                                                 "brille": None, **BOOTS}, elder=True),
    "npc_zbinden_father": Outfit(1.81, TAN, "kurz", BROWN_HAIR, {"tshirt": paint(0.56, 0.24, 0.18), "latzhose": None, "gummistiefel": None}, beard="full"),
    "npc_zbinden_mother": Outfit(1.69, ROSY, "tiefer_zopf", BROWN_HAIR, {"pulli_strick": paint(0.22, 0.38, 0.42), "jeans": None, "gummistiefel": None}),
    "npc_zbinden_kid": Outfit(1.33, ROSY, "wuschel", BROWN_HAIR, {"pulli_strick": paint(0.70, 0.40, 0.12), "wanderhose_lang": None, **BOOTS}),
    "npc_mia": Outfit(1.29, FAIR, "pferdeschwanz", paint(0.46, 0.22, 0.10), {"tshirt": paint(0.16, 0.42, 0.56), "wanderhose_kurz": None, **SNEAKERS}, WOLF_SCARF),
    "npc_jonas": Outfit(1.37, TAN, "gescheitelt", BLACK_HAIR, {"faserpelz": paint(0.18, 0.40, 0.58), "wanderhose_lang": None, **SNEAKERS}, WOLF_SCARF),
    "npc_noa": Outfit(1.25, FAIR, "zwei_zoepfe", BLOND, {"regenjacke": None, "jeans": None, "gummistiefel": paint(0.62, 0.16, 0.13)}, WOLF_SCARF),
    "npc_station_master": Outfit(1.79, FAIR, "kurz", SILVER, {"pfadihemd_lang": paint(0.17, 0.23, 0.38), "wanderhose_lang": paint(0.17, 0.19, 0.26),
                                                              "cap": paint(0.17, 0.22, 0.36), **BOOTS}, beard="moustache"),
    "npc_innkeeper": Outfit(1.76, ROSY, "gescheitelt", DARK_HAIR, {"baeckerschuerze": (paint(0.20, 0.32, 0.23), paint(0.70, 0.62, 0.50)),
                                                                   "wanderhose_lang": paint(0.22, 0.22, 0.24), **BOOTS}, beard="moustache"),
    "npc_boat_renter": Outfit(1.77, TAN, "kurz", WHITE_HAIR, {"gilet": (paint(0.52, 0.33, 0.14), paint(0.42, 0.54, 0.66)), "jeans": None,
                                                              "cap": paint(0.12, 0.17, 0.27), "gummistiefel": None}, beard="full"),
    "npc_hiker": Outfit(1.70, DARK, "locken", BLACK_HAIR, {"regenjacke": paint(0.20, 0.42, 0.50), "wanderhose_kurz": None, "sonnenhut": None,
                                                           "rucksack_gross": None, **BOOTS}),
    "npc_rover": Outfit(1.78, TAN, "wuschel", BLACK_HAIR, {"windjacke": paint(0.58, 0.32, 0.10), "wanderhose_lang": None, "rucksack_mittel": None, **BOOTS},
                        paint(0.55, 0.10, 0.12)),
    "npc_villager": Outfit(1.75, BROWN, "locken", DARK_HAIR, {"pfadihemd_lang": paint(0.44, 0.48, 0.52), "jeans": None, **BOOTS}),
}
HANGING = ("wanderrock", "baeckerschuerze")
HATS = ("cap", "sonnenhut", "regenhut", "pfadihut_breit", "wollmuetze")
# Unter diesen Kleidern sieht man keine Haut (wie GarmentData.hides)
SHORT_SLEEVES = ("tshirt", "gilet", "baeckerschuerze")
BARE_LEGS = ("wanderhose_kurz", "wanderrock")


class Wardrobe:
    """Alle Stücke des Baukastens, einmal vorbereitet."""

    def __init__(self) -> None:
        self.kit = kit = PlayerKit()
        self.pattern = hm.Pattern(kit)
        self.pieces: dict[str, tuple[str, Piece]] = {}
        groups = {"tops": clothes.tops(kit), "shoes": clothes.shoes(kit), "hats": clothes.hats(kit), "gear": clothes.backpacks(kit),
                  "scarf": clothes.neckerchief(kit, CLOTHES), "small": clothes.accessories(kit), "bottoms": clothes.bottoms(kit), "hair": hair.hair(kit)}
        for group, pieces in groups.items():
            for piece in pieces:
                self.pieces[piece.name] = (group, piece)
        self.pieces["beard_moustache"], self.pieces["beard_full"] = ("small", self.beard(False)), ("small", self.beard(True))
        cap = Piece(kit, "baker_cap", CLOTHES, 50.0).zone(kit.head_zone())
        for part, _weights in gear.baker_cap(36, 47)(kit):
            cap.absorb(part)
        self.pieces["baker_cap"] = ("hats", cap)
        image = bpy.data.images.load(str(mx.REPO_ROOT / "assets/textures/models/player_clothes.png"))
        flat = np.empty(image.size[0] * image.size[1] * 4, dtype=np.float32)
        image.pixels.foreach_get(flat)
        srgb = flat.reshape(image.size[1], image.size[0], 4)[::4, ::4, :3]
        self.light = np.where(srgb <= 0.04045, srgb / 12.92, ((srgb + 0.055) / 1.055) ** 2.4) @ np.array([0.299, 0.587, 0.114])

    def beard(self, is_full: bool) -> Piece:
        """Schnauz oder Vollbart aus kurzen Strähnen auf der Haut."""
        piece = Piece(self.kit, "beard", HAIR, 75.0).zone(self.kit.head_zone())
        strands = hair.Strands(piece, 5)

        def lock(angle: float, y: float, end_angle: float, end_y: float, width: float, thick: float, lift: float) -> None:
            way = lambda row: 1 + (row - ps.EQUATOR_Y) / 50.0        # noqa: E731  Zeile → Weg in player_shape.scalp
            strands.lock([ps.scalp(angle, way(y), 0.3), ps.scalp((angle + end_angle) / 2, way((y + end_y) / 2), lift),
                          ps.scalp(end_angle, way(end_y), lift * 0.6)], width, thick, 0.08, strands.rng.uniform(0.85, 1.1))

        for side in (-1, 1):
            for row in range(2):                              # Schnauz: von der Nase nach aussen unten, zu den Spitzen dünner
                for n in range(17):
                    a, end = 90 + side * (0.2 + n * 1.15), 1 - n / 24
                    lock(a, 102.0 + 2.6 * row + 0.16 * n, a + side * 5.5, 107.6 + 1.4 * row + 0.38 * n, 5.0 * end, 2.4, 1.2 + 2.6 * end)
        if is_full:
            for row, y in enumerate(np.linspace(98, 133, 9)):
                for angle in np.arange(10 + row % 2 * 3, 171, 6.0):
                    middle = abs(angle - 90)
                    if middle < 36 and y < 117 or y < 104 and middle < 62:
                        continue                              # Wangen und Mund bleiben frei
                    lock(angle, y, angle + strands.rng.uniform(-3, 3), min(y + 11, 135.5), 7.0, 2.8, 3.6)
        return piece

    def dye(self, obj: bpy.types.Object, color: Color | tuple[Color, Color] | None) -> None:
        if color is None:
            return
        main, second = color if isinstance(color[0], tuple) else (color, None)
        mesh = obj.data
        uvs = np.array([tuple(d.uv) for d in mesh.uv_layers.active.data])
        layer = mesh.color_attributes["Color"].data
        tones = np.array([tuple(d.color) for d in layer])
        plain = np.linalg.norm(uvs - np.array(WHITE_CELL), axis=1) < 0.004
        high, wide = self.light.shape
        light = self.light[np.clip((uvs[:, 1] * high).astype(int), 0, high - 1), np.clip((uvs[:, 0] * wide).astype(int), 0, wide - 1)]
        chosen = np.tile(np.array(main), (len(uvs), 1))
        if second is not None:
            arms = np.array([r.endswith("Arm") for r in hm.Fitting.regions(hm.read_weights(obj))])[[loop.vertex_index for loop in mesh.loops]]
            chosen[arms] = second
            tones[plain, :3] *= second
        grey = chosen @ np.array([0.299, 0.587, 0.114])
        chosen = (chosen * 0.72 + grey[:, None] * 0.28)     # gewaschener Stoff, keine reinen Farben
        for part in np.unique(chosen, axis=0):                 # Jede Farbe im Mittel genau treffen
            used = (chosen == part).all(1) & ~plain
            if used.any():
                tones[used, :3] *= part / max(float(light[used].mean()), 0.01) / DYE_GAIN
                tones[used, 3] = 0.0
        layer.foreach_set("color", np.clip(tones, 0, 1).astype(np.float32).ravel())


def tint(obj: bpy.types.Object, color: Color) -> None:
    """Färbt ein Teil ein. Als Helligkeit zählt nur Rot: Bei Haaren stehen in Grün und Blau andere Werte (player_hair.py)."""
    layer = obj.data.color_attributes["Color"].data
    for entry in layer:
        light: float = entry.color[0]
        entry.color = (light * color[0], light * color[1], light * color[2], 1.0)


def make(name: str, outfit: Outfit, wardrobe: Wardrobe) -> None:
    mx.new_scene()
    workbench = fg.make_rig(wardrobe.kit.bones())
    body = hm.Body(name, outfit.height)
    fit = hm.Fitting(wardrobe.pattern, body)
    spec = people.PEOPLE[name]
    worn = list(outfit.wears)
    pieces = [hm.HEAD, hm.HANDS] + [hm.ARMS] * any(g in SHORT_SLEEVES for g in worn) + [hm.LEGS] * any(g in BARE_LEGS for g in worn)
    objects = [body.skin("Body", pieces, f"{hm.SKIN}_{spec.skin}", (*outfit.skin, 1.0))]
    objects += body.face_parts(spec.brows, outfit.hair_color)
    has_hat, has_boots = any(g in HATS for g in worn) or outfit.baker_cap, "gummistiefel" in worn

    def put_on(piece_name: str, color: Color | tuple[Color, Color] | None = None) -> None:
        group, piece = wardrobe.pieces[piece_name]
        shapes, start = None, "Basis"
        if group == "hair" and has_hat:
            shapes, start = {"under_hat": hair.under_hat}, "under_hat"
        elif group == "bottoms" and has_boots:
            shapes, start = {"in_boots": clothes.tuck_into_boots(wardrobe.kit)}, "in_boots"
        obj = piece.build(workbench, shapes)
        is_beard = piece_name.startswith("beard")
        if group == "hair" or is_beard:
            tint(obj, outfit.beard_color or outfit.hair_color if is_beard else outfit.hair_color)
            obj.data.materials[0] = hm.ms.named_material("human_hair")
        elif group == "scarf":
            obj.data.uv_layers.active.data.foreach_set("uv", np.tile(WHITE_CELL, len(obj.data.loops)).astype(np.float32))
            tint(obj, color)
        else:
            wardrobe.dye(obj, color)
        fit.is_hair = group == "hair"
        kind = "trousers" if group == "bottoms" and piece_name not in HANGING else ""
        hm.refit(obj, fit, None, GAPS[group], piece_name in HANGING,
                 group in ("tops", "bottoms", "shoes", "scarf") and piece_name not in HANGING, kind, start)
        hm.thin_out(obj, 4000 if is_beard else MOST[group])
        objects.append(obj)

    put_on("Hair_" + outfit.hair)
    for garment, color in outfit.wears.items():
        put_on(garment, color)
    if outfit.scarf is not None:
        put_on("Neckerchief", outfit.scarf)
    if outfit.beard:
        put_on("beard_" + outfit.beard)
    if outfit.baker_cap:
        put_on("baker_cap")
    bpy.data.objects.remove(workbench)
    rig = fg.make_rig(body.bones())
    for obj in objects:
        obj.modifiers.clear()
    # Ein Netz, aber die Haut behält ihr eigenes Licht (eigene Normalen).
    hm.attach(fg.join("Body", objects), rig)
    hm.add_moves(rig, outfit.elder)
    mx.export_model(name, "characters")


def main() -> None:
    wanted = os.environ.get("PEOPLE", "")
    mx.new_scene()
    wardrobe = Wardrobe()
    for name, outfit in OUTFITS.items():
        if not wanted or name in wanted.split(","):
            make(name, outfit, wardrobe)


main()
