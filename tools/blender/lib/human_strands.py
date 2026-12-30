# Haare und Bärte aus einzelnen Strähnen, dazu weiche Schatten in den Eckenfarben (E-118).
#
# Eine Strähne ist eine schmale, gebogene Karte mit dem Bild human_strands.png (tools/textures/build_human_details.py).
# - over_hair(): legt Strähnen über eine Frisur aus der Fotovorlage. Sie folgen den Haaren auf dem Foto. Am Haaransatz
#   wachsen feine Haare direkt aus der Haut, darum endet die Frisur nicht mehr mit einer Kante.
# - beard(): Bart aus kurzen Strähnen.
# - shade(): dunkelt Haut und Kleider ab, wo wenig Licht hinkommt (unter dem Kinn, am Kragen, in den Achseln).

import math
from dataclasses import dataclass

import bpy
import human as hm
import model_export as mx
import model_shapes as ms
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

MATERIAL: str = "human_strands"
DENSE, FINE, BEARD, CURLS = 0, 1, 2, 3               # Reihen in human_strands.png


@dataclass
class Style:
    count: int                                       # Strähnen
    long: float                                      # Länge (m)
    wide: float                                      # Breite (m)
    lift: float                                      # so weit stehen die Spitzen ab (m)
    row: int = DENSE
    wild: float = 0.15                               # wie stark die Richtung schwankt (rad)
    tied: bool = False                               # nach hinten gebunden statt vom Wirbel weg


STYLES: dict[str, Style] = {
    "short": Style(1900, 0.030, 0.0055, 0.0035), "messy": Style(2100, 0.042, 0.0060, 0.007, wild=0.28),
    "curly_short": Style(1700, 0.026, 0.011, 0.009, CURLS, 0.5), "side": Style(1600, 0.060, 0.0070, 0.003),
    "bob": Style(1500, 0.085, 0.0075, 0.003), "bob_light": Style(1500, 0.080, 0.0075, 0.003), "long": Style(1700, 0.11, 0.0080, 0.004),
    "ponytail": Style(1600, 0.075, 0.0065, 0.003, tied=True), "braid": Style(1500, 0.055, 0.0060, 0.003, tied=True),
    "afro": Style(2100, 0.030, 0.017, 0.016, CURLS, 1.2)}


class Cards:
    """Sammelt Karten und macht daraus ein Netz."""

    def __init__(self, seed: int) -> None:
        self.rng = np.random.default_rng(seed)
        self.points: list[np.ndarray] = []
        self.normals: list[np.ndarray] = []
        self.uvs: list[np.ndarray] = []
        self.tones: list[np.ndarray] = []

    def add(self, line: list[np.ndarray], normals: list[np.ndarray], wide: float, row: int, tone: np.ndarray) -> None:
        line, normals = np.array(line), np.array(normals)
        along = np.gradient(line, axis=0)
        side = np.cross(along, normals)
        side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-9)
        column, mirrored = self.rng.integers(8), self.rng.random() < 0.5
        t = np.linspace(0.01, 0.985, len(line))
        left, right = (column + 0.02) / 8, (column + 0.98) / 8
        if mirrored:
            left, right = right, left
        half = side * wide / 2
        # leicht gewölbt: Die Ränder schauen etwas zur Seite, so bricht das Licht an jeder Strähne anders
        self.points.append(np.stack([line - half, line + half], axis=1))
        self.normals.append(np.stack([normals - side * 0.45, normals + side * 0.45], axis=1))
        self.uvs.append(np.stack([np.stack([np.full(len(t), left), (row + t) / 4], 1), np.stack([np.full(len(t), right), (row + t) / 4], 1)], axis=1))
        self.tones.append(np.broadcast_to(tone, (len(line), 2, 3)))

    def build(self, name: str, weights: np.ndarray | None = None) -> bpy.types.Object:
        """weights: Knochengewichte je Karte; ohne Angabe hängt alles am Kopf."""
        points, faces, start = [], [], 0
        for card in self.points:
            points.append(card.reshape(-1, 3))
            faces += [(start + 2 * i, start + 2 * i + 1, start + 2 * i + 3, start + 2 * i + 2) for i in range(len(card) - 1)]
            start += 2 * len(card)
        places = np.concatenate(points)
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([tuple(p) for p in places], [], faces)
        mesh.materials.append(ms.named_material(MATERIAL))
        corners = np.array(faces).ravel()
        uvs = np.concatenate([u.reshape(-1, 2) for u in self.uvs])[corners]
        tones = np.concatenate([t.reshape(-1, 3) for t in self.tones])[corners]
        mesh.uv_layers.new(name="UVMap").data.foreach_set("uv", uvs.astype(np.float32).ravel())
        mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER").data.foreach_set(
            "color", np.column_stack([np.clip(tones, 0, 1), np.ones(len(tones))]).astype(np.float32).ravel())
        mesh.shade_smooth()
        normals = np.concatenate([n.reshape(-1, 3) for n in self.normals])
        mesh.normals_split_custom_set_from_vertices(normals / np.linalg.norm(normals, axis=1, keepdims=True))
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        if weights is None:
            table = np.zeros((len(places), len(hm.BONES)))
            table[:, hm.BONES.index("Head")] = 1
        else:
            table = np.repeat(weights, [2 * len(card) for card in self.points], axis=0)
        hm.set_weights(obj, table)
        return obj


