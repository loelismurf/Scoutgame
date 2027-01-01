# Startpunkt der Welt «Tannental» (Python 3, ohne Zusatzpakete). Erzeugt:
#   - Pflanzen und Steine: scenes/world/nature/*.tscn
#   - Weltdaten (Gelände, Wege, Bewuchs): data/world/tannental.tres
#   - Offenes Land rundherum (Dörfer, Strassen, Seen): data/world/wildland.tres
#   - Gebäude und Dekoration je Zone: scenes/world/tannental/zone_X_Z.tscn
#   - Materialien für Boden und Wasser: assets/materials/terrain.tres, water.tres
# Aufruf im Projektordner:  python tools/world/make_world.py .
#
# ACHTUNG: Überschreibt diese Dateien. Wer die Welt im Godot-Editor weiterbearbeitet, ändert danach dort
# (oder überträgt Änderungen hierher) – nicht beides. Siehe documentation/architecture/welt-und-zonen.md.
import json, math, os, re, struct, sys

from terrain_shape import GORGE, GORGE_ORIGIN, HILLS, LAKE_BASINS, RAMPS, shape_height

ROOT = sys.argv[1]
WORLD_SIZE = 1024.0             # das Tannental
ZONE_SIZE = 256.0
WILD_ZONES = 240                # so viele Zonen offenes Land auf jeder Seite; sie entstehen erst, wenn jemand hinkommt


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


N = (0, 0, 0)
ONE = (1, 1, 1)
# Alle Szenen in scenes/world/nature/ zeigen Blender-Modelle (tools/blender/vegetation/) und werden hier nicht erzeugt.

# ------------------------------------------------------------------------------------------------
# Welt-Daten
# ------------------------------------------------------------------------------------------------

VILLAGE_Y = -2.0
STATION_Y = -6.0
BRIDGE_Y = 0.3                  # Ufer beim Bachsteg
VIEWPOINT = (27, 7.5, -6)       # Aussichtskanzel (x, y, z)
ALP = (-62, 36.0, -330)         # Alp Sonnenegg: Mitte des Hofplatzes (x, y, z)
RUIN = (378, 44.0, -404)        # Ruine Hohenfels im Nebeltal: Mitte des Hofs (x, y, z)
SHORE_Y = -2.4                  # Seeufer: Bootsverleih und Volleyballfeld
SWIM = (166, -2.9, 137)         # Badeplatz (x, y, z)
MIRROR = (-385, -2.6, -128)     # Spiegelsee: Mitte (x, z) und Wasserspiegel (y); MIRROR_SHORE = Höhe des Ufers
MIRROR_SHORE = -1.8
MIRROR_SWIM = (-368.5, -2.3, -72)
TRACK_Z, SIDING_Z = 212, 216.5  # Hauptgleis und Abstellgleis
RAIL_ZONE = 512                 # so weit nach Westen und Osten liegen Gleise mit Schwellen

# Kreise ohne Bewuchs, Wege enden an ihrem Rand: Dorfplatz (Radius wie im Modell lw_plaza), Hofplatz der Alp, Sandfeld
PAVED = {'Dorfplatz': 13.5, 'Alp Sonnenegg': 11, 'Volleyballfeld': 9}
PAVED_LIFT = {'Dorfplatz': 0.1}   # so hoch liegt das Pflaster über dem Boden

pads = [  # name, x, z, radius, height, falloff
    # Der Hügel steht vor seinen Nachbarn: Was später kommt, gleicht aus. So bleiben Heim und Wiese eben und
    # der Hügel ist von Westen und Süden begehbar (Weg höchstens 33 Grad; Figuren schaffen 45). Osten: Steilflanke mit Geländer.
    ('Falkenhuegel', 26, -11, 5, 7.5, 20),
    ('Wegkreuz', 0, 6, 9, 0, 10),
    ('Pfadiheim', 0, -20, 9, 0, 16),
    ('Lagerwiese', 16, 12, 9, 0, 14),
    ('Zeltwiese', 23.5, 47, 19, 0, 9),
    ('Dorfplatz', 0, 115, 22, VILLAGE_Y, 18),
    ('Reitstall', -50, 135, 10.5, VILLAGE_Y, 14),
    ('Bahnhof', 0, 205, 16, STATION_Y, 16),
    ('Hochsitz', -203, -69, 4, 0.5, 10),
    ('Fuchsbau', -260, 40, 4, 0, 10),
    ('Bachsteg West', 41, -75, 4, BRIDGE_Y, 2),
    ('Bachsteg Ost', 54.6, -75, 4, BRIDGE_Y, 2),
    ('Abteilungswiese', -46, 46, 20, 0, 14),
    ('Bauparzellen Waldrand', -86, 46, 13, 0, 12),
    ('Alp Sonnenegg', ALP[0], ALP[2], 23, ALP[1], 24),
    ('Bootsverleih', 147, 111, 6, SHORE_Y, 6),
    ('Volleyballfeld', 140, 135, 12, SHORE_Y, 8),
    ('Badeplatz', SWIM[0], SWIM[2], 6, SWIM[1], 5),
    ('Spielwiese', 112, 126, 15, SHORE_Y, 10),
    ('Saegerei', 60, 119, 7, VILLAGE_Y, 8),
    ('Spiegelsee Verleih', -322, -112, 6, MIRROR_SHORE, 7),
    ('Spiegelsee Badeplatz', MIRROR_SWIM[0], MIRROR_SWIM[2], 6, MIRROR_SWIM[1], 6),
    ('Hohenfels', RUIN[0], RUIN[2], 11, RUIN[1], 9),
]
# Dorf der Pfadileute, ihr Lagerplatz und ihr Ratskreis (make_story_places.py): Hier baut niemand etwas Eigenes. Die Lage der
# zwei Plätze steht auch in data/camps/hosts/fuchsenrueti.tres.
reserved_pads = [('Fuchsenrueti', -122, 60, 20, 0.6, 8), ('Fuchsenlager', -172, 62, 15, 0.3, 12), ('Fuchsenkreis', -217, 62, 10, 0.7, 12)]
# Lichtungen und Weiden im Wald: Name, Mitte (x, z), halbe Breite und halbe Länge
meadows = [
    ('Alpweide', -66, -312, 62, 50),
    ('Rehlichtung', -178, -98, 26, 20),
    ('Nebeltal', 399, -420, 34, 28),
    ('Reitstall', -50, 134, 13, 14),
    ('Spiegelsee', -364, -100, 62, 62),
]
# Hügel, Anstiege und Schlucht stehen in terrain_shape.py (auch das Blender-Skript der Schlucht braucht sie).
hills, ramps = HILLS, RAMPS
paths = []  # name, points, width, swatch, water, depth, lift, flattens


def path(name, points, width, swatch='weg', water=False, depth=0.0, lift=0.1, flattens=True):
    paths.append((name, points, width, swatch, water, depth, lift, flattens))


