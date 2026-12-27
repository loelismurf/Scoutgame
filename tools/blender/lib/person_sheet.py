# Liest ein Figurenblatt (vorn, Seite, hinten nebeneinander, heller Hintergrund) und misst die Figur aus.
# Läuft IN Blender (numpy). Den Körper baut daraus lib/person.py.
#
# Masse in Bildpixeln: x nach rechts ab Körpermitte, y nach unten ab Scheitel, z nach vorn ab Körperachse.
# Voraussetzungen ans Bild: A-Pose (Arme berühren den Körper unter der Achsel nicht), Seitenansicht schaut nach rechts.

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "textures"))
import build_model_textures as mt  # noqa: E402

BACKGROUND_DIFFERENCE: float = 0.07
Recolor = tuple[tuple[int, int], tuple[float, float, float], float, tuple[int, int]]


def smooth(values: np.ndarray, radius: int) -> np.ndarray:
    """Gleitender Mittelwert ohne Verschiebung an den Enden."""
    padded = np.pad(values, radius, mode="edge")
    return np.convolve(padded, np.ones(2 * radius + 1) / (2 * radius + 1), "valid")


def runs(row: np.ndarray, shortest: int = 4) -> list[tuple[int, int]]:
    """Zusammenhängende Stücke einer Bildzeile als (Anfang, Ende)."""
    edges = np.flatnonzero(np.diff(np.concatenate([[0], row.astype(np.int8), [0]])))
    return [(a, b) for a, b in zip(edges[::2], edges[1::2]) if b - a >= shortest]


