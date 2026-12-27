# Formen mit Texturen für die Blender-Skripte (läuft IN Blender). Ergänzt model_export.py:
# dort sind Szene, Palette und Export, hier entstehen Bretter, Stämme, Steine und Blattkarten.
#
# Ein Modell besteht aus einem oder mehreren «Part»: einer Liste von Flächen mit Ecken, Textur-Koordinaten (UV),
# Vertex-Farben und – beim Laub – eigenen Normalen. part.build("Name") macht daraus ein Blender-Objekt.
#
# Material = Dateiname in assets/materials/models/ (z. B. «planks»). Godot setzt es beim Import ein
# (tools/import/model_import.gd). Achsen wie in Blender: Z oben, Vorderseite +Y.

import math
import random
from collections.abc import Callable

import atlas_cells
import bmesh
import bpy
import model_export as mx
from mathutils import Matrix, Vector
from mathutils import noise as math_noise

## Die Brettertextur zeigt 6 Bretter nebeneinander; eine Wiederholung ist so viele Meter hoch.
PLANK_STRIPS: int = 6
PLANK_TILE: float = 1.5
WHITE: tuple[float, float, float] = (1.0, 1.0, 1.0)
## Die Bruchsteintextur zeigt eine 2 × 2 m grosse Mauerfläche, passend zum Raster der Mauerteile.
RUBBLE_TILE: float = 2.0
MOSS_TINT: tuple[float, float, float] = (0.55, 0.72, 0.24)

Color = tuple[float, float, float]


## Farben von gestrichenem Blech (prop_shapes.py trägt seine ein).
LACQUERED: list[Color] = []


def tinted(color: Color) -> str:
    """Material für eine freie Farbe: gestrichenes Blech, blankes Metall (mittleres Grau) oder glatt (Obst, Keramik, Kunststoff)."""
    if color in LACQUERED:
        return "lacquer"
    light = [max(c, 0.0) ** (1 / 2.2) for c in color]
    is_grey = (max(light) - min(light)) / max(max(light), 0.01) < 0.22
    return "metal" if is_grey and 0.24 < max(light) < 0.84 else "smooth"


class Part:
    """Sammelt Flächen. Jede Fläche: Punkte, UVs, Material, Farbe(n) und optional Normalen pro Ecke."""

    def __init__(self) -> None:
        self.points: list[Vector] = []
        self.faces: list[tuple[int, ...]] = []
        self.uvs: list[tuple[float, float]] = []
        self.colors: list[Color] = []
        self.normals: list[Vector | None] = []
        self.materials: list[str] = []
        self.face_materials: list[int] = []

    def face(self, points: list[Vector], uvs: list[tuple[float, float]], material: str,
             colors: Color | list[Color] = WHITE, normals: list[Vector] | None = None) -> None:
        if material == "tinted":
            material = tinted(colors[0] if isinstance(colors, list) else colors)
        first = len(self.points)
        self.points.extend(Vector(p) for p in points)
        self.faces.append(tuple(range(first, first + len(points))))
        self.uvs.extend(uvs)
        self.colors.extend(colors if isinstance(colors, list) else [colors] * len(points))
        self.normals.extend(normals if normals is not None else [None] * len(points))
        if material not in self.materials:
            self.materials.append(material)
        self.face_materials.append(self.materials.index(material))

    def _part_backs(self) -> None:
        """Rückseiten auf denselben Punkten (Blätter, Riemen, Stoff) um einen halben Millimeter versetzen.
        Sonst löscht Blender beim Verschmelzen der Ecken eine der beiden Seiten."""
        seen: set[frozenset] = set()
        for corners in self.faces:
            points = [self.points[i] for i in corners]
            key = frozenset(tuple(round(value, 4) for value in p) for p in points)
            if key in seen and len(points) > 2:
                normal = (points[1] - points[0]).cross(points[-1] - points[0])
                if normal.length > 0:
                    for i in corners:
                        self.points[i] = self.points[i] + normal.normalized() * 0.0005
            seen.add(key)

    def _soft_normals(self, smooth_angle: float) -> list[Vector]:
        """Weiche Normalen für alle Ecken ohne eigene (Topf unter einer Pflanze): Mittel der Nachbarflächen, die flacher als der Winkel liegen."""
        limit = math.cos(math.radians(smooth_angle))
        flat: list[Vector] = []
        around: dict[tuple, list[int]] = {}
        for index, corners in enumerate(self.faces):
            normal = Vector()
            for i in range(1, len(corners) - 1):
                normal += (self.points[corners[i]] - self.points[corners[0]]).cross(self.points[corners[i + 1]] - self.points[corners[0]])
            flat.append(normal)
            if self.normals[corners[0]] is None:
                for corner in corners:
                    around.setdefault(tuple(round(value, 4) for value in self.points[corner]), []).append(index)
        result = [n if n is not None else Vector((0, 0, 0)) for n in self.normals]
        for index, corners in enumerate(self.faces):
            if self.normals[corners[0]] is not None or flat[index].length < 1e-12:
                continue
            own = flat[index].normalized()
            for corner in corners:
                near = [flat[k] for k in around[tuple(round(value, 4) for value in self.points[corner])] if flat[k].length > 0 and flat[k].normalized().dot(own) > limit]
                total = sum(near, Vector())
                result[corner] = total.normalized() if total.length > 0 else own
        return result

    def build(self, name: str, smooth_angle: float = 40.0) -> bpy.types.Object:
        """Erzeugt das Objekt. Kanten flacher als «smooth_angle» Grad werden weich schattiert."""
        self._part_backs()
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.points, [], self.faces)
        for material in self.materials:
            mesh.materials.append(named_material(material))
        mesh.polygons.foreach_set("material_index", self.face_materials)
        uv_layer = mesh.uv_layers.new(name="UVMap")
        uv_layer.data.foreach_set("uv", [value for uv in self.uvs for value in uv])
        color_layer = mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
        color_layer.data.foreach_set("color", [value for c in self.colors for value in (*c, 1.0)])
        custom = any(n is not None for n in self.normals)
        if not custom:
            _merge_corners(mesh)
            mesh.shade_smooth()
            mesh.set_sharp_from_angle(angle=math.radians(smooth_angle))
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        if custom:
            mesh.shade_smooth()
            mesh.normals_split_custom_set(self._soft_normals(smooth_angle))
        mesh.validate()
        return obj


