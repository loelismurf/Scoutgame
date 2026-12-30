# Spielfigur mit Kleidung zum Auswählen: ein Skelett, ein Körper mit zehn Gesichtern, allen Frisuren und alle Kleidungsstücke in
# einem Modell. Welche Teile sichtbar sind, entscheidet im Spiel scripts/player/player_visual.gd nach den Daten in data/looks/.
#
# Körper und Gesichter: tools/blender/humans/people.py. Kleider entstehen im Baukasten (lib/player_kit.py) und
# werden dann auf den Körper übertragen (lib/human.py). Einige Frisuren sind Fotovorlagen (PHOTO_HAIR), die übrigen Strähnen (lib/player_hair.py) mit einzelnen Haaren darauf. Formen («Blend Shapes») in den Netzen:
#   sturdy         kräftige Statur
#   broad          breitere Schultern (im Minus: schmalere), nach der Geschlechtswahl
#   face_1 …       Gesicht (Kopf, Augen, Brauen)
#   under_hat      Haare liegen flach an, damit sie nicht durch den Hut stechen
#   in_boots       Hosenbeine verschwinden in den Gummistiefeln
#   lap_left …     Rock und Schürze liegen auf dem gebeugten Bein (knee_left …: und hängen über das Knie)
#
# Ausführen: python tools/blender/build_models.py player --import

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "humans"))
import figure as fg  # noqa: E402
import glb_pack  # noqa: E402
import human as hm  # noqa: E402
import human_strands as hs  # noqa: E402
import model_export as mx  # noqa: E402
import numpy as np  # noqa: E402
import people  # noqa: E402
import player_clothes as clothes  # noqa: E402
import player_hair as hair  # noqa: E402
from mathutils import Vector  # noqa: E402
from player_kit import CLOTHES, SCARF, WHITE_CELL, PlayerKit  # noqa: E402

HEIGHT: float = 1.70
SHIRT: str = "pfadihemd_lang"                    # darauf kleben Schulterklappen, Zeichen und Schnur
# Rock und Schürze folgen nicht einzelnen Beinen, liegen beim Sitzen aber darauf. Wert: Platz für die Hose darunter (Meter)
SKIRTS: tuple[str, ...] = tuple(clothes.SKIRTS)
HANGING: dict[str, float] = {**{name: 0.0 for name in SKIRTS}, "baeckerschuerze": 0.030}
# Abstand zur Haut in Metern, damit Schichten übereinander passen
GAPS: dict[str, float] = {"tops": 0.007, "bottoms": 0.005, "shoes": 0.004, "hats": 0.009, "gear": 0.013, "scarf": 0.015, "small": 0.003, "belt": 0.011,
                          "hair": 0.003}

SKIN_BELOW_HAIR: float = 0.0015                  # so tief liegt die Haut mindestens unter der Frisur (Meter)

# Frisur der Spielfigur → Fotovorlage in tools/blender/humans/wear/. Die übrigen kommen aus lib/player_hair.py.
PHOTO_HAIR: dict[str, str] = {"kurz": "short", "gescheitelt": "side", "wuschel": "messy", "bob": "bob", "afro": "afro", "krause": "curly_short",
                              "pferdeschwanz": "ponytail", "tiefer_zopf": "braid"}


def photo_hair(name: str, body: hm.Body, shirt: mx.bpy.types.Object) -> mx.bpy.types.Object:
    """Frisur aus einer Fotovorlage; gefärbt wird sie im Spiel (player_visual.gd)."""
    style = PHOTO_HAIR[name]
    obj = hm.Wear("hair_" + style).build(body, "human_hair_" + style, {-1: (1.0, 1.0, 1.0)})
    obj.name = obj.data.name = "Hair_" + name
    is_long = style in ("braid", "ponytail")
    if style in ("side", "bob"):
        hm.clear_eyes(obj, body)
    elif is_long:
        hm.lay_over(obj, [shirt], 0.010, 0.08, spread=0.02)
    # Strähnen über der Frisur; beide gehören zum selben Netz und werden gleich gefärbt
    obj = hm.fg.join(obj.name, [obj, hs.over_hair(obj, style, body, (1.0, 1.0, 1.0))])
    hm.flatten_shape(obj, body, "under_hat")
    return obj


