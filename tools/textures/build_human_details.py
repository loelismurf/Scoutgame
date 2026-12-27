# Feinheiten der Menschen, ganz gerechnet (keine Vorlagen nötig). Läuft IN Blender:
#
#   & "D:\Programme\Blender\blender.exe" --background --factory-startup --python tools/textures/build_human_details.py
#
#   human_strands.png      Haarsträhnen für Karten (lib/human_strands.py): 4 Reihen × 8 Felder, Wurzel unten, Spitze oben.
#                          Reihe 0 dichte Strähne, 1 feine einzelne Haare, 2 Barthaare, 3 Locken. Rot = Helligkeit je Haar.
#   human_face_detail.png  Gesicht in vierfacher Auflösung (Ausschnitt FACE_FIELD in human_skin.gdshader): Rot/Grün = Relief,
#                          Blau = Vertiefung (dunkler). Poren, Hautfelder und Lippenrillen, für alle gleich
#   human_face_age.png     dasselbe für die Falten des Alters; wie stark, sagt age im Material

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_model_textures as mt  # noqa: E402

RNG = np.random.default_rng(118)
FIELD: tuple[int, int] = (512, 256)              # Höhe, Breite eines Felds
SIZE: int = 2048


def strand_field(kind: int) -> tuple[np.ndarray, np.ndarray]:
    """Ein Feld: Helligkeit und Deckkraft, Zeile 0 = Spitze."""
    high, wide = FIELD
    light, cover = np.full(FIELD, 0.5), np.zeros(FIELD)
    t = np.linspace(1, 0, high)[:, None]                                   # 0 = Wurzel, 1 = Spitze
    across = np.arange(wide)[None, :] + 0.5
    count = (70, 16, 15, 34)[kind]
    middle = wide / 2
    lean = RNG.uniform(-0.12, 0.12) * wide
    for index in range(count):
        root = middle + RNG.normal(0, (0.20, 0.17, 0.24, 0.17)[kind]) * wide
        gather = (0.45, 1.1, 1.25, 1.0)[kind]                              # Spitzen laufen zusammen oder auseinander
        x = root + (middle + (root - middle) * gather - root) * t + lean * t ** 2 + RNG.normal(0, (7, 20, 16, 12)[kind]) * t ** 1.5
        x = x + np.sin(t * RNG.uniform(2, 5) + RNG.uniform(0, 6)) * (3, 5, 4, 0)[kind]
        if kind == 3:                                                      # Locke: Schlaufen
            x = x + np.sin(t * RNG.uniform(17, 26) + RNG.uniform(0, 1.6)) * RNG.uniform(18, 44) * np.clip(t * 5, 0, 1)
        end = RNG.uniform(0.62, 1.0) if kind != 2 else RNG.uniform(0.45, 1.0)
        thick = (2.4, 1.7, 3.4, 2.2)[kind] * RNG.uniform(0.7, 1.25) * np.clip((end - t) * (3.0 if kind != 2 else 1.8), 0, 1) ** 0.6
        body = np.clip(thick - np.abs(across - x) + 0.5, 0, 1) * (t < end)
        tone = RNG.uniform(0.30, 0.72) + 0.10 * np.clip((x - across) / np.maximum(thick, 0.5), -1, 1)      # rund: eine Seite heller
        light = light * (1 - body) + tone * body
        cover = np.maximum(cover, body)
    cover[:3], cover[:, :2], cover[:, -2:] = 0, 0, 0
    return light, cover


def strands() -> None:
    rows = []
    for kind in (3, 2, 1, 0):                                              # Bild von oben: Reihe 3 zuerst
        rows.append(np.concatenate([np.stack(strand_field(kind)) for _ in range(8)], axis=2))
    light, cover = np.concatenate(rows, axis=1)
    known = cover > 0.5
    spread = mt.fill(np.dstack([light] * 3), known)                        # Farbe auch neben den Haaren, sonst dunkle Ränder
    mt.save("human_strands", np.dstack([spread, cover]), has_alpha=True)


def bump(x: np.ndarray, y: np.ndarray, at: tuple[float, float], size: tuple[float, float]) -> np.ndarray:
    return np.exp(-((x - at[0]) / size[0]) ** 2 - ((y - at[1]) / size[1]) ** 2)


def cells(count: int, stretch: float = 1.0) -> tuple[np.ndarray, np.ndarray]:
    """Abstand zum nächsten und zum zweitnächsten von count × count verstreuten Punkten (in Zellen)."""
    grid = RNG.uniform(0.1, 0.9, (count, count, 2))
    spot = (np.arange(SIZE) + 0.5) / SIZE * count
    y, x = np.meshgrid(spot, spot, indexing="ij")
    cy, cx = y.astype(int), x.astype(int)
    first, second = np.full((SIZE, SIZE), 9.0), np.full((SIZE, SIZE), 9.0)
    for j in (-1, 0, 1):
        for i in (-1, 0, 1):
            point = grid[(cy + j) % count, (cx + i) % count]
            far = np.hypot((cx + i + point[..., 0] - x) * stretch, cy + j + point[..., 1] - y)
            second = np.where(far < first, first, np.minimum(second, far))
            first = np.minimum(first, far)
    return first, second