def _photo(name: str) -> np.ndarray:
    image = bpy.data.images.load(str(mx.REPO_ROOT / f"assets/textures/models/{name}.png"))
    wide, high = image.size
    pixels = np.empty(wide * high * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    bpy.data.images.remove(image)
    return pixels.reshape(high, wide, 4)[::2, ::2]                    # Zeile 0 = unten, wie v


def _brightness(photo: np.ndarray) -> np.ndarray:
    """So hell zeigt human_hair.gdshader das Foto (1 = Haarfarbe), über einige Haare gemittelt."""
    known, light = (photo[..., 3] > 0.5).astype(np.float32), photo[..., 0]
    light = np.where(light <= 0.04045, light / 12.92, ((light + 0.055) / 1.055) ** 2.4) * known
    for axis in (0, 1):
        light = sum(np.roll(light, step, axis) for step in range(-6, 7))
        known = sum(np.roll(known, step, axis) for step in range(-6, 7))
    return np.clip((light / np.maximum(known, 1e-3) * 3.0) ** 0.9, 0.35, 1.5)


def _strand_angle(photo: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Verlauf der Haare auf dem Foto als Winkel (u, v) und die Deckkraft."""
    light, cover = photo[..., 0], photo[..., 3]
    dy, dx = np.gradient(light)
    inside = cover > 0.6
    dx, dy = dx * inside, dy * inside

    def soft(field: np.ndarray) -> np.ndarray:
        for axis in (0, 1):
            for _ in range(2):
                total = np.cumsum(np.pad(field, [(9, 8) if a == axis else (0, 0) for a in (0, 1)]), axis=axis)
                field = np.take(total, range(17, total.shape[axis]), axis) - np.take(total, range(0, total.shape[axis] - 17), axis)
                field = np.pad(field, [(0, light.shape[a] - field.shape[a]) for a in (0, 1)])
        return field

    angle = 0.5 * np.arctan2(2 * soft(dx * dy), soft(dx * dx) - soft(dy * dy)) + math.pi / 2
    return angle, cover


class Hairdo:
    """Eine Frisur: Fläche, Verlauf der Haare und wo sie aussen ist."""

    def __init__(self, obj: bpy.types.Object, photo_name: str, body: hm.Body, tied: bool) -> None:
        mesh = obj.data
        mesh.calc_loop_triangles()
        count = len(mesh.loop_triangles)
        self.points = hm.coordinates(mesh.vertices)
        table, loops = np.empty(count * 3, dtype=np.int32), np.empty(count * 3, dtype=np.int32)
        mesh.loop_triangles.foreach_get("vertices", table)
        mesh.loop_triangles.foreach_get("loops", loops)
        self.triangles, loops = table.reshape(-1, 3), loops.reshape(-1, 3)
        uvs = np.empty(len(mesh.loops) * 2, dtype=np.float32)
        mesh.uv_layers.active.data.foreach_get("uv", uvs)
        self.uvs = uvs.reshape(-1, 2)[loops]
        photo = _photo(photo_name)
        angle, self.cover = _strand_angle(photo)
        self.bright = _brightness(photo)
        p, uv = self.points[self.triangles], self.uvs
        edges, flat = p[:, 1:] - p[:, :1], uv[:, 1:] - uv[:, :1]
        det = flat[:, 0, 0] * flat[:, 1, 1] - flat[:, 0, 1] * flat[:, 1, 0]
        det = np.where(np.abs(det) < 1e-12, 1e-12, det)[:, None]
        pu = (edges[:, 0] * flat[:, 1, 1:2] - edges[:, 1] * flat[:, 0, 1:2]) / det
        pv = (edges[:, 1] * flat[:, 0, 0:1] - edges[:, 0] * flat[:, 1, 0:1]) / det
        turn = angle[self._pixel(uv.mean(1))]
        along = pu * np.cos(turn)[:, None] + pv * np.sin(turn)[:, None]
        self.area = np.linalg.norm(np.cross(edges[:, 0], edges[:, 1]), axis=1) / 2
        head = body.points["body"][hm.share("Head") > 0.95]
        self.middle = (head.min(0) + head.max(0)) / 2
        self.size = np.ptp(head[:, 2])
        centre = p.mean(1)
        flow = self.flow(centre, tied)
        along *= np.sign((along * flow).sum(1, keepdims=True) + 1e-12)
        along /= np.maximum(np.linalg.norm(along, axis=1, keepdims=True), 1e-12)
        # Mittel je Punkt, damit benachbarte Strähnen nicht springen
        smooth = np.zeros_like(self.points)
        for corner in range(3):
            np.add.at(smooth, self.triangles[:, corner], along * self.area[:, None])
        self.along = smooth / np.maximum(np.linalg.norm(smooth, axis=1, keepdims=True), 1e-12)
        self.tree = BVHTree.FromPolygons([tuple(q) for q in self.points], [tuple(int(i) for i in t) for t in self.triangles])

    def _pixel(self, uv: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
        high, wide = self.cover.shape
        return np.clip((uv[..., 1] * high).astype(int), 0, high - 1), np.clip((uv[..., 0] * wide).astype(int), 0, wide - 1)

    def outward(self, p: np.ndarray) -> np.ndarray:
        """Richtung weg vom Kopf, weiter unten weg von der Achse des Halses."""
        centre = np.broadcast_to(self.middle, p.shape).copy()
        centre[..., 2] = np.minimum(p[..., 2], self.middle[2])
        way = p - centre
        return way / np.maximum(np.linalg.norm(way, axis=-1, keepdims=True), 1e-9)

    def flow(self, p: np.ndarray, tied: bool) -> np.ndarray:
        """Ungefähre Wuchsrichtung; sie entscheidet nur, wo Wurzel und Spitze sind."""
        if tied:
            knot = self.middle + np.array([0, -0.62, 0.12]) * self.size
            free = (p[:, 1] < knot[1] + 0.02) | (p[:, 2] < self.middle[2] - 0.55 * self.size)
            return np.where(free[:, None], np.array([0, 0, -1.0]), knot - p)
        whorl = self.middle + np.array([0, -0.22, 0.52]) * self.size
        return (p - whorl) / self.size + np.array([0, 0, -0.35])

    def at(self, place: np.ndarray) -> tuple[np.ndarray, np.ndarray, np.ndarray, float]:
        """Nächster Punkt auf der Frisur, dort Normale (nach aussen), Verlauf und Deckkraft des Fotos."""
        spot, normal, index, _ = self.tree.find_nearest(Vector(place))
        spot, normal = np.array(spot), np.array(normal)
        if normal @ self.outward(spot[None])[0] < 0:
            normal = -normal
        corners = self.triangles[index]
        near = 1 / (np.linalg.norm(self.points[corners] - spot, axis=1) + 1e-4)
        uv = (self.uvs[index] * (near / near.sum())[:, None]).sum(0)
        return spot, normal, (self.along[corners] * near[:, None]).sum(0), float(self.cover[self._pixel(uv)])

    def samples(self, count: int, rng: np.random.Generator) -> tuple[np.ndarray, np.ndarray]:
        """Zufällige Punkte auf der äussersten Lage der Frisur, wo das Foto Haare zeigt, und die Helligkeit dort."""
        picked = rng.choice(len(self.area), int(count * 2.6), p=self.area / self.area.sum())
        share = rng.dirichlet((1, 1, 1), len(picked))
        places = (self.points[self.triangles[picked]] * share[..., None]).sum(1)
        pixel = self._pixel((self.uvs[picked] * share[..., None]).sum(1))
        shown = self.cover[pixel] > 0.5
        out = self.outward(places)
        free = np.array([self.tree.ray_cast(Vector(p + o * 0.004), Vector(o), 0.05)[0] is None for p, o in zip(places, out)])
        return places[shown & free][:count], self.bright[pixel][shown & free][:count]


def _is_smooth(line: list[np.ndarray]) -> bool:
    """Falsch, wenn die Strähne einen Knick hat (sie ist über einen Rand der Frisur gerutscht)."""
    ways = np.diff(np.array(line[1:]), axis=0)
    ways /= np.maximum(np.linalg.norm(ways, axis=1, keepdims=True), 1e-9)
    return bool(((ways[1:] * ways[:-1]).sum(1) > 0.72).all())


def _turned(way: np.ndarray, normal: np.ndarray, angle: float) -> np.ndarray:
    way = way - normal * (way @ normal)
    way /= max(np.linalg.norm(way), 1e-9)
    return way * math.cos(angle) + np.cross(normal, way) * math.sin(angle)


def over_hair(obj: bpy.types.Object, style: str, body: hm.Body, color: tuple[float, float, float], has_hat: bool = False) -> bpy.types.Object:
    """Strähnen über der Frisur obj (gebaut aus hair_<style>)."""
    look, cards = STYLES[style], Cards(len(style) * 31 + 7)
    rng, hairdo = cards.rng, Hairdo(obj, "human_hair_" + style, body, STYLES[style].tied)
    scale = hairdo.size / 0.235                                       # Kinder haben kleinere Köpfe
    tone = np.array(color)
    top = hairdo.middle[2] + 0.12 * hairdo.size                       # darüber sitzt ein Hut
    steps = 4 if look.long > 0.04 else 3
    for root, bright in zip(*hairdo.samples(look.count, rng)):
        if has_hat and root[2] > top:
            continue
        angle, long = rng.normal(0, look.wild), look.long * scale * rng.uniform(0.65, 1.25)
        line, normals, place = [], [], root
        for step in range(steps + 1):
            spot, normal, along, cover = hairdo.at(place)
            if cover < 0.45:
                break                                                 # hier läuft die Frisur auf dem Foto aus
            high = (-0.0015 + look.lift * scale * (step / steps) ** 1.4 * rng.uniform(0.6, 1.2)) if step else -0.0015
            if has_hat:
                high = min(high, 0.0015)
            line.append(spot + normal * high)
            normals.append(normal)
            if np.linalg.norm(along) < 1e-6:
                break
            place = spot + _turned(along, normal, angle) * long / steps
        if len(line) > 2 and _is_smooth(line):
            cards.add(line, normals, look.wide * scale * rng.uniform(0.7, 1.2), FINE if look.row == DENSE and rng.random() < 0.3 else look.row, tone * bright ** (1 / 2.2) * rng.uniform(0.92, 1.09))
    if not has_hat:
        _hairline(cards, hairdo, body, tone, look, scale)
    return cards.build("Hair_Strands")


def along_locks(paths: list[tuple[np.ndarray, float, float, float]], name: str, body: hm.Body, curly: bool = False) -> bpy.types.Object | None:
    """Einzelne Haare auf den Strähnen einer Frisur aus player_hair.py. paths: Pfad am Körper (Meter), Breite und Dicke der Strähne
    (Meter) und Helligkeit. Jede Strähne bekommt einige Karten nebeneinander, die ihr folgen und an der Spitze auslaufen."""
    if not paths:
        return None
    cards = Cards(len(name) * 53 + 11)
    rng = cards.rng
    head = body.points["body"][hm.share("Head") > 0.95]
    middle = (head.min(0) + head.max(0)) / 2
    for path, wide, thick, shade in paths:
        long = float(np.linalg.norm(np.diff(path, axis=0), axis=1).sum())
        if long < 0.012:
            continue
        steps = int(np.clip(round(long / 0.022), 3, 11))
        t = np.linspace(0, 1, steps + 1)
        line = np.stack([np.interp(t, np.linspace(0, 1, len(path)), path[:, c]) for c in range(3)], axis=1)
        centre = np.broadcast_to(middle, line.shape).copy()
        centre[:, 2] = np.minimum(line[:, 2], middle[2])
        out = line - centre
        along = np.gradient(line, axis=0)
        along /= np.maximum(np.linalg.norm(along, axis=1, keepdims=True), 1e-9)
        out -= along * (out * along).sum(1, keepdims=True)
        out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)
        side = np.cross(along, out)
        count = int(np.clip(round(wide / 0.0055), 2, 6))
        for n in range(count):
            place = ((n + 0.5) / count * 2 - 1) * 0.55 * wide + rng.normal(0, 0.10) * wide
            spread = place * (0.8 + 0.55 * t) + rng.normal(0, 0.12) * wide * t ** 2
            high = thick * rng.uniform(0.55, 0.95) + 0.0012 + rng.uniform(0, 0.0035) * t ** 1.5
            row = CURLS if curly else FINE if rng.random() < 0.3 else DENSE
            cards.add(list(line + side * spread[:, None] + out * np.broadcast_to(high, t.shape)[:, None]), list(out), wide * rng.uniform(0.42, 0.70), row,
                      np.full(3, min(shade, 1.0) * rng.uniform(0.70, 1.0)))
    return cards.build("Hair_Strands") if cards.points else None


def _hairline(cards: Cards, hairdo: Hairdo, body: hm.Body, tone: np.ndarray, look: Style, scale: float) -> None:
    """Feine Haare, die am Rand der Frisur aus der Haut wachsen und in sie hineinlaufen."""
    rng, skin = cards.rng, body.points["body"]
    out = hm.normals(skin)
    faces = np.nonzero((hm.TOPOLOGY["pieces"] == hm.HEAD))[0]
    corners = hm.CORNERS[faces]
    rest = hm.Wear.rest[corners].mean(1)
    faces = corners[(~hm.TOPOLOGY["ears"][corners].any(1)) & ((rest[:, 1] > 7.35) | (rest[:, 2] < 0.35)) & (hm.share("Head")[corners].min(1) > 0.6)]
    size = np.linalg.norm(np.cross(skin[faces[:, 1]] - skin[faces[:, 0]], skin[faces[:, 2]] - skin[faces[:, 0]]), axis=1)
    picked = rng.choice(len(faces), 26000, p=size / size.sum())
    share = rng.dirichlet((1, 1, 1, 1), len(picked))
    places = (skin[faces[picked]] * share[..., None]).sum(1)
    normals = (out[faces[picked]] * share[..., None]).sum(1)
    left = 900
    for place, normal in zip(places, normals):
        if hairdo.tree.ray_cast(Vector(place - normal * 0.003), Vector(normal), 0.045)[0] is not None:
            continue                                                  # liegt schon unter der Frisur
        spot, _, along, cover = hairdo.at(place)
        far = float(np.linalg.norm(spot - place))
        if cover < 0.3 or (along @ (spot - place)) < 0.05 * far * np.linalg.norm(along):
            continue                                                  # hier hängen Spitzen über die Haut (Fransen), hier wächst nichts
        if far > 0.007 * scale or rng.random() < far / (0.007 * scale):
            continue
        # von der Haut in die Frisur hinein, dort weiter mit ihren Haaren
        long = far + rng.uniform(0.009, 0.018) * scale
        towards = (spot - place) / max(far, 1e-6)
        way = _turned(towards * 0.8 + along / max(np.linalg.norm(along), 1e-9), normal, rng.normal(0, 0.22))
        line = [place - normal * 0.0008, place + way * long * 0.5 + normal * 0.0020, place + way * long + normal * 0.0036]
        cards.add(line, [normal] * 3, 0.0055 * scale, FINE, tone * rng.uniform(0.66, 0.92))
        left -= 1
        if left == 0:
            break


def beard(body: hm.Body, kind: str, color: tuple[float, float, float], length: float) -> bpy.types.Object:
    """Bart. length: Haarlänge am Kinn in Metern. kind: «full», «stubble» oder «moustache»."""
    cards = Cards(97)
    rng, skin, rest = cards.rng, body.points["body"], hm.Wear.rest
    out = hm.normals(skin)
    corners = hm.CORNERS[hm.TOPOLOGY["pieces"] == hm.HEAD]
    corners = corners[rest[corners].mean(1)[:, 2] > 0.3]
    thick = hm.beard_area(rest[:13380], kind) * ~hm.TOPOLOGY["ears"]
    size = np.linalg.norm(np.cross(skin[corners[:, 1]] - skin[corners[:, 0]], skin[corners[:, 2]] - skin[corners[:, 0]]), axis=1)
    count = {"full": 5200, "stubble": 7000, "moustache": 1100}[kind]
    picked = rng.choice(len(corners), count, p=size * (thick[corners].max(1) > 0.02) / (size * (thick[corners].max(1) > 0.02)).sum())
    weights = []
    for index in picked:
        row, share = corners[index], rng.dirichlet((1, 1, 1, 1))
        dense = share @ thick[row]
        if rng.random() > dense * 1.5:
            continue
        place, normal, there = share @ skin[row], share @ out[row], share @ rest[row]
        normal /= np.linalg.norm(normal)
        aside = np.clip(there[0] / 0.25, -1, 1)
        above = there[1] > 6.62 and abs(there[0]) < 0.42              # Schnauz: von der Mitte nach aussen
        way = np.array([-aside * (0.9 if above else 0.10), 0.12, -0.75 if above else -1.0]) + rng.normal(0, 0.16, 3)
        way = _turned(way, normal, 0.0)
        long = length * (0.7 if above else 0.55 + 0.45 * float(np.clip((6.75 - there[1]) / 0.5, 0, 1))) * (0.45 + 0.55 * dense)
        long = max(long * rng.uniform(1.0, 1.7), 0.0032)
        rise = 0.35 if kind == "stubble" else 0.50
        middle = place + (way * 0.55 + normal * rise * 0.7) * long
        tip = place + (way * 1.0 + normal * rise + np.array([0, 0, -0.25])) * long
        line = [place - normal * 0.0008, tip] if kind == "stubble" else [place - normal * 0.0008, middle, tip]
        cards.add(line, [normal] * len(line), max(0.0034, min(0.0065, long * 0.7)), BEARD, np.array(color) * rng.uniform(0.8, 1.25))
        weights.append(share @ hm.TOPOLOGY["weights"][row])
    return cards.build("Beard", np.array(weights))


def _directions(count: int) -> np.ndarray:
    """Gleichmässig verteilte Richtungen über einer Fläche, nach dem Kosinus gewichtet (z = Normale)."""
    index = np.arange(count) + 0.5
    radius, angle = np.sqrt(index / count), index * 2.399963
    return np.stack([radius * np.cos(angle), radius * np.sin(angle), np.sqrt(1 - radius ** 2)], axis=1)


def shade(objects: list[bpy.types.Object], reach: float = 0.07, rays: int = 28, strength: float = 0.85, others: list[bpy.types.Object] | None = None) -> None:
    """Dunkelt die Eckenfarben von objects ab, wo andere Flächen (objects und others) nahe sind."""
    tree, ways = hm.tree_of(objects + (others or [])), _directions(rays)
    for obj in objects:
        mesh, points = obj.data, hm.coordinates(obj.data.vertices)
        normals = np.empty(len(points) * 3, dtype=np.float32)
        mesh.vertices.foreach_get("normal", normals)
        normals = normals.reshape(-1, 3)
        side = np.cross(normals, np.where(np.abs(normals[:, 2:]) < 0.9, [[0, 0, 1.0]], [[1.0, 0, 0]]))
        side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-9)
        up = np.cross(normals, side)

        def seen(i: int, facing: float) -> float:
            """So viel Umgebungslicht kommt an Punkt i (0–1). facing −1 = auf der Rückseite."""
            start, hidden = Vector(points[i] + normals[i] * 0.0015 * facing), 0.0
            for way in side[i] * ways[:, :1] + up[i] * ways[:, 1:2] + normals[i] * ways[:, 2:] * facing:
                far = tree.ray_cast(start, Vector(way), reach)[3]
                if far is not None:
                    hidden += 1 - far / reach
            return 1 - strength * hidden / rays

        light = np.array([seen(i, 1.0) for i in range(len(points))])
        for i in np.nonzero(light < 0.45)[0]:                         # dünne Teile (Schürze, Tasche) schauen manchmal nach innen
            light[i] = max(light[i], seen(i, -1.0))
        corners = np.empty(len(mesh.loops), dtype=np.int32)
        mesh.loops.foreach_get("vertex_index", corners)
        layer = mesh.color_attributes["Color"].data
        tones = np.empty(len(corners) * 4, dtype=np.float32)
        layer.foreach_get("color", tones)
        tones = tones.reshape(-1, 4)
        # Eckenfarben sind sRGB. Rot sinkt am wenigsten: In den Schatten der Haut und des Stoffs scheint warmes Licht.
        tones[:, :3] *= np.clip(light, 0.05, 1)[corners][:, None] ** (np.array([0.80, 1.0, 1.05]) / 2.2 * 1.35)
        layer.foreach_set("color", tones.ravel())
