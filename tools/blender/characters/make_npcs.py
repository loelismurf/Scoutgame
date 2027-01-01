# Leute im Tannental. Körper und Gesicht: tools/blender/humans/people.py. Haare, Kleider und Schuhe sind Fotovorlagen von MakeHuman
# (tools/blender/humans/wear/), die sich jedem Körper anpassen und hier gefärbt werden. Halstuch, Hüte, Brille, Fernglas und
# Rucksack kommen aus dem Baukasten der Spielfigur (lib/player_clothes.py).
#
# Ausführen: python tools/blender/build_models.py npcs --import      Einzelne: Umgebungsvariable PEOPLE=npc_luca,npc_ayla
# Ansehen:   <godot> --path . res://tests/art/people_studio.tscn -- --out=<Ordner> --only=npc_luca

import os
import sys
from dataclasses import dataclass, field
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "humans"))
import bpy  # noqa: E402
import figure as fg  # noqa: E402
import human as hm  # noqa: E402
import human_strands as hs  # noqa: E402
import model_export as mx  # noqa: E402
import numpy as np  # noqa: E402
import people  # noqa: E402
import person_gear as gear  # noqa: E402
import player_clothes as clothes  # noqa: E402
import player_glasses as glasses  # noqa: E402
from house_shapes import paint  # noqa: E402
from player_kit import CLOTHES, WHITE_CELL, Piece, PlayerKit  # noqa: E402

Color = tuple[float, float, float]
DYE_GAIN: float = 6.0                            # wie in player_clothes.gdshader
MOST: dict[str, int] = {"hats": 5000, "scarf": 4000, "gear": 1000, "small": 700}      # höchstens so viele Dreiecke je Teil
GAPS: dict[str, float] = {"hats": 0.009, "gear": 0.015, "scarf": 0.016, "small": 0.003}

FAIR, ROSY, TAN, BROWN, DARK = paint(0.765, 0.595, 0.495), paint(0.765, 0.575, 0.465), paint(0.75, 0.55, 0.43), paint(0.62, 0.42, 0.29), paint(0.38, 0.265, 0.20)
BLACK_HAIR, DARK_HAIR, BROWN_HAIR, RED_HAIR = paint(0.13, 0.11, 0.10), paint(0.27, 0.19, 0.14), paint(0.36, 0.27, 0.20), paint(0.44, 0.27, 0.18)
BLOND, GREY, SILVER, WHITE_HAIR = paint(0.72, 0.58, 0.38), paint(0.46, 0.44, 0.42), paint(0.62, 0.61, 0.59), paint(0.80, 0.79, 0.76)
JEANS, OLIVE, KHAKI, EARTH, COAL = paint(0.27, 0.35, 0.47), paint(0.33, 0.33, 0.23), paint(0.50, 0.44, 0.33), paint(0.34, 0.27, 0.20), paint(0.20, 0.21, 0.23)
BROWN_EYES, BLUE_EYES, GREEN_EYES, HAZEL_EYES = (0.16, 0.072, 0.028), (0.17, 0.235, 0.31), (0.165, 0.20, 0.12), (0.22, 0.15, 0.055)
CREAM, WHITE, LEATHER, BLACK = paint(0.80, 0.76, 0.68), paint(0.86, 0.86, 0.84), paint(0.31, 0.22, 0.16), paint(0.10, 0.10, 0.11)
SCARF, WOLF_SCARF = paint(0.80, 0.42, 0.10), paint(0.88, 0.68, 0.16)      # Abteilung Falkennest, Wölfli


def worn(color: Color) -> Color:
    """Getragener, gewaschener Stoff: etwas grauer als die reine Farbe."""
    grey = 0.3 * color[0] + 0.59 * color[1] + 0.11 * color[2]
    return tuple(c * 0.72 + grey * 0.28 for c in color)


def top(piece: str, main: Color, second: Color = CREAM, knit: bool = False) -> tuple[str, dict[int, Color], str]:
    """Oberteil aus einer Vorlage. second: Hemd unter der Jacke, Krawattenhemd oder Shirt unter der Latzhose."""
    parts = {"longsleeve": {0: main}, "shirt": {0: main}, "tee": {1: main}, "tee_f": {0: main}, "blouse": {0: main}, "suit": {0: main, 2: second},
             "jacket": {0: main, 2: second, 3: second}, "dungarees": {0: main, 1: second, 2: BLACK, 3: BLACK, 4: BLACK, 5: BLACK}}[piece]
    return piece, parts, "human_wear_knit" if knit else f"human_wear_{piece}"


def jeans(color: Color = JEANS) -> tuple[str, dict[int, Color], str]:
    return "shirt", {1: color}, "human_wear_shirt"