path('Dorfstrasse', [(0, 6), (0, 40), (2, 80), (0, 110), (0, 150), (0, 196)], 4.0, 'kies')
path('Weg Pfadiheim', [(0, 6), (0, -12)], 3.0)
path('Weg Falkenhuegel', [(0, -3), (12, -8), (21, -10)], 2.5)
path('Weg Lagerwiese', [(0, 7), (4, 8), (11, 10)], 2.5)
path('Weg Zeltwiese', [(0.3, 47), (5.5, 47)], 2.0)
path('Waldweg', [(0, -3), (-10, -4), (-24, -13), (-40, -20), (-90, -40), (-150, -55), (-196, -60), (-236, -12), (-256, 34)], 2.5)
path('Weg Spiegelsee', [(-196, -60), (-222, -84), (-262, -102), (-300, -118), (-329, -125)], 2.0)
path('Weg Badeplatz Spiegelsee', [(-300, -118), (-322, -92), (-342, -72), (-362, -66)], 1.8)
path('Wanderweg Nord', [(0, -11), (4, -14.2), (10.4, -18.4), (13, -26), (18, -60), (8, -120), (-30, -180), (-70, -250), (-120, -300)], 2.0)
path('Gasse West', [(0, 112), (-44, 114)], 3.0, 'kies')
path('Gasse Ost', [(0, 108), (46, 106)], 3.0, 'kies')
path('Gasse Sued', [(0, 132), (30, 150)], 2.5, 'kies')
path('Weg Birkensee', [(46, 106), (100, 102), (140, 98), (151, 98)], 2.0)
path('Weg Badeplatz', [(140, 98), (138, 108), (142, 120), (155, 130), (162, 139)], 2.0)
path('Weg Spielwiese', [(142, 120), (128, 124)], 1.8)
path('Weg Saegerei', [(46, 106), (54, 109), (60, 113)], 3.0, 'kies')
path('Bahndamm', [(-WORLD_SIZE / 2, 212), (WORLD_SIZE / 2, 212)], 5.0, 'kies')   # draussen führt ihn der WildPlanner weiter
path('Abstellgleis', [(40, 216), (30, 216.5), (-31, 216.5)], 4.0, 'kies')
path('Tannbach', [(60, -500), (70, -300), (56, -160), (47, -60), (46, 0), (50, 40), (100, 72), (150, 86), (185, 92)],
     3.0, 'wasser', water=True, depth=1.2)

# Strassen vom Tannental hinaus ins offene Land; sie enden genau am Rand (GATES), dort übernimmt der WildPlanner
GATES = [(-512, 52), (512, -92), (62, 512), (-22, -512)]
path('Strasse West', [(-256, 34), (-310, 62), (-380, 44), (-450, 60), GATES[0]], 3.0, 'kies')
path('Strasse Ost', [(322, -117), (380, -98), (450, -104), GATES[1]], 3.0, 'kies')
path('Strasse Sued', [(76, 104), (84, 150), (80, 212), (74, 290), (52, 380), (66, 450), GATES[2]], 3.0, 'kies')
path('Strasse Nord', [(-100, -280), (-114, -330), (-104, -390), (-62, -450), GATES[3]], 3.0, 'kies')

path('Weg Bachsteg', [(14.4, -75), (42.8, -75)], 2.0)
path('Weg Hirschlichtung', [(52.8, -75), (90, -72), (150, -58), (230, -78), (290, -104), (322, -117)], 2.0)
path('Weg Alp', [(-70, -250), (-60, -275), (-64, -300), (-62, -309)], 2.0)
path('Weg Schlucht', [(-60, -275), (-20, -292), (20, -312), (57.8, -322)], 1.8)
path('Alter Weg', [(80, -322), (110, -316), (140, -304), (190, -298), (250, -296), (310, -302), (340, -318), (354, -345), (367, -371), (378, -391)], 1.4)
path('Weg Bergsee', [(378, -391), (390, -396), (396, -408)], 1.2)
path('Weg Abteilungswiese', [(0, 44), (-14, 45), (-28, 46)], 2.5)
path('Weg Reitstall', [(-44, 114), (-46.6, 125)], 2.5, 'kies')
path('Weg Bauparzellen', [(-28, 46), (-66, 46), (-74, 46)], 2.5)
path('Zugang Altersheim', [(0, 158), (-9, 158)], 2.5, 'kies')
path('Zugang Hotel', [(0, 172), (11.5, 172)], 2.5, 'kies')
path('Weg Fuchsenrueti', [(-66, 46), (-70, 60), (-84, 65), (-98, 61), (-114, 60)], 2.2)
path('Weg Fuchsenlager', [(-130, 60), (-142, 61), (-160, 62)], 2.0)

# Häuser als fertige Modelle (assets/models/places): Name, Modell, x und z der Türseite (Mitte der Vorderwand),
# Blickrichtung der Tür, halbe Breite, halbe Tiefe, Höhe
model_houses = [
    ('Laden', 'lw_shop', -20, 100, 'e', 3.9, 3.5, VILLAGE_Y),
    ('Baeckerei', 'lw_bakery', -20, 128, 'e', 4.0, 3.6, VILLAGE_Y),
    ('Gemeindehaus', 'lw_town_hall', 20, 98, 'w', 5.0, 3.8, VILLAGE_Y),
    ('HausOst', 'lw_inn', 22, 124, 'w', 5.0, 4.4, VILLAGE_Y),               # Gasthaus mit Terrasse
    ('HausNordwest', 'lw_house_imhof', -22, 82, 'e', 5.2, 3.3, VILLAGE_Y),
    ('HausNordost', 'lw_house_aunt', 18, 78, 'w', 4.0, 3.5, VILLAGE_Y),     # Tante Vreni
    ('HausWest', 'lw_house_a', -48, 110, 's', 3.1, 2.8, VILLAGE_Y),
    ('HausGasse', 'lw_house_b', 46, 100, 's', 3.1, 2.9, VILLAGE_Y),
    ('HausSued', 'lw_house_c', 32, 158, 'w', 5.0, 3.1, VILLAGE_Y),
    ('HotelGubler', 'lw_hotel_gubler', 12, 172, 'w', 5.2, 4.2, -3.5),
    ('Altersheim', 'lw_care_home', -13, 158, 'e', 7.4, 4.0, -3.0),
    ('Bahnhof', 'station_building', -2, 201, 's', 2.7, 2.4, STATION_Y),     # Wartehalle rechts daneben
]
FACING = {'n': 0.0, 'w': math.pi / 2, 's': math.pi, 'e': -math.pi / 2}  # Drehung so, dass die Tür (−Z) dorthin zeigt
BACKWARDS = {'n': (0, 1), 'w': (1, 0), 's': (0, -1), 'e': (-1, 0)}      # von der Tür ins Haus hinein


def house_center(entry):
    _name, _model, x, z, facing, _half_x, half_y, _y = entry
    return x + BACKWARDS[facing][0] * half_y, z + BACKWARDS[facing][1] * half_y


for entry in model_houses:
    pads.append(('Haus ' + entry[0], *house_center(entry), math.hypot(entry[5], entry[6]) + 2.0, entry[7], 8))
pads += reserved_pads

