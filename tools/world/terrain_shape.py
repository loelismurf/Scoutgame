# Grosse Geländeformen des Tannentals (Anstiege, Hügel, Schlucht) und die Höhe, die sie ergeben.
# Gemeinsame Quelle für tools/world/make_world.py (schreibt data/world/tannental.tres) und für Blender-Skripte, deren
# Modelle genau ins Gelände passen müssen (tools/blender/places/make_gorge.py).
# Rechnet wie scripts/world/terrain/terrain_sampler.gd, aber ohne Rauschen, Wege und ebene Flächen.
# Nach einer Änderung an der Schlucht: beide Skripte laufen lassen.

import math

HILLS = [  # name, x, z, radius, height, water_level (None = kein See)
    ('Falkenhuegel', 33, -13, 30, 9, None),
    ('Birkensee', 210, 95, 75, -10, -3.2),          # dazu das tiefe Becken in LAKE_BASINS
    # Damm im Süden des Sees: Das Gelände fällt zum Bahnhof hin ab, ohne ihn liefe der See aus.
    ('Seedamm West', 148, 158, 45, 3.4, None),
    ('Seedamm Mitte', 190, 163, 44, 5, None),
    ('Seedamm Ost', 232, 162, 44, 5, None),
    ('Seedamm Suedost', 272, 152, 45, 4, None),
    ('Spiegelsee', -385, -128, 78, -10, -2.6),      # am Fuss des Grauhorns, spiegelbildlich zum Birkensee aufgebaut
    ('Fuchsenhubel', -150, -230, 80, 22, None),
    ('Grauhorn', -260, -430, 190, 60, None),
    ('Falkenstock', 200, -470, 220, 75, None),
    # Nebeltal: ein Kessel hinter einem Grat, mit einem kleinen Bergsee. Dorthin führt der alte Weg.
    ('Nebelgrat', 405, -338, 88, 17, None),
    ('Nebeltal', 405, -430, 95, -27, 38.0),
    # Die Hügel ausserhalb des Tannentals erfindet das Spiel selbst (WildPlanner, data/world/wildland.tres).
]
# So viel tiefer ist die Mitte eines Sees, innerhalb BASIN_SHARE des Radius (TerrainHill.basin_depth).
LAKE_BASINS = {'Birkensee': 5.0, 'Spiegelsee': 4.0, 'Nebeltal': 2.0}
BASIN_SHARE = 0.62
RAMPS = [  # name, direction, start, end, height
    ('Anstieg Nord', (0, -1), 150, 500, 70),
    ('Abfall Sued', (0, 1), 60, 200, -6),
]
# Tannbachschlucht: vom Wasserfall (oben) bis dorthin, wo sie flach ausläuft. Der Bach fliesst in ihrer Mitte.
# points, halbe Breite des Bodens, halbe Breite am Rand, Tiefe oben, Tiefe unten
GORGE = {'name': 'Tannbachschlucht', 'points': [(68.2, -336), (70, -300), (67.6, -276)],
         'floor': 6.5, 'rim': 9.5, 'depth': (11.0, 0.8)}
GORGE_ORIGIN = (69.0, 20.0, -306.0)     # Ursprung der beiden Modelle in der Schlucht (Welt-Koordinaten)
GORGE_BRIDGE_Z = -322.0                 # hier stand die Hängebrücke


def smoothstep(start, end, value):
    t = min(max((value - start) / (end - start), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def shape_height(x, z):
    """Höhe des Geländes in Metern (vor Rauschen, Wegen, Schlucht und ebenen Flächen)."""
    height = 0.0
    for _name, (dx, dz), start, end, rise in RAMPS:
        height += rise * smoothstep(start, end, x * dx + z * dz)
    for name, hx, hz, radius, rise, _water in HILLS:
        distance = math.hypot(x - hx, z - hz)
        if distance < radius:
            height += rise * 0.5 * (1.0 + math.cos(math.pi * distance / radius))
            basin = radius * BASIN_SHARE
            if name in LAKE_BASINS and distance < basin:
                height -= LAKE_BASINS[name] * 0.5 * (1.0 + math.cos(math.pi * distance / basin))
    return height