def locks_with_strands(piece, obj: mx.bpy.types.Object, fitting: hm.Fitting, body: hm.Body, shirt: mx.bpy.types.Object) -> mx.bpy.types.Object:
    """Frisur aus player_hair.py: über jede Strähne kommen einzelne Haare, danach liegt alles auf den Kleidern auf."""
    kit, name, paths = piece.kit, obj.name, []
    head = np.zeros((1, len(hm.BONES)))
    head[0, hm.BONES.index("Head")] = 1
    for path, wide, thick, shade in piece.hair_paths:
        points = fitting.fit(np.array([tuple(kit.point(*p)) for p in path]), np.repeat(head, len(path), axis=0))
        paths.append((points, wide * kit.scale, thick * kit.scale, shade))
    strands = hs.along_locks(paths, name, body, name == "Hair_lange_locken")
    if strands is not None:
        obj = fg.join(name, [obj, strands])
    if hm.coordinates(obj.data.vertices)[:, 2].min() < body.joints["Neck_head"][2]:
        hm.lay_hair(obj, [shirt], 0.008, body.joints["Neck_head"][2] + 0.03)
    p = hm.coordinates(obj.data.vertices)                     # was auf den Schultern liegt, bleibt dort, wenn der Kopf sich dreht
    neck = body.joints["Neck_head"][2]
    chest = np.clip((neck + 0.03 - p[:, 2]) / 0.09, 0, 1) * 0.92
    weights = np.zeros((len(p), len(hm.BONES)))
    weights[:, hm.BONES.index("Head")], weights[:, hm.BONES.index("Chest")] = 1 - chest, chest
    hm.set_weights(obj, weights)
    hm.flatten_shape(obj, body, "under_hat")
    return obj


def room_under_hair(body: hm.Body) -> np.ndarray:
    """Wie weit darf die Haut je Punkt nach aussen, bis sie an die engste Frisur stösst? Wo keine liegt: unbegrenzt."""
    base = body.points["body"]
    out, room = hm.normals(base), np.full(len(base), np.inf)
    head = np.nonzero((hm.share("Head") > 0.5) & ~hm.TOPOLOGY["ears"])[0]
    for style in PHOTO_HAIR.values():
        obj = hm.Wear("hair_" + style).build(body, "human_hair_" + style, {-1: (1.0, 1.0, 1.0)})
        if style in ("side", "bob"):
            hm.clear_eyes(obj, body)
        tree = hm.tree_of([obj])
        for index in head:
            far = tree.ray_cast(Vector(base[index] - out[index] * 0.004), Vector(out[index]), 0.05)[3]
            if far is not None:
                room[index] = min(room[index], far - 0.004 - SKIN_BELOW_HAIR)
        mx.bpy.data.objects.remove(obj)
    faces = [[int(i) for i in face if i >= 0] for face in hm.TOPOLOGY["body_faces"]]
    for _ in range(2):                                        # auch die Nachbarn am Haaransatz, sonst sticht die Fläche dazwischen durch
        wider = room.copy()
        for face in faces:
            wider[face] = np.minimum(wider[face], room[face].min() + 0.0015)
        room = wider
    return room


def face_shapes(body: hm.Body) -> dict[str, dict[str, np.ndarray]]:
    """Verschobene Punkte je Gesicht: Nur das Gesicht ändert sich. Schädel, Ohren und Hals bleiben, damit Haare und Hüte passen."""
    base = body.points["body"]
    head = hm.share("Head") > 0.95
    eyes, crown = body.points["eyes"].mean(0), body.height
    result: dict[str, dict[str, np.ndarray]] = {key: {} for key in hm.PARTS}
    out, room = hm.normals(base), room_under_hair(body)
    for index in range(len(people.FACES)):
        face = hm.Body(f"face_{index + 1}", HEIGHT)
        a, b = face.points["body"][head], base[head]
        size = np.sqrt(((b - b.mean(0)) ** 2).sum() / ((a - a.mean(0)) ** 2).sum())
        for key in hm.PARTS:
            moved = (face.points[key] - a.mean(0)) * size + b.mean(0)
            own = body.points[key]
            if key == "body":
                forward = np.clip((own[:, 1] - (eyes[1] - 0.075)) / 0.045, 0, 1)
                below = np.clip((crown - 0.035 - own[:, 2]) / 0.04, 0, 1)
                mask = forward * forward * (3 - 2 * forward) * below * np.clip((hm.share("Head") - 0.5) / 0.45, 0, 1) * ~hm.TOPOLOGY["ears"]
                move = (moved - own) * mask[:, None]
                away = (move * out).sum(1)
                moved = own + move + out * np.minimum(room - away, 0)[:, None]      # nicht durch die Frisur stossen
            result[key][f"face_{index + 1}"] = moved
    return result