def slacks(color: Color) -> tuple[str, dict[int, Color], str]:
    """Stoffhose."""
    return "suit", {1: color}, "human_wear_suit"


def skirt(color: Color) -> tuple[str, dict[int, Color], str]:
    return "blouse", {1: color}, "human_wear_blouse"


def shoes(kind: str = "hiking", color: Color = LEATHER) -> tuple[str, dict[int, Color], str]:
    """hiking = Wanderschuhe, leather oder black = Halbschuhe."""
    return f"shoes_{kind}", {-1: color}, f"human_wear_shoes_{kind}"


@dataclass
class Outfit:
    height: float
    skin: Color
    hair: str                                    # Frisur: short, messy, curly_short, side, bob, bob_light, long, ponytail, braid, afro
    hair_color: Color
    wears: list[tuple[str, dict[int, Color], str]]
    scarf: Color | None = None
    beard: str = ""                              # "stubble" (Stoppeln), "moustache" (Schnauz) oder "full" (Vollbart)
    beard_long: float = 0.012                    # Länge der Barthaare am Kinn in Metern
    apron: Color | None = None
    hat: str = ""                                # "fedora", "baker_cap" oder ein Hut aus dem Baukasten (cap, sonnenhut …)
    hat_color: Color | None = None
    elder: bool = False
    eyes: Color = BROWN_EYES
    extras: list[str] = field(default_factory=list)      # brille, fernglas, rucksack_mittel, rucksack_gross


OUTFITS: dict[str, Outfit] = {
    "npc_luca": Outfit(1.76, ROSY, "messy", BROWN_HAIR, [top("jacket", paint(0.20, 0.36, 0.40), CREAM), jeans(OLIVE), shoes()], SCARF, eyes=GREEN_EYES),
    "npc_ayla": Outfit(1.67, TAN, "ponytail", DARK_HAIR, [top("longsleeve", paint(0.55, 0.20, 0.17)), jeans(), shoes()], SCARF),
    "npc_eule": Outfit(1.62, FAIR, "braid", SILVER, [top("longsleeve", paint(0.38, 0.20, 0.27), knit=True), slacks(paint(0.36, 0.34, 0.31)), shoes()],
                       paint(0.58, 0.13, 0.11), elder=True, extras=["brille"], eyes=BLUE_EYES),
    "npc_vreni": Outfit(1.58, FAIR, "bob_light", WHITE_HAIR, [top("blouse", paint(0.42, 0.45, 0.32)), skirt(paint(0.25, 0.28, 0.35)), shoes("leather")],
                        elder=True, extras=["brille"], eyes=BLUE_EYES),
    "npc_imhof": Outfit(1.64, ROSY, "bob", GREY, [top("shirt", paint(0.50, 0.19, 0.22)), jeans(COAL), shoes("leather")], apron=paint(0.40, 0.45, 0.33), eyes=HAZEL_EYES),
    "npc_gisler": Outfit(1.76, ROSY, "short", DARK_HAIR, [top("tee", WHITE), slacks(COAL), shoes("black", BLACK)], beard="full", apron=WHITE, hat="baker_cap"),
    "npc_rueegg": Outfit(1.82, TAN, "short", GREY, [top("jacket", paint(0.29, 0.33, 0.21), paint(0.66, 0.58, 0.44)), slacks(EARTH), shoes()],
                         beard="full", beard_long=0.010, hat="fedora", hat_color=paint(0.25, 0.29, 0.19), extras=["fernglas"], eyes=BLUE_EYES),
    "npc_gubler": Outfit(1.78, FAIR, "messy", WHITE_HAIR, [top("longsleeve", paint(0.20, 0.31, 0.37), knit=True), slacks(KHAKI), shoes("leather")],
                         elder=True, extras=["brille"], eyes=BLUE_EYES),
    "npc_zbinden_father": Outfit(1.81, TAN, "messy", DARK_HAIR, [top("dungarees", paint(0.24, 0.32, 0.44), paint(0.58, 0.27, 0.20)), shoes()],
                                 beard="full", beard_long=0.008),
    "npc_zbinden_mother": Outfit(1.69, ROSY, "ponytail", RED_HAIR, [top("shirt", paint(0.27, 0.42, 0.46)), jeans(), shoes()], eyes=GREEN_EYES),
    "npc_zbinden_kid": Outfit(1.33, ROSY, "messy", BROWN_HAIR, [top("longsleeve", paint(0.72, 0.45, 0.16)), jeans(), shoes()], eyes=HAZEL_EYES),
    "npc_mia": Outfit(1.29, FAIR, "ponytail", RED_HAIR, [top("longsleeve", paint(0.24, 0.45, 0.58)), jeans(), shoes()], WOLF_SCARF, eyes=BLUE_EYES),
    "npc_jonas": Outfit(1.37, TAN, "short", BLACK_HAIR, [top("longsleeve", paint(0.58, 0.24, 0.22)), jeans(OLIVE), shoes()], WOLF_SCARF),
    "npc_noa": Outfit(1.25, FAIR, "long", BLOND, [top("longsleeve", paint(0.30, 0.47, 0.30)), jeans(), shoes()], WOLF_SCARF, eyes=BLUE_EYES),
    "npc_station_master": Outfit(1.79, FAIR, "short", SILVER, [top("suit", paint(0.17, 0.21, 0.31), WHITE), slacks(paint(0.17, 0.20, 0.28)), shoes("black", BLACK)],
                                 beard="moustache", hat="cap", hat_color=paint(0.14, 0.18, 0.28), eyes=HAZEL_EYES),
    "npc_innkeeper": Outfit(1.76, ROSY, "short", DARK_HAIR, [top("shirt", paint(0.72, 0.66, 0.54)), slacks(COAL), shoes("black", BLACK)],
                            beard="moustache", apron=paint(0.20, 0.31, 0.24), eyes=HAZEL_EYES),
    "npc_boat_renter": Outfit(1.77, TAN, "short", WHITE_HAIR, [top("jacket", paint(0.58, 0.40, 0.17), paint(0.42, 0.52, 0.63)), jeans(), shoes()],
                              beard="full", beard_long=0.016, hat="cap", hat_color=paint(0.13, 0.18, 0.28), eyes=BLUE_EYES),
    "npc_hiker": Outfit(1.70, DARK, "afro", BLACK_HAIR, [top("tee_f", paint(0.24, 0.46, 0.53)), slacks(KHAKI), shoes()], extras=["rucksack_gross"]),
    "npc_rover": Outfit(1.78, TAN, "curly_short", BLACK_HAIR, [top("jacket", paint(0.52, 0.32, 0.15), CREAM), jeans(OLIVE), shoes()],
                        paint(0.55, 0.13, 0.14), beard="stubble", beard_long=0.002, extras=["rucksack_mittel"]),
    "npc_villager": Outfit(1.75, BROWN, "curly_short", DARK_HAIR, [top("shirt", paint(0.44, 0.48, 0.54)), jeans(), shoes("leather")],
                           beard="stubble", beard_long=0.003),
}
SHORT_SLEEVES = ("tee", "tee_f", "dungarees")