# Grundflächen ohne Gras (x, z, halbe Breite, halbe Tiefe): alle Häuser oben und diese hier
bare_areas = [house_center(entry) + ((entry[5], entry[6]) if entry[4] in 'ns' else (entry[6], entry[5])) for entry in model_houses]
bare_areas += [(-50, 140.4, 5.2, 2.7),                                   # Reitstall (scenes/horses/horse_stable.tscn)
               (0, -26, 5.0, 4.0), (60, 119, 5.0, 3.4), (147, 111, 2.6, 2.2), (-322, -112, 2.6, 2.2)]                       # Pfadiheim, Sägerei, Bootsverleih
bare_areas += [(ALP[0] + x, ALP[2] + z, half, half) for x, z, half in ((-13, -3, 4.2), (2.5, -12, 4.4), (14, -2, 3.4), (6.5, 13, 2.0))]

scatter = [
    # name, scenes, area (x, z, w, d), spacing, noise_threshold, scale min/max, collision, clearance,
    # max_slope, follows_vegetation, visibility, avoids_pads, seed [, lake_depth (von, bis), floats]
    ('Fuchsenwald', ['common/tree_pine', 'nature/tree_pine_tall', 'nature/tree_leaf'], (-512, -512, 500, 1024), 7.0,
     -0.35, 0.8, 1.25, 0.35, 3.0, 40, False, 0, True, 11),
    ('Bergwald', ['nature/tree_pine_tall', 'common/tree_pine', 'nature/tree_larch'], (-12, -512, 524, 330), 9.0,
     -0.1, 0.8, 1.2, 0.35, 3.0, 40, False, 0, True, 12),
    ('Feldgehoelze', ['nature/tree_leaf', 'nature/tree_birch', 'nature/tree_maple'], (60, -182, 452, 694), 20.0,
     0.3, 0.8, 1.2, 0.35, 5.0, 30, False, 0, True, 13),
    ('Birkenried', ['nature/tree_birch'], (-8, -8, 70, 50), 8.0,
     0.05, 0.8, 1.15, 0.15, 2.0, 30, False, 0, True, 14),
    ('Dorfbaeume', ['nature/tree_leaf', 'nature/tree_maple'], (-60, 70, 120, 100), 18.0,
     0.2, 0.6, 0.85, 0.35, 5.0, 25, False, 0, True, 15),
    ('Buesche', ['nature/bush_round', 'nature/bush_hazel', 'nature/bush_round', 'nature/bush_blackberry'],
     (-512, -512, 1024, 1024), 9.5, 0.0, 0.7, 1.3, 0.0, 2.0, 35, True, 180, True, 21),
    ('Gras', ['nature/grass_tuft', 'nature/grass_tuft', 'nature/grass_tuft_dry'], (-512, -512, 1024, 1024), 2.2,
     -0.25, 0.7, 1.4, 0.0, 0.6, 40, True, 70, False, 22),
    ('Blumen', ['nature/flowers_meadow'], (-12, -200, 524, 712), 3.5,
     0.2, 0.8, 1.3, 0.0, 0.8, 25, True, 90, False, 23),
    ('Farn', ['nature/fern'], (-512, -512, 500, 1024), 2.6,
     -0.3, 0.7, 1.4, 0.0, 1.0, 40, True, 70, False, 24),
    ('Feldsteine', ['nature/rock_small'], (-512, -512, 1024, 1024), 26.0,
     -1.0, 0.6, 2.2, 0.0, 2.0, 60, False, 250, True, 25),
    # Schichten mit Kollision nur dort, wo ohnehin Wald ist: TerrainSampler.is_tree_free() sucht freie Plätze für Orte.
    ('Totholz', ['nature/tree_dead'], (-512, -512, 500, 1024), 55.0,
     -0.3, 0.7, 1.1, 0.4, 4.0, 40, False, 0, True, 31),
    ('Baumstruenke', ['nature/tree_stump', 'nature/tree_stump_fungus', 'nature/tree_stump_broken'], (-512, -512, 500, 1024), 24.0,
     -0.35, 0.8, 1.4, 0.4, 2.0, 40, False, 120, True, 32),
    ('Waldboden', ['nature/moss_patch', 'nature/moss_patch', 'nature/mushroom_cluster'], (-512, -512, 500, 1024), 5.0,
     -0.35, 0.8, 1.5, 0.0, 1.0, 40, True, 50, True, 33),
    ('Alpenblumen', ['nature/flowers_alpine'], (-420, -512, 800, 180), 5.0,
     0.0, 0.8, 1.4, 0.0, 0.8, 40, True, 70, False, 34),
    ('Weideblumen', ['nature/flowers_alpine', 'nature/flowers_meadow'], (-220, -380, 230, 310), 4.0,
     -1.0, 0.7, 1.2, 0.0, 0.8, 35, True, 80, False, 39),
    ('Findlinge', ['nature/rock_large'], (-512, -512, 1024, 420), 75.0,
     -0.1, 0.6, 1.3, 1.1, 4.0, 45, False, 0, True, 35),
    ('Schilf', ['nature/reeds'], (130, 15, 160, 160), 1.6,
     -0.05, 0.8, 1.25, 0.0, 2.0, 40, True, 130, True, 36, (-0.1, 0.8), False),
    ('Seerosen', ['nature/water_lily'], (130, 15, 160, 160), 3.5,
     0.0, 0.8, 1.4, 0.0, 3.0, 40, True, 110, True, 37, (0.6, 2.2), True),
    ('Uferkiesel', ['nature/stream_stones'], (130, 15, 160, 160), 5.0,
     -1.0, 0.7, 1.5, 0.0, 1.0, 40, True, 80, True, 38, (-0.4, 0.3), False),
    # Zum Sammeln: überall gleich dicht, weil der Server dieselben Stellen kennen muss
    ('Waldpilze', ['nature/waldpilze'], (-512, -512, 500, 1024), 34.0,
     -0.35, 0.9, 1.25, 0.0, 2.0, 35, False, 70, True, 41),
    ('Wiesenkraeuter', ['nature/wiesenkraeuter'], (-12, -200, 524, 712), 38.0,
     0.0, 0.9, 1.3, 0.0, 1.5, 30, False, 70, True, 42),
    # Gebietseigene Sammelgüter (E-106)
    ('Schilfbuendel', ['nature/schilf'], (-512, -512, 1024, 1024), 13.0,
     -1.0, 0.9, 1.2, 0.0, 2.5, 40, False, 80, True, 43, (0.05, 0.55), False),
    ('Tannzapfen', ['nature/tannzapfen'], (-512, -512, 500, 1024), 36.0,
     -0.35, 1.7, 2.1, 0.0, 1.5, 35, False, 60, True, 44),
    ('Heublumen', ['nature/heublumen'], (-220, -400, 230, 260), 24.0,
     -1.0, 0.9, 1.25, 0.0, 1.5, 35, False, 70, True, 45),
    ('Bergkristalle', ['nature/bergkristall'], (-20, -420, 220, 190), 34.0,
     -1.0, 0.9, 1.3, 0.0, 2.0, 55, False, 70, True, 46),
    ('Harzstuempfe', ['nature/harz'], (300, -512, 212, 220), 28.0,
     -1.0, 0.9, 1.15, 0.0, 2.5, 40, False, 90, True, 47),
    # Junge Bäumchen, die man von Hand abbrechen kann (E-128): klein, darum ohne Stamm zum Anstossen
    ('Jungbaeume', ['common/tree_pine', 'nature/tree_leaf', 'nature/tree_birch'], (-512, -512, 500, 1024), 19.0,
     -0.35, 0.2, 0.34, 0.0, 1.5, 35, False, 120, True, 48),
]

