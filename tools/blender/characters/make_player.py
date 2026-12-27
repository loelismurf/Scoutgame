# Spielfigur mit Kleidung zum Auswählen: ein Skelett, ein Körper mit zehn Gesichtern, elf Frisuren und alle Kleidungsstücke in
# einem Modell. Welche Teile sichtbar sind, entscheidet im Spiel scripts/player/player_visual.gd nach den Daten in data/looks/.
#
# Körper und Gesichter: tools/blender/humans/people.py. Kleider und Haare entstehen im Baukasten (lib/player_kit.py) und
# werden dann auf den Körper übertragen (lib/human.py). Formen («Blend Shapes») in den Netzen:
#   sturdy         kräftige Statur
#   face_1 …       Gesicht (Kopf, Augen, Brauen)
#   under_hat      Haare liegen flach an, damit sie nicht durch den Hut stechen
#   in_boots       Hosenbeine verschwinden in den Gummistiefeln
#
# Ausführen: python tools/blender/build_models.py player --import

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "humans"))
import figure as fg  # noqa: E402
import human as hm  # noqa: E402
import model_export as mx  # noqa: E402
import numpy as np  # noqa: E402
import people  # noqa: E402
import player_clothes as clothes  # noqa: E402
import player_hair as hair  # noqa: E402
from player_kit import PlayerKit  # noqa: E402

HEIGHT: float = 1.70
SHIRT: str = "pfadihemd_lang"                    # darauf kleben Schulterklappen, Zeichen und Schnur
HANGING = ("wanderrock", "baeckerschuerze")      # Rock und Schürze folgen nicht einzelnen Beinen
# Abstand zur Haut in Metern, damit Schichten übereinander passen
GAPS: dict[str, float] = {"tops": 0.007, "bottoms": 0.005, "shoes": 0.004, "hats": 0.009, "gear": 0.013, "scarf": 0.015, "small": 0.003,
                          "hair": 0.003}


def face_shapes(body: hm.Body) -> dict[str, dict[str, np.ndarray]]:
    """Verschobene Punkte je Gesicht: Nur das Gesicht ändert sich. Schädel, Ohren und Hals bleiben, damit Haare und Hüte passen."""
    base = body.points["body"]
    head = hm.share("Head") > 0.95
    eyes, crown = body.points["eyes"].mean(0), body.height
    result: dict[str, dict[str, np.ndarray]] = {key: {} for key in hm.PARTS}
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
                moved = own + (moved - own) * mask[:, None]
            result[key][f"face_{index + 1}"] = moved
    return result


def kind_of(group: str, name: str) -> str:
    if name == "sandalen":
        return "sandals"
    return "trousers" if group == "bottoms" and name not in HANGING else ""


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
    objects += main.face_parts(1, shapes=faces)

    groups = [("tops", clothes.tops(kit)), ("shoes", clothes.shoes(kit)), ("hats", clothes.hats(kit)),
              ("gear", clothes.backpacks(kit)), ("scarf", clothes.neckerchief(kit, mx.PALETTE_MATERIAL_NAME)),
              ("small", clothes.accessories(kit)), ("bottoms", clothes.bottoms(kit)), ("hair", hair.hair(kit))]
    extra = {"bottoms": {"in_boots": clothes.tuck_into_boots(kit)}, "hair": {"under_hat": hair.under_hat}}
    for group, pieces in groups:
        for piece in pieces:
            obj = piece.build(workbench, extra.get(group))
            if piece.name == SHIRT:
                flat_shirt, shirt = hm.surface_of(obj), obj
            is_head = group in ("hats", "hair") or piece.name in ("brille", "sonnenbrille")
            fits[0].is_hair = group == "hair"
            hm.refit(obj, fits[0], None if is_head else fits[1], GAPS[group], piece.name in HANGING,
                     group in ("tops", "bottoms", "shoes", "scarf") and piece.name not in HANGING, kind_of(group, piece.name))
            if piece.name == "Neckerchief":
                obj["swatch"] = "halstuch"                     # Godot macht daraus ein PaletteMesh (tools/import/model_import.gd)
            objects.append(obj)
    objects += [hm.follow(piece.build(workbench), flat_shirt, shirt, piece.name != "Uniform_Cord") for piece in clothes.uniform_parts(kit)]
    mx.bpy.data.objects.remove(workbench)
    rig = fg.make_rig(main.bones())
    for obj in objects:
        hm.attach(obj, rig)
    hm.add_moves(rig)
    mx.export_model("player", "characters", has_shape_keys=True)


build()