def noise(count: int) -> np.ndarray:
    return mt.resize(RNG.random((count, count, 1)).astype(np.float32), SIZE, SIZE)[..., 0]


def face_detail() -> None:
    """Das Gesicht liegt im Hautbild auf der Seite: x = von der Stirn (0) zum Kinn (1), y = quer, Mitte bei 0.47."""
    spot = (np.arange(SIZE) + 0.5) / SIZE
    y, x = np.meshgrid(spot, spot, indexing="ij")
    out = np.abs(y - 0.47)                                                 # Abstand von der Mitte des Gesichts
    warp = (noise(24) - 0.5) * 0.012 + (noise(9) - 0.5) * 0.02
    lips = bump(x, out, (0.640, 0), (0.060, 0.088)) ** 0.5
    lips = np.clip((lips - 0.55) * 5, 0, 1)
    nose = bump(x, out, (0.47, 0), (0.085, 0.075))
    cheek = bump(x, out, (0.48, 0.17), (0.11, 0.10))
    forehead = bump(x, out, (0.20, 0), (0.12, 0.30))
    chin = bump(x, out, (0.77, 0), (0.07, 0.12))
    # Poren: kleine Trichter, auf Nase und Wangen grösser. Dazwischen feine Furchen, die Haut in Felder teilen.
    height = np.zeros((SIZE, SIZE))
    big, _ = cells(150)
    small, edge = cells(260)
    pores = np.clip(1 - big / 0.34, 0, 1) ** 1.5 * np.clip(nose * 1.1 + cheek + chin * 0.6 + forehead * 0.35, 0, 1)
    pores += np.clip(1 - small / 0.36, 0, 1) ** 1.5 * 0.45
    height -= pores * 0.9 * (1 - lips)
    height -= np.clip(1 - (edge - small) / 0.16, 0, 1) * 0.28 * (1 - lips)
    height += (noise(420) - 0.5) * 0.35 + (noise(90) - 0.5) * 0.5
    # Lippen: Rillen quer zum Mund, unregelmässig
    ribs = np.sin((y + warp * 0.8 + (x - 0.64) * (y - 0.47) * 3.0) * 620 + noise(30) * 7) * (0.45 + 0.55 * noise(70))
    height += lips * ribs * 0.85
    # Falten des Alters: Stirn, Krähenfüsse, Nasolabialfalte, unter den Augen. Nur im Relief «age».
    age = np.zeros((SIZE, SIZE))

    def crease(distance: np.ndarray, width: float, mask: np.ndarray) -> None:
        nonlocal age
        age = np.maximum(age, np.exp(-(distance / width) ** 2) * mask)

    for line, strength in ((0.13, 0.7), (0.175, 1.0), (0.22, 0.8)):
        crease(x - line - warp * 1.3 - 0.02 * np.cos(out * 9), 0.0035, bump(x, out, (line, 0), (0.05, 0.17)) * strength)
    for turn in (-0.45, -0.15, 0.15, 0.45):                                # Krähenfüsse: Strahlen vom äusseren Augenwinkel
        a, b = out - 0.205, x - 0.35
        along, off = a * np.cos(turn) + b * np.sin(turn), -a * np.sin(turn) + b * np.cos(turn)
        crease(off + warp * 0.5, 0.0028, np.clip(along * 40, 0, 1) * np.clip((0.075 - along) * 25, 0, 1) * 0.8)
    fold = 0.062 + (x - 0.50) * 0.36                                       # von den Nasenflügeln zu den Mundwinkeln
    crease(out - fold - warp * 0.4, 0.006, np.clip((x - 0.49) * 25, 0, 1) * np.clip((0.68 - x) * 14, 0, 1))
    for line in (0.045, 0.062):
        crease(x - 0.36 - line - 0.35 * (out - 0.14) ** 2 * 8 - warp * 0.4, 0.003, bump(x, out, (0.41, 0.14), (0.05, 0.055)) * 0.6)
    height = height.astype(np.float32)
    dx, dy = np.gradient(height, axis=1), np.gradient(height, axis=0)
    ax, ay = np.gradient(mt.blur(age.astype(np.float32), 1), axis=1), np.gradient(mt.blur(age.astype(np.float32), 1), axis=0)
    fine = np.clip(0.5 - np.dstack([dx, -dy]) * 0.55, 0, 1)
    old = np.clip(0.5 + np.dstack([ax, -ay]) * 3.2, 0, 1)
    edge_fade = np.clip(np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)) * 14, 0, 1)
    cavity = np.clip(pores * 0.8 + lips * np.clip(-ribs, 0, 1) * 0.35, 0, 1)
    mt.save("human_face_detail", np.dstack([0.5 + (fine - 0.5) * edge_fade[..., None], cavity * edge_fade]), is_normal=False)
    mt.save("human_face_age", np.dstack([0.5 + (old - 0.5) * edge_fade[..., None], age * edge_fade]), is_normal=False)


strands()
face_detail()