def named_material(name: str) -> bpy.types.Material:
    """Material-Platzhalter: Godot ersetzt es beim Import durch assets/materials/models/<name>.tres."""
    material = bpy.data.materials.get(name)
    if material is None:
        material = bpy.data.materials.new(name)
    return material


def _merge_corners(mesh: bpy.types.Mesh) -> None:
    work = bmesh.new()
    work.from_mesh(mesh)
    bmesh.ops.remove_doubles(work, verts=work.verts, dist=0.0001)
    work.to_mesh(mesh)
    work.free()


# ---------------------------------------------------------------------------------------------- Holz

def board(part: Part, size: tuple[float, float, float], frame: Matrix, strip: int, rng: random.Random,
          chamfer: float = 0.012, color: Color = WHITE, segments: int = 1, wobble: float = 0.0,
          top: Callable[[float], float] | None = None, end_material: str = "", material: str = "planks",
          end_scale: float = 0.46) -> None:
    """Brett oder Balken mit gefasten Längskanten.

    size: Breite (x), Dicke (y), Länge (z). frame: Lage; Ursprung = Mitte der Unterseite, Länge nach oben.
    strip: welches der 6 Bretter der Textur (gerade = warm, ungerade = grau verwittert).
    material: planks, planks_dark oder planks_fresh (gleich aufgeteilt). end_material: Stirnseiten, z. B. wood_end;
    end_scale: Ausschnitt davon (0,46 = ganze Scheibe mit Rand, kleiner = nur das Innere, für kantige Hölzer).
    wobble: leichte Unregelmässigkeit in Metern. top: Höhe des oberen Endes an der Stelle x (für Schrägen).
    """
    half_x, half_y, length = size[0] / 2, size[1] / 2, size[2]
    c = min(chamfer, half_x * 0.45, half_y * 0.45)
    profile = [(-half_x + c, -half_y), (half_x - c, -half_y), (half_x, -half_y + c), (half_x, half_y - c),
               (half_x - c, half_y), (-half_x + c, half_y), (-half_x, half_y - c), (-half_x, -half_y + c)]
    rings: list[list[Vector]] = []
    for i in range(segments + 1):
        t = i / segments
        shift = 0.0 if i in (0, segments) else rng.uniform(-wobble, wobble)
        slim = 1.0 if i in (0, segments) else 1.0 - rng.uniform(0.0, wobble) / max(half_x, 0.01)
        ring = []
        for x, y in profile:
            end = length if top is None else top(x)
            ring.append(Vector((x * slim + shift, y, end * t)))
        rings.append(ring)
    v_start = rng.random()
    strip_width = 1.0 / PLANK_STRIPS
    u0, u_width = (strip % PLANK_STRIPS) * strip_width + strip_width * 0.09, strip_width * 0.82
    for i in range(segments):
        for k in range(8):
            a, b = k, (k + 1) % 8
            corners = [rings[i][a], rings[i][b], rings[i + 1][b], rings[i + 1][a]]
            wide = abs(profile[a][1] - profile[b][1]) < abs(profile[a][0] - profile[b][0]) or k in (1, 3, 5, 7)
            uvs = []
            for corner in corners:
                across = (corner.x / half_x if wide else corner.y / half_y) * 0.5 + 0.5
                uvs.append((u0 + min(max(across, 0.0), 1.0) * u_width, v_start + corner.z / PLANK_TILE))
            part.face([frame @ p for p in corners], uvs, material, color)
    for ring, flip in ((rings[0], True), (rings[-1], False)):
        order = list(reversed(ring)) if flip else ring
        if end_material in ("", "planks"):
            uvs = [(u0 + (p.x / half_x * 0.5 + 0.5) * u_width, v_start + p.y / PLANK_TILE) for p in order]
        else:
            uvs = [(p.x / half_x * end_scale + 0.5, p.y / half_y * end_scale + 0.5) for p in order]
        part.face([frame @ p for p in order], uvs, end_material or material, color)


