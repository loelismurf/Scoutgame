# Haut, Augen und Brauen der Figuren aus den freien MakeHuman-Bildern (CC0). Läuft IN Blender:
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_human_skins.py -- <MakeHuman-Dateien>
#
#   human_skin_<name>.jpg   Haut als Verhältnis zur mittleren Hautfarbe (geteilt durch GAIN), darum passt jeder Hautton
#   human_skin_<name>_normal.jpg   Falten und Lippen als Relief, aus den Helligkeiten gerechnet
#   human_eye.png           Auge; Deckkraft = Iris, damit das Spiel die Augenfarbe setzen kann
#   human_brows.png         Brauen 1–12 und Wimpern (Feld 13) in einem Raster von 4 × 4 Feldern, weiss = Haar

import glob
import sys
from pathlib import Path

import bpy
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_model_textures as mt  # noqa: E402

RAW = Path(sys.argv[sys.argv.index("--") + 1])
GAIN: float = 1.5                                # wie SKIN_GAIN in human_skin.gdshader (linear)
SKINS: dict[str, str] = {
    "young_m": "young_lightskinned_male_diffuse", "young_f": "young_lightskinned_female_diffuse",
    "middle_m": "middleage_lightskinned_male_diffuse", "middle_f": "middleage_lightskinned_female_diffuse",
    "old_m": "old_lightskinned_male_diffuse", "old_f": "old_lightskinned_female_diffuse"}
BROW_SIZE: int = 512


def raw(name: str) -> np.ndarray:
    return mt.load(Path(glob.glob(f"{RAW.as_posix()}/**/{name}.png", recursive=True)[0]))


def linear(srgb: np.ndarray) -> np.ndarray:
    return np.where(srgb <= 0.04045, srgb / 12.92, ((srgb + 0.055) / 1.055) ** 2.4)


def srgb(value: np.ndarray) -> np.ndarray:
    value = np.clip(value, 0, 1)
    return np.where(value <= 0.0031308, value * 12.92, 1.055 * value ** (1 / 2.4) - 0.055)


def save_jpeg(name: str, pixels: np.ndarray, is_normal: bool) -> None:
    height, width = pixels.shape[:2]
    image = bpy.data.images.new(name, width, height)
    image.pixels.foreach_set(np.dstack([pixels, np.ones((height, width))])[::-1].astype(np.float32).ravel())
    path = mt.TARGET / f"{name}.jpg"
    image.filepath_raw, image.file_format = str(path), "JPEG"
    image.save(quality=93)
    mt.write_import_settings(path, is_normal, False)


def visible_skin() -> np.ndarray:
    """1 = Haut, die man im Spiel sieht (Kopf, Arme, Hände, Beine, Füsse), sonst 0. Was unter den Kleidern liegt, kommt nicht ins Spiel."""
    size = 1024
    mask = np.zeros((size, size), dtype=np.float32)
    data = np.load(mt.REPO_ROOT / "tools" / "blender" / "humans" / "bodies" / "topology.npz")
    for corners in data["body_uvs"][data["pieces"] > 0] * size:
        low, high = np.floor(corners.min(0)).astype(int), np.ceil(corners.max(0)).astype(int) + 1
        if (high - low).max() < size // 8:
            mask[size - high[1]:size - low[1], low[0]:high[0]] = 1.0
    mask = np.clip(mt.blur(mask, 2) * 6.0, 0, 1)
    return mt.resize(mask[..., None], 2048, 2048)


def skin(name: str, source: str) -> None:
    color = linear(raw(source)[..., :3].astype(np.float64))
    light = mt.luminance(color)
    face = color[720:1330, 1660:1920].reshape(-1, 3)          # Wangen, Stirn und Kinn
    tone = np.median(face[(face @ [0.3, 0.59, 0.11]) > 0.12], axis=0)
    print(name, "mittlere Haut", srgb(tone).round(3))
    save_jpeg(f"human_skin_{name}", srgb((color / tone * shown + 1 - shown) / GAIN), False)
    light = light * shown[..., 0] + (1 - shown[..., 0]) * float(np.median(light))
    small = mt.resize(light[..., None], 1024, 1024)[..., 0]
    height = np.log(np.maximum(small, 0.02))
    height = np.clip(mt.blur(height, 1) - mt.blur(height, 14), -0.5, 0.5)
    dx, dy = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 2.2, (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 2.2
    normal = np.dstack([-dx, dy, np.ones_like(dx)])
    save_jpeg(f"human_skin_{name}_normal", normal / np.linalg.norm(normal, axis=2, keepdims=True) * 0.5 + 0.5, True)


def eye() -> None:
    brown, blue = raw("brown_eye"), raw("lightblue_eye")
    differs = np.abs(brown[..., :3] - blue[..., :3]).max(-1)
    iris = np.clip(mt.blur((differs > 0.05).astype(np.float32), 4) * 1.5 - 0.25, 0, 1)
    print("Iris:", float((iris > 0.5).mean()))
    mt.save("human_eye", np.dstack([brown[..., :3], iris]), has_alpha=True)


def strips(hairs: np.ndarray) -> list[tuple[int, int, int, int]]:
    """Die beiden Brauen in einem Bild: oben, unten, links, rechts."""
    rows = np.nonzero((hairs > 0.15).any(1))[0]
    parts = np.split(rows, np.nonzero(np.diff(rows) > 3)[0] + 1)
    parts = sorted(sorted(parts, key=len)[-2:], key=lambda part: part[0]) if len(parts) > 1 else np.array_split(rows, 2)
    result = []
    for part in parts:
        columns = np.nonzero((hairs[part[0]:part[-1] + 1] > 0.15).any(0))[0]
        result.append((int(part[0]), int(part[-1]) + 1, int(columns[0]), int(columns[-1]) + 1))
    return result


def brows() -> None:
    sheet = np.zeros((BROW_SIZE * 4, BROW_SIZE * 4))
    names = [f"eyebrow{n:03d}" for n in range(1, 13)] + ["eyelashes01"]
    for index, name in enumerate(names):
        y, x = divmod(index, 4)
        hairs = raw(name)[..., 3]
        if index == 0:
            first = strips(hairs)
        elif index < 12:                                      # an dieselbe Stelle wie die ersten, denn alle Gesichter teilen sich ein Netz
            moved = np.zeros_like(hairs)
            for (top, bottom, left, right), (t, b, l, r) in zip(strips(hairs), first):
                moved[t:b, l:r] = mt.resize(hairs[top:bottom, left:right, None], r - l, b - t)[..., 0]
            hairs = moved
        sheet[y * BROW_SIZE:(y + 1) * BROW_SIZE, x * BROW_SIZE:(x + 1) * BROW_SIZE] = hairs
    mt.save("human_brows", np.dstack([sheet] * 3))


shown = visible_skin()
for skin_name, file in SKINS.items():
    skin(skin_name, file)
eye()
brows()