class Wardrobe:
    """Stücke aus dem Baukasten der Spielfigur, einmal vorbereitet."""

    def __init__(self) -> None:
        self.kit = kit = PlayerKit()
        self.pattern = hm.Pattern(kit)
        self.pieces: dict[str, tuple[str, Piece]] = {}
        groups = {"hats": clothes.hats(kit), "gear": clothes.backpacks(kit), "scarf": clothes.neckerchief(kit, CLOTHES), "small": clothes.accessories(kit)}
        for group, pieces in groups.items():
            for piece in pieces:
                self.pieces[piece.name] = (group, piece)
        cap = Piece(kit, "baker_cap", CLOTHES, 50.0).zone(kit.head_zone())
        for part, _weights in gear.baker_cap(36, 47)(kit):
            cap.absorb(part)
        self.pieces["baker_cap"] = ("hats", cap)
        image = bpy.data.images.load(str(mx.REPO_ROOT / "assets/textures/models/player_clothes.png"))
        flat = np.empty(image.size[0] * image.size[1] * 4, dtype=np.float32)
        image.pixels.foreach_get(flat)
        srgb = flat.reshape(image.size[1], image.size[0], 4)[::4, ::4, :3]
        self.light = np.where(srgb <= 0.04045, srgb / 12.92, ((srgb + 0.055) / 1.055) ** 2.4) @ np.array([0.299, 0.587, 0.114])

    def dye(self, obj: bpy.types.Object, color: Color) -> None:
        """Färbt ein Stück so, dass seine Farbe im Mittel stimmt. Falten und Nähte bleiben."""
        mesh = obj.data
        uvs = np.array([tuple(d.uv) for d in mesh.uv_layers.active.data])
        layer = mesh.color_attributes["Color"].data
        tones = np.array([tuple(d.color) for d in layer])
        used = np.linalg.norm(uvs - np.array(WHITE_CELL), axis=1) >= 0.004
        high, wide = self.light.shape
        light = self.light[np.clip((uvs[:, 1] * high).astype(int), 0, high - 1), np.clip((uvs[:, 0] * wide).astype(int), 0, wide - 1)]
        if used.any():
            tones[used, :3] *= np.array(color) / max(float(light[used].mean()), 0.01) / DYE_GAIN
            tones[used, 3] = 0.0
        layer.foreach_set("color", np.clip(tones, 0, 1).astype(np.float32).ravel())