def post(part: Part, width: float, height: float, x: float, y: float, strip: int, rng: random.Random,
         color: Color = WHITE, moss: float = 0.8) -> None:
    """Stehender Vierkantpfosten mit abgeschrägtem Kopf und etwas Moos am Fuss (moss 0–1)."""
    head = width * 0.3
    first = len(part.points)
    board(part, (width, width, height - head), upright(x, y, 0.0), strip, rng, chamfer=width * 0.14, color=color, segments=5, wobble=0.004)
    ring = part.points[-8:]             # oberes Ende des Pfostens
    center = Vector((x, y, height))
    small = [center + Vector(((p.x - x) * 0.55, (p.y - y) * 0.55, 0.0)) for p in ring]
    u0 = (strip % PLANK_STRIPS + 0.2) / PLANK_STRIPS
    u1 = u0 + 0.6 / PLANK_STRIPS
    for k in range(8):
        n = (k + 1) % 8
        part.face([ring[k], ring[n], small[n], small[k]], [(u0, 0.0), (u1, 0.0), (u1, 0.03), (u0, 0.03)], "planks", color)
    part.face(small, [(p.x / width * 0.46 + 0.5, p.y / width * 0.46 + 0.5) for p in [q - center for q in small]], "wood_end", color)
    mossy_foot(part, height * 0.1, moss, first)


def mossy_foot(part: Part, height: float, amount: float, first: int = 0) -> None:
    """Färbt alle Ecken ab Nummer «first», die tiefer als «height» liegen, moosgrün (amount 0–1)."""
    for i in range(first, len(part.points)):
        share = max(0.0, 1.0 - part.points[i].z / height) * amount
        part.colors[i] = tuple(c * (1.0 - share + share * m) for c, m in zip(part.colors[i], MOSS_TINT))


def solid(part: Part, size: tuple[float, float, float], frame: Matrix, swatch: str, tip: float = 0.0) -> None:
    """Einfarbiger Quader aus der Palette (Beschläge, Wasser, Linien); Ursprung = Mitte.
    tip: Spitze an der Seite +x, so viele Meter lang."""
    x, y, z = (value / 2 for value in size)
    outline = [(-x, -z), (x, -z)] + ([(x + tip, 0.0)] if tip > 0.0 else []) + [(x, z), (-x, z)]
    front = [frame @ Vector((a, y, b)) for a, b in outline]
    back = [frame @ Vector((a, -y, b)) for a, b in outline]
    uv = mx.swatch_uv(swatch)
    faces = [list(reversed(front)), back]
    faces += [[front[k], front[(k + 1) % len(front)], back[(k + 1) % len(front)], back[k]] for k in range(len(front))]
    for corners in faces:
        part.face(corners, [uv] * len(corners), mx.PALETTE_MATERIAL_NAME)


