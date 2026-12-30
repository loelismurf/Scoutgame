# Verkleinert eine .glb-Datei ohne sichtbaren Unterschied: Knochengewichte und Eckenfarben brauchen nur ein Byte pro Wert
# (Blender schreibt vier und zwei). Godot rechnet beim Import ohnehin auf diese Genauigkeit herunter.
# Läuft in Blender (braucht numpy), aufgerufen nach dem Export (make_player.py).

import json
import struct
from pathlib import Path

import numpy as np

BYTE, SHORT, FLOAT = 5121, 5123, 5126


def pack(path: Path) -> tuple[int, int]:
    """Gibt die Grösse vorher und nachher zurück (Bytes)."""
    data = path.read_bytes()
    length = struct.unpack_from("<I", data, 12)[0]
    scene = json.loads(data[20:20 + length].decode("utf-8"))
    blob = data[20 + length + 8:]
    accessors, views = scene["accessors"], scene["bufferViews"]
    smaller: dict[int, bytes] = {}                             # bufferView → neuer Inhalt
    for mesh in scene["meshes"]:
        for part in mesh["primitives"]:
            for key, index in part["attributes"].items():
                accessor = accessors[index]
                if not key.startswith(("WEIGHTS_", "COLOR_")) or accessor["componentType"] == BYTE or accessor["type"] != "VEC4":
                    continue
                view = accessor["bufferView"]
                start = views[view].get("byteOffset", 0) + accessor.get("byteOffset", 0)
                kind = np.dtype("<f4") if accessor["componentType"] == FLOAT else np.dtype("<u2")
                values = np.frombuffer(blob, kind, accessor["count"] * 4, start).reshape(-1, 4).astype(np.float64)
                if accessor["componentType"] == SHORT:
                    values = values / 65535
                rounded = np.round(values * 255).astype(int)
                if key.startswith("WEIGHTS_"):                 # Summe muss genau 1 bleiben: Rest aufs grösste Gewicht
                    rounded[np.arange(len(rounded)), values.argmax(1)] += 255 - rounded.sum(1)
                smaller[view] = np.clip(rounded, 0, 255).astype(np.uint8).tobytes()
                accessor.update(componentType=BYTE, normalized=True)
                accessor.pop("byteOffset", None)
                for border in ("min", "max"):
                    accessor.pop(border, None)
    pieces, at = [], 0
    for number, view in enumerate(views):
        start = view.get("byteOffset", 0)
        content = smaller.get(number, blob[start:start + view["byteLength"]])
        view["byteOffset"], view["byteLength"] = at, len(content)
        content += b"\0" * (-len(content) % 4)
        pieces.append(content)
        at += len(content)
    scene["buffers"][0]["byteLength"] = at
    text = json.dumps(scene, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    text += b" " * (-len(text) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(text) + 8 + at) + struct.pack("<I4s", len(text), b"JSON") + text
                     + struct.pack("<I4s", at, b"BIN\0") + b"".join(pieces))
    return len(data), path.stat().st_size