# Auf Lichtungen: Diese Schichten wachsen dort nicht (1) oder nur dort (2), alle anderen überall
ON_MEADOWS = {'Fuchsenwald': 1, 'Bergwald': 1, 'Buesche': 1, 'Farn': 1, 'Totholz': 1, 'Baumstruenke': 1, 'Waldboden': 1, 'Weideblumen': 2, 'Waldpilze': 1, 'Tannzapfen': 1, 'Heublumen': 2, 'Jungbaeume': 1}
NOT_IN_SNOW = ('Buesche', 'Gras', 'Blumen', 'Farn', 'Waldboden', 'Alpenblumen', 'Waldpilze', 'Wiesenkraeuter', 'Heublumen')

# Diese Schichten wachsen auch im offenen Land: 1 = in den Wäldern, 2 = ausserhalb, 3 = überall
IN_WILDLAND = {'Fuchsenwald': 1, 'Feldgehoelze': 2, 'Buesche': 3, 'Gras': 3, 'Blumen': 2, 'Farn': 1, 'Feldsteine': 3, 'Totholz': 1,
               'Baumstruenke': 1, 'Waldboden': 1, 'Findlinge': 3, 'Schilf': 3, 'Seerosen': 3, 'Uferkiesel': 3,
               'Waldpilze': 1, 'Wiesenkraeuter': 2, 'Schilfbuendel': 3, 'Tannzapfen': 1, 'Jungbaeume': 1}

# So weit herum (m) wächst kein Unterholz, damit man kleine Sammelstellen findet
KEEPS_FREE = {'Tannzapfen': 1.3}

# Abbaubare Schichten → Datei in data/harvest/ (E-047)
harvest = {'Fuchsenwald': 'baum', 'Bergwald': 'baum', 'Feldgehoelze': 'baum', 'Birkenried': 'baum', 'Dorfbaeume': 'baum',
           'Feldsteine': 'feldstein', 'Waldpilze': 'waldpilze', 'Wiesenkraeuter': 'wiesenkraeuter',
           'Schilfbuendel': 'schilf', 'Tannzapfen': 'tannzapfen', 'Heublumen': 'heublumen', 'Bergkristalle': 'bergkristall', 'Harzstuempfe': 'harz', 'Jungbaeume': 'jungbaum', 'Totholz': 'duerrbaum'}


def world_tres():
    ext = ['[ext_resource type="Script" path="res://scripts/data_types/world_data.gd" id="1_world"]',
           '[ext_resource type="Script" path="res://scripts/data_types/terrain_ramp.gd" id="2_ramp"]',
           '[ext_resource type="Script" path="res://scripts/data_types/terrain_hill.gd" id="3_hill"]',
           '[ext_resource type="Script" path="res://scripts/data_types/terrain_pad.gd" id="4_pad"]',
           '[ext_resource type="Script" path="res://scripts/data_types/terrain_path.gd" id="5_path"]',
           '[ext_resource type="Script" path="res://scripts/data_types/scatter_layer.gd" id="6_scatter"]',
           '[ext_resource type="Script" path="res://scripts/data_types/terrain_gorge.gd" id="9_gorge"]',
           '[ext_resource type="Script" path="res://scripts/data_types/terrain_meadow.gd" id="10_meadow"]',
           '[ext_resource type="Material" path="res://assets/materials/terrain.tres" id="7_terrain"]',
           '[ext_resource type="Material" path="res://assets/materials/water.tres" id="8_water"]',
           '[ext_resource type="Resource" path="res://data/world/wildland.tres" id="11_wildland"]']
    scene_ids = {}
    for layer in scatter:
        for sc in layer[1]:
            if sc not in scene_ids:
                scene_ids[sc] = 's_' + sc.split('/')[-1]
                ext.append('[ext_resource type="PackedScene" path="res://scenes/world/%s.tscn" id="%s"]' % (sc, scene_ids[sc]))
    for h in dict.fromkeys(harvest.values()):
        ext.append('[ext_resource type="Resource" path="res://data/harvest/%s.tres" id="h_%s"]' % (h, h))
    subs = ['[sub_resource type="FastNoiseLite" id="Noise_ground"]\nseed = 7\nfrequency = 0.012\nfractal_octaves = 3\n',
            '[sub_resource type="FastNoiseLite" id="Noise_relief"]\nseed = 19\nfrequency = 0.075\nfractal_octaves = 2\n']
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
            text += 'has_water = true\nwater_level = %s\nbasin_depth = %s\n' % (f(water), f(LAKE_BASINS[name]))
        subs.append(text)
        refs['hills'].append(hid)
    for i, (name, x, z, r, h, fall) in enumerate(pads):
        pid = 'Pad_%d' % i
        subs.append('[sub_resource type="Resource" id="%s"]\nscript = ExtResource("4_pad")\nname = "%s"\ncenter = %s\n'
                    'radius = %s\nheight = %s\nfalloff = %s\n' % (pid, name, v2(x, z), f(r), f(h), f(fall))
                    + ('paved_radius = %s\n' % f(PAVED[name]) if name in PAVED else '')
                    + ('paved_lift = %s\n' % f(PAVED_LIFT[name]) if name in PAVED_LIFT else '')
                    + ('reserved = true\n' if any(name == pad[0] for pad in reserved_pads) else ''))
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
    subs.append('[sub_resource type="Resource" id="Gorge_0"]\nscript = ExtResource("9_gorge")\nname = "%s"\npoints = PackedVector2Array(%s)\n'
                'floor_half_width = %s\nrim_half_width = %s\ndepth_start = %s\ndepth_end = %s\n'
                % (GORGE['name'], ', '.join('%s, %s' % (f(x), f(z)) for x, z in GORGE['points']), f(GORGE['floor']), f(GORGE['rim']),
                   *[f(d) for d in GORGE['depth']]))
    for i, (name, x, z, width, length) in enumerate(meadows):
        subs.append('[sub_resource type="Resource" id="Meadow_%d"]\nscript = ExtResource("10_meadow")\nname = "%s"\ncenter = %s\nextent = %s\n'
                    % (i, name, v2(x, z), v2(width, length)))
    for i, (name, scenes, area, spacing, thr, smin, smax, coll, clear, slope, follows, vis, avoid, seed, *lake) in enumerate(scatter):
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
        if name in NOT_IN_SNOW:
            text += 'grows_in_snow = false\n'
        if name in ON_MEADOWS:
            text += 'on_meadows = %d\n' % ON_MEADOWS[name]
        if name in IN_WILDLAND:
            text += 'in_wildland = %d\n' % IN_WILDLAND[name]
        if name in KEEPS_FREE:
            text += 'keeps_free = %s\n' % f(KEEPS_FREE[name])
        text += 'seed = %d\n' % seed
        if lake:
            text += 'lake_depth = %s\n' % v2(*lake[0]) + ('floats = true\n' if lake[1] else '')
        if name in harvest:
            text += 'harvest = ExtResource("h_%s")\n' % harvest[name]
        subs.append(text)
        refs['scatter_layers'].append(sid)

    def arr(script, ids):
        return 'Array[ExtResource("%s")]([%s])' % (script, ', '.join('SubResource("%s")' % i for i in ids))
    body = ('[resource]\nscript = ExtResource("1_world")\nsize = %s\nzone_size = %s\nwildland = ExtResource("11_wildland")\ngrid_step = 2.0\nfar_grid_step = 32.0\n'
            'zone_scene_pattern = "res://scenes/world/tannental/zone_{x}_{z}.tscn"\n'
            'bare_areas = Array[Rect2]([%s])\n'
            'noise = SubResource("Noise_ground")\nnoise_amplitude = 3.0\nrelief_noise = SubResource("Noise_relief")\nrelief_amplitude = 0.25\nramps = %s\nhills = %s\npads = %s\npaths = %s\ngorges = %s\nmeadows = %s\n'
            'terrain_material = ExtResource("7_terrain")\nwater_material = ExtResource("8_water")\n'
            'forest_layer_name = "Fuchsenwald"\nscatter_layers = %s\n'
            % (f(WORLD_SIZE), f(ZONE_SIZE), ', '.join('Rect2(%s, %s, %s, %s)' % (f(x - hx), f(z - hz), f(hx * 2), f(hz * 2)) for x, z, hx, hz in bare_areas),
               arr('2_ramp', refs['ramps']), arr('3_hill', refs['hills']),
               arr('4_pad', refs['pads']), arr('5_path', refs['paths']), arr('9_gorge', ['Gorge_0']),
               arr('10_meadow', ['Meadow_%d' % i for i in range(len(meadows))]), arr('6_scatter', refs['scatter_layers'])))
    text = '[gd_resource type="Resource" script_class="WorldData" format=3]\n\n' + '\n'.join(ext) + '\n\n' + \
        '\n'.join(subs) + '\n' + body
    write('data/world/tannental.tres', text)


