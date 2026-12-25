# Spielfigur mit Kleidung zum Auswählen: ein Skelett, ein Körper, elf Frisuren und alle Kleidungsstücke in einem Modell.
# Welche Teile sichtbar sind, entscheidet im Spiel scripts/player/look/figure_look.gd nach den Daten in data/looks/.
#
# Texturen vorher erzeugen: tools/textures/build_player_textures.py
# Ausführen: python tools/blender/build_models.py player --import

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import figure as fg  # noqa: E402
import figure_moves as moves  # noqa: E402
import model_export as mx  # noqa: E402
import player_clothes as clothes  # noqa: E402
import player_hair as hair  # noqa: E402
from player_kit import PlayerKit  # noqa: E402


def build() -> None:
    mx.new_scene()
    kit = PlayerKit()
    rig = fg.make_rig(kit.bones())
    pieces = [kit.build_head_piece()] + kit.build_limb_pieces() + clothes.tops(kit) + clothes.uniform_parts(kit) + clothes.shoes(kit) + clothes.hats(kit) \
        + clothes.backpacks(kit) + clothes.neckerchief(kit, mx.PALETTE_MATERIAL_NAME) + clothes.accessories(kit)
    for piece in pieces:
        obj = piece.build(rig)
        if piece.name == "Neckerchief":
            obj["swatch"] = "halstuch"           # Godot macht daraus ein PaletteMesh (tools/import/model_import.gd)
    for piece in clothes.bottoms(kit):
        piece.build(rig, {"in_boots": clothes.tuck_into_boots(kit)})
    for piece in hair.hair(kit):
        piece.build(rig, {"under_hat": hair.under_hat})
    slope = kit.joints["LeftAlong"]
    moves.add_all(rig, moves.hanging_arms(math.degrees(math.atan2(abs(slope[0]), slope[1]))))
    mx.export_model("player", "characters", has_shape_keys=True)


build()
