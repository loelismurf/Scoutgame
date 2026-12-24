# Figuren des Tannentals aus den Konzeptblättern (bilder/figuren/npc). Gebaut von lib/person.py.
# Einzelne Figur bauen: Umgebungsvariable PEOPLE=npc_luca (mehrere mit Komma).
#
# Die Blätter heissen nicht immer wie die Figur, die sie zeigen (npc_eule_concept ist ein Vogel, npc_imhof_concept ein
# Mann). Darum steht hier zu jeder Figur das Blatt, das zu ihr passt, und was daran umgefärbt wird.
#
# Ausführen: python tools/blender/build_models.py npcs --import

import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
import person  # noqa: E402
import person_gear as gear  # noqa: E402
from house_shapes import paint  # noqa: E402
from person import Face, Look  # noqa: E402

SCARF = paint(0.82, 0.52, 0.10)                  # Halstuch der Abteilung Falkennest
WOLF_SCARF = paint(0.92, 0.72, 0.16)
SILVER = (0.60, 0.58, 0.56)
BRAID = [(120, -72, 16, 16), (160, -80, 20, 17), (240, -82, 19, 15), (285, -78, 13, 11), (305, -76, 4, 5)]
PONYTAIL = [(118, -74, 8, 10), (128, -84, 20, 18), (150, -92, 32, 28), (190, -95, 36, 31), (230, -94, 30, 26),
            (258, -92, 16, 15), (272, -90, 3, 4)]
BUN = [(88, -62, 6, 8), (96, -66, 22, 18), (112, -69, 32, 26), (126, -69, 33, 27), (140, -66, 24, 20), (148, -63, 6, 8)]

PEOPLE: dict[str, Look] = {
    # Hauptfiguren
    "npc_luca": Look("npc/npc_luca_concept", 1.70, Face(166, 50, (92, 134)), extras=gear.neckerchief(SCARF)),
    "npc_ayla": Look("npc/npc_ayla_concept", 1.66, Face(160, 47, (92, 130), -9, 13, skull=86), extras=gear.both(
        gear.neckerchief(SCARF), gear.hair_tail(PONYTAIL))),
    "npc_eule": Look("npc/npc_zbinden_mother_concept", 1.58, Face(165, 46, (92, 130), -16, 14, skull=88), recolor=[
        ((-10, 22), SILVER, 0.19, (0, 330))], extras=gear.both(
            gear.neckerchief(paint(0.62, 0.13, 0.11)), gear.glasses(89, 21, 17, paint(0.20, 0.14, 0.10)),
            gear.hair_tail(BRAID, 0.16)), elder=True),
    "npc_vreni": Look("npc/npc_great_aunt_concept", 1.62, Face(158, 48, (92, 124), -13, 14, skull=68),
                      extras=gear.hair_tail(BUN, soft=False), elder=True),
    "npc_imhof": Look("npc/npc_carer_concept", 1.60, Face(162, 46, (97, 133), -13, 14), recolor=[
        ((-10, 22), SILVER, 0.30, (0, 185)), ((-60, 300), (0.42, 0.11, 0.14), 0.32, (165, 456)),
        ((-14, 215), (0.93, 0.87, 0.76), 0.18, (176, 330))]),
    "npc_gisler": Look("npc/npc_innkeeper_concept", 1.76, Face(167, 50, (83, 128), -28), recolor=[
        ((-50, 280), (0.90, 0.88, 0.84), 0.28, (160, 430)), ((0, 480), (0.88, 0.86, 0.82), 0.17, (390, 610))],
        extras=gear.baker_cap(50, 70)),
    "npc_rueegg": Look("npc/npc_gubler_concept", 1.80, Face(163, 46, (78, 123), -27), extras=gear.both(
        gear.hat(paint(0.23, 0.27, 0.17), paint(0.16, 0.11, 0.07), 30, 52, 44, 68), gear.binoculars(318))),
    # Weitere Leute im Tal
    "npc_gubler": Look("npc/npc_rueegg_concept", 1.78, Face(160, 43, (81, 123), -16)),
    "npc_zbinden_father": Look("npc/npc_zbinden_father_concept", 1.79, Face(151, 46, (77, 120), -12)),
    "npc_zbinden_mother": Look("npc/npc_zbinden_mother_concept", 1.68, Face(165, 46, (92, 130), -16, 14, skull=88), recolor=[
        ((-60, 330), (0.20, 0.34, 0.38), 0.32, (165, 505))], extras=gear.hair_tail(BRAID, 0.16)),
    "npc_zbinden_kid": Look("npc/npc_zbinden_kid_concept", 1.28, Face(185, 49, (99, 143), -12)),
    # Wölfli aus dem Dorf (Kapitel 4): dasselbe Kind, anders gefärbt und mit anderem Haar, alle mit gelbem Halstuch
    "npc_mia": Look("npc/npc_zbinden_kid_concept", 1.24, Face(185, 49, (99, 143), -12), recolor=[
        ((-10, 30), (0.46, 0.22, 0.10), 0.30, (0, 190)), ((170, 280), (0.62, 0.20, 0.24), 0.30, (190, 620))],
        extras=gear.both(gear.neckerchief(WOLF_SCARF), gear.hair_tail(PONYTAIL))),
    "npc_jonas": Look("npc/npc_zbinden_kid_concept", 1.32, Face(185, 49, (99, 143), -12), recolor=[
        ((-10, 30), (0.20, 0.13, 0.09), 0.30, (0, 190)), ((170, 280), (0.20, 0.42, 0.30), 0.30, (190, 620))],
        extras=gear.neckerchief(WOLF_SCARF)),
    "npc_noa": Look("npc/npc_zbinden_kid_concept", 1.20, Face(185, 49, (99, 143), -12), recolor=[
        ((-10, 30), (0.72, 0.54, 0.28), 0.30, (0, 190)), ((170, 280), (0.62, 0.46, 0.16), 0.30, (190, 620))],
        extras=gear.both(gear.neckerchief(WOLF_SCARF), gear.hair_tail(BRAID, 0.12))),
    "npc_station_master": Look("npc/npc_station_master_concept", 1.78, Face(203, 49, (122, 167), -16, hair_depth=0.0)),
    "npc_innkeeper": Look("npc/npc_shopkeeper_concept", 1.75, Face(166, 45, (87, 127), -25)),
    "npc_boat_renter": Look("npc/npc_boat_renter_concept", 1.77, Face(180, 52, (87, 130), -20, hair_depth=1.0)),
    # Wandernde (endlose Geschichte)
    "npc_hiker": Look("npc/npc_carer_concept", 1.68, Face(162, 46, (97, 133), -13, 14), recolor=[
        ((-10, 22), (0.52, 0.34, 0.18), 0.30, (0, 185)), ((-60, 300), (0.20, 0.36, 0.46), 0.32, (165, 456)),
        ((-14, 215), (0.72, 0.24, 0.18), 0.18, (176, 330))]),
    "npc_rover": Look("npc/npc_luca_concept", 1.78, Face(166, 50, (92, 134)), recolor=[
        ((-10, 22), (0.34, 0.24, 0.15), 0.30, (0, 185)), ((-60, 300), (0.56, 0.33, 0.13), 0.32, (165, 452))]),
    "npc_villager": Look("npc/npc_imhof_concept", 1.73, Face(159, 46, (79, 120), -11)),
}

wanted = os.environ.get("PEOPLE", "")
for name, look in PEOPLE.items():
    if not wanted or name in wanted.split(","):
        person.make(name, look)
