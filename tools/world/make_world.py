# Startpunkt der Welt «Tannental» (Python 3, ohne Zusatzpakete). Erzeugt:
#   - Pflanzen und Steine: scenes/world/nature/*.tscn
#   - Weltdaten (Gelände, Wege, Bewuchs): data/world/tannental.tres
#   - Gebäude und Dekoration je Zone: scenes/world/tannental/zone_X_Z.tscn
#   - Materialien für Boden und Wasser: assets/materials/terrain.tres, water.tres
# Aufruf im Projektordner:  python tools/world/make_world.py .
#
# ACHTUNG: Überschreibt diese Dateien. Wer die Welt im Godot-Editor weiterbearbeitet, ändert danach dort
# (oder überträgt Änderungen hierher) – nicht beides. Siehe documentation/architecture/welt-und-zonen.md.
import math, os, sys, re

ROOT = sys.argv[1]
WORLD_SIZE = 1024.0
ZONE_SIZE = 256.0


def write(rel, text):
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


def f(v):
    s = ('%.4f' % v).rstrip('0').rstrip('.')
    return '0' if s in ('-0', '') else s


def v3(x, y, z):
    return 'Vector3(%s, %s, %s)' % (f(x), f(y), f(z))


def v2(x, z):
    return 'Vector2(%s, %s)' % (f(x), f(z))


# ------------------------------------------------------------------------------------------------
# Pflanzen und Steine (Palette-Formen). Werden zu MultiMesh «gebacken».
# ------------------------------------------------------------------------------------------------

def cyl(top, bottom, h, seg=6):
    return ('CylinderMesh', {'top_radius': top, 'bottom_radius': bottom, 'height': h,
                             'radial_segments': seg, 'rings': 1, 'cap_top': top > 0})


def sph(r, h, seg=7, rings=4):
    return ('SphereMesh', {'radius': r, 'height': h, 'radial_segments': seg, 'rings': rings})


def box(x, y, z):
    return ('BoxMesh', {'size': (x, y, z)})


def mesh_props(kind, props):
    lines = []
    for k, val in props.items():
        if isinstance(val, bool):
            lines.append('%s = %s' % (k, 'true' if val else 'false'))
        elif isinstance(val, tuple):
            lines.append('%s = %s' % (k, v3(*val)))
        elif isinstance(val, int):
            lines.append('%s = %d' % (k, val))
        else:
            lines.append('%s = %s' % (k, f(val)))
    return lines


