# Sattelzeug und Pferdezubehör: alle Teile als eigene Netze am selben Skelett wie das Pferd (animal_horse).
# Das Spiel hängt nur die gekauften Teile ans Pferd (scripts/horses/horse_visual.gd) und färbt sie nach data/tack/.
#
# Die Form kommt von der Haut des Pferdes selbst: «shell» legt Stoff über den Rücken, «cut_skin» schneidet ein Stück Haut
# aus und bläst es auf (Gamaschen, Ohrenhaube), «band» spannt einen Riemen rund um Kopf oder Bauch.
# Jedes Netz hat bis zu drei Materialien: tack_main (Grundfarbe), tack_trim (zweite Farbe), tack_metal (Eisen).
#
# Achsen in Blender: x seitlich, +y vorn, z oben, Meter. Ausführen: python tools/blender/build_models.py horse_tack --import

import math
import sys
from pathlib import Path
from typing import Callable

LIB = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(LIB / "lib"), str(Path(__file__).resolve().parent)]
import animal  # noqa: E402
import bmesh  # noqa: E402
import bpy  # noqa: E402
import figure as fg  # noqa: E402
import horse_body as hb  # noqa: E402
import model_export as mx  # noqa: E402
from mathutils import Vector  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402
from mathutils.kdtree import KDTree  # noqa: E402

MAIN, TRIM, METAL = 0, 1, 2
# Das Zubehör braucht die Haut weniger fein als das Pferd selbst.
SKIN_TRIANGLES = 6500
MATERIALS = ("tack_main", "tack_trim", "tack_metal")
TRUNK = ("Hips", "Chest", "Neck")
Weights = dict[str, float]


class Horse:
    """Die Haut des Pferdes zum Abtasten: Wo liegt die Oberfläche, und welche Knochen bewegen sie dort?"""

    def __init__(self) -> None:
        self.builder = animal.Builder("animal_horse", hb.horse())
        joints = self.builder._joints()
        for tube in self.builder.animal.tubes:
            tube.find_borders(joints)
        skin = hb.build_skin(self.builder.animal.tubes, SKIN_TRIANGLES)
        self.points = [self.builder.place(*p) for p in skin.points]
        self.normals = [Vector((n[2], n[0], -n[1])) for n in skin.normals]
        self.faces = [tuple(int(v) for v in t[::-1]) for t in skin.triangles]
        self.weights: list[Weights] = skin.weights
        self.tree = BVHTree.FromPolygons(self.points, self.faces)
        self.near = KDTree(len(self.points))
        for index, point in enumerate(self.points):
            self.near.insert(point, index)
        self.near.balance()

    def outward(self, start: Vector, direction: Vector) -> Vector:
        """Vom Inneren nach aussen bis zur Haut."""
        hit = self.tree.ray_cast(start, direction.normalized(), 1.2)[0]
        return hit if hit is not None else start + direction.normalized() * 0.2

    def on_skin(self, point: Vector, offset: float) -> Vector:
        place, normal, _index, _far = self.tree.find_nearest(point)
        return place + normal * offset

    def weights_at(self, point: Vector, only: tuple[str, ...] = ()) -> Weights:
        found: Weights = {}
        for _place, index, far in self.near.find_n(point, 4):
            for bone, weight in self.weights[index].items():
                if not only or bone in only:
                    found[bone] = found.get(bone, 0.0) + weight / (far + 0.01)
        total = sum(found.values())
        if total <= 0.0:
            return {"Hips": 1.0} if point.y < 0.0 else {"Chest": 1.0}
        return {bone: weight / total for bone, weight in found.items()}


class Piece:
    """Ein Netz, das nach und nach wächst."""

    def __init__(self, base: Horse | None, name: str, only: tuple[str, ...] = ()) -> None:
        self.base, self.name, self.only = base, name, only
        self.points: list[Vector] = []
        self.faces: list[tuple[tuple[int, ...], int]] = []
        self.weights: list[Weights | None] = []

    def add(self, points: list[Vector], faces: list[tuple[int, ...]], material: int = MAIN, weights: list[Weights] | None = None) -> None:
        first = len(self.points)
        self.points += points
        self.faces += [(tuple(first + v for v in face), material) for face in faces]
        self.weights += weights if weights is not None else [None] * len(points)

    def grid(self, rows: list[list[Vector]], material: int = MAIN, around: bool = False, ends: bool = False) -> None:
        """Fläche aus Reihen von Punkten. around: Die Reihen schliessen sich zum Ring."""
        width = len(rows[0])
        steps = width if around else width - 1
        faces = [(i * width + k, i * width + (k + 1) % width, (i + 1) * width + (k + 1) % width, (i + 1) * width + k)
                 for i in range(len(rows) - 1) for k in range(steps)]
        if ends:
            faces += [tuple(range(width)), tuple((len(rows) - 1) * width + k for k in range(width))]
        self.add([p for row in rows for p in row], faces, material)

    def slab(self, outer: list[list[Vector]], inner: list[list[Vector]], material: int = MAIN, edge: int | None = None) -> None:
        """Dicke Fläche: aussen, innen und der Rand dazwischen."""
        edge = material if edge is None else edge
        self.grid(outer, material)
        self.grid([row[::-1] for row in inner], material)
        rim_out = outer[0] + [r[-1] for r in outer[1:]] + outer[-1][-2::-1] + [r[0] for r in outer[-2:0:-1]]
        rim_in = inner[0] + [r[-1] for r in inner[1:]] + inner[-1][-2::-1] + [r[0] for r in inner[-2:0:-1]]
        self.grid([rim_out, rim_in], edge, around=True)

    def tube(self, points: list[Vector], radius: float, material: int = MAIN, sides: int = 6, flat: float = 1.0, closed: bool = False) -> None:
        """Schnur, Stange oder Ring entlang von Punkten. flat < 1 macht daraus einen Riemen."""
        rows = []
        count = len(points)
        for i, point in enumerate(points):
            before = points[(i - 1) % count] if closed or i > 0 else point
            after = points[(i + 1) % count] if closed or i < count - 1 else point
            along = (after - before).normalized()
            helper = Vector((1, 0, 0)) if abs(along.x) < 0.8 else Vector((0, 0, 1))
            first = along.cross(helper).normalized()
            second = along.cross(first)
            rows.append([point + (first * math.cos(a) + second * math.sin(a) * flat) * radius
                         for a in (2 * math.pi * k / sides for k in range(sides))])
        if closed:
            rows.append(rows[0])
        self.grid(rows, material, around=True, ends=not closed)

    def strap(self, points: list[Vector], width: float, material: int = MAIN, offset: float = 0.006, steps: int = 5) -> None:
        """Riemen auf der Haut durch diese Punkte."""
        fine: list[Vector] = []
        for a, b in zip(points, points[1:]):
            fine += [a.lerp(b, i / steps) for i in range(steps)]
        fine.append(points[-1])
        spots, normals = [], []
        for p in fine:
            place, normal, _i, _d = self.base.tree.find_nearest(p)
            spots.append(place)
            normals.append(normal)
        outer, inner = [], []
        for i, spot in enumerate(spots):
            along = (spots[min(i + 1, len(spots) - 1)] - spots[max(i - 1, 0)]).normalized()
            across = along.cross(normals[i]).normalized() * width / 2
            outer.append([spot + normals[i] * offset + across, spot + normals[i] * offset - across])
            inner.append([spot - normals[i] * 0.004 + across, spot - normals[i] * 0.004 - across])
        self.slab(outer, inner, material)

    def band(self, center: Vector, normal: Vector, width: float, material: int = MAIN, offset: float = 0.007, start: float = 0.0,
             end: float = 360.0, steps: int = 28) -> None:
        """Riemen rund um einen Körperteil, in der Ebene durch «center». 0° ist oben, 90° rechts."""
        normal = normal.normalized()
        side = Vector((1, 0, 0))
        up = side.cross(normal).normalized()
        up = up if up.z > 0 else -up
        whole = end - start >= 360.0
        outer, inner = [], []
        for i in range(steps + (0 if whole else 1)):
            angle = math.radians(start + (end - start) * i / steps)
            direction = up * math.cos(angle) + side * math.sin(angle)
            rim = [self.base.outward(center + normal * shift, direction) + direction * offset for shift in (-width / 2, width / 2)]
            outer.append(rim)
            inner.append([p - direction * (offset + 0.006) for p in rim])
        if whole:
            outer.append(outer[0])
            inner.append(inner[0])
        self.slab(outer, inner, material)

    def finish(self, rig: bpy.types.Object | None = None) -> None:
        """rig None: loses Teil ohne Skelett (Putzzeug, Reitausrüstung)."""
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.points, [], [face for face, _m in self.faces])
        used = sorted({m for _f, m in self.faces})
        for index in used:
            mesh.materials.append(material(MATERIALS[index]))
        for polygon, (_face, index) in zip(mesh.polygons, self.faces):
            polygon.material_index = used.index(index)
            polygon.use_smooth = True
        clean = bmesh.new()
        clean.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(clean, faces=clean.faces)
        clean.to_mesh(mesh)
        clean.free()
        layer = mesh.uv_layers.new(name="UVMap")
        for loop in mesh.loops:                                              # Stoffbild von der Seite her aufgelegt
            point = mesh.vertices[loop.vertex_index].co
            layer.data[loop.index].uv = (point.y * 2.0, (point.z + abs(point.x)) * 2.0)
        mesh.set_sharp_from_angle(angle=math.radians(50))
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        if rig is None:
            return
        for index, point in enumerate(self.points):
            weights = self.weights[index] or self.base.weights_at(point, self.only)
            for bone, weight in weights.items():
                if weight > 0.01:
                    group = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
                    group.add([index], weight, "REPLACE")
        obj.parent = rig
        obj.modifiers.new("Rig", "ARMATURE").object = rig


