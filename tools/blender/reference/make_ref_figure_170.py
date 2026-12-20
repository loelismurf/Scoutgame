# Referenzfigur 1,70 m für Schaukasten und Massstab-Prüfung (Produktionsstandards, Abschnitt 2).
# Kein Spielmodell: eine Gliederpuppe aus einfachen Formen, die Nase zeigt nach vorne.
# Dient gleichzeitig als Test für die ganze Kette Blender → .glb → Godot (Palette, Pivot, Kollision, Achsen).
#
# Ausführen: python tools/blender/build_models.py ref_figure

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import model_export as mx  # noqa: E402

NAME: str = "ref_figure_170"
AREA: str = "reference"

# Masse in Metern (Spielerfigur: 1,70 m, Kollisionskapsel Radius 0,3 m)
HEIGHT: float = 1.70
LEG_HEIGHT: float = 0.80
LEG_WIDTH: float = 0.14
HIP_GAP: float = 0.04
TORSO_HEIGHT: float = 0.58
TORSO_WIDTH: float = 0.40
TORSO_DEPTH: float = 0.22
NECK_HEIGHT: float = 0.06
ARM_LENGTH: float = 0.62
ARM_WIDTH: float = 0.10
HEAD_RADIUS: float = (HEIGHT - LEG_HEIGHT - TORSO_HEIGHT - NECK_HEIGHT) / 2.0
NOSE_SIZE: float = 0.05
COLLISION_RADIUS: float = 0.30


def build() -> None:
    mx.new_scene()
    for side in (-1.0, 1.0):
        x = side * (LEG_WIDTH + HIP_GAP) / 2.0
        mx.add_box(f"leg_{'l' if side < 0 else 'r'}", (LEG_WIDTH, LEG_WIDTH, LEG_HEIGHT), (x, 0.0, 0.0),
                   swatch="stoff_blau")
        arm_x = side * (TORSO_WIDTH + ARM_WIDTH) / 2.0
        arm_bottom = LEG_HEIGHT + TORSO_HEIGHT - ARM_LENGTH
        mx.add_box(f"arm_{'l' if side < 0 else 'r'}", (ARM_WIDTH, ARM_WIDTH, ARM_LENGTH), (arm_x, 0.0, arm_bottom),
                   swatch="hemd_beige")
    mx.add_box("torso", (TORSO_WIDTH, TORSO_DEPTH, TORSO_HEIGHT), (0.0, 0.0, LEG_HEIGHT), swatch="hemd_beige")
    neck_top = LEG_HEIGHT + TORSO_HEIGHT + NECK_HEIGHT
    mx.add_cylinder("neck", 0.05, NECK_HEIGHT, (0.0, 0.0, LEG_HEIGHT + TORSO_HEIGHT), vertices=8, swatch="haut_2")
    mx.add_sphere("head", HEAD_RADIUS, (0.0, 0.0, neck_top + HEAD_RADIUS), segments=12, swatch="haut_2")
    # Nase auf der Vorderseite: in Blender +Y, in Godot −Z.
    mx.add_box("nose", (NOSE_SIZE, NOSE_SIZE, NOSE_SIZE),
               (0.0, HEAD_RADIUS, neck_top + HEAD_RADIUS - NOSE_SIZE / 2.0), swatch="halstuch")
    mx.add_collision_box("body", (COLLISION_RADIUS * 2.0, COLLISION_RADIUS * 2.0, HEIGHT))
    mx.export_model(NAME, AREA)


build()