def kind_of(group: str, name: str) -> str:
    if name == "sandalen":
        return "sandals"
    if name in HANGING:
        return ""
    return {"bottoms": "trousers", "tops": "top"}.get(group, "")


def build() -> None:
    mx.new_scene()
    kit = PlayerKit()
    workbench = fg.make_rig(kit.bones())                       # Skelett des Schnitts, nur zum Bauen der Kleider
    main, sturdy = hm.Body("player", HEIGHT), hm.Body("player_sturdy", HEIGHT)
    pattern = hm.Pattern(kit)
    fits = hm.Fitting(pattern, main), hm.Fitting(pattern, sturdy)

    faces = face_shapes(main)
    keep_head = np.clip((hm.share("Head") + hm.share("Neck") * 0.5 - 0.1) / 0.8, 0, 1)[:, None]      # Der Kopf bleibt gleich
    offset = main.points["body"][hm.share("Head") > 0.9].mean(0) - sturdy.points["body"][hm.share("Head") > 0.9].mean(0)
    strong = sturdy.points["body"] * (1 - keep_head) + main.points["body"] * keep_head
    print("Kopf der kräftigen Statur verschoben um", offset.round(4))
    objects = [main.skin("Body_Head", [hm.HEAD], shapes={"sturdy": strong, **faces["body"]})]
    objects += [main.skin(name, [piece], shapes={"sturdy": strong}) for name, piece in (
        ("Body_Arms", hm.ARMS), ("Body_Hands", hm.HANDS), ("Body_Legs", hm.LEGS), ("Body_Feet", hm.FEET))]
    hs.shade(objects)                                          # Schatten um Nase, Ohren und Lider; mit Kleidern kommt der Rest vom Spiel
    objects += main.face_parts(1, shapes=faces)
    objects.append(hm.skirt_shorts(main, strong, CLOTHES, WHITE_CELL))

    groups = [("tops", clothes.tops(kit)), ("shoes", clothes.shoes(kit)), ("hats", clothes.hats(kit)),
              ("gear", clothes.backpacks(kit)), ("scarf", clothes.neckerchief(kit, SCARF)),
              ("small", clothes.accessories(kit)), ("belt", clothes.belts(kit)), ("bottoms", clothes.bottoms(kit)), ("hair", hair.hair(kit))]
    extra = {"bottoms": {"in_boots": clothes.tuck_into_boots(kit)}}
    for group, pieces in groups:
        for piece in pieces:
            if piece.name.removeprefix("Hair_") in PHOTO_HAIR:
                objects.append(photo_hair(piece.name.removeprefix("Hair_"), main, shirt))
                continue
            obj = piece.build(workbench, None if piece.name in SKIRTS else extra.get(group))
            if piece.name == SHIRT:
                flat_shirt, shirt = hm.surface_of(obj), obj
            is_head = group in ("hats", "hair") or "brille" in piece.name
            fits[0].is_hair = group == "hair"
            hm.refit(obj, fits[0], None if is_head else fits[1], GAPS[group], piece.name in HANGING,
                     group in ("tops", "bottoms", "shoes", "scarf") and piece.name not in HANGING, kind_of(group, piece.name))
            if piece.name in SKIRTS:
                hm.hang_from_hips(obj, float(main.joints["LeftUpperLeg_head"][2]) - 0.01)
            if piece.name in HANGING:
                hm.add_lap_shapes(obj, fits[0], HANGING[piece.name])
            if piece.name in SKIRTS:
                hm.add_sway(obj, float(main.joints["LeftUpperLeg_head"][2]) + 0.03)
                hm.hang_free(obj)
            if group == "hair":
                obj = locks_with_strands(piece, obj, fits[0], main, shirt)
            objects.append(obj)
    objects += [hm.follow(piece.build(workbench), flat_shirt, shirt, piece.name != "Uniform_Cord") for piece in clothes.uniform_parts(kit)]
    for obj in objects:
        hm.add_build_shape(obj, main)
    mx.bpy.data.objects.remove(workbench)
    rig = fg.make_rig(main.bones())
    for obj in objects:
        hm.attach(obj, rig)
    hm.add_moves(rig)
    before, after = glb_pack.pack(mx.export_model("player", "characters", has_shape_keys=True))
    print(f"[model_export] gepackt: {before / 1e6:.1f} MB auf {after / 1e6:.1f} MB")


build()