def basis(rot_deg=(0, 0, 0), scale=(1, 1, 1)):
    # Rotation Y·X·Z wie Godot (YXZ-Euler), danach Skalierung.
    rx, ry, rz = [math.radians(a) for a in rot_deg]
    cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
    Rx = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]
    Ry = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
    Rz = [[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]
    def mul(a, b):
        return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    m = mul(mul(Ry, Rx), Rz)
    for i in range(3):
        for j in range(3):
            m[i][j] *= scale[j]
    return m


def transform_str(m, pos):
    # Godot schreibt die Basis zeilenweise: Transform3D(m00, m01, m02, m10, m11, m12, m20, m21, m22, Ursprung)
    vals = [m[0][0], m[0][1], m[0][2], m[1][0], m[1][1], m[1][2], m[2][0], m[2][1], m[2][2]]
    return 'Transform3D(%s, %s)' % (', '.join(f(v) for v in vals), ', '.join(f(p) for p in pos))


def nature_scene(name, title, parts):
    """parts: (node_name, mesh, pos, rot_deg, scale, swatch)"""
    subs, nodes = [], []
    for i, (node, mesh, pos, rot, scale, swatch) in enumerate(parts):
        mid = '%s_%d' % (mesh[0], i)
        subs.append('[sub_resource type="%s" id="%s"]\n%s\n' % (mesh[0], mid, '\n'.join(mesh_props(*mesh))))
        nodes.append('[node name="%s" type="MeshInstance3D" parent="."]\ntransform = %s\nmesh = SubResource("%s")\n'
                     'script = ExtResource("palette_mesh")\nswatch = &"%s"\n'
                     % (node, transform_str(basis(rot, scale), pos), mid, swatch))
    root_name = ''.join(p.capitalize() for p in name.split('_'))
    text = '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://scripts/world/palette_mesh.gd" id="palette_mesh"]\n\n'
    text += '\n'.join(subs) + '\n'
    text += '[node name="%s" type="Node3D"]\neditor_description = "%s"\n\n' % (root_name, title)
    text += '\n'.join(nodes)
    write('scenes/world/nature/%s.tscn' % name, text)


N = (0, 0, 0)
ONE = (1, 1, 1)
nature_scene('tree_leaf', 'Laubbaum ca. 7 m (Buche/Ahorn). Streu-Objekt des Fuchsenwalds.', [
    ('Trunk', cyl(0.18, 0.3, 3.2), (0, 1.6, 0), N, ONE, 'rinde'),
    ('CrownMain', sph(2.2, 3.6), (0, 4.6, 0), N, ONE, 'laub_sommer'),
    ('CrownRight', sph(1.6, 2.6), (1.0, 5.6, 0.4), N, ONE, 'laub_sommer'),
    ('CrownLeft', sph(1.5, 2.4), (-0.9, 5.4, -0.6), N, ONE, 'laub_fruehling'),
])
nature_scene('tree_pine_tall', 'Hohe Tanne ca. 8 m. Streu-Objekt des Fuchsenwalds und Bergwalds.', [
    ('Trunk', cyl(0.15, 0.28, 2.6), (0, 1.3, 0), N, ONE, 'rinde'),
    ('ConeLow', cyl(0.0, 2.0, 3.2, 7), (0, 3.4, 0), N, ONE, 'nadeln'),
    ('ConeMid', cyl(0.0, 1.5, 2.8, 7), (0, 5.0, 0), N, ONE, 'nadeln'),
    ('ConeTop', cyl(0.0, 1.0, 2.4, 7), (0, 6.6, 0), N, ONE, 'nadeln'),
])
nature_scene('tree_birch', 'Birke ca. 6 m mit hellem Stamm (Lagerwiese Birkenried).', [
    ('Trunk', cyl(0.09, 0.15, 4.4), (0, 2.2, 0), N, ONE, 'stoff_weiss'),
    ('Crown', sph(1.3, 3.4, 6, 4), (0, 5.0, 0), N, ONE, 'laub_fruehling'),
    ('CrownTop', sph(1.0, 2.4, 6, 4), (0.5, 6.2, 0.2), N, ONE, 'laub_fruehling'),
])
nature_scene('bush_round', 'Runder Busch ca. 1,2 m. Man läuft hindurch.', [
    ('Main', sph(0.9, 1.3, 6, 3), (0, 0.55, 0), N, ONE, 'laub_sommer'),
    ('Side', sph(0.6, 0.9, 6, 3), (0.65, 0.4, 0.3), N, ONE, 'laub_sommer'),
])
nature_scene('bush_hazel', 'Haselbusch, locker und hell.', [
    ('Main', sph(0.7, 1.6, 6, 3), (0, 0.8, 0), N, ONE, 'laub_fruehling'),
    ('Left', sph(0.55, 1.2, 6, 3), (-0.6, 0.6, 0.2), N, ONE, 'laub_fruehling'),
    ('Right', sph(0.5, 1.1, 6, 3), (0.5, 0.55, -0.35), N, ONE, 'laub_sommer'),
])
nature_scene('grass_tuft', 'Grasbüschel 0,5 m.', [
    ('BladeA', cyl(0.0, 0.07, 0.5, 3), (0, 0.22, 0), (12, 0, 0), ONE, 'gras_dunkel'),
    ('BladeB', cyl(0.0, 0.07, 0.45, 3), (0.08, 0.2, 0.05), (-10, 40, 14), ONE, 'gras_dunkel'),
    ('BladeC', cyl(0.0, 0.07, 0.55, 3), (-0.07, 0.24, 0.04), (8, 100, -12), ONE, 'gras'),
])
nature_scene('grass_tuft_dry', 'Trockenes Grasbüschel 0,45 m.', [
    ('BladeA', cyl(0.0, 0.07, 0.45, 3), (0, 0.2, 0), (-12, 0, 6), ONE, 'gras_trocken'),
    ('BladeB', cyl(0.0, 0.07, 0.4, 3), (0.07, 0.18, -0.05), (10, 70, 10), ONE, 'gras_trocken'),
])
nature_scene('flowers_meadow', 'Wiesenblumen (gelb, weiss, blau).', [
    ('StemA', cyl(0.015, 0.015, 0.35, 3), (0, 0.17, 0), N, ONE, 'gras'),
    ('HeadA', sph(0.06, 0.08, 5, 2), (0, 0.36, 0), N, ONE, 'blume_gelb'),
    ('StemB', cyl(0.015, 0.015, 0.28, 3), (0.15, 0.14, 0.08), N, ONE, 'gras'),
    ('HeadB', sph(0.06, 0.08, 5, 2), (0.15, 0.29, 0.08), N, ONE, 'blume_weiss'),
    ('StemC', cyl(0.015, 0.015, 0.31, 3), (-0.1, 0.15, 0.14), N, ONE, 'gras'),
    ('HeadC', sph(0.06, 0.08, 5, 2), (-0.1, 0.32, 0.14), N, ONE, 'blume_blau'),
])
nature_scene('fern', 'Farn im Wald, 0,5 m.', [
    ('Leaf%d' % i, box(0.1, 0.02, 0.45), (math.sin(math.radians(a)) * 0.16, 0.2, math.cos(math.radians(a)) * 0.16),
     (-50, a, 0), ONE, 'moos') for i, a in enumerate(range(0, 360, 72))
])
nature_scene('rock_small', 'Feldstein ca. 1 m.', [
    ('Rock', sph(0.6, 0.8, 5, 3), (0, 0.15, 0), (0, 0, 8), (1.3, 0.8, 1.0), 'stein'),
    ('Chip', sph(0.3, 0.4, 5, 2), (0.6, 0.08, 0.3), N, (1.0, 0.8, 1.2), 'stein_dunkel'),
])

# ------------------------------------------------------------------------------------------------
# Welt-Daten
# ------------------------------------------------------------------------------------------------

VILLAGE_Y = -2.0
STATION_Y = -6.0

pads = [  # name, x, z, radius, height, falloff
    ('Wegkreuz', 0, 6, 9, 0, 10),
    ('Pfadiheim', 0, -20, 13, 0, 10),
    ('Lagerwiese', 16, 12, 14, 0, 12),
    ('Falkenhuegel', 26, -11, 6, 7.5, 8),
    ('Dorfplatz', 0, 115, 22, VILLAGE_Y, 18),
    ('Bahnhof', 0, 205, 16, STATION_Y, 16),
    ('Hochsitz', -203, -69, 4, 0.5, 10),
    ('Fuchsbau', -260, 40, 4, 0, 10),
]
hills = [  # name, x, z, radius, height, water_level (None = kein See)
    ('Falkenhuegel', 33, -13, 30, 9, None),
    ('Birkensee', 210, 95, 75, -10, -3.2),
    ('Fuchsenhubel', -150, -230, 80, 22, None),
    ('Grauhorn', -260, -430, 190, 60, None),
    ('Falkenstock', 200, -470, 220, 75, None),
    # Rahmen am Horizont (ausserhalb der begehbaren Welt)
    ('HorizontWest', -900, -200, 400, 120, None),
    ('HorizontOst', 900, -300, 420, 140, None),
    ('HorizontSuedwest', -850, 500, 350, 70, None),
    ('HorizontSuedost', 850, 450, 350, 60, None),
    ('HorizontSued', 0, 950, 400, 50, None),
    ('HorizontNordwest', -300, -900, 450, 160, None),
    ('HorizontNordost', 350, -950, 450, 180, None),
]
ramps = [  # name, direction, start, end, height
    ('Anstieg Nord', (0, -1), 150, 500, 70),
    ('Abfall Sued', (0, 1), 60, 200, -6),
]
paths = []  # name, points, width, swatch, water, depth, lift, flattens


def path(name, points, width, swatch='weg', water=False, depth=0.0, lift=0.1, flattens=True):
    paths.append((name, points, width, swatch, water, depth, lift, flattens))


path('Dorfstrasse', [(0, 6), (0, 40), (2, 80), (0, 110), (0, 150), (0, 196)], 4.0, 'kies')
path('Weg Pfadiheim', [(0, 6), (0, -12)], 3.0)
path('Weg Falkenhuegel', [(2, -4), (12, -8), (21, -10)], 2.5)
path('Weg Lagerwiese', [(4, 8), (11, 10)], 2.5)
path('Waldweg', [(-6, -14), (-40, -20), (-90, -40), (-150, -55), (-196, -60), (-236, -12), (-256, 34)], 2.5)
path('Wanderweg Nord', [(12, -22), (18, -60), (8, -120), (-30, -180), (-70, -250), (-120, -300)], 2.0)
path('Gasse West', [(0, 112), (-44, 114)], 3.0, 'kies')
path('Gasse Ost', [(0, 108), (46, 106)], 3.0, 'kies')
path('Gasse Sued', [(0, 132), (30, 150)], 2.5, 'kies')
path('Weg Birkensee', [(46, 106), (100, 102), (140, 98)], 2.0)
path('Bahndamm', [(-600, 212), (600, 212)], 5.0, 'kies')
path('Schiene Nord', [(-600, 211.25), (600, 211.25)], 0.12, 'eisen', lift=0.2, flattens=False)
path('Schiene Sued', [(-600, 212.75), (600, 212.75)], 0.12, 'eisen', lift=0.2, flattens=False)
path('Tannbach', [(60, -500), (70, -300), (56, -160), (47, -60), (46, 0), (50, 40), (100, 72), (150, 86), (185, 92)],
     3.0, 'wasser', water=True, depth=1.2)

# Gebäude: Name, x, z, Breite (Vielfaches von 2), Blickrichtung der Tür (n/s/e/w), Dach, Kamin, Höhe
buildings = [
    ('Pfadiheim', 0, -24, 10, 's', 'shingle', True, 0.0),
    ('Laden', -22, 100, 6, 'e', 'tile', False, VILLAGE_Y),
    ('Baeckerei', -22, 128, 6, 'e', 'shingle', True, VILLAGE_Y),
    ('Gemeindehaus', 22, 98, 10, 'w', 'tile', True, VILLAGE_Y),
    ('HausOst', 24, 124, 6, 'w', 'tile', False, VILLAGE_Y),
    ('HausNordwest', -24, 82, 6, 'e', 'shingle', True, VILLAGE_Y),
    ('HausNordost', 20, 78, 8, 'w', 'tile', True, VILLAGE_Y),
    ('HausWest', -48, 108, 4, 's', 'shingle', False, VILLAGE_Y),
    ('HausGasse', 46, 98, 6, 's', 'tile', True, VILLAGE_Y),
    ('HausSued', 34, 158, 6, 'w', 'tile', False, VILLAGE_Y),
    ('Bahnhof', 0, 199, 8, 's', 'tile', True, STATION_Y),
]
for b in buildings:
    if b[0] not in ('Pfadiheim', 'Bahnhof'):
        pads.append(('Haus ' + b[0], b[1], b[2], b[3] / 2 + 3, b[7], 8))

scatter = [
    # name, scenes, area (x, z, w, d), spacing, noise_threshold, scale min/max, collision, clearance,
    # max_slope, follows_vegetation, visibility, avoids_pads, seed
    ('Fuchsenwald', ['common/tree_pine', 'nature/tree_pine_tall', 'nature/tree_leaf'], (-512, -512, 500, 1024), 7.0,
     -0.35, 0.8, 1.25, 0.3, 3.0, 40, False, 0, True, 11),
    ('Bergwald', ['nature/tree_pine_tall', 'common/tree_pine'], (-12, -512, 524, 330), 9.0,
     -0.1, 0.8, 1.3, 0.3, 3.0, 40, False, 0, True, 12),
    ('Feldgehoelze', ['nature/tree_leaf', 'nature/tree_birch'], (60, -182, 452, 694), 20.0,
     0.3, 0.8, 1.2, 0.3, 4.0, 30, False, 0, True, 13),
    ('Birkenried', ['nature/tree_birch'], (-8, -8, 70, 50), 8.0,
     0.05, 0.8, 1.15, 0.15, 2.0, 30, False, 0, True, 14),
    ('Dorfbaeume', ['nature/tree_leaf'], (-60, 70, 120, 100), 18.0,
     0.2, 0.9, 1.3, 0.3, 2.0, 25, False, 0, True, 15),
    ('Buesche', ['nature/bush_round', 'nature/bush_hazel'], (-512, -512, 1024, 1024), 11.0,
     0.0, 0.7, 1.3, 0.0, 2.0, 35, True, 180, True, 21),
    ('Gras', ['nature/grass_tuft', 'nature/grass_tuft', 'nature/grass_tuft_dry'], (-512, -512, 1024, 1024), 3.0,
     -0.25, 0.7, 1.4, 0.0, 0.6, 40, True, 70, False, 22),
    ('Blumen', ['nature/flowers_meadow'], (-12, -200, 524, 712), 5.0,
     0.2, 0.8, 1.3, 0.0, 0.8, 25, True, 90, False, 23),
    ('Farn', ['nature/fern'], (-512, -512, 500, 1024), 4.5,
     -0.3, 0.7, 1.4, 0.0, 1.0, 40, True, 70, False, 24),
    ('Feldsteine', ['nature/rock_small'], (-512, -512, 1024, 1024), 26.0,
     -1.0, 0.6, 2.2, 0.0, 2.0, 60, False, 250, True, 25),
]

# Abbaubare Schichten → Datei in data/harvest/ (E-047)
harvest = {'Fuchsenwald': 'baum', 'Bergwald': 'baum', 'Feldgehoelze': 'baum', 'Birkenried': 'baum', 'Dorfbaeume': 'baum',
           'Feldsteine': 'feldstein'}


def world_tres():
    ext = ['[ext_resource type="Script" path="res://scripts/data_types/world_data.gd" id="1_world"]',
           '[ext_resource type="Script" path="res://scripts/data_types/terrain_ramp.gd" id="2_ramp"]',
           '[ext_resource type="Script" path="res://scripts/data_types/terrain_hill.gd" id="3_hill"]',
           '[ext_resource type="Script" path="res://scripts/data_types/terrain_pad.gd" id="4_pad"]',
           '[ext_resource type="Script" path="res://scripts/data_types/terrain_path.gd" id="5_path"]',
           '[ext_resource type="Script" path="res://scripts/data_types/scatter_layer.gd" id="6_scatter"]',
           '[ext_resource type="Material" path="res://assets/materials/terrain.tres" id="7_terrain"]',
           '[ext_resource type="Material" path="res://assets/materials/water.tres" id="8_water"]']
    scene_ids = {}
    for layer in scatter:
        for sc in layer[1]:
            if sc not in scene_ids:
                scene_ids[sc] = 's_' + sc.split('/')[-1]
                ext.append('[ext_resource type="PackedScene" path="res://scenes/world/%s.tscn" id="%s"]' % (sc, scene_ids[sc]))
    for h in dict.fromkeys(harvest.values()):
        ext.append('[ext_resource type="Resource" path="res://data/harvest/%s.tres" id="h_%s"]' % (h, h))
    subs = ['[sub_resource type="FastNoiseLite" id="Noise_ground"]\nseed = 7\nfrequency = 0.012\nfractal_octaves = 3\n']
    refs = {'ramps': [], 'hills': [], 'pads': [], 'paths': [], 'scatter_layers': []}
    for i, (name, d, start, end, h) in enumerate(ramps):
        rid = 'Ramp_%d' % i
        subs.append('[sub_resource type="Resource" id="%s"]\nscript = ExtResource("2_ramp")\nname = "%s"\ndirection = %s\n'
                    'start = %s\nend = %s\nheight = %s\n' % (rid, name, v2(*d), f(start), f(end), f(h)))
        refs['ramps'].append(rid)
    for i, (name, x, z, r, h, water) in enumerate(hills):
        hid = 'Hill_%d' % i
        text = ('[sub_resource type="Resource" id="%s"]\nscript = ExtResource("3_hill")\nname = "%s"\ncenter = %s\n'
                'radius = %s\nheight = %s\n' % (hid, name, v2(x, z), f(r), f(h)))
        if water is not None:
            text += 'has_water = true\nwater_level = %s\n' % f(water)
        subs.append(text)
        refs['hills'].append(hid)
    for i, (name, x, z, r, h, fall) in enumerate(pads):
        pid = 'Pad_%d' % i
        subs.append('[sub_resource type="Resource" id="%s"]\nscript = ExtResource("4_pad")\nname = "%s"\ncenter = %s\n'
                    'radius = %s\nheight = %s\nfalloff = %s\n' % (pid, name, v2(x, z), f(r), f(h), f(fall)))
        refs['pads'].append(pid)
    for i, (name, pts, w, sw, water, depth, lift, flat) in enumerate(paths):
        pid = 'Path_%d' % i
        flat_pts = ', '.join('%s, %s' % (f(x), f(z)) for x, z in pts)
        text = ('[sub_resource type="Resource" id="%s"]\nscript = ExtResource("5_path")\nname = "%s"\n'
                'points = PackedVector2Array(%s)\nwidth = %s\nswatch = &"%s"\n' % (pid, name, flat_pts, f(w), sw))
        if water:
            text += 'is_water = true\ndepth = %s\n' % f(depth)
        if abs(lift - 0.1) > 1e-6:
            text += 'lift = %s\n' % f(lift)
        if not flat:
            text += 'flattens_ground = false\n'
        subs.append(text)
        refs['paths'].append(pid)
    for i, (name, scenes, area, spacing, thr, smin, smax, coll, clear, slope, follows, vis, avoid, seed) in enumerate(scatter):
        sid = 'Scatter_%d' % i
        text = ('[sub_resource type="Resource" id="%s"]\nscript = ExtResource("6_scatter")\nname = "%s"\n'
                'scenes = Array[PackedScene]([%s])\narea = Rect2(%s, %s, %s, %s)\nspacing = %s\nnoise_threshold = %s\n'
                'min_scale = %s\nmax_scale = %s\ncollision_radius = %s\nclearance = %s\nmax_slope = %s\n'
                % (sid, name, ', '.join('ExtResource("%s")' % scene_ids[s] for s in scenes), *[f(a) for a in area],
                   f(spacing), f(thr), f(smin), f(smax), f(coll), f(clear), f(slope)))
        if not avoid:
            text += 'avoids_pads = false\n'
        if follows:
            text += 'follows_vegetation_setting = true\n'
        if vis:
            text += 'visibility_distance = %s\n' % f(vis)
        text += 'seed = %d\n' % seed
        if name in harvest:
            text += 'harvest = ExtResource("h_%s")\n' % harvest[name]
        subs.append(text)
        refs['scatter_layers'].append(sid)

    def arr(script, ids):
        return 'Array[ExtResource("%s")]([%s])' % (script, ', '.join('SubResource("%s")' % i for i in ids))
    body = ('[resource]\nscript = ExtResource("1_world")\nsize = %s\nzone_size = %s\ngrid_step = 4.0\nfar_grid_step = 32.0\n'
            'far_ring_zones = 3\nzone_scene_pattern = "res://scenes/world/tannental/zone_{x}_{z}.tscn"\n'
            'noise = SubResource("Noise_ground")\nnoise_amplitude = 3.0\nramps = %s\nhills = %s\npads = %s\npaths = %s\n'
            'terrain_material = ExtResource("7_terrain")\nwater_material = ExtResource("8_water")\n'
            'forest_layer_name = "Fuchsenwald"\nscatter_layers = %s\n'
            % (f(WORLD_SIZE), f(ZONE_SIZE), arr('2_ramp', refs['ramps']), arr('3_hill', refs['hills']),
               arr('4_pad', refs['pads']), arr('5_path', refs['paths']), arr('6_scatter', refs['scatter_layers'])))
    text = '[gd_resource type="Resource" script_class="WorldData" format=3]\n\n' + '\n'.join(ext) + '\n\n' + \
        '\n'.join(subs) + '\n' + body
    write('data/world/tannental.tres', text)


world_tres()

write('assets/materials/terrain.tres', '''[gd_resource type="StandardMaterial3D" format=3]

[resource]
resource_name = "terrain"
vertex_color_use_as_albedo = true
vertex_color_is_srgb = true
roughness = 0.95
''')
write('assets/materials/water.tres', '''[gd_resource type="StandardMaterial3D" format=3]

[resource]
resource_name = "water"
transparency = 1
albedo_color = Color(0.2, 0.42, 0.52, 0.78)
metallic = 0.1
roughness = 0.08
''')

# ------------------------------------------------------------------------------------------------
# Zonen-Szenen: Gebäude aus Bausatz-Teilen und Ortsdekoration
# ------------------------------------------------------------------------------------------------

KIT = 'res://scenes/buildings/kits/'
NATURE = 'res://scenes/world/nature/'
FACING = {'n': 0.0, 'w': math.pi / 2, 's': math.pi, 'e': -math.pi / 2}  # Drehung so, dass die Tür (−Z) dorthin zeigt


def zone_of(x, z):
    half = WORLD_SIZE / 2
    return (max(0, min(3, int(math.floor((x + half) / ZONE_SIZE)))), max(0, min(3, int(math.floor((z + half) / ZONE_SIZE)))))


zones = {}


class Placer:
    """Sammelt Teile (Szenen-Instanzen und Palette-Formen) einer Gruppe mit eigener Lage."""
    def __init__(self, name, x, y, z, yaw):
        self.name, self.origin, self.yaw = name, (x, y, z), yaw
        self.items = []  # (kind, ref, local_pos, local_basis, node_name, swatch)
        zones.setdefault(zone_of(x, z), []).append(self)

    def part(self, scene, pos, yaw=0.0, node=None, extra_basis=None):
        b = extra_basis if extra_basis is not None else basis((0, math.degrees(yaw), 0))
        self.items.append(('scene', scene, pos, b, node, None))

    def shape(self, mesh, pos, swatch, node, rot=(0, 0, 0), scale=(1, 1, 1)):
        self.items.append(('mesh', mesh, pos, basis(rot, scale), node, swatch))


def house(name, x, z, width, facing, roof, chimney, y):
    p = Placer(name, x, y, z, FACING[facing])
    n = width // 2
    xs = [-width / 2 + 1 + 2 * i for i in range(n)]
    door = n // 2
    for i, px in enumerate(xs):
        for j, pz in enumerate((-1, 1)):
            p.part(KIT + 'kit_holz/kit_holz_floor_2x2.tscn', (px, 0, pz), node='Floor%d%d' % (i, j))
        front = 'wall_door_2m' if i == door else ('wall_window_2m' if i % 2 == 0 else 'wall_2m')
        p.part(KIT + 'kit_holz/kit_holz_%s.tscn' % front, (px, 0, -2), node='Front%d' % i)
        back = 'wall_window_2m' if i % 2 == 1 else 'wall_2m'
        p.part(KIT + 'kit_holz/kit_holz_%s.tscn' % back, (px, 0, 2), math.pi, node='Back%d' % i)
        roof_part = 'roof_shingle_2m' if roof == 'shingle' else 'roof_2m'
        p.part(KIT + 'kit_holz/kit_holz_%s.tscn' % roof_part, (px, 2.7899, 0), node='Roof%d' % i)
        p.part(KIT + 'kit_holz/kit_holz_roof_ridge_2m.tscn', (px, 4.4625, 0), node='Ridge%d' % i)
    p.part(KIT + 'kit_holz/kit_holz_wall_4m.tscn', (-width / 2, 0, 0), math.pi / 2, node='SideLeft')
    p.part(KIT + 'kit_holz/kit_holz_wall_4m.tscn', (width / 2, 0, 0), -math.pi / 2, node='SideRight')
    for cx in (-1, 1):
        for cz in (-1, 1):
            p.part(KIT + 'kit_holz/kit_holz_corner.tscn', (cx * width / 2, 0, cz * 2), node='Corner%d%d' % (cx + 1, cz + 1))
    p.part(KIT + 'kit_holz/kit_holz_gable_4m.tscn', (-width / 2, 3, 0), math.pi / 2, node='GableLeft')
    p.part(KIT + 'kit_holz/kit_holz_gable_4m.tscn', (width / 2, 3, 0), -math.pi / 2, node='GableRight')
    if chimney:
        p.part(KIT + 'kit_stein/kit_stein_chimney.tscn', (width / 2 - 1.2, 0, 0.9), node='Chimney')
    return p


def vertical(length, thickness):
    """Basis, die ein liegendes Teil (entlang X) aufstellt; dazu der Versatz, damit es unten mittig steht."""
    return basis((0, 0, 90)), (thickness / 2, length / 2, 0)


for b in buildings:
    h = house(*b)
    if b[0] == 'Pfadiheim':
        # Altes Haus am Waldrand: etwas verwachsen.
        for i, (bx, bz, sc) in enumerate([(-5.6, -1.5, 'bush_round'), (-5.4, 1.6, 'bush_hazel'), (5.8, 1.8, 'bush_round'),
                                          (-3.5, 3.0, 'bush_hazel'), (2.5, 3.1, 'bush_round')]):
            h.part(NATURE + sc + '.tscn', (bx, 0, bz), i * 1.3, node='Overgrowth%d' % i)
    if b[0] == 'Bahnhof':
        for i in range(5):
            h.part(KIT + 'kit_stein/kit_stein_platform_4m.tscn', (-8 + 4 * i, 0, -10.3), math.pi, node='Platform%d' % i)

# Dorfplatz mit Brunnen und Bäumen
plaza = Placer('Dorfplatz', 0, VILLAGE_Y, 115, 0)
plaza.part(KIT + 'kit_stein/kit_stein_fountain.tscn', (-8, 0, 0), math.pi / 2, node='Brunnen')
for i, (tx, tz) in enumerate([(-12, -12), (-12, 12), (12, -14), (12, 14)]):
    plaza.part('res://scenes/world/nature/tree_leaf.tscn', (tx, 0, tz), i * 0.9, node='Platzbaum%d' % i)
for i in range(4):
    plaza.part(KIT + 'kit_stein/kit_stein_wall_2m.tscn', (-16, 0, -3 + 2 * i), math.pi / 2, node='Mauer%d' % i)

# Gartenzäune im Dorf
fence = Placer('Gartenzaun', -22, VILLAGE_Y, 114, 0)
for i in range(4):
    fence.part(KIT + 'kit_zaun/kit_zaun_post.tscn', (-4 + 2 * i, 0, -4), node='Post%d' % i)
    if i < 3:
        fence.part(KIT + 'kit_zaun/kit_zaun_fence_2m.tscn', (-3 + 2 * i, 0, -4), node='Fence%d' % i)

# Hochsitz im Fuchsenwald (Pionierbau)
seat = Placer('Hochsitz', -203, 0.5, -69, 0.4)
leg_basis, leg_shift = vertical(4.0, 0.16)
for i, (lx, lz) in enumerate([(-0.9, -0.9), (0.9, -0.9), (-0.9, 0.9), (0.9, 0.9)]):
    seat.part(KIT + 'kit_pionier/kit_pionier_log_4m.tscn', (lx + leg_shift[0], leg_shift[1], lz),
              node='Leg%d' % i, extra_basis=leg_basis)
for i, lx in enumerate((-0.35, 0.35)):
    seat.part(KIT + 'kit_pionier/kit_pionier_log_4m.tscn', (lx + leg_shift[0], leg_shift[1], 1.05),
              node='LadderRail%d' % i, extra_basis=leg_basis)
seat.part(KIT + 'kit_holz/kit_holz_floor_2x2.tscn', (0, 3.0, 0), node='Floor')
seat.part(KIT + 'kit_zaun/kit_zaun_fence_2m.tscn', (0, 3.2, -1.0), node='RailFront')
seat.part(KIT + 'kit_zaun/kit_zaun_fence_2m.tscn', (-1.0, 3.2, 0), math.pi / 2, node='RailLeft')
seat.part(KIT + 'kit_zaun/kit_zaun_fence_2m.tscn', (1.0, 3.2, 0), -math.pi / 2, node='RailRight')
seat.part(KIT + 'kit_pionier/kit_pionier_tarp_3x3.tscn', (0, 4.05, 0), node='Roof')
for i in range(6):
    seat.part(KIT + 'kit_holz/kit_holz_beam_2m.tscn', (0, 0.5 * i + 0.25, 1.05), node='Rung%d' % i,
              extra_basis=basis((0, 0, 0), (0.6, 0.5, 0.5)))

# Fuchsbau: Erdhügel mit Steinen und dunklem Eingang
den = Placer('Fuchsbau', -260, 0.0, 40, 0.8)
den.shape(sph(2.2, 2.4, 8, 4), (0, 0.2, 0), 'erde', 'Mound', scale=(1.0, 0.7, 1.2))
den.shape(sph(0.55, 0.9, 6, 3), (0, 0.35, -2.45), 'stein_dunkel', 'Entrance', scale=(1.0, 0.8, 0.4))
for i, (rx, rz, s) in enumerate([(1.6, -1.8, 1.2), (-1.7, -1.4, 0.9), (2.0, 1.0, 1.0)]):
    den.part(NATURE + 'rock_small.tscn', (rx, 0, rz), i * 2.1, node='Rock%d' % i,
             extra_basis=basis((0, i * 70, 0), (s, s, s)))

# Aussichtspunkt auf dem Falkenhügel: Geländer
look = Placer('Aussichtspunkt', 26, 7.5, -11, 0)
for i in range(3):
    look.part(KIT + 'kit_zaun/kit_zaun_fence_2m.tscn', (-2 + 2 * i, 0, -4.2), node='Rail%d' % i)
for i in range(4):
    look.part(KIT + 'kit_zaun/kit_zaun_post.tscn', (-3 + 2 * i, 0, -4.2), node='Post%d' % i)


def zone_scene(zone, placers):
    ext, ext_ids, subs, nodes = [], {}, [], []

    def ext_id(path):
        if path not in ext_ids:
            ext_ids[path] = '%d_%s' % (len(ext_ids) + 2, os.path.splitext(os.path.basename(path))[0])
            ext.append('[ext_resource type="PackedScene" path="%s" id="%s"]' % (path, ext_ids[path]))
        return ext_ids[path]
    for p in placers:
        ox, oy, oz = p.origin
        nodes.append('[node name="%s" type="Node3D" parent="."]\ntransform = %s\n' %
                     (p.name, transform_str(basis((0, math.degrees(p.yaw), 0)), (ox, oy, oz))))
        for k, (kind, ref, pos, b, node, swatch) in enumerate(p.items):
            tr = transform_str(b, pos)
            if kind == 'scene':
                nodes.append('[node name="%s" parent="%s" instance=ExtResource("%s")]\ntransform = %s\n' %
                             (node, p.name, ext_id(ref), tr))
            else:
                mid = '%s_%s_%d' % (ref[0], p.name, k)
                subs.append('[sub_resource type="%s" id="%s"]\n%s\n' % (ref[0], mid, '\n'.join(mesh_props(*ref))))
                nodes.append('[node name="%s" type="MeshInstance3D" parent="%s"]\ntransform = %s\nmesh = SubResource("%s")\n'
                             'script = ExtResource("palette_mesh")\nswatch = &"%s"\n' % (node, p.name, tr, mid, swatch))
    text = '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://scripts/world/palette_mesh.gd" id="palette_mesh"]\n'
    text += '\n'.join(ext) + '\n\n' + '\n'.join(subs) + ('\n' if subs else '')
    text += ('[node name="Zone_%d_%d" type="Node3D"]\neditor_description = "Von Hand gesetzte Gebäude und Dekoration '
             'der Zone %d/%d (erzeugt mit tools/world/make_world.py – Lage in Metern, Welt-Koordinaten)."\n\n' % (zone[0], zone[1], zone[0], zone[1]))
    text += '\n'.join(nodes)
    write('scenes/world/tannental/zone_%d_%d.tscn' % zone, text)


for zone, placers in zones.items():
    zone_scene(zone, placers)
print('Zonen:', sorted(zones.keys()), 'Gebäude-Pads:', len(pads), 'Wege:', len(paths))