world_tres()

# Die Materialien für Boden und Wasser (assets/materials/terrain.tres, water.tres) werden von Hand gepflegt.

# ------------------------------------------------------------------------------------------------
# Zonen-Szenen: Gebäude aus Bausatz-Teilen und Ortsdekoration
# ------------------------------------------------------------------------------------------------

KIT = 'res://scenes/buildings/kits/'
NATURE = 'res://scenes/world/nature/'
PLACES = 'res://assets/models/places/'
EFFECTS = 'res://scenes/effects/'
PROPS = 'res://assets/models/props/'
SIGN_GAP = 0.12                 # Luft zwischen Wand und Schild (davor liegen Balken)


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


# Bahnhof: Perron, Hauptgleis über die ganze Welt, Weiche ins Abstellgleis mit dem Zug
platform = Placer('Perron', 0, STATION_Y, 209.3, math.pi)
platform.part('res://assets/models/props/sign_bahnhof_lindwil.glb', (6.8, 0.51, 1.15), node='Bahnhofschild')
for i in range(5):
    platform.part(KIT + 'kit_stein/kit_stein_platform_4m.tscn', (-8 + 4 * i, 0, 0), math.pi, node='Platform%d' % i)
SWITCH_X = 64                   # Anfang der Weiche; ihr Ast zweigt nach Westen ab
for i in range(2 * RAIL_ZONE // 16):
    x = -RAIL_ZONE + 8 + 16 * i
    if x != SWITCH_X - 8:
        Placer('Gleis%02d' % i, x, STATION_Y, TRACK_Z, 0).part(PLACES + 'rail_straight.glb', (0, 0, 0), node='Gleis')
siding = Placer('Abstellgleis', SWITCH_X, STATION_Y, TRACK_Z, math.pi)      # +X des Bausatzes zeigt nach Westen
for model in ('rail_switch', 'rail_curve'):
    siding.part(PLACES + model + '.glb', (0, 0, 0), node=model.title().replace('_', ''))
for i in range(4):
    siding.part(PLACES + 'rail_straight.glb', (36 + 16 * i, 0, TRACK_Z - SIDING_Z), node='Nebengleis%d' % i)
siding.part(PLACES + 'rail_buffer.glb', (91.5, 0, TRACK_Z - SIDING_Z), math.pi, node='Prellbock')
Placer('Zug', 2, STATION_Y, SIDING_Z, 0).part('res://assets/models/vehicles/train_regional.glb', (0, 0, 0), node='Regionalzug')

# Aus diesen Kaminen raucht es: Modell → Kamin (x, y) wie im Blender-Skript des Hauses. Die Höhe misst das Skript im Modell.
CHIMNEYS = {'lw_bakery': (-2.4, -1.6), 'lw_inn': (-2.9, -1.8), 'lw_house_aunt': (1.8, -0.7), 'lw_house_b': (1.7, -1.0),
            'lw_care_home': (1.5, -0.8), 'alp_farmhouse': (2.6, -1.4), 'alp_dairy': (1.5, -1.0)}
FALL_FOOT = (68.0 - GORGE_ORIGIN[0], shape_height(68.2, -336) - 11.0 - 0.1 - GORGE_ORIGIN[1], -340.2 - GORGE_ORIGIN[2])   # Fuss des Wasserfalls


def model_top(model, x, z, reach=0.3):
    """Höchster Punkt eines Modells im Umkreis von (x, z), gelesen aus der .glb-Datei."""
    data = open('assets/models/places/%s.glb' % model, 'rb').read()
    size = struct.unpack('<I', data[12:16])[0]
    info, binary = json.loads(data[20:20 + size]), 28 + size
    top = 0.0
    for accessor in {p['attributes']['POSITION'] for m in info['meshes'] for p in m['primitives']}:
        a = info['accessors'][accessor]
        view = info['bufferViews'][a['bufferView']]
        start, step = binary + view.get('byteOffset', 0) + a.get('byteOffset', 0), view.get('byteStride', 12)
        for i in range(a['count']):
            px, py, pz = struct.unpack_from('<3f', data, start + i * step)
            if abs(px - x) < reach and abs(pz - z) < reach:
                top = max(top, py)
    return top


# Schilder an den Häusern: Modell des Hauses → Schild, Höhe seiner Mitte und Abstand der Wand von der Hausmitte (Meter).
SIGNS = {'lw_bakery': ('sign_baeckerei', 5.22, 3.6), 'lw_shop': ('sign_laden', 5.05, 3.5), 'lw_inn': ('sign_zur_linde', 5.75, 4.4)}


# Wohnhäuser, an deren Tür man Streiche spielen kann (E-174): Modell → Mitte der Haustür, von der Hausmitte nach rechts (+X) gemessen.
# Die Türen stehen in tools/blender/places/make_village_houses.py und make_alp.py (dort von aussen gesehen, also mit anderem Vorzeichen).
HOMES = {'lw_house_a': 0.0, 'lw_house_b': 1.4, 'lw_house_c': 0.0, 'lw_house_aunt': 2.0, 'lw_house_imhof': 0.0, 'alp_farmhouse': 0.4}
DOOR_STEPS = {'lw_house_aunt': 0.2, 'alp_farmhouse': 0.15}      # Höhe der Schwelle, sonst 0.1
STORY_HOUSES = ['HausNordost']      # bei Tante Vreni hängt an der Tür schon die Geschichte


def smoke_from(placer, model, at=(0, 0, 0), yaw=0.0, node='Haus'):
    if model not in CHIMNEYS:
        return
    x, z = CHIMNEYS[model][0], -CHIMNEYS[model][1]
    turned = (math.cos(yaw) * x + math.sin(yaw) * z, -math.sin(yaw) * x + math.cos(yaw) * z)
    placer.part(EFFECTS + 'chimney_smoke.tscn', (at[0] + turned[0], at[1] + model_top(model, x, z), at[2] + turned[1]), node='Rauch' + node)


for entry in model_houses:
    cx, cz = house_center(entry)
    house = Placer(entry[0], cx, entry[7], cz, FACING[entry[4]])
    house.part(PLACES + entry[1] + '.glb', (0, 0, 0), node='Haus')
    smoke_from(house, entry[1])
    if entry[1] in SIGNS:
        sign, height, front = SIGNS[entry[1]]
        house.part(PROPS + sign + '.glb', (0, height, -front - SIGN_GAP), node='Schild')
    if entry[1] in HOMES and entry[0] not in STORY_HOUSES:
        house.part('res://scenes/pranks/prank_door.tscn', (HOMES[entry[1]], 0, -entry[6]), node='Haustuer')

# Pfadiheim: Türseite bei z = −22, das Haus wächst nach hinten (Norden)
Placer('Pfadiheim', 0, 0.0, -26, FACING['s']).part('res://scenes/world/places/falkennest.tscn', (0, 0, 0), node='Haus')

# Dorfplatz mit Pflaster, Brunnen und Bäumen
plaza = Placer('Dorfplatz', 0, VILLAGE_Y, 115, 0)
plaza.part(PLACES + 'lw_plaza.glb', (0, 0, 0), node='Pflaster')
plaza.part('res://scenes/world/places/village_fountain.tscn', (-8, 0, 0), FACING['e'], node='Brunnen')
for i, (tx, tz) in enumerate([(-12, -12), (-12, 12), (12, -14), (12, 14)]):
    plaza.part(NATURE + 'tree_leaf_kept.tscn', (tx, 0, tz), node='Platzbaum%d' % i,
               extra_basis=basis((0, math.degrees(i * 0.9), 0), (0.7, 0.7, 0.7)))   # im Dorf kleiner als im Wald
for i in range(4):
    plaza.part(KIT + 'kit_stein/kit_stein_wall_2m.tscn', (-16, 0, -3 + 2 * i), math.pi / 2, node='Mauer%d' % i)
for i, pz in enumerate((-4, 4)):
    plaza.part(KIT + 'kit_stein/kit_stein_pillar.tscn', (-16, 0, pz), node='Pfeiler%d' % i)

# Gartenzäune im Dorf
fence = Placer('Gartenzaun', -22, VILLAGE_Y, 114, 0)
for i in range(4):
    fence.part(KIT + 'kit_zaun/kit_zaun_post.tscn', (-4 + 2 * i, 0, -4), node='Post%d' % i)
    if i < 3:
        fence.part(KIT + 'kit_zaun/kit_zaun_fence_2m.tscn', (-3 + 2 * i, 0, -4), node='Fence%d' % i)

# Hochsitz im Fuchsenwald: Leiter zum Waldweg hin
Placer('Hochsitz', -203, 0.5, -69, 3.8).part('res://scenes/world/places/hochsitz.tscn', (0, 0, 0), node='Turm')

# Fuchsbau: Hügel mit Strunk und Wurzeln, Eingang zum Waldweg hin
Placer('Fuchsbau', -260, 0.0, 40, -0.6).part(PLACES + 'fox_den.glb', (0, 0, 0), node='Bau')

# Aussichtskanzel auf dem Falkenhügel: Blick nach Süden, Fels im Osten, Zugang vom Weg im Westen
Placer('Aussichtspunkt', *VIEWPOINT, FACING['s']).part(PLACES + 'viewpoint_adlerkanzel.glb', (0, 0, 0), node='Kanzel')

# Steg über den Tannbach (Weg zur Hirschlichtung)
Placer('Bachsteg', 47.8, BRIDGE_Y, -75, math.pi / 2).part(PLACES + 'footbridge_stream.glb', (0, 0, 0), node='Steg')

# Alp Sonnenegg: Wohnhaus, Stall und Käserei um den Hofplatz, Hofladen am Weg, Weidezaun gegen Süden
alp = Placer('Alp', *ALP, 0)
for node, model, ax, az, facing in (('Wohnhaus', 'alp_farmhouse', -13, -3, 200), ('Stall', 'alp_barn', 2.5, -12, 180), ('Kaeserei', 'alp_dairy', 14, -2, 125),
                                    ('Hofladen', 'alp_farm_shop', 6.5, 13, 95), ('Trog', 'alp_trough', 0.5, -1.5, 15)):
    alp.part('res://scenes/world/places/alp_trough.tscn' if model == 'alp_trough' else PLACES + model + '.glb', (ax, 0, az), math.radians(facing), node=node)
    smoke_from(alp, model, (ax, 0, az), math.radians(facing), node)
for i in range(22):                 # Zaun im Halbkreis, offen beim Weg
    turn = math.radians(8 + i * 7.8)
    if 80 < math.degrees(turn) < 106:
        continue
    fx, fz = math.cos(turn) * 21, math.sin(turn) * 21
    alp.part(KIT + 'kit_zaun/kit_zaun_fence_2m.tscn', (fx, 0, fz), node='Zaun%02d' % i,
             extra_basis=basis((0, 90 - math.degrees(turn), 0), (1.42, 1, 1)))
    alp.part(KIT + 'kit_zaun/kit_zaun_post.tscn', (math.cos(turn + 0.068) * 21, 0, math.sin(turn + 0.068) * 21), node='Pfosten%02d' % i)
# Schweinegehege zwischen Weidezaun und Hofladen
PEN_X, PEN_Z = 12, 4
pen = [(PEN_X, PEN_Z + 1 + 2 * k, 90) for k in range(7)] + [(PEN_X + 1 + 2 * k, PEN_Z, 0) for k in range(4)]
for i, (fx, fz, facing) in enumerate(pen):
    alp.part(KIT + 'kit_zaun/kit_zaun_fence_2m.tscn', (fx, 0, fz), math.radians(facing), node='Gehege%02d' % i)
    alp.part(KIT + 'kit_zaun/kit_zaun_post.tscn', (fx - (1 if facing == 0 else 0), 0, fz - (1 if facing else 0)), node='Gehegepfosten%02d' % i)

# Tannbachschlucht mit Wasserfall (Form in terrain_shape.py). Brückenruine und neue Hängebrücke: scenes/buildings/haengebruecke.tscn
gorge = Placer('Schlucht', *GORGE_ORIGIN, 0)
gorge.part(PLACES + 'gorge_tannbach.glb', (0, 0, 0), node='Felswaende')
gorge.part(EFFECTS + 'waterfall_mist.tscn', FALL_FOOT, node='Gischt')

# Nebeltal: Ruine Hohenfels
Placer('Hohenfels', *RUIN, 0).part(PLACES + 'hohenfels_ruin.glb', (0, 0, 0), node='Ruine')

# Birkensee: Steg, Bootsverleih, Volleyballfeld, Badeplatz mit Absperrseil
Placer('Bootssteg', 150.5, -2.85, 98, 0).part(PLACES + 'lake_jetty.glb', (0, 0, 0), node='Steg')
Placer('Bootsverleih', 147, SHORE_Y, 111, FACING['e']).part(PLACES + 'boat_rental.glb', (0, 0, 0), node='Haus')
Placer('Volleyballfeld', 140, SHORE_Y, 135, math.radians(20)).part(PLACES + 'volleyball_court.glb', (0, 0, 0), node='Feld')
swim = Placer('Badeplatz', *SWIM, math.atan2(-(210 - SWIM[0]), -(95 - SWIM[2])))      # Blick zur Seemitte
swim.part(PLACES + 'swim_area.glb', (0, 0, 0), node='Ufer')
swim.part(PLACES + 'swim_rope.glb', (0, -3.2 - SWIM[1], -13), node='Absperrseil')

# Spiegelsee: gleicher Aufbau, von Osten her
Placer('SpiegelseeSteg', -329.5, MIRROR[1] + 0.35, -125, math.pi).part(PLACES + 'lake_jetty.glb', (0, 0, 0), node='Steg')
Placer('SpiegelseeVerleih', -322, MIRROR_SHORE, -112, FACING['w']).part(PLACES + 'boat_rental.glb', (0, 0, 0), node='Haus')
mirror_swim = Placer('SpiegelseeBad', *MIRROR_SWIM, math.atan2(-(MIRROR[0] - MIRROR_SWIM[0]), -(MIRROR[2] - MIRROR_SWIM[2])))
mirror_swim.part(PLACES + 'swim_area.glb', (0, 0, 0), node='Ufer')
mirror_swim.part(PLACES + 'swim_rope.glb', (0, MIRROR[1] - MIRROR_SWIM[1], -13), node='Absperrseil')

# Requisiten (Auftrag 8). Jede Gruppe: Name, Höhe des Platzes, dann (Name, Modell, x, z, Blickrichtung in Grad
# [0 = Norden, 90 = Westen, 180 = Süden, −90 = Osten], optional Neigung nach hinten, optional Höhe über dem Boden)
BOATS = 'res://assets/models/vehicles/'
WATER_Y = -3.2                  # Birkensee
decoration = [
    ('RequisitenDorf', VILLAGE_Y, [
        ('Briefkasten', 'mailbox', -15.2, 106.6, -90),
        ('Besen', 'broom', -19.55, 104.6, -90, 9),
        ('FassLaden', 'barrel', -19.2, 95.0, -60),
        ('KisteLaden', 'crate', -19.1, 95.9, -80),
        ('Mehlsack1', 'sack', -17.0, 134.6, -70),
        ('Mehlsack2', 'sack', -17.3, 135.3, -110),
        ('FassGasthaus1', 'barrel', 20.7, 131.6, 90),
        ('FassGasthaus2', 'barrel', 20.9, 132.4, 40),
        ('Saegebock', 'sawhorse', 53.6, 114.6, 25),
        ('Schubkarre', 'wheelbarrow', 65.6, 113.6, 130),
    ]),
    ('RequisitenBahnhof', STATION_Y, [
        ('Sammelstelle', 'trash_bins', 9.5, 201.5, 180),
        ('Briefkasten', 'mailbox', -8.6, 199.6, 150),
    ]),
    ('RequisitenAlp', ALP[1], [
        ('Glocken', 'cowbell_rack', ALP[0] - 5.8, ALP[2] - 9.5, 180),
        ('Ballen1', 'hay_bale', ALP[0] + 9.6, ALP[2] - 8.6, 178),
        ('Ballen2', 'hay_bale', ALP[0] + 10.7, ALP[2] - 8.4, 186),
        ('Ballen3', 'hay_bale', ALP[0] + 10.1, ALP[2] - 8.5, 172, 0, 0.42),
        ('Heugabel', 'pitchfork', ALP[0] + 9.2, ALP[2] - 8.05, 180, 14),
        ('Rechen', 'rake', ALP[0] + 11.3, ALP[2] - 7.95, 180, 14),
        ('Schubkarre', 'wheelbarrow', ALP[0] - 3.0, ALP[2] - 5.8, 60),
        ('Milchkanne1', 'milk_can', ALP[0] + 9.6, ALP[2] + 0.4, 100),
        ('Milchkanne2', 'milk_can', ALP[0] + 9.9, ALP[2] + 0.9, 160),
        ('Milchkanne3', 'milk_can', ALP[0] + 9.3, ALP[2] + 1.0, 30),
        ('Eimer', 'bucket', ALP[0] + 2.4, ALP[2] - 0.5, 0),
        ('Fass', 'barrel', ALP[0] + 6.6, ALP[2] + 16.4, 0),
    ]),
    ('RequisitenSee', SHORE_Y, [
        ('Sammelstelle', 'trash_bins', 143.4, 116.2, 120),
        ('Paddel1', 'paddle', 146.2, 113.75, 180, 9),
        ('Paddel2', 'paddle', 146.6, 113.75, 180, 9),
        ('Laterne', 'lantern', 161.9, 99.2, 0, 0, -2.65 - SHORE_Y),
    ]),
    ('RequisitenSpiegelsee', MIRROR_SHORE, [
        ('Sammelstelle', 'trash_bins', -318.6, -117.6, -60),
        ('Paddel1', 'paddle', -321.2, -114.75, 0, 9),
        ('Paddel2', 'paddle', -321.6, -114.75, 0, 9),
    ]),
    ('Spielwiese', SHORE_Y, [
        ('TorWest', 'football_goal', 101.5, 129, -90),
        ('TorOst', 'football_goal', 122.5, 129, 90),
        ('Kletterwand', 'climbing_wall', 112, 113.5, 180),
    ]),
]
for group, ground, entries in decoration:
    placer = Placer(group, entries[0][2], ground, entries[0][3], 0)
    for node, model, px, pz, facing, *more in entries:
        lean, lift = (more + [0, 0])[:2]
        placer.part(PROPS + model + '.glb', (px - entries[0][2], lift, pz - entries[0][3]), node=node, extra_basis=basis((lean, facing, 0)))
Placer('Saegerei', 60, VILLAGE_Y, 119, 0).part(PLACES + 'sawmill.glb', (0, 0, 0), node='Saegewerk')
boats = Placer('Boote', 160, WATER_Y, 98, 0)
for node, model, dx, dy, dz, facing in (('Ruderboot', 'rowboat', 0.0, -0.07, 2.45, -90), ('Kanu', 'canoe', 0.6, -0.03, -2.2, 88),
                                        ('KanuAmUfer', 'canoe', -9.9, SHORE_Y - WATER_Y, 8.0, 24)):
    boats.part(BOATS + model + '.glb', (dx, dy, dz), math.radians(facing), node=node)


# ------------------------------------------------------------------------------------------------
# Offenes Land: Regeln, nach denen das Spiel Hügel, Wälder, Seen, Strassen und Dörfer erfindet (WildPlanner)
# ------------------------------------------------------------------------------------------------

# Modell, halbe Breite, halbe Tiefe, höchstens einmal pro Dorf, im Tal, auf der Alp
village_houses = [
    ('lw_house_a', 3.1, 2.8, False, True, False),
    ('lw_house_b', 3.1, 2.9, False, True, False),
    ('lw_house_c', 5.0, 3.1, False, True, False),
    ('lw_house_aunt', 4.0, 3.5, False, True, False),
    ('lw_house_imhof', 5.2, 3.3, False, True, False),
    ('lw_shop', 3.9, 3.5, True, True, False),
    ('lw_bakery', 4.0, 3.6, True, True, False),
    ('lw_inn', 5.0, 4.4, True, True, True),
    ('lw_town_hall', 5.0, 3.8, True, True, False),
    ('alp_barn', 5.6, 4.6, False, False, True),
    ('alp_farmhouse', 5.0, 4.4, False, False, True),
    ('alp_dairy', 4.2, 3.6, True, False, True),
]
NAME_STARTS = ['Nuss', 'Eschen', 'Ahorn', 'Hasel', 'Linden', 'Buchen', 'Erlen', 'Moos', 'Stein', 'Brunnen', 'Hirsch', 'Reh', 'Dachs',
               'Amsel', 'Specht', 'Storchen', 'Wiesen', 'Sommer', 'Winter', 'Kirsch', 'Kreuz', 'Mühle', 'Rosen', 'Luchs', 'Kessel', 'Ober']
NAME_ENDS = ['wil', 'hof', 'matt', 'berg', 'au', 'tal', 'dorf', 'hausen', 'boden', 'rüti']
villagers = ['dorf_bauer', 'dorf_baeuerin', 'dorf_wanderer', 'dorf_kind', 'dorf_nachbar']
traders = ['dorf_hofladen', 'dorf_markt', 'dorf_alpladen']          # Reihenfolge wie SettlementPlan.Kind
# Je Dorf ein gesuchter Gegenstand (besserer Preis). Nur was man sammelt oder herstellt, nichts aus dem Laden.
WANTED = ['wolldecke', 'beerenkompott', 'pilzpfanne', 'schlafsack', 'wimpel', 'milch', 'wolle', 'kraeutertee', 'blache', 'ei', 'fackel', 'wanderstock',
          'schilfmatte', 'zapfenkranz']


def wildland_tres():
    ext = ['[ext_resource type="Script" path="res://scripts/data_types/%s.gd" id="%s"]' % pair for pair in
           (('wildland_data', '1_wild'), ('village_house', '2_house'), ('npc_data', '3_npc'), ('animal_data', '4_animal'), ('item_data', '5_item'))]
    subs = ['[sub_resource type="FastNoiseLite" id="Noise_hills"]\nseed = 23\nfrequency = 0.0021\nfractal_octaves = 3\nfractal_gain = 0.4\n',
            '[sub_resource type="FastNoiseLite" id="Noise_forest"]\nseed = 41\nfrequency = 0.0042\nfractal_octaves = 2\n',
            '[sub_resource type="FastNoiseLite" id="Noise_region"]\nseed = 7\nfrequency = 0.00045\nfractal_octaves = 2\n']
    houses = []
    for model, half_x, half_z, once, valley, alps in village_houses:
        ext.append('[ext_resource type="PackedScene" path="%s%s.glb" id="m_%s"]' % (PLACES, model, model))
        text = '[sub_resource type="Resource" id="House_%s"]\nscript = ExtResource("2_house")\nscene = ExtResource("m_%s")\nhalf_size = %s\n' % (model, model, v2(half_x, half_z))
        if model in CHIMNEYS:
            x, z = CHIMNEYS[model][0], -CHIMNEYS[model][1]
            text += 'chimney = %s\n' % v3(x, model_top(model, x, z), z)
        if model in SIGNS:
            sign, height, front = SIGNS[model]
            ext.append('[ext_resource type="PackedScene" path="%s%s.glb" id="s_%s"]' % (PROPS, sign, model))
            text += 'sign_scene = ExtResource("s_%s")\nsign_position = %s\n' % (model, v3(0, height, -front - SIGN_GAP))
        if model in HOMES:
            text += 'is_home = true\n' + ('door_x = %s\n' % f(HOMES[model]) if HOMES[model] else '')
            text += 'door_step = %s\n' % f(DOOR_STEPS[model]) if model in DOOR_STEPS else ''
        text += ''.join('%s = %s\n' % (key, 'true' if value else 'false') for key, value, usual in
                        (('only_once', once, False), ('in_valley', valley, True), ('in_alps', alps, False)) if value != usual)
        subs.append(text)
        houses.append('SubResource("House_%s")' % model)
    for item in WANTED:
        ext.append('[ext_resource type="Resource" path="res://data/items/%s.tres" id="i_%s"]' % (item, item))
    for person in villagers + traders:
        ext.append('[ext_resource type="Resource" path="res://data/npcs/%s.tres" id="p_%s"]' % (person, person))
    for animal in ('cow', 'chicken', 'goat', 'sheep', 'pig', 'horse', 'cat'):
        ext.append('[ext_resource type="Resource" path="res://data/animals/animal_%s.tres" id="a_%s"]' % (animal, animal))

    def animals(*names):
        return 'Array[ExtResource("4_animal")]([%s])' % ', '.join('ExtResource("a_%s")' % n for n in names)

    def names(words):
        return 'PackedStringArray(%s)' % ', '.join('"%s"' % w for w in words)
    body = ('[resource]\nscript = ExtResource("1_wild")\nzones = %d\nhill_noise = SubResource("Noise_hills")\nforest_noise = SubResource("Noise_forest")\nregion_noise = SubResource("Noise_region")\n'
            'houses = Array[ExtResource("2_house")]([%s])\nname_starts = %s\nname_ends = %s\ngates = PackedVector2Array(%s)\n'
            'villagers = Array[ExtResource("3_npc")]([%s])\nvillage_animals = %s\nalpine_animals = %s\nvillage_pets = %s\n'
            'traders = Array[ExtResource("3_npc")]([%s])\nwanted_items = Array[ExtResource("5_item")]([%s])\n'
            % (WILD_ZONES, ', '.join(houses), names(NAME_STARTS), names(NAME_ENDS), ', '.join('%s, %s' % (f(x), f(z)) for x, z in GATES),
               ', '.join('ExtResource("p_%s")' % p for p in villagers), animals('chicken', 'cow', 'sheep', 'pig', 'horse'), animals('cow', 'goat', 'pig', 'chicken'), animals('cat'),
               ', '.join('ExtResource("p_%s")' % p for p in traders), ', '.join('ExtResource("i_%s")' % i for i in WANTED)))
    write('data/world/wildland.tres', '[gd_resource type="Resource" script_class="WildlandData" format=3]\n\n' + '\n'.join(ext) + '\n\n' + '\n'.join(subs) + '\n' + body)


wildland_tres()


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