def settle(part: Part, center_x: bool = True) -> Vector:
    """Schiebt das ganze Teil auf seinen Pivot: unten bei 0, in der Tiefe (und auf Wunsch in x) mittig.
    Gibt die Verschiebung zurück."""
    low = [min(p[i] for p in part.points) for i in range(3)]
    high = [max(p[i] for p in part.points) for i in range(3)]
    shift = Vector((-(low[0] + high[0]) / 2 if center_x else -low[0], -(low[1] + high[1]) / 2, -low[2]))
    for point in part.points:
        point += shift
    return shift


def upright(x: float, y: float, z: float) -> Matrix:
    """Lage für ein stehendes Brett (Länge nach oben)."""
    return Matrix.Translation((x, y, z))


def lying_x(x: float, y: float, z: float, length: float) -> Matrix:
    """Lage für einen Balken entlang X; (x, y, z) = Mitte des Balkens."""
    return Matrix.Translation((x - length / 2, y, z)) @ Matrix.Rotation(math.pi / 2, 4, "Y")


def lying_y(x: float, y: float, z: float, length: float) -> Matrix:
    """Lage für einen Balken entlang Y; (x, y, z) = Mitte des Balkens."""
    return Matrix.Translation((x, y + length / 2, z)) @ Matrix.Rotation(math.pi / 2, 4, "X")


# ---------------------------------------------------------------------------------------------- Stämme und Äste

def tube(part: Part, path: list[Vector], radii: list[float], sides: int, material: str, tile: float = 1.0,
         repeat: int = 1, colors: list[Color] | None = None, caps: tuple[str, str] = ("", ""),
         bumps: float = 0.0, rng: random.Random | None = None) -> None:
    """Runder Stamm entlang einer Linie. tile: Meter pro Textur-Wiederholung in der Länge, repeat: Anzahl rundum.
    caps: Material für das untere und obere Ende ("" = offen). bumps: unregelmässige Rundung (Anteil am Radius)."""
    colors = colors or [WHITE] * len(path)
    rings: list[list[Vector]] = []
    lengths = [0.0]
    noise = [1.0 + (rng.uniform(-bumps, bumps) if rng else 0.0) for _ in range(sides)]
    for i, center in enumerate(path):
        direction = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        side = direction.cross(Vector((0, 1, 0)) if abs(direction.y) < 0.9 else Vector((1, 0, 0))).normalized()
        other = side.cross(direction)
        rings.append([center + (side * math.cos(k / sides * math.tau) + other * math.sin(k / sides * math.tau))
                      * radii[i] * noise[k] for k in range(sides)])
        if i > 0:
            lengths.append(lengths[-1] + (center - path[i - 1]).length)
    for i in range(len(path) - 1):
        for k in range(sides):
            n = (k + 1) % sides
            u0, u1 = k / sides * repeat, (k + 1) / sides * repeat
            v0, v1 = lengths[i] / tile, lengths[i + 1] / tile
            part.face([rings[i][n], rings[i][k], rings[i + 1][k], rings[i + 1][n]],
                      [(u1, v0), (u0, v0), (u0, v1), (u1, v1)], material,
                      [colors[i], colors[i], colors[i + 1], colors[i + 1]])
    disc = [(0.5 + 0.48 * math.cos(k / sides * math.tau), 0.5 + 0.48 * math.sin(k / sides * math.tau))
            for k in range(sides)]
    if caps[0]:
        part.face(rings[0], disc, caps[0], colors[0])
    if caps[1]:
        part.face(list(reversed(rings[-1])), list(reversed(disc)), caps[1], colors[-1])


# ---------------------------------------------------------------------------------------------- Steine

def stone(part: Part, size: tuple[float, float, float], frame: Matrix, rng: random.Random, detail: int = 2,
          cuts: int = 14, tile: float = 0.9, moss: float = 0.0, color: Color = WHITE) -> None:
    """Behauener Feldstein: eine Kugel, von der zufällige Ebenen Stücke abschneiden (klare Kanten wie im Bild).
    size: ganze Breite, Tiefe, Höhe; Ursprung = Mitte des Steins. moss: 0–1, Moos auf der Oberseite."""
    detail += 1
    work = bmesh.new()
    bmesh.ops.create_icosphere(work, subdivisions=detail, radius=1.0)
    for _ in range(cuts):
        normal = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 0.8))).normalized()
        limit = rng.uniform(0.70, 0.90)
        for vertex in work.verts:
            beyond = vertex.co.dot(normal) - limit
            if beyond > 0.0:
                vertex.co -= normal * beyond
    shift = Vector((rng.uniform(0, 50), 0, 0))              # raue Bruchflächen statt glatter Schnitte
    for vertex in work.verts:
        vertex.co *= 1.0 + 0.045 * math_noise.noise(vertex.co * 2.6 + shift) + 0.022 * math_noise.noise(vertex.co * 6.5 + shift)
    low = [min(v.co[i] for v in work.verts) for i in range(3)]
    high = [max(v.co[i] for v in work.verts) for i in range(3)]
    for vertex in work.verts:  # genau auf das gewünschte Mass bringen
        for i in range(3):
            vertex.co[i] = ((vertex.co[i] - low[i]) / (high[i] - low[i]) - 0.5) * size[i]
    _rock_faces(part, work, size, frame, rng, tile, moss, color)


