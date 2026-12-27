# Bauelemente der Pfadiheime: baut alle Einträge aus data/heim/elements/*.json, ein .glb pro Datei
# (assets/models/heim/<datei>.glb). Jedes Element ist darin ein Objekt mit seiner id als Namen; Türblätter heissen <id>_leaf1.
# Die Formen stehen in tools/blender/lib/heim_shapes.py.
#
# Ausführen: python tools/blender/build_models.py heim_elements --import     (einzeln: Umgebungsvariable HEIM=schmuck,buecher)

import json
import os
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import heim_shapes as shapes  # noqa: E402
import model_export as mx  # noqa: E402

DATA_DIR: Path = mx.REPO_ROOT / "data" / "heim" / "elements"
## Diese Elemente stehen am Boden und bekommen eine einfache Kollisionsbox, wenn ihre Form keine eigene hat.
SOLID_SNAPS: tuple[str, ...] = ("free",)
## Was flacher ist, darauf läuft man (Teppiche, Wegplatten).
FLAT: float = 0.08


def build(element: dict) -> None:
    name, options = element["shape"]
    model = shapes.Model(element["id"])
    shapes.SHAPES[name](model, **options)
    low, high = shapes.bounds(model.part)
    if not model.stage.hulls and element["snap"] in SOLID_SNAPS and element.get("solid", True) and high.z > FLAT:
        model.solid(low, high)
    model.stage.build()
    for index, (part, hinge) in enumerate(model.leaves, 1):
        leaf = part.build(f"{element['id']}_leaf{index}")
        leaf.location = hinge


wanted = [name for name in os.environ.get("HEIM", "").split(",") if name]
for path in sorted(DATA_DIR.glob("*.json")):
    if wanted and path.stem not in wanted:
        continue
    mx.new_scene()
    for entry in json.loads(path.read_text(encoding="utf-8"))["elements"]:
        try:
            build(entry)
        except Exception as error:
            raise RuntimeError(f"{path.name}: Element «{entry['id']}»") from error
    mx.export_model("heim_" + path.stem, "heim")