def as_cloth(obj: bpy.types.Object, color: Color) -> None:
    """Halstuch: echter Stoff in einer Farbe, die Fäden laufen in Metern."""
    mesh = obj.data
    mesh.materials.clear()
    mesh.materials.append(hm.ms.named_material("human_cloth"))
    spots = hm.coordinates(mesh.vertices)[[loop.vertex_index for loop in mesh.loops]]
    mesh.uv_layers.active.data.foreach_set("uv", (spots[:, [0, 2]] * 5).astype(np.float32).ravel())
    layer = mesh.color_attributes["Color"].data
    color = worn(color)
    light = np.array([entry.color[0] for entry in layer])[:, None]
    tones = np.concatenate([light * np.array(color), np.ones((len(light), 1))], axis=1)
    layer.foreach_set("color", tones.astype(np.float32).ravel())


def make(name: str, outfit: Outfit, wardrobe: Wardrobe) -> None:
    mx.new_scene()
    workbench = fg.make_rig(wardrobe.kit.bones())
    body = hm.Body(name, outfit.height)
    fit = hm.Fitting(wardrobe.pattern, body)
    spec = people.PEOPLE[name]
    wears = [(hm.Wear(piece), colors, material) for piece, colors, material in outfit.wears]
    hidden = set().union(*(wear.hides for wear, _, _ in wears))
    pieces = [hm.HEAD, hm.HANDS] + [hm.ARMS] * any(w.name in SHORT_SLEEVES for w, _, _ in wears) + [hm.LEGS] * any(w.name == "blouse" for w, _, _ in wears)
    objects = [body.skin("Body", pieces, f"{hm.SKIN}_{spec.skin}", (*outfit.skin, 1.0), hidden=hidden)]
    objects += body.face_parts(spec.brows, outfit.hair_color, eye_color=outfit.eyes)
    garments = [wear.build(body, material, {part: worn(color) for part, color in colors.items()}) for wear, colors, material in wears]
    if len({wear.name for wear, _, _ in wears[:2]}) == 2 and wears[1][0].name[:5] != "shoes":      # Oberteil aus anderer Vorlage: über den Hosenbund
        hm.lay_over(garments[0], [garments[1]], 0.005, 0.03)
    if outfit.beard:
        objects.append(hm.beard(body, outfit.beard, outfit.hair_color, 0.0016, layers=2))      # Schatten zwischen den Haaren
        objects.append(hs.beard(body, outfit.beard, outfit.hair_color, outfit.beard_long))
    hair = hm.Wear("hair_" + outfit.hair).build(body, "human_hair_" + outfit.hair, {-1: outfit.hair_color})
    if outfit.hair in ("side", "bob", "bob_light"):
        hm.clear_eyes(hair, body)

    def from_kit(piece_name: str, color: Color | None = None) -> bpy.types.Object:
        group, piece = wardrobe.pieces[piece_name]
        obj = piece.build(workbench)
        if group == "scarf":
            as_cloth(obj, color)
        elif color is not None:
            wardrobe.dye(obj, color)
        hm.refit(obj, fit, None, GAPS[group], False, group == "scarf")
        hm.thin_out(obj, MOST[group])
        return obj

    if outfit.apron is not None:
        garments.append(hm.apron(body, garments, worn(outfit.apron), tuple(c * 0.8 for c in worn(outfit.apron))))
    if outfit.scarf is not None:
        scarf = from_kit("Neckerchief", outfit.scarf)
        hm.lay_over(scarf, garments, 0.007, spread=0.03)
        garments.append(scarf)
    if outfit.hair in ("braid", "ponytail", "long"):         # lange Haare liegen auf den Kleidern
        hm.lay_over(hair, garments, 0.006, 0.08, spread=0.02)
    hat = None
    if outfit.hat == "fedora":
        hat = hm.Wear("fedora").build(body, "human_cloth", {-1: outfit.hat_color})
    elif outfit.hat:
        hat = from_kit(outfit.hat, outfit.hat_color)
    if hat is not None:
        hm.under_hat(hair, hat)
        objects.append(hat)
    for extra in outfit.extras:
        if extra in glasses.GLASSES:
            objects += glasses.build(extra, body)
            continue
        obj = from_kit(extra)
        if extra == "fernglas":
            obj = hm.hang_binoculars(obj, body, garments)
        else:
            hm.lay_over(obj, garments, 0.004, spread=0.03)
        objects.append(obj)
    skin, soft = objects[0], [*garments]
    hs.shade([skin, *soft], others=[hair])
    objects += [*garments, hs.over_hair(hair, outfit.hair, body, outfit.hair_color, hat is not None), hair]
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