def slab(part: Part, size: tuple[float, float, float], frame: Matrix, rng: random.Random, chamfer: float = 0.02,
         tile: float = 0.9, moss: float = 0.0, color: Color = WHITE, jitter: float = 0.01) -> None:
    """Behauene Steinplatte oder Quader mit gebrochenen Kanten. size: ganze Breite, Tiefe, Höhe; Ursprung = Mitte.
    jitter: So viele Meter dürfen die Ecken nach innen verschoben sein (die Unterseite bleibt eben)."""
    work = bmesh.new()
    bmesh.ops.create_cube(work, size=1.0)
    for vertex in work.verts:
        for i in range(3):
            inward = rng.uniform(0.0, jitter) if i < 2 or vertex.co.z > 0 else 0.0
            vertex.co[i] = math.copysign(size[i] / 2 - inward, vertex.co[i])
    bmesh.ops.bevel(work, geom=list(work.edges), offset=min(chamfer, min(size) * 0.4), segments=1, affect="EDGES")
    _rock_faces(part, work, size, frame, rng, tile, moss, color)


def rubble(part: Part, size: tuple[float, float, float], base: Vector, rng: random.Random, step: float = 0.3,
           rough: float = 0.012, moss: float = 0.8, flush_ends: bool = False) -> None:
    """Gemauerter Körper aus Bruchstein (vier Seiten, ohne Deckel und Boden). base: Mitte der Unterseite.
    flush_ends: Die Enden in x bleiben gerade, damit das nächste Mauerteil ohne Lücke anschliesst."""
    half_x, half_y = size[0] / 2, size[1] / 2
    rows = max(1, round(size[2] / step))
    heights = [size[2] * i / rows for i in range(rows + 1)]
    moved: dict[tuple, Vector] = {}

    def corner(x: float, y: float, z: float) -> Vector:
        key = (round(x, 4), round(y, 4), round(z, 4))
        if key not in moved:
            fixed = flush_ends and abs(abs(x) - half_x) < 1e-4
            dx = 0.0 if fixed or abs(abs(x) - half_x) > 1e-4 else -math.copysign(rng.uniform(0.0, rough), x)
            dy = 0.0 if fixed or abs(abs(y) - half_y) > 1e-4 else -math.copysign(rng.uniform(0.0, rough), y)
            moved[key] = Vector((x + dx, y + dy, z))
        return moved[key]

    def tint(z: float) -> Color:
        share = max(0.0, 1.0 - (base.z + z) / 0.2) * moss
        return tuple(1.0 - share + share * m for m in MOSS_TINT)

    around = 0.0            # Textur läuft um die Ecken weiter
    for (ax, ay), (bx, by) in (((half_x, half_y), (-half_x, half_y)), ((-half_x, half_y), (-half_x, -half_y)),
                               ((-half_x, -half_y), (half_x, -half_y)), ((half_x, -half_y), (half_x, half_y))):
        length = math.hypot(bx - ax, by - ay)
        columns = max(1, round(length / step))
        for c in range(columns):
            t0, t1 = c / columns, (c + 1) / columns
            for z0, z1 in zip(heights, heights[1:]):
                spots = [(t0, z0), (t1, z0), (t1, z1), (t0, z1)]
                part.face([base + corner(ax + (bx - ax) * t, ay + (by - ay) * t, z) for t, z in spots],
                          [((around + length * t) / RUBBLE_TILE, (base.z + z) / RUBBLE_TILE) for t, z in spots], "rubble",
                          [tint(z) for _t, z in spots])
        around += length