def material(name: str) -> bpy.types.Material:
    return bpy.data.materials.get(name) or bpy.data.materials.new(name)


# ---------------------------------------------------------------------------------------------- Stoff und ausgeschnittene Haut

def smooth(a: float, b: float, t: float) -> float:
    t = min(max((t - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def drape(base: Horse, y: float, reach: float, offset: float, steps: int) -> list[Vector]:
    """Ein Streifen quer über den Rücken: liegt oben auf, hängt unterhalb der breitesten Stelle gerade herunter."""
    center = Vector((0, y, 1.18))
    sides = []
    for sign in (-1, 1):
        line = [base.outward(center, Vector((0, 0, 1))) + Vector((0, 0, offset))]
        widest = 0.0
        for degree in range(6, 130, 4):
            direction = Vector((math.sin(math.radians(degree)) * sign, 0, math.cos(math.radians(degree))))
            point = base.outward(center, direction) + direction * offset
            if abs(point.x) < widest - 0.002 or degree > 100:
                break
            widest = max(widest, abs(point.x))
            line.append(point)
        line.append(Vector((line[-1].x, y, line[-1].z - 1.2)))
        result, travelled, goal = [line[0]], 0.0, reach / steps
        for a, b in zip(line, line[1:]):
            length = (b - a).length
            while travelled + length >= goal * len(result) and len(result) <= steps:
                result.append(a.lerp(b, (goal * len(result) - travelled) / max(length, 1e-6)))
            travelled += length
        sides.append(result)
    return sides[0][:0:-1] + sides[1]


def shell(piece: Piece, start: float, end: float, reach: Callable[[float], float], offset: float, thick: float, rows: int = 14, steps: int = 9,
          material_index: int = MAIN, binding: float = 0.0) -> None:
    """Decke oder Satteldecke von y=start bis y=end. reach(t): so weit hängt sie herunter. binding: Breite der Einfassung."""
    outer, inner = [], []
    for i in range(rows + 1):
        t = i / rows
        y = start + (end - start) * t
        outer.append(drape(piece.base, y, reach(t), offset + thick, steps))
        inner.append(drape(piece.base, y, reach(t), offset, steps))
    piece.slab(outer, inner, material_index, TRIM if binding > 0 else None)
    if binding > 0:
        lift = 0.003
        for rim in (outer[0], outer[-1], [r[0] for r in outer], [r[-1] for r in outer]):
            points = [p + Vector((math.copysign(lift, p.x) if abs(p.x) > 0.02 else 0, 0, lift if abs(p.x) < 0.2 else 0)) for p in rim]
            piece.tube(points, binding / 2, TRIM, 6, 1.0)


def cut_skin(piece: Piece, planes: list[tuple[Vector, Vector]], offset: float, thick: float = 0.01, bones: tuple[str, ...] = (), material_index: int = MAIN,
             side: int = 0, wanted: Callable[[Vector], bool] | None = None) -> None:
    """Schneidet die Haut mit Ebenen (Punkt, Richtung nach innen) zu und legt sie aufgeblasen darüber."""
    base = piece.base
    work = bmesh.new()
    deform = work.verts.layers.deform.new()
    names = sorted({bone for weights in base.weights for bone in weights})
    verts = []
    for point, weights in zip(base.points, base.weights):
        vert = work.verts.new(point)
        for bone, weight in weights.items():
            vert[deform][names.index(bone)] = weight
        verts.append(vert)
    for face in base.faces:
        corners = [verts[v] for v in face]
        middle = (corners[0].co + corners[1].co + corners[2].co) / 3
        if side and middle.x * side < 0:
            continue
        if bones and not any(max(c[deform].items(), key=lambda pair: pair[1])[0] in [names.index(b) for b in bones] for c in corners):
            continue
        if wanted is not None and not wanted(middle):
            continue
        work.faces.new(corners)
    for point, inward in planes:
        geometry = work.verts[:] + work.edges[:] + work.faces[:]
        bmesh.ops.bisect_plane(work, geom=geometry, plane_co=point, plane_no=-inward, clear_outer=True)
    bmesh.ops.delete(work, geom=[v for v in work.verts if not v.link_faces], context="VERTS")
    work.normal_update()
    work.verts.index_update()
    outer = [v.co + v.normal * (offset + thick) for v in work.verts]
    inner = [v.co + v.normal * (offset - 0.002) for v in work.verts]
    count = len(outer)
    faces = [tuple(v.index for v in f.verts) for f in work.faces]
    rim = []
    for edge in work.edges:
        if edge.is_boundary:
            a, b = (v.index for v in edge.verts)
            rim.append((a, b, b + count, a + count))
    weights = [{names[i]: w for i, w in v[deform].items()} for v in work.verts]
    piece.add(outer + inner, faces + rim, material_index, weights * 2)
    work.free()


# ---------------------------------------------------------------------------------------------- Sättel

def saddle(base: Horse, name: str, *, front: float = 0.38, back: float = -0.06, pommel: float = 0.105, seat: float = 0.055, cantle: float = 0.125,
           width: float = 0.17, flap: float = 0.46, forward: float = 0.0, flap_width: float = 0.34, horn: float = 0.0, skirt: float = 0.0,
           stirrup: str = "iron", roll: float = 0.0) -> None:
    """Sattel aus Sitz, Kissen, Blättern, Gurt und Bügeln. forward: Blätter weiter vorn (Springen). skirt: breite Westernblätter."""
    piece = Piece(base, name, TRUNK)
    rows, under = [], []
    length = front - back
    for i in range(17):                                                     # Sitz von hinten (t = 0) nach vorn (t = 1)
        t = i / 16
        y = back + length * t
        ground = base.outward(Vector((0, y, 1.18)), Vector((0, 0, 1))).z + 0.022
        dip = smooth(0.42, 0.0, t) ** 1.4 * (cantle - seat) + smooth(0.55, 1.0, t) ** 1.3 * (pommel - seat)
        height = ground + seat + dip
        half = width * (1.0 - 0.60 * smooth(0.25, 0.78, t)) * (1.0 - 0.75 * smooth(0.12, 0.0, t) ** 2) * (1.0 - 0.35 * smooth(0.9, 1.0, t))
        row = []
        for k in range(11):
            u = k / 5 - 1.0
            hollow = 0.018 * (1 - abs(u)) if skirt > 0 else 0.010 * (1 - abs(u))
            drop = (abs(u) ** 2.4) * (0.055 + 0.03 * smooth(0.5, 0.9, t)) + hollow * smooth(0.1, 0.4, t)
            row.append(Vector((half * math.sin(u * math.pi / 2), y, height - drop)))
        rows.append(row)
        under.append([Vector((p.x * 0.86, p.y, max(ground - 0.012 - abs(p.x) * 0.25, p.z - 0.075))) for p in row])
    piece.slab(rows, under)
    piece.tube([r[5] + Vector((0, 0, 0.004)) for r in rows[-1:]] + [rows[-1][5] + Vector((0, 0.02, -0.02))], 0.012, METAL)
    middle = back + length * 0.62 + forward * 0.5
    for sign in (-1, 1):                                                    # Blätter
        outer, inner = [], []
        for i in range(9):
            t = i / 8
            spread = skirt if skirt > 0 else flap_width
            y = middle - spread / 2 + spread * t
            line_out, line_in = [], []
            rounded = (1 - abs(2 * t - 1) ** 3.0)
            low = flap * (0.72 + 0.28 * rounded)
            for k in range(8):
                s = k / 7
                place_y = y + forward * s * (0.4 + 0.6 * t)
                full = drape(base, min(max(place_y, back - 0.15), 0.56), 0.10 + low * s, 0.024, 9)
                point = full[-1] if sign > 0 else full[0]
                line_out.append(point + Vector((sign * 0.011, 0, 0)))
                line_in.append(point)
            outer.append(line_out)
            inner.append(line_in)
        piece.slab(outer, inner)
        if roll > 0:                                                        # Pauschen vor dem Knie
            points = [outer[7][k] + Vector((sign * 0.012, 0, 0)) for k in range(2, 7)]
            piece.tube(points, roll, MAIN, 8)
        if stirrup:
            add_stirrup(piece, sign, middle + 0.02, stirrup, skirt > 0)
    girth_y = 0.34
    piece.band(Vector((0, girth_y, 1.18)), Vector((0, 1, 0)), 0.085, TRIM, 0.016, 62, 298, 30)
    if horn > 0:
        top = rows[-1][5] + Vector((0, -0.01, 0.0))
        piece.tube([top + Vector((0, 0, -0.04)), top + Vector((0, 0.015, horn * 0.6)), top + Vector((0, 0.02, horn))], 0.020, MAIN, 8)
        piece.tube([top + Vector((0, 0.02, horn)), top + Vector((0, 0.022, horn + 0.014))], 0.038, TRIM, 10)
    piece.finish(base.rig)


def add_stirrup(piece: Piece, sign: int, y: float, kind: str, wide: bool) -> None:
    """Steigbügelriemen und Bügel; sie hängen dort, wo die Füsse der reitenden Figur sind."""
    line = drape(piece.base, y, 0.66, 0.045, 12)
    line = line[12:] if sign > 0 else line[12::-1]
    leather = [p + Vector((sign * 0.012, 0, 0)) for p in line[2:]]
    piece.tube(leather, 0.034 if wide else 0.014, MAIN, 6, 0.25)
    top = leather[-1]
    half, height = 0.062, 0.13
    if kind == "iron":
        arch = [top + Vector((sign * 0.0, math.sin(a) * half, -height * (0.5 - 0.5 * math.cos(a)) if abs(a) < 2.2 else -height))
                for a in (math.radians(d) for d in range(-140, 141, 20))]
        piece.tube(arch, 0.007, METAL, 6)
        piece.grid([[top + Vector((x, d, -height + h)) for d in (-half * 0.7, half * 0.7)] for x, h in
                    ((-0.028, 0.0), (-0.028, 0.012), (0.028, 0.012), (0.028, 0.0), (-0.028, 0.0))], TRIM)
    else:                                                                   # Holz- oder Korbbügel
        ring = [top + Vector((0, math.sin(a) * half * 1.05, -height * 0.55 - math.cos(a) * -height * 0.5)) for a in
                (math.radians(d) for d in range(0, 360, 24))]
        piece.tube(ring, 0.026, TRIM, 6, 1.0, closed=True)


def bareback_pad(base: Horse) -> None:
    piece = Piece(base, "saddle_bareback", TRUNK)
    shell(piece, -0.08, 0.40, lambda t: 0.36 + 0.05 * math.sin(math.pi * t), 0.006, 0.030, 10, 8, MAIN, 0.016)
    piece.band(Vector((0, 0.34, 1.18)), Vector((0, 1, 0)), 0.08, TRIM, 0.014, 58, 302, 30)
    for sign in (-1, 1):                                                    # Haltegriff
        piece.tube([Vector((sign * 0.05, 0.34, 1.545)), Vector((sign * 0.035, 0.35, 1.585))], 0.009, TRIM)
    piece.tube([Vector((-0.035, 0.35, 1.585)), Vector((0.035, 0.35, 1.585))], 0.009, TRIM)
    piece.finish(base.rig)


# ---------------------------------------------------------------------------------------------- Kopfstücke

FACE = Vector((0.0, 0.743, -0.669))                                         # vom Genick zur Nase
POLL, CHEEK, MOUTH = Vector((0.0, 0.845, 1.86)), Vector((0.085, 1.00, 1.62)), Vector((0.075, 1.245, 1.425))
NOSE_CENTER = Vector((0.0, 1.13, 1.60))


def headstall(piece: Piece, width: float, brow: bool = True, nose: bool = True, throat: bool = True, nose_width: float = 0.026, bit: bool = True,
              material_index: int = MAIN) -> None:
    for sign in (-1, 1):
        mirror = Vector((sign, 1, 1))
        way = [Vector((0.0, 0.835, 1.99)), Vector((0.05, 0.845, 1.95)), Vector((0.10, 0.90, 1.82)), Vector((0.11, 1.00, 1.70)), Vector((0.09, 1.13, 1.54)), MOUTH]
        piece.strap([p * mirror for p in way], width, material_index)
        if bit:
            center = piece.base.on_skin(MOUTH * mirror, 0.014)
            ring = [center + Vector((0, math.sin(a), math.cos(a))) * 0.034 for a in (math.tau * i / 14 for i in range(14))]
            piece.tube(ring, 0.0055, METAL, 6, 1.0, closed=True)
    if brow:
        piece.band(Vector((0, 0.95, 1.80)), Vector((0, 0.62, 0.78)), width * 1.1, TRIM, 0.009, -100, 100, 20)
    if nose:
        piece.band(NOSE_CENTER, FACE, nose_width, material_index, 0.008)
    if throat:
        piece.band(Vector((0, 0.955, 1.74)), Vector((0, 0.95, -0.12)), width * 0.7, material_index, 0.008, 95, 265, 18)


def add_reins(piece: Piece, material_index: int = MAIN, thick: float = 0.009) -> None:
    """Zügel vom Gebiss zu den Händen der reitenden Figur vor dem Sattel."""
    for sign in (-1, 1):
        points = [Vector((sign * x, y, z)) for x, y, z in ((0.085, 1.245, 1.40), (0.135, 1.08, 1.42), (0.165, 0.88, 1.50), (0.155, 0.70, 1.575),
                                                           (0.115, 0.55, 1.64), (0.07, 0.45, 1.70), (0.045, 0.41, 1.72))]
        fine = []
        for a, b in zip(points, points[1:]):
            fine += [a.lerp(b, i / 3) for i in range(3)]
        first = len(piece.points)
        piece.tube(fine + [points[-1]], thick, material_index, 5, 0.35)
        for index in range(first, len(piece.points)):                       # vorn am Kopf, hinten am Rumpf, dazwischen weich
            y = piece.points[index].y
            head, trunk = smooth(0.85, 1.2, y), 1 - smooth(0.45, 0.85, y)
            piece.weights[index] = {"Head": head, "Chest": trunk, "Neck": max(1 - head - trunk, 0.0)}
    piece.tube([Vector((-0.045, 0.41, 1.72)), Vector((0, 0.36, 1.70)), Vector((0.045, 0.41, 1.72))], thick, material_index, 5, 0.35)
    for index in range(len(piece.points) - 15, len(piece.points)):
        piece.weights[index] = {"Chest": 1.0}


def bridles(base: Horse) -> None:
    piece = Piece(base, "bridle_english")
    headstall(piece, 0.020)
    add_reins(piece)
    piece.finish(base.rig)
    piece = Piece(base, "bridle_western")
    headstall(piece, 0.024, brow=False, nose=False)
    for sign in (-1, 1):                                                    # Rosetten
        spot = base.on_skin(Vector((sign * 0.11, 0.905, 1.81)), 0.014)
        piece.tube([spot, spot + Vector((sign * 0.008, 0, 0))], 0.022, METAL, 10)
    add_reins(piece, MAIN, 0.011)
    piece.finish(base.rig)
    piece = Piece(base, "bridle_bitless")
    headstall(piece, 0.022, nose_width=0.045, bit=False)
    add_reins(piece)
    piece.finish(base.rig)
    piece = Piece(base, "bridle_rope")                                      # Bosal/Knotenhalfter: runde Schnur mit Knoten
    headstall(piece, 0.013, brow=False, throat=True, nose_width=0.013, bit=False)
    for sign in (-1, 1):
        for spot in (Vector((sign * 0.09, 1.09, 1.60)), Vector((sign * 0.11, 0.97, 1.70))):
            center = base.on_skin(spot, 0.008)
            piece.tube([center - Vector((0, 0.012, 0)), center + Vector((0, 0.012, 0))], 0.016, MAIN, 7)
    add_reins(piece, TRIM, 0.012)
    piece.finish(base.rig)
    piece = Piece(base, "halter")
    headstall(piece, 0.030, brow=False, nose_width=0.032, bit=False)
    for sign in (-1, 1):
        spot = base.on_skin(Vector((sign * 0.09, 1.09, 1.60)), 0.012)
        ring = [spot + Vector((0, math.sin(a), math.cos(a))) * 0.024 for a in (math.tau * i / 12 for i in range(12))]
        piece.tube(ring, 0.0045, METAL, 5, 1.0, closed=True)
    piece.finish(base.rig)


# ---------------------------------------------------------------------------------------------- Beine, Kopf und Hals

def leg_piece(base: Horse, name: str, front: tuple[float, float] | None, hind: tuple[float, float] | None, offset: float = 0.006, thick: float = 0.010,
              straps: int = 0, spiral: bool = False, material_index: int = MAIN) -> None:
    """Hülle um die Beine zwischen zwei Höhen (Meter über dem Boden)."""
    piece = Piece(base, name)
    for legs, heights in ((("FrontLLower", "FrontLFoot", "FrontLUpper"), front), (("HindLFoot", "HindLLower"), hind)):
        if heights is None:
            continue
        low, high = heights
        for letter, sign in (("L", -1), ("R", 1)):
            bones = tuple(b.replace("L", letter, 1) if b.startswith("Front") else b.replace("HindL", f"Hind{letter}") for b in legs)
            cut_skin(piece, [(Vector((0, 0, low)), Vector((0, 0, 1))), (Vector((0, 0, high)), Vector((0, 0, -1)))], offset, thick, bones, material_index, sign)
            middle = Vector((0.13 * sign, 0.60 if heights is front else -0.55, 0))
            for index in range(straps):
                z = low + (high - low) * (index + 0.7) / (straps + 0.4)
                ring_around(piece, middle, z, offset + thick + 0.006, 0.018, TRIM)
            if spiral:
                for index in range(5):
                    ring_around(piece, middle, low + (high - low) * (index + 0.5) / 5, offset + thick + 0.005, 0.012, TRIM, 0.012)
    piece.finish(base.rig)


def ring_around(piece: Piece, middle: Vector, z: float, offset: float, width: float, material_index: int, tilt: float = 0.0) -> None:
    """Riemen um ein Bein. Die Mitte des Beins findet sich über die Haut in dieser Höhe."""
    near = [p for p in piece.base.points if abs(p.z - z) < 0.035 and p.x * middle.x > 0 and abs(p.y - middle.y) < 0.16]
    if not near:
        return
    center = sum(near, Vector()) / len(near)
    center.z = z
    outer, inner = [], []
    for k in range(13):
        a = math.tau * (k % 12) / 12
        direction = Vector((math.sin(a), math.cos(a), 0))
        point = piece.base.outward(center, direction)
        if (point - center).length > 0.12:
            point = center + direction * 0.05
        lift = Vector((0, 0, tilt * math.cos(a)))
        outer.append([point + direction * offset + lift + Vector((0, 0, h)) for h in (-width / 2, width / 2)])
        inner.append([p - direction * 0.008 for p in outer[-1]])
    piece.slab(outer, inner, material_index)


def bell_boots(base: Horse) -> None:
    piece = Piece(base, "bell_boots")
    for sign in (-1, 1):
        near = [p for p in base.points if p.z < 0.10 and p.x * sign > 0 and p.y > 0.3]
        center = sum(near, Vector()) / len(near)
        top = [p for p in base.points if 0.12 < p.z < 0.18 and p.x * sign > 0 and p.y > 0.3]
        neck = sum(top, Vector()) / len(top)
        rows = []
        for t in (0.0, 0.25, 0.5, 0.75, 1.0):
            z = 0.165 - 0.135 * t
            middle = Vector((neck.x, neck.y + (center.y - neck.y) * t, z))
            rows.append([middle + Vector((math.sin(a) * (0.066 + 0.042 * t), 0.012 * t + math.cos(a) * (0.076 + 0.066 * t), 0)) for a in (math.tau * k / 16 for k in range(16))])
        piece.grid(rows, MAIN, around=True)
        piece.grid([[p + (p - Vector((neck.x, neck.y, p.z))) * -0.06 for p in row] for row in rows[::-1]], MAIN, around=True)
        piece.tube(rows[0], 0.012, TRIM, 6, 1.0, closed=True)
    piece.finish(base.rig)


def head_gear(base: Horse) -> None:
    ears = ("EarL", "EarR")
    brow = (Vector((0, 1.0, 1.84)), Vector((0, -0.75, 0.66)))
    behind = (Vector((0, 0.80, 1.9)), Vector((0, 0.95, 0.3)))
    piece = Piece(base, "ear_bonnet")
    cut_skin(piece, [brow, behind, (Vector((0, 0, 1.80)), Vector((0, 0, 1)))], 0.004, 0.006)
    piece.finish(base.rig)
    piece = Piece(base, "fly_mask")
    cut_skin(piece, [(Vector((0, 0.86, 1.86)), Vector((0, 0.9, -0.43))), (Vector((0, 1.17, 1.6)), -FACE), (Vector((0, 0.94, 1.60)), Vector((0, 0.5, 0.87)))],
             0.012, 0.005, ("Head",))
    piece.band(Vector((0, 1.13, 1.61)), FACE, 0.024, TRIM, 0.016)
    piece.finish(base.rig)
    del ears


def neck_cover(base: Horse) -> None:
    piece = Piece(base, "neck_cover")
    cut_skin(piece, [(Vector((0, 0.80, 1.80)), Vector((0, -0.75, -0.66))), (Vector((0, 0.40, 1.3)), Vector((0, 1, 0.1))), (Vector((0, 0.6, 1.17)), Vector((0, 0.3, 1)))],
             0.014, 0.012, ("Neck", "Chest"))
    piece.finish(base.rig)


# ---------------------------------------------------------------------------------------------- Riemen und Taschen

def straps(base: Horse) -> None:
    piece = Piece(base, "breastplate", TRUNK)
    for sign in (-1, 1):
        mirror = Vector((sign, 1, 1))
        piece.strap([p * mirror for p in (Vector((0.17, 0.40, 1.42)), Vector((0.20, 0.55, 1.30)), Vector((0.16, 0.68, 1.15)), Vector((0.0, 0.74, 1.05)))], 0.030, MAIN, 0.010, 8)
        piece.strap([p * mirror for p in (Vector((0.17, 0.42, 1.43)), Vector((0.08, 0.50, 1.55)), Vector((0.0, 0.52, 1.60)))], 0.024, MAIN, 0.010, 6)
    piece.strap([Vector((0, 0.74, 1.05)), Vector((0, 0.64, 0.90)), Vector((0, 0.45, 0.80)), Vector((0, 0.35, 0.79))], 0.028, MAIN, 0.010, 7)
    spot = base.on_skin(Vector((0, 0.76, 1.05)), 0.016)
    piece.tube([spot, spot + Vector((0, 0.008, 0))], 0.030, METAL, 10)
    piece.finish(base.rig)

    piece = Piece(base, "martingale")
    for sign in (-1, 1):
        mirror = Vector((sign, 1, 1))
        piece.strap([p * mirror for p in (Vector((0.0, 0.50, 1.60)), Vector((0.12, 0.60, 1.42)), Vector((0.10, 0.70, 1.20)), Vector((0.0, 0.745, 1.08)))], 0.022, MAIN, 0.010, 7)
        fork = [Vector((0.0, 0.77, 1.09)), Vector((sign * 0.08, 0.90, 1.27)), Vector((sign * 0.13, 1.03, 1.42))]
        first = len(piece.points)
        piece.tube(fork, 0.010, MAIN, 5, 0.4)
        for index in range(first, len(piece.points)):
            share = smooth(0.77, 1.03, piece.points[index].y)
            piece.weights[index] = {"Chest": 1 - share, "Neck": share}
        ring = [fork[-1] + Vector((0, math.sin(a), math.cos(a))) * 0.018 for a in (math.tau * i / 10 for i in range(10))]
        first = len(piece.points)
        piece.tube(ring, 0.004, METAL, 5, 1.0, closed=True)
        for index in range(first, len(piece.points)):
            piece.weights[index] = {"Neck": 1.0}
    piece.strap([Vector((0, 0.745, 1.08)), Vector((0, 0.64, 0.90)), Vector((0, 0.45, 0.80)), Vector((0, 0.35, 0.79))], 0.024, MAIN, 0.010, 7)
    piece.finish(base.rig)

    piece = Piece(base, "crupper", TRUNK)
    spine = [Vector((0, y, 1.7)) for y in (-0.05, -0.18, -0.32, -0.46, -0.56)]
    piece.strap([base.outward(Vector((0, p.y, 1.2)), Vector((0, 0, 1))) for p in spine], 0.026, MAIN, 0.009, 4)
    for sign in (-1, 1):
        piece.strap([Vector((0, -0.54, 1.47)), Vector((sign * 0.05, -0.60, 1.42)), Vector((sign * 0.045, -0.64, 1.34))], 0.020, MAIN, 0.010, 5)
    piece.finish(base.rig)

    piece = Piece(base, "neck_ring", ("Neck", "Chest"))                     # Halsring aus Seil
    piece.band(Vector((0, 0.70, 1.42)), Vector((0, 0.86, 0.35)), 0.022, MAIN, 0.014)
    piece.finish(base.rig)


def bag(piece: Piece, center: Vector, size: Vector, sign: int) -> None:
    """Weiche Tasche mit Klappe und zwei Schnallen."""
    rows = []
    for t in (0.0, 0.08, 0.3, 0.7, 0.92, 1.0):
        shrink = 0.80 if t in (0.0, 1.0) else 0.95 if t in (0.08, 0.92) else 1.0
        z = center.z - size.z / 2 + size.z * t
        rows.append([center + Vector((math.copysign(abs(math.cos(a)) ** 0.5, math.cos(a)) * size.x / 2 * shrink,
                                      math.copysign(abs(math.sin(a)) ** 0.5, math.sin(a)) * size.y / 2 * shrink, z - center.z))
                     for a in (math.tau * k / 16 for k in range(16))])
    piece.grid(rows, MAIN, around=True, ends=True)
    out = sign * (size.x / 2 + 0.008)
    flap = [[center + Vector((out if t > 0.01 else sign * -size.x * 0.3, d * size.y * 0.53, size.z * (0.52 - 0.45 * t))) for d in (-1, -0.5, 0, 0.5, 1)] for t in (0.0, 0.05, 0.6, 1.0)]
    piece.slab(flap, [[p - Vector((sign * 0.008, 0, 0)) for p in row] for row in flap], TRIM)
    for d in (-0.28, 0.28):
        spot = center + Vector((out + sign * 0.004, d * size.y, 0.05 * size.z))
        piece.tube([spot + Vector((0, 0, 0.05)), spot + Vector((0, 0, -0.06))], 0.012, MAIN, 6, 0.4)
        piece.tube([spot + Vector((0, 0, 0.0)), spot + Vector((sign * 0.006, 0, 0))], 0.014, METAL, 4)


def bags(base: Horse) -> None:
    piece = Piece(base, "saddle_bags", TRUNK)
    shell(piece, -0.30, -0.12, lambda _t: 0.42, 0.030, 0.010, 4, 7, MAIN)
    for sign in (-1, 1):
        spot = drape(base, -0.21, 0.52, 0.05, 9)[-1 if sign > 0 else 0]
        bag(piece, spot + Vector((sign * 0.06, 0, 0.02)), Vector((0.13, 0.30, 0.30)), sign)
    piece.finish(base.rig)
    piece = Piece(base, "pommel_bags", TRUNK)
    for sign in (-1, 1):
        spot = drape(base, 0.50, 0.30, 0.03, 9)[-1 if sign > 0 else 0]
        bag(piece, spot + Vector((sign * 0.05, 0.0, 0)), Vector((0.10, 0.16, 0.20)), sign)
        piece.strap([spot, Vector((0, 0.48, 1.66))], 0.03, MAIN, 0.02, 5)
    piece.finish(base.rig)
    piece = Piece(base, "bed_roll", TRUNK)                                  # Schlafrolle hinter dem Sattel
    top = base.outward(Vector((0, -0.17, 1.2)), Vector((0, 0, 1))).z + 0.085
    rows = []
    for x, r in ((-0.31, 0.03), (-0.31, 0.072), (-0.20, 0.076), (0, 0.078), (0.20, 0.076), (0.31, 0.072), (0.31, 0.03)):
        rows.append([Vector((x, -0.17 + math.cos(a) * r, top - 0.05 * (abs(x) / 0.31) ** 2 + math.sin(a) * r)) for a in (math.tau * k / 14 for k in range(14))])
    piece.grid(rows, MAIN, around=True, ends=True)
    for x in (-0.16, 0.16):
        ring = [Vector((x, -0.17 + math.cos(a) * 0.081, top - 0.05 * (abs(x) / 0.31) ** 2 + math.sin(a) * 0.081)) for a in (math.tau * k / 14 for k in range(14))]
        piece.tube(ring, 0.010, TRIM, 6, 1.0, closed=True)
    piece.finish(base.rig)


# ---------------------------------------------------------------------------------------------- Decken

def blankets(base: Horse) -> None:
    def make(name: str, start: float, end: float, reach: Callable[[float], float], offset: float, thick: float, binding: float, rows: int, girth: bool = False,
             chest: bool = False) -> None:
        piece = Piece(base, name, TRUNK)
        shell(piece, start, end, reach, offset, thick, rows, 10, MAIN, binding)
        if girth:
            for y in (0.05, 0.25):
                piece.band(Vector((0, y, 1.18)), Vector((0, 1, 0)), 0.045, TRIM, 0.045, 128, 232, 18)
        if chest:
            for z in (1.22, 1.10):                                          # Verschluss quer über die Brust
                center = Vector((0, end - 0.03, z))
                line = []
                for degree in range(-84, 85, 12):
                    direction = Vector((math.sin(math.radians(degree)), math.cos(math.radians(degree)), 0))
                    line.append(base.outward(center, direction) + direction * (offset + thick * 0.5))
                piece.tube(line, 0.022, TRIM, 6, 0.3)
        piece.finish(base.rig)
    make("pad_square", -0.10, 0.41, lambda _t: 0.60, 0.004, 0.012, 0.012, 12)
    make("pad_round", -0.10, 0.41, lambda t: 0.44 + 0.18 * math.sin(math.pi * min(max(t * 0.9 + 0.05, 0), 1)), 0.004, 0.012, 0.012, 14)
    make("pad_western", -0.20, 0.41, lambda _t: 0.50, 0.004, 0.022, 0.014, 12)
    make("pad_fleece", -0.11, 0.41, lambda t: 0.40 + 0.20 * math.sin(math.pi * t), 0.004, 0.032, 0.0, 14)
    make("quarter_sheet", -0.62, 0.10, lambda t: 0.62 + 0.05 * t, 0.016, 0.008, 0.012, 14)
    make("blanket", -0.64, 0.46, lambda t: 0.80 - 0.10 * smooth(0.12, 0.0, t), 0.024, 0.012, 0.016, 20, True, True)
    make("blanket_thick", -0.64, 0.46, lambda t: 0.84 - 0.10 * smooth(0.12, 0.0, t), 0.026, 0.034, 0.020, 20, True, True)


# ---------------------------------------------------------------------------------------------- Putzzeug und Reitausrüstung

def ellipse(rx: float, ry: float, z: float, sides: int = 20, cx: float = 0.0, cy: float = 0.0, square: float = 1.0) -> list[Vector]:
    """Querschnitt in der Höhe z. square < 1 macht ihn eckiger."""
    return [Vector((cx + math.copysign(abs(math.cos(a)) ** square, math.cos(a)) * rx, cy + math.copysign(abs(math.sin(a)) ** square, math.sin(a)) * ry, z))
            for a in (math.tau * k / sides for k in range(sides))]


def stack(piece: Piece, rows: list[list[Vector]], material_index: int = MAIN) -> None:
    piece.grid(rows, material_index, around=True, ends=True)


def helmet() -> None:
    """Sitzt auf dem Kopf der Spielfigur: Ursprung am Kopfknochen, +y vorn."""
    piece = Piece(None, "rider_helmet")
    rows = [ellipse(0.112 * math.cos(a), 0.137 * math.cos(a), 0.125 + 0.128 * math.sin(a), 24, 0, -0.004) for a in (math.radians(d) for d in range(0, 86, 10))]
    stack(piece, [ellipse(0.114, 0.139, 0.092, 24, 0, -0.004)] + rows)
    piece.grid([ellipse(0.1155, 0.1405, 0.104, 24, 0, -0.004), ellipse(0.1175, 0.1425, 0.116, 24, 0, -0.004), ellipse(0.1145, 0.1395, 0.130, 24, 0, -0.004)], TRIM, around=True)
    brim_out, brim_in = [], []                                              # Schild vorn
    for reach, drop in ((0.0, 0.0), (0.5, 0.004), (1.0, 0.014)):
        row = []
        for k in range(11):
            a = math.radians(35 + 110 * k / 10)
            bulge = math.sin(math.radians(180 * k / 10)) ** 0.6
            row.append(Vector((math.cos(a) * (0.113 + 0.045 * reach * bulge * 0.5), math.sin(a) * (0.138 + 0.052 * reach * bulge) - 0.004, 0.108 - drop)))
        brim_out.append(row)
        brim_in.append([p - Vector((0, 0, 0.007)) for p in row])
    piece.slab(brim_out, brim_in)
    for sign in (-1, 1):                                                    # Kinnriemen
        piece.tube([Vector((sign * 0.108, 0.02, 0.10)), Vector((sign * 0.098, 0.05, 0.02)), Vector((sign * 0.055, 0.085, -0.035)), Vector((0, 0.095, -0.045))], 0.007, TRIM, 6, 0.4)
    piece.finish()


def rider_gear() -> None:
    piece = Piece(None, "rider_vest")
    stack(piece, [ellipse(0.17, 0.11, 0.0, 24, square=0.7), ellipse(0.175, 0.115, 0.03, 24, square=0.7), ellipse(0.165, 0.108, 0.22, 24, square=0.7),
                  ellipse(0.185, 0.118, 0.36, 24, square=0.7), ellipse(0.16, 0.10, 0.46, 24, square=0.7), ellipse(0.09, 0.075, 0.50, 24)])
    for z in (0.10, 0.20, 0.30):
        piece.tube(ellipse(0.176, 0.115, z, 24, square=0.7), 0.006, TRIM, 5, closed=True)
    piece.tube([Vector((0, 0.112, 0.02)), Vector((0, 0.112, 0.22)), Vector((0, 0.122, 0.36)), Vector((0, 0.10, 0.46))], 0.008, METAL)
    piece.finish()
    piece = Piece(None, "rider_gloves")
    for sign in (-1, 1):
        cx = sign * 0.075
        stack(piece, [ellipse(0.036, 0.024, 0.0, 14, cx), ellipse(0.031, 0.021, 0.05, 14, cx), ellipse(0.042, 0.022, 0.09, 14, cx), ellipse(0.043, 0.019, 0.14, 14, cx)])
        piece.tube(ellipse(0.038, 0.026, 0.006, 14, cx), 0.006, TRIM, 6, closed=True)
        for finger, (x, top) in enumerate(((-0.031, 0.195), (-0.010, 0.215), (0.012, 0.208), (0.032, 0.185))):
            piece.tube([Vector((cx + x, 0, 0.13)), Vector((cx + x, 0.004, (0.13 + top) / 2)), Vector((cx + x * 1.1, 0.0, top))], 0.0115, MAIN, 8)
        piece.tube([Vector((cx - sign * 0.036, 0, 0.075)), Vector((cx - sign * 0.060, 0.004, 0.11)), Vector((cx - sign * 0.066, 0.004, 0.145))], 0.0125, MAIN, 8)
    piece.finish()

    def boot(piece: Piece, cx: float, low: float, sole: bool) -> None:
        rows = [ellipse(0.045, 0.050, 0.10, 16, cx), ellipse(0.048, 0.054, 0.18, 16, cx), ellipse(0.062, 0.068, 0.30, 16, cx, -0.006), ellipse(0.060, 0.066, 0.42, 16, cx)]
        piece.grid([r for r in rows if r[0].z >= low], MAIN, around=True, ends=True)
        if sole:
            stack(piece, [ellipse(0.042, 0.10, 0.02, 16, cx, 0.045), ellipse(0.044, 0.105, 0.045, 16, cx, 0.045), ellipse(0.042, 0.075, 0.08, 16, cx, 0.022), ellipse(0.045, 0.050, 0.115, 16, cx)])
            stack(piece, [ellipse(0.045, 0.108, 0.008, 16, cx, 0.045), ellipse(0.045, 0.108, 0.022, 16, cx, 0.045)], TRIM)
            stack(piece, [ellipse(0.036, 0.034, -0.012, 12, cx, -0.02), ellipse(0.038, 0.036, 0.012, 12, cx, -0.02)], TRIM)
        piece.tube(ellipse(0.062, 0.068, 0.41, 16, cx), 0.006, TRIM, 6, closed=True)
    piece = Piece(None, "rider_boots")
    boot(piece, -0.085, 0.0, True)
    boot(piece, 0.085, 0.0, True)
    piece.finish()
    piece = Piece(None, "rider_chaps")
    for cx in (-0.085, 0.085):
        boot(piece, cx, 0.0, False)
        for z in (0.16, 0.24, 0.32):
            piece.tube([Vector((cx + 0.055, 0.0, z)), Vector((cx + 0.066, 0.0, z))], 0.011, METAL, 6)
        piece.tube([Vector((cx - 0.02, 0.058, 0.11)), Vector((cx - 0.02, 0.070, 0.30)), Vector((cx - 0.02, 0.064, 0.41))], 0.006, TRIM)
    piece.finish()
    piece = Piece(None, "safety_stirrup")
    arch = [Vector((math.sin(a) * 0.062, 0, 0.075 - math.cos(a) * -0.062)) for a in (math.radians(d) for d in range(-90, 61, 15))]
    piece.tube([Vector((-0.062, 0, 0.0))] + arch, 0.007, MAIN, 8)
    piece.tube([Vector((0.056, 0, 0.105)), Vector((0.070, 0, 0.05)), Vector((0.062, 0, 0.0))], 0.009, TRIM, 8)
    stack(piece, [ellipse(0.072, 0.026, -0.006, 16, square=0.5), ellipse(0.072, 0.026, 0.008, 16, square=0.5)], TRIM)
    piece.tube([Vector((-0.02, 0, 0.142)), Vector((0.02, 0, 0.142))], 0.010, MAIN, 6)
    piece.finish()


def care_tools() -> None:
    def bristles(piece: Piece, rx: float, ry: float, length: float, material_index: int) -> None:
        for i in range(-6, 7):
            for k in range(-3, 4):
                x, y = i / 6.5 * rx, k / 3.5 * ry
                if (x / rx) ** 2 + (y / ry) ** 2 < 0.95:
                    piece.tube([Vector((x, y, 0)), Vector((x * 1.05, y * 1.05, -length))], 0.0048, material_index, 4)
    piece = Piece(None, "tool_curry")
    stack(piece, [ellipse(0.045, 0.030, 0.034), ellipse(0.068, 0.047, 0.026), ellipse(0.070, 0.050, 0.0)])
    for scale in (1.0, 0.68, 0.36):
        piece.tube(ellipse(0.066 * scale, 0.046 * scale, -0.004), 0.006, MAIN, 6, closed=True)
    piece.tube([Vector((0, -0.055, 0.01)), Vector((0, -0.045, 0.045)), Vector((0, 0.045, 0.045)), Vector((0, 0.055, 0.01))], 0.013, TRIM, 6, 0.3)
    piece.finish()
    piece = Piece(None, "tool_brush")
    stack(piece, [ellipse(0.095, 0.042, 0.0, 24, square=0.8), ellipse(0.100, 0.045, 0.010, 24, square=0.8), ellipse(0.096, 0.042, 0.026, 24, square=0.8), ellipse(0.07, 0.030, 0.034, 24)])
    bristles(piece, 0.092, 0.038, 0.034, TRIM)
    piece.finish()
    piece = Piece(None, "tool_comb")
    stack(piece, [ellipse(0.075, 0.006, 0.0, 16, square=0.4), ellipse(0.078, 0.007, 0.012, 16, square=0.4), ellipse(0.070, 0.006, 0.028, 16, square=0.4)])
    for i in range(16):
        x = -0.070 + 0.140 * i / 15
        piece.tube([Vector((x, 0, 0.004)), Vector((x, 0, -0.050))], 0.0026, MAIN, 4)
    stack(piece, [ellipse(0.040, 0.012, 0.026, 14, square=0.6), ellipse(0.044, 0.014, 0.045, 14, square=0.6), ellipse(0.036, 0.010, 0.062, 14, square=0.6)], TRIM)
    piece.finish()
    piece = Piece(None, "tool_scraper")
    ring = [Vector((math.sin(a) * 0.055, 0, 0.17 - math.cos(a) * 0.080)) for a in (math.radians(d) for d in range(15, 346, 15))]
    piece.tube(ring, 0.010, MAIN, 6, 0.4)
    piece.tube([Vector((0, 0, 0.10)), Vector((0, 0, 0.05)), Vector((0, 0, -0.04))], 0.015, TRIM, 10)
    piece.finish()
    piece = Piece(None, "tool_sponge")
    stack(piece, [ellipse(0.062, 0.040, 0.0, 20, square=0.6), ellipse(0.074, 0.050, 0.012, 20, square=0.6), ellipse(0.072, 0.049, 0.042, 20, square=0.6), ellipse(0.060, 0.038, 0.054, 20, square=0.6)])
    piece.finish()
    piece = Piece(None, "tool_pick")
    piece.tube([Vector((0, 0, -0.07)), Vector((0, 0.004, -0.02)), Vector((0, 0, 0.045))], 0.013, MAIN, 10)
    piece.tube([Vector((0, 0, 0.04)), Vector((0, 0.002, 0.075)), Vector((0, 0.022, 0.098)), Vector((0, 0.046, 0.090))], 0.0055, TRIM, 8)
    piece.tube([Vector((0, -0.004, -0.062)), Vector((0, -0.036, -0.062))], 0.013, TRIM, 8)
    piece.finish()
    piece = Piece(None, "tool_tin")
    stack(piece, [ellipse(0.050, 0.050, 0.0, 24), ellipse(0.052, 0.052, 0.004, 24), ellipse(0.052, 0.052, 0.070, 24)])
    stack(piece, [ellipse(0.055, 0.055, 0.066, 24), ellipse(0.055, 0.055, 0.086, 24), ellipse(0.050, 0.050, 0.090, 24)], TRIM)
    piece.tube([Vector((0.02, 0.0, 0.088)), Vector((0.075, 0.03, 0.13))], 0.006, METAL, 8)
    piece.finish()
    piece = Piece(None, "tool_box")
    stack(piece, [ellipse(0.165, 0.095, 0.0, 24, square=0.25), ellipse(0.170, 0.100, 0.02, 24, square=0.25), ellipse(0.175, 0.105, 0.15, 24, square=0.25)])
    stack(piece, [ellipse(0.182, 0.112, 0.145, 24, square=0.25), ellipse(0.182, 0.112, 0.175, 24, square=0.25), ellipse(0.165, 0.095, 0.192, 24, square=0.25)])
    piece.tube([Vector((-0.07, 0, 0.185)), Vector((-0.06, 0, 0.225)), Vector((0.06, 0, 0.225)), Vector((0.07, 0, 0.185))], 0.010, TRIM, 8)
    for x in (-0.10, 0.10):
        piece.tube([Vector((x, 0.108, 0.17)), Vector((x, 0.116, 0.15)), Vector((x, 0.110, 0.125))], 0.013, METAL, 6, 0.4)
    piece.finish()
    piece = Piece(None, "tool_hay")
    ball = [ellipse(math.sin(a) * 0.12 + 0.01, math.sin(a) * 0.11 + 0.01, -math.cos(a) * 0.15 + 0.15, 20) for a in (math.radians(d) for d in range(4, 172, 14))]
    stack(piece, ball)
    for turn in range(10):
        for way in (-1, 1):
            line = []
            for i in range(13):
                a = math.radians(6 + 160 * i / 12)
                b = math.tau * turn / 10 + way * 1.6 * i / 12
                line.append(Vector((math.cos(b) * (math.sin(a) * 0.126 + 0.01), math.sin(b) * (math.sin(a) * 0.116 + 0.01), -math.cos(a) * 0.155 + 0.15)))
            piece.tube(line, 0.0036, TRIM, 4)
    piece.tube([Vector((0, 0, 0.30)), Vector((0.01, 0, 0.35)), Vector((-0.005, 0, 0.41))], 0.007, TRIM, 6)
    piece.finish()
    piece = Piece(None, "tool_bucket")
    outer = [ellipse(0.105 + 0.030 * t, 0.105 + 0.030 * t, 0.24 * t, 24) for t in (0.0, 0.5, 1.0)]
    piece.grid([ellipse(0.02, 0.02, 0.0, 24)] + outer + [ellipse(0.125, 0.125, 0.24, 24), ellipse(0.120, 0.120, 0.19, 24), ellipse(0.02, 0.02, 0.20, 24)], MAIN, around=True)
    piece.tube(ellipse(0.137, 0.137, 0.235, 24), 0.007, MAIN, 6, closed=True)
    piece.tube([Vector((math.cos(a) * 0.137, 0.05, 0.225 + math.sin(a) * 0.13)) for a in (math.radians(d) for d in range(0, 181, 15))], 0.005, METAL, 6)
    piece.finish()


def main() -> None:
    mx.new_scene()
    base = Horse()
    base.rig = fg.make_rig(base.builder._bones())
    saddle(base, "saddle_allround", roll=0.018)
    saddle(base, "saddle_dressage", flap=0.56, forward=-0.03, flap_width=0.29, cantle=0.15, pommel=0.12, roll=0.028)
    saddle(base, "saddle_jumping", flap=0.40, forward=0.13, flap_width=0.36, cantle=0.105, pommel=0.09, roll=0.024)
    saddle(base, "saddle_trail", back=-0.12, flap=0.44, flap_width=0.38, cantle=0.14, pommel=0.13, width=0.18, stirrup="wood", roll=0.02)
    saddle(base, "saddle_western", back=-0.13, front=0.40, flap=0.42, cantle=0.19, pommel=0.12, width=0.19, skirt=0.62, horn=0.075, stirrup="wood")
    saddle(base, "saddle_treeless", flap=0.36, cantle=0.10, pommel=0.085, seat=0.065, flap_width=0.40, width=0.18)
    saddle(base, "saddle_icelandic", back=-0.10, flap=0.48, forward=-0.02, flap_width=0.33, cantle=0.10, pommel=0.085, seat=0.05)
    bareback_pad(base)
    bridles(base)
    blankets(base)
    leg_piece(base, "boots_front", (0.20, 0.46), None, straps=3)
    leg_piece(base, "boots_hind", None, (0.20, 0.46), straps=3)
    leg_piece(base, "boots_fetlock", None, (0.15, 0.30), thick=0.014, straps=1)
    leg_piece(base, "bandages", (0.17, 0.48), (0.17, 0.48), 0.005, 0.009, spiral=True)
    leg_piece(base, "leg_bands", (0.26, 0.34), (0.26, 0.34), 0.008, 0.006)
    leg_piece(base, "hoof_boots", (-0.05, 0.13), (-0.05, 0.13), 0.005, 0.010, straps=0)
    bell_boots(base)
    head_gear(base)
    neck_cover(base)
    straps(base)
    bags(base)
    helmet()
    rider_gear()
    care_tools()
    mx.export_model("horse_tack", "animals")


main()
