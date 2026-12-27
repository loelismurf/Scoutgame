# Übernimmt Haare, Kleider und Schuhe aus dem freien MakeHuman-Paket «makehuman_system_assets» (CC0) als Zahlen nach
# tools/blender/humans/wear/. Nur nötig, wenn ein Stück dazukommt. Läuft mit dem Python von Blender:
#
#   blender --background --factory-startup --python tools/blender/humans/build_wear.py -- <Ordner mit den MakeHuman-Dateien> <base.obj aus MPFB>
#
# Jeder Punkt eines Stücks hängt an drei Punkten des Körpers (Nummern und Anteile) und steht um einen kleinen Versatz davon ab.
# Darum passt jedes Stück ohne Nacharbeit auf jeden Körper. Anziehen: Klasse Wear in lib/human.py. Bilder: tools/textures/build_human_wear.py.

import glob
import sys
from pathlib import Path

import bpy
import numpy as np

TARGET = Path(__file__).resolve().parent / "wear"
ARGUMENTS = sys.argv[sys.argv.index("--") + 1:]
ASSETS, BASE = ARGUMENTS[0], ARGUMENTS[1]
ALL_POINTS: int = 19158                          # wie in build_bodies.py

# Stück → Vorlage. Der Name gilt auch für Bild und Material («human_wear_<name>»).
PIECES: dict[str, str] = {
    "longsleeve": "male_casualsuit02", "shirt": "male_casualsuit03", "tee": "male_casualsuit04", "jacket": "male_casualsuit05",
    "suit": "male_elegantsuit01", "dungarees": "male_worksuit01", "tee_f": "female_casualsuit01", "blouse": "female_elegantsuit01",
    "shoes_leather": "shoes01", "shoes_hiking": "shoes02", "shoes_black": "shoes04", "fedora": "fedora01",
    "hair_short": "short04", "hair_messy": "short02", "hair_curly_short": "short01", "hair_side": "short03", "hair_bob": "bob01",
    "hair_bob_light": "bob02", "hair_long": "long01", "hair_ponytail": "ponytail01", "hair_braid": "braid01", "hair_afro": "afro01"}


def read_obj(path: Path) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    points, uvs, faces, face_uvs = [], [], [], []
    for line in path.read_text(encoding="utf-8").splitlines():
        words = line.split()
        if not words:
            continue
        if words[0] == "v":
            points.append([float(x) for x in words[1:4]])
        elif words[0] == "vt":
            uvs.append([float(x) for x in words[1:3]])
        elif words[0] == "f":
            corners = [[int(n) - 1 for n in word.split("/")[:2]] for word in words[1:]]
            corners += [[-1, 0]] * (4 - len(corners))
            faces.append([c[0] for c in corners])
            face_uvs.append([uvs[c[1]] for c in corners])
    return np.array(points), np.array(faces, dtype=np.int32), np.array(face_uvs, dtype=np.float32)


def read_clothes(path: Path) -> dict:
    """Die Zeilen einer .mhclo-Datei: worauf jeder Punkt liegt, Masse zum Skalieren, verdeckte Hautpunkte."""
    result: dict = {"rows": [], "scales": {}, "hides": [], "obj": ""}
    section = ""
    for line in path.read_text(encoding="utf-8").splitlines():
        words = line.split()
        if not words or line.startswith("#"):
            continue
        if words[0] in ("verts", "delete_verts"):
            section = words[0]
        elif words[0] == "obj_file":
            result["obj"] = words[1]
        elif words[0] in ("x_scale", "y_scale", "z_scale"):
            result["scales"][words[0][0]] = [float(x) for x in words[1:4]]
        elif section == "verts" and words[0].isdigit():
            if len(words) == 1:
                result["rows"].append([int(words[0])] * 3 + [1.0, 0, 0, 0, 0, 0])
            else:
                result["rows"].append([float(x) for x in words[:9]])
        elif section == "delete_verts" and words[0].isdigit():
            numbers = [int(w) if w.isdigit() else -1 for w in words]        # «5 - 9 12» heisst 5 bis 9 und 12
            i = 0
            while i < len(numbers):
                if i + 2 < len(numbers) and numbers[i + 1] == -1:
                    result["hides"] += range(numbers[i], numbers[i + 2] + 1)
                    i += 3
                else:
                    result["hides"].append(numbers[i])
                    i += 1
    return result


def islands(count: int, faces: np.ndarray) -> np.ndarray:
    """Nummer des zusammenhängenden Teils je Punkt (0 = grösster)."""
    group = np.arange(count)
    ring = np.where(faces < 0, faces[:, :1], faces)
    edges = np.concatenate([ring[:, [i, (i + 1) % 4]] for i in range(4)])
    while True:
        low = np.minimum(group[edges[:, 0]], group[edges[:, 1]])
        after = group.copy()
        np.minimum.at(after, edges[:, 0], low)
        np.minimum.at(after, edges[:, 1], low)
        after = after[after]
        if (after == group).all():
            break
        group = after
    names, order, sizes = np.unique(group, return_inverse=True, return_counts=True)
    rank = np.empty(len(names), dtype=np.int32)
    rank[np.argsort(-sizes, kind="stable")] = np.arange(len(names))
    return rank[order]


def split_bright(path: Path, uvs: np.ndarray, parts: np.ndarray, number: int) -> np.ndarray:
    """Helle Flächen (weisses Hemd unter dem Anzug) werden ein eigenes Teil, damit sie eine eigene Farbe bekommen."""
    image = bpy.data.images.load(str(path))
    flat = np.empty(image.size[0] * image.size[1] * 4, dtype=np.float32)
    image.pixels.foreach_get(flat)
    pixels = flat.reshape(image.size[1], image.size[0], 4)[..., :3].mean(-1)
    spots = (uvs.mean(1) * [image.size[0], image.size[1]]).astype(int)
    light = pixels[np.clip(spots[:, 1], 0, image.size[1] - 1), np.clip(spots[:, 0], 0, image.size[0] - 1)]
    return np.where(light > 0.55, number, parts)


def main() -> None:
    TARGET.mkdir(exist_ok=True)
    base = read_obj(Path(BASE))[0][:ALL_POINTS]
    np.savez_compressed(TARGET / "base.npz", points=(base * 1000).round().astype(np.int16))
    for name, source in PIECES.items():
        path = Path(glob.glob(f"{ASSETS}/**/{source}.mhclo", recursive=True)[0])
        clothes = read_clothes(path)
        points, faces, uvs = read_obj(path.parent / clothes["obj"])
        rows = np.array(clothes["rows"])
        assert len(rows) == len(points) and rows[:, :3].max() < ALL_POINTS, name
        parts = islands(len(points), faces)
        face_parts = np.minimum(parts[faces[:, 0]], 200)
        if name == "suit":
            face_parts = split_bright(path.parent / f"{source}_diffuse.png", uvs, face_parts, 2)
        np.savez_compressed(TARGET / f"{name}.npz", faces=faces, uvs=uvs, on=rows[:, :3].astype(np.int32), share=rows[:, 3:6].astype(np.float32),
                            offset=rows[:, 6:9].astype(np.float32), scales=np.array([clothes["scales"][a] for a in "xyz"]),
                            hides=np.array([i for i in clothes["hides"] if i < 13380], dtype=np.int32), parts=face_parts.astype(np.uint8))
        middle = [round(float((points[parts == i, 1]).mean()), 1) for i in range(min(parts.max() + 1, 6))]
        print(f"{name}: {len(points)} Punkte, Höhe der Teile {middle}, verdeckt {len(clothes['hides'])}")


main()