def _rock_faces(part: Part, work: bmesh.types.BMesh, size: tuple[float, float, float], frame: Matrix, rng: random.Random,
                tile: float, moss: float, color: Color) -> None:
    """Überträgt einen Stein in das Modell: Steintextur von der jeweils passenden Seite, Moos oben, unten dunkler."""
    work.normal_update()
    offset = (rng.random(), rng.random())
    moss_color = (0.42, 0.62, 0.16)
    moss_center = Vector((rng.uniform(-0.3, 0.3) * size[0], rng.uniform(-0.3, 0.3) * size[1]))
    for face in work.faces:
        n = face.normal
        axis = max(range(3), key=lambda i: abs(n[i]))
        u_axis, v_axis = ((1, 2), (0, 2), (0, 1))[axis]
        points = [v.co.copy() for v in face.verts]
        colors = []
        for v in face.verts:
            near = 1.0 - min((Vector(v.co[:2]) - moss_center).length / (0.55 * max(size[:2])), 1.0)
            amount = min(max(v.normal.z - 0.35, 0.0) * 2.6 * near * 2.0, 1.0) * moss
            ground = 0.72 + 0.28 * min((v.co.z / size[2] + 0.5) * 2.2, 1.0)  # unten etwas dunkler
            colors.append(tuple((color[i] * (1 - amount) + moss_color[i] * amount) * ground for i in range(3)))
        part.face([frame @ p for p in points],
                  [(p[u_axis] / tile + offset[0], p[v_axis] / tile + offset[1]) for p in points], "rock", colors)
    work.free()


# ---------------------------------------------------------------------------------------------- Laub

def leaf_card(part: Part, cell: str, path: list[Vector], across: Vector, width: float, normal_at,
              sway: tuple[float, float], shade: tuple[float, float], fold: float = 0.0,
              from_top: bool = False, crossed: bool = False) -> None:
    """Streifen mit einem Zweig aus einem Atlas (Feldname aus atlas_cells.py), entlang «path» gebogen.

    across: Richtung der Breite. normal_at(punkt): Normale für die Beleuchtung (meist aus der Krone heraus).
    sway/shade: Wind-Ausschlag und Helligkeit am Anfang und am Ende. fold: Mitte so viele Meter anheben (Dachform).
    crossed: Karte eines Kreuzes (Busch, Blume); der Shader blendet sie aus, wenn man auf ihre Kante schaut.
    from_top: Der Zweig hängt – der Ansatz liegt in der Textur oben (Birke).
    """
    material, (u0, v0, u1, v1) = atlas_cells.cell(cell)
    across = across.normalized()
    rows = len(path)
    grid, uvs, colors = [], [], []
    for i, center in enumerate(path):
        t = i / (rows - 1)
        v = v1 + (v0 - v1) * t if from_top else v0 + (v1 - v0) * t
        lift = Vector((0, 0, fold))
        points = [center - across * width / 2, center + lift, center + across * width / 2] if fold else \
                 [center - across * width / 2, center + across * width / 2]
        grid.append(points)
        uvs.append([(u0 + (u1 - u0) * k / (len(points) - 1), v) for k in range(len(points))])
        colors.append((sway[0] + (sway[1] - sway[0]) * t, shade[0] + (shade[1] - shade[0]) * t, 0.0 if crossed else 1.0))
    for i in range(rows - 1):
        for k in range(len(grid[0]) - 1):
            corners = [grid[i][k], grid[i][k + 1], grid[i + 1][k + 1], grid[i + 1][k]]
            part.face(corners, [uvs[i][k], uvs[i][k + 1], uvs[i + 1][k + 1], uvs[i + 1][k]], material,
                      [colors[i], colors[i], colors[i + 1], colors[i + 1]], [normal_at(p) for p in corners])


def painted_grid(part: Part, grid: list[list[Vector]], colors: list[list[Color]], material: str, closed: bool = False, back: bool = False, tile: float = 0.5) -> None:
    """Fläche aus Punktreihen mit eigener Farbe pro Punkt. closed: Reihe ist ein Ring, back: von beiden Seiten sichtbar."""
    rows, columns = len(grid), len(grid[0])
    for i in range(rows - 1):
        for k in range(columns if closed else columns - 1):
            n = (k + 1) % columns
            spots = [(i, k), (i, n), (i + 1, n), (i + 1, k)]
            points = [grid[a][b] for a, b in spots]
            keep = [j for j in range(4) if (points[j] - points[j - 1]).length > 1e-6]
            if len(keep) < 3:
                continue
            for order in (keep, keep[::-1]) if back else (keep,):
                part.face([points[j] for j in order], [((points[j].x + points[j].y * 0.5) / tile, (points[j].z + points[j].y * 0.5) / tile) for j in order], material,
                          [colors[spots[j][0]][spots[j][1]] for j in order])