def flood(seed: np.ndarray, area: np.ndarray) -> np.ndarray:
    """Alles in «area», was mit «seed» zusammenhängt (auf einem Viertel der Auflösung, darum schnell)."""
    height, width = (area.shape[0] // 4) * 4, (area.shape[1] // 4) * 4
    small_area = area[:height, :width].reshape(height // 4, 4, width // 4, 4).mean(axis=(1, 3)) > 0.5
    small_seed = seed[:height, :width].reshape(height // 4, 4, width // 4, 4).any(axis=(1, 3)) & small_area
    small = mt.grow(small_seed, 4000, small_area)
    full = np.zeros_like(area)
    full[:height, :width] = np.kron(small, np.ones((4, 4), dtype=bool))
    return mt.grow(full, 6, area) & area


def shrink(mask: np.ndarray, steps: int) -> np.ndarray:
    return ~mt.grow(~mask, steps)


def dividing_light(lights: np.ndarray) -> float:
    """Helligkeit, die dunkles Haar und helle Haut am besten trennt (Verfahren von Otsu: zwei möglichst klare Gruppen)."""
    counts, edges = np.histogram(lights, 64, (0, 1))
    middles = (edges[1:] + edges[:-1]) / 2
    below, total = np.cumsum(counts), counts.sum()
    summed = np.cumsum(counts * middles)
    contrast = (summed[-1] * below / total - summed) ** 2 / np.maximum(below * (total - below), 1)
    return float(middles[np.argmax(contrast)])


def _has_two_gaps(found: list[tuple[int, int]]) -> bool:
    return len(found) >= 3 and min(b[0] - a[1] for a, b in zip(found, found[1:])) >= 3


class View:
    """Eine Ansicht: Maske, Farben (über den Rand hinaus aufgefüllt) und die Spalte der Körpermitte."""

    def __init__(self, rgb: np.ndarray, mask: np.ndarray) -> None:
        rows = np.flatnonzero(mask.any(axis=1))
        columns = np.flatnonzero(mask.any(axis=0))
        top, bottom = rows[0], rows[-1] + 1
        left, right = max(columns[0] - 12, 0), min(columns[-1] + 13, mask.shape[1])
        self.mask = mask[top:bottom, left:right]
        self.rgb = rgb[top:bottom, left:right]
        self.offset = (left, top)
        self.center: float = 0.0
        self.hair: np.ndarray | None = None      # Haaranteil je Bildpunkt (nur bei umgefärbten Haaren)

    def scale_to(self, height: int) -> None:
        width = round(self.rgb.shape[1] * height / self.rgb.shape[0])
        self.mask = mt.resize(self.mask.astype(np.float32)[..., None], width, height)[..., 0] > 0.5
        self.rgb = mt.resize(self.rgb, width, height)

    def spread_colors(self) -> None:
        inner = ~mt.grow(~self.mask, 3)
        # Helle Papierreste zwischen den Locken am Rand gehören nicht zur Figur (Augen liegen weiter innen).
        near_edge = mt.grow(~self.mask, 14)
        inner &= ~(near_edge & mt.grow(self.rgb.min(axis=2) > 0.80, 2))
        inner &= ~mt.grow(self.rgb.min(axis=2) > 0.965, 2)      # eingeschlossenes Papier, z. B. hinter einem Zopf
        self.rgb = mt.fill(self.rgb, inner)

    def color(self, x: np.ndarray, y: np.ndarray) -> np.ndarray:
        height, width = self.mask.shape
        return mt.sample(self.rgb, np.clip(x + self.center, 0, width - 1.01), np.clip(y, 0, height - 1.01))


    def hair_at(self, x: np.ndarray, y: np.ndarray) -> np.ndarray:
        height, width = self.mask.shape
        return mt.sample(self.hair[..., None], np.clip(x + self.center, 0, width - 1.01), np.clip(y, 0, height - 1.01))[..., 0]


class PersonSheet:
    """Alle Masse einer Figur. «recolor»: Teile umfärben, (Stelle in der Vorderansicht ab
    Körpermitte und Scheitel, neue Farbe, Toleranz, (y von, y bis)). Zeilen ab 0 heissen: Es sind die Haare."""

    def __init__(self, path: Path, recolor: list[Recolor] | None = None) -> None:
        rgb = mt.load(path)[..., :3]
        similar = (1.0 - rgb).max(axis=2) < BACKGROUND_DIFFERENCE
        border = np.zeros_like(similar)
        border[0], border[-1], border[:, 0], border[:, -1] = True, True, True, True
        figure = ~flood(border, similar)
        columns = sorted(sorted(runs(figure.sum(axis=0) > 1, 30), key=lambda run: run[0] - run[1])[:3])
        views = []
        for a, b in columns:
            only = np.zeros_like(figure)
            only[:, a:b] = figure[:, a:b]
            seed = np.zeros_like(figure)
            seed[figure.shape[0] // 2, a:b] = True
            views.append(View(rgb, flood(seed & only, only)))
        self.front, self.side, self.back = views
        self.height: int = self.front.mask.shape[0]
        for view in views:
            view.scale_to(self.height)
        self._measure()
        for change in recolor or []:
            self._recolor(*change)
        for view in views:
            view.spread_colors()

    def _measure(self) -> None:
        mask, high = self.front.mask, self.height
        feet = [runs(mask[y]) for y in range(int(high * 0.9), int(high * 0.97), 4)]
        middle = float(np.mean([(r[0][0] + r[-1][1]) / 2 for r in feet]))
        # Achsel: ab hier liegen Arm, Körper, Arm nebeneinander.
        self.armpit = next(y for y in range(int(high * 0.22), int(high * 0.6))
                           if all(_has_two_gaps(runs(mask[y + i])) for i in range(0, 12, 3)))
        self.body, self.arms = self._separate_arms(mask, middle)
        trunk = [(r[0][0] + r[-1][1]) / 2 for r in (runs(self.body[y]) for y in range(self.armpit + 5, self.armpit + 60, 5))]
        self.front.center = float(np.median(trunk))
        # Schritt oder Rocksaum: ab hier sind es zwei Beine.
        self.split = next(y for y in range(int(high * 0.45), int(high * 0.95))
                          if all(len(runs(self.body[y + i], 12)) >= 2 for i in range(0, 16, 4)))
        back_rows = [runs(self.back.mask[y]) for y in range(int(high * 0.05), int(high * 0.15), 4)]
        self.back.center = float(np.median([(r[0][0] + r[-1][1]) / 2 for r in back_rows]))

        chest = self.side.mask[self.armpit:self.armpit + int(high * 0.08)]
        self.side.center = float(np.mean([(np.flatnonzero(row)[0] + np.flatnonzero(row)[-1]) / 2 for row in chest]))
        self.depth_front = np.array([np.flatnonzero(row)[-1] for row in self.side.mask]) - self.side.center
        self.depth_back = self.side.center - np.array([np.flatnonzero(row)[0] for row in self.side.mask])

        self.outline_left = np.array([np.flatnonzero(row)[0] for row in mask]) - self.front.center
        self.outline_right = np.array([np.flatnonzero(row)[-1] for row in mask]) - self.front.center
        self._ignore_hands()

    def _separate_arms(self, mask: np.ndarray, middle: float) -> tuple[np.ndarray, np.ndarray]:
        """Verfolgt den Rumpf ab der Achsel Zeile für Zeile nach unten; was ihn nie berührt, gehört zu den Armen."""
        body, arms = np.zeros_like(mask), np.zeros_like(mask)
        previous = [run for run in runs(mask[self.armpit]) if run[0] <= middle < run[1]]
        lowest = int(mask.shape[0] * 0.72)                      # tiefer reichen keine Hände
        for y in range(self.armpit, mask.shape[0]):
            current = []
            for a, b in runs(mask[y], 2):
                if any(a < end and b > start for start, end in previous):
                    body[y, a:b] = True
                    current.append((a, b))
                elif y < lowest:
                    arms[y, a:b] = True
            previous = current or previous
        return body, arms

    def _ignore_hands(self) -> None:
        """In der Seitenansicht hängt die Hand vor dem Oberschenkel: Tiefe dort von oben nach unten überbrücken."""
        rows = np.flatnonzero(self.arms.any(axis=1))
        self.hand_bottom = int(rows[-1])
        first, last = self.hand_bottom - int(self.height * 0.13), min(self.hand_bottom + 8, self.height - 1)
        t = np.linspace(0, 1, last - first)
        for depth in (self.depth_front, self.depth_back):
            bridge = depth[first] + (depth[last] - depth[first]) * t
            depth[first:last] = np.minimum(depth[first:last], bridge + 2)

    def _recolor(self, place: tuple[int, int], color: tuple[float, float, float], tolerance: float,
                 rows: tuple[int, int]) -> None:
        """Färbt alles um, was denselben Farbton hat wie die Stelle «place» und nicht viel heller ist.
        Haare (Zeilen ab 0) haben fast den Farbton der Haut: Dort entscheidet _hair_shares."""
        x, y = int(place[0] + self.front.center), place[1]
        sample = np.median(self.front.rgb[y - 5:y + 6, x - 5:x + 6].reshape(-1, 3), axis=0)
        tone = sample / max(sample.max(), 0.02)
        shares, lights, same_tone = [], [], []
        for view in (self.front, self.side, self.back):
            soft = np.dstack([mt.blur(view.rgb[..., i], 1) for i in range(3)])
            light = np.maximum(soft.max(axis=2), 0.02)
            distance = np.abs(soft / light[..., None] - tone).max(axis=2)
            share = np.clip((tolerance - distance) / (tolerance * 0.35), 0, 1)
            share *= np.clip((2.0 - light / sample.max()) / 0.3, 0, 1) * view.mask
            share[:rows[0]] = 0
            share[rows[1]:] = 0
            shares.append(share)
            lights.append(light)
            same_tone.append((distance < tolerance) & view.mask & (np.arange(len(light)) < rows[1])[:, None])
        if rows[0] == 0:
            shares = self._hair_shares(lights, same_tone)
            for view, share in zip((self.front, self.side, self.back), shares):
                view.hair = share.astype(np.float32)
        usual = float(np.median(np.concatenate([light[share > 0.8] for light, share in zip(lights, shares)])))
        power = 0.45 if max(color) > usual * 1.5 else 1.0       # Aufhellen verstärkt sonst jede Falte
        brightest = 1.45 if rows[0] == 0 else 1.8                # am Haaransatz liegt helle Haut darunter: kein weisser Rand
        for view, share in zip((self.front, self.side, self.back), shares):
            light = np.maximum(view.rgb.max(axis=2), 0.02)
            new = np.array(color) * np.clip(light / usual, 0.25, brightest)[..., None] ** power
            view.rgb = np.clip(view.rgb * (1 - share[..., None]) + new * share[..., None], 0, 1).astype(np.float32)

    def _hair_shares(self, lights: list[np.ndarray], same_tone: list[np.ndarray]) -> list[np.ndarray]:
        """Haare und Brauen je Ansicht (0–1), ohne Haut und Augen."""
        limit = dividing_light(np.concatenate([light[tone] for light, tone in zip(lights, same_tone)]))
        shares = []
        for view, light, tone in zip((self.front, self.side, self.back), lights, same_tone):
            dark = tone & (light < limit)
            hair = mt.grow(shrink(dark, 2), 2)                  # ohne dünne Striche wie Mund und Fältchen
            # Augen: das Dunkle, das an Augenweiss grenzt. Die Brauen hängen nicht damit zusammen.
            white = (view.rgb.min(axis=2) > 0.60) & shrink(view.mask, 14) & self._eye_area(view)
            hair &= ~mt.grow(mt.grow(white, 3) & hair, 12, hair)
            hair = shrink(mt.grow(hair, 5), 5) & view.mask      # Glanzlichter gehören dazu
            strands = (light < limit * 1.12) & view.mask & self._strand_area(view)   # dünne Strähnen neben dem Gesicht
            hair |= mt.grow(strands, 1)
            rim = view.mask & ~shrink(view.mask, 8)             # Rand am Scheitel: mit dem Papier gemischt, darum zu hell
            rim[int(self.height * 0.04):] = False
            hair |= rim
            if view is self.back:                               # von hinten ist oben alles Haar
                hair[:int(self.height * 0.10)] |= view.mask[:int(self.height * 0.10)]
            shares.append(np.clip(mt.blur(mt.grow(hair, 1).astype(np.float32), 1), 0, 1) * view.mask)
        return shares

    def _strand_area(self, view: View) -> np.ndarray:
        """Neben dem Gesicht: vorn ausserhalb der Augen, seitlich zwischen Ohr und Auge."""
        y, x = np.mgrid[:view.mask.shape[0], :view.mask.shape[1]] / self.height
        x = x - view.center / self.height
        across = {id(self.front): np.abs(x) > 0.056, id(self.side): (x > 0.006) & (x < 0.04)}.get(id(view), np.zeros_like(view.mask))
        return across & (y > 0.08) & (y < 0.172)

    def _eye_area(self, view: View) -> np.ndarray:
        """Wo Augen sein können (Anteile der Körperhöhe). Ohrringe und Glanz auf dem Haar liegen ausserhalb."""
        y, x = np.mgrid[:view.mask.shape[0], :view.mask.shape[1]] / self.height
        x = x - view.center / self.height
        across = {id(self.front): np.abs(x) < 0.055, id(self.side): x > 0.045}.get(id(view), np.zeros_like(view.mask))
        return across & (y > 0.08) & (y < 0.18)

    def body_run(self, y: int) -> tuple[float, float]:
        """Linker und rechter Rand des Rumpfs (ohne Arme) in dieser Zeile."""
        if y < self.armpit + 2:
            left, right = self.body_run(self.armpit + 2)
            return max(self.outline_left[y], left), min(self.outline_right[y], right)
        found = runs(self.body[min(y, self.height - 1)])
        return found[0][0] - self.front.center, found[-1][1] - self.front.center

    def leg_run(self, y: int, side: int) -> tuple[float, float]:
        """Ränder eines Beins (side −1 = im Bild links). Oberhalb des Schritts reicht es bis zur Mitte."""
        left, right = self.body_run(y)
        if y < self.split + 4:
            return (left, -1.0) if side < 0 else (1.0, right)
        found = runs(self.body[y])
        run = found[0] if side < 0 else found[-1]
        if len(found) == 1:  # Schuhe berühren sich
            return (left, 0.0) if side < 0 else (0.0, right)
        return run[0] - self.front.center, run[1] - self.front.center

    def across(self, point: np.ndarray, direction: np.ndarray, farthest: float) -> float:
        """Wie weit die Figur von «point» aus in Richtung «direction» reicht (nur Vorderansicht)."""
        reach = 0.0
        mask = self.front.mask
        while reach < farthest:
            x, y = point + direction * (reach + 1.0)
            column, row = int(round(x + self.front.center)), int(round(y))
            if not (0 <= row < mask.shape[0] and 0 <= column < mask.shape[1]) or not mask[row, column]:
                break
            reach += 1.0
        return reach

    def bake(self, grid: np.ndarray, width: int, height: int, use_side: bool, side_from: float = 0.0,
             inset: float = 0.97, temples: float = 0.0) -> np.ndarray:
        """Textur eines Körperteils: Das Netz «grid» (Reihen, Seiten, xyz) wird fein unterteilt, und jeder Punkt holt
        seine Farbe aus der Ansicht, die ihn am besten zeigt. Die Seitenansicht gilt erst unterhalb von «side_from»
        (darüber hängt der Arm davor). inset zieht die Farben etwas vom Umriss weg.
        temples: Oberhalb dieser Zeile (Schläfen, Haare) gilt seitlich früher die Seitenansicht."""
        closed = np.concatenate([grid[:, -2:-1], grid, grid[:, 1:2]], axis=1)  # rundum geschlossen
        around = np.gradient(closed, axis=1)[:, 1:-1]
        normal = np.cross(np.gradient(grid, axis=0), around)
        normal /= np.maximum(np.linalg.norm(normal, axis=2, keepdims=True), 1e-6)
        outward = grid - grid.mean(axis=1, keepdims=True)
        if (normal * outward).sum() < 0:
            normal = -normal
        x, y = np.meshgrid(np.linspace(0, grid.shape[1] - 1.001, width), np.linspace(0, grid.shape[0] - 1.001, height))
        points = mt.sample(grid.astype(np.float32), x, y)
        normal = mt.sample(normal.astype(np.float32), x, y)
        px, py, pz = points[..., 0], points[..., 1], points[..., 2]
        nx, nz = np.abs(normal[..., 0]), normal[..., 2]
        share = np.clip(0.5 + nz * 1.6, 0, 1)
        flat = nz / np.maximum(np.hypot(nx, nz), 1e-6)
        edge = 0.35 + 0.22 * np.clip((temples - py) / 10.0, 0, 1)
        from_front, from_back = np.clip((flat - edge) / 0.13, 0, 1), np.clip((-flat - 0.40) / 0.25, 0, 1)
        side = np.clip((py - side_from) / 12.0, 0, 1) * use_side
        weights = [from_front * side + share * (1 - side), from_back * side + (1 - share) * (1 - side),
                   (1 - from_front - from_back) * side]
        middle = px.mean(axis=1, keepdims=True)
        px = middle + (px - middle) * inset
        colors = [self.front.color(px, py), self.back.color(-px, py), self.side.color(pz, py)]
        if temples > 0 and self.front.hair is not None:
            colors[2] = self._hair_over_temples(colors[2], px, py, pz, temples)
        total = np.maximum(sum(weights), 1e-6)
        return sum(c * (w / total)[..., None] for c, w in zip(colors, weights))

    def _hair_over_temples(self, color: np.ndarray, px: np.ndarray, py: np.ndarray, pz: np.ndarray, temples: float) -> np.ndarray:
        """Zeigt die Vorderansicht an der Schläfe Haar und die Seitenansicht Haut, gewinnt das Haar: Die Strähnen kommen
        von etwas weiter hinten aus der Seitenansicht. Sonst bleibt zwischen beiden ein Hautstreifen."""
        wanted = self.front.hair_at(px, py) * np.clip((temples + 4 - py) / 8.0, 0, 1)
        missing = wanted * np.clip((1 - self.side.hair_at(pz, py)) * 3, 0, 1)
        shift = np.zeros(len(py))                               # je Zeile gleich weit, sonst reissen die Strähnen
        for step in range(60, 0, -4):
            enough = np.where(missing > 0.5, self.side.hair_at(pz - step, py) > 0.95, True).all(axis=1)
            shift = np.where(enough, step, shift)
        shift = smooth(np.where((missing > 0.5).any(axis=1) & (shift == 0), 60, shift), 6)[:, None]
        return color * (1 - missing[..., None]) + self.side.color(pz - shift, py) * missing[..., None]
