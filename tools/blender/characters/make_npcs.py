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
from person_head import HeadLook  # noqa: E402

SCARF = paint(0.82, 0.52, 0.10)                  # Halstuch der Abteilung Falkennest
WOLF_SCARF = paint(0.92, 0.72, 0.16)
DARK = paint(0.20, 0.14, 0.10)
# Haut, Haare und Augen (sRGB)
FAIR, WARM, TANNED = (0.92, 0.75, 0.61), (0.90, 0.70, 0.55), (0.86, 0.65, 0.49)
BLACK_BROWN, BROWN, CHESTNUT, BLOND = (0.47, 0.33, 0.23), (0.55, 0.38, 0.25), (0.56, 0.33, 0.18), (0.82, 0.65, 0.40)
SILVER, GREY, PEPPER = (0.97, 0.95, 0.92), (0.80, 0.78, 0.75), (0.62, 0.57, 0.52)
BROWN_EYES, HAZEL, BLUE, GREEN = (0.33, 0.17, 0.08), (0.46, 0.33, 0.15), (0.30, 0.47, 0.62), (0.36, 0.43, 0.22)

CHILD = {"jaw": 0.97, "nose": 0.90, "long": 0.93, "full": 2.0, "neck": 0.88, "eye_size": 1.0}

# HeadLook: Gesicht (0–5 in player_faces.png), Haut, Haare, Augen, Frisur; dann Form, Alter und Bart
PEOPLE: dict[str, Look] = {
    # Hauptfiguren
    "npc_luca": Look("npc/npc_luca_concept", 1.70, Face(166), extras=gear.neckerchief(SCARF), head=HeadLook(
        1, WARM, BLACK_BROWN, BROWN_EYES, "wuschel", jaw=1.05, long=1.03, nose=1.04, neck=1.12)),
    "npc_ayla": Look("npc/npc_ayla_concept", 1.66, Face(160), extras=gear.neckerchief(SCARF), head=HeadLook(
        4, WARM, BLACK_BROWN, BROWN_EYES, "pferdeschwanz")),
    "npc_eule": Look("npc/npc_zbinden_mother_concept", 1.58, Face(165), extras=gear.both(
        gear.neckerchief(paint(0.62, 0.13, 0.11)), gear.glasses(DARK, 11.5, 10.5, 1.0)), elder=True, head=HeadLook(
        2, FAIR, SILVER, GREEN, "seitenzopf", age=0.85, full=1.5, nose=1.06)),
    "npc_vreni": Look("npc/npc_great_aunt_concept", 1.62, Face(158), extras=gear.glasses(paint(0.45, 0.32, 0.16), 10.5, 9.5, 1.0), elder=True, bare_legs=True,
                      head=HeadLook(0, FAIR, SILVER, BLUE, "dutt", age=1.0, full=3.0, nose=1.08, jaw=1.03)),
    "npc_imhof": Look("npc/npc_carer_concept", 1.60, Face(162), recolor=[
        ((-60, 300), (0.42, 0.11, 0.14), 0.32, (165, 456)), ((-14, 215), (0.93, 0.87, 0.76), 0.18, (168, 330))], head=HeadLook(
        4, WARM, GREY, BROWN_EYES, "locken", age=0.7, full=2.0)),
    "npc_gisler": Look("npc/npc_innkeeper_concept", 1.76, Face(167), recolor=[
        ((-50, 280), (0.90, 0.88, 0.84), 0.28, (160, 430)), ((0, 480), (0.88, 0.86, 0.82), 0.17, (390, 610))],
        extras=gear.baker_cap(), head=HeadLook(5, WARM, GREY, BLUE, "gescheitelt", age=0.65, jaw=1.12, nose=1.14, long=1.05, full=3.5, neck=1.35,
                                               beard="vollbart", hat=True)),
    "npc_rueegg": Look("npc/npc_gubler_concept", 1.80, Face(163), extras=gear.both(
        gear.hat(paint(0.23, 0.27, 0.17), paint(0.16, 0.11, 0.07)), gear.binoculars(318)), head=HeadLook(
        1, TANNED, PEPPER, HAZEL, "gescheitelt", age=0.7, jaw=1.12, nose=1.12, long=1.07, neck=1.32, beard="vollbart", hat=True)),
    # Weitere Leute im Tal
    "npc_gubler": Look("npc/npc_rueegg_concept", 1.78, Face(160), extras=gear.glasses(DARK, 12.0, 8.5, 0.65), head=HeadLook(
        5, FAIR, GREY, BLUE, "gescheitelt", age=0.8, jaw=0.98, nose=1.12, long=1.10, neck=1.12)),
    "npc_zbinden_father": Look("npc/npc_zbinden_father_concept", 1.79, Face(151), head=HeadLook(
        1, TANNED, BROWN, BROWN_EYES, "gescheitelt", age=0.35, jaw=1.12, nose=1.10, long=1.06, full=1.5, neck=1.35, beard="stoppeln")),
    "npc_zbinden_mother": Look("npc/npc_zbinden_mother_concept", 1.68, Face(165), recolor=[((-60, 330), (0.20, 0.34, 0.38), 0.32, (165, 505))],
                               head=HeadLook(0, FAIR, CHESTNUT, HAZEL, "tiefer_zopf", age=0.25)),
    "npc_zbinden_kid": Look("npc/npc_zbinden_kid_concept", 1.28, Face(185), head=HeadLook(5, FAIR, BROWN, BROWN_EYES, "wuschel", **CHILD)),
    # Wölfli aus dem Dorf (Kapitel 4): gleiche Kleider, jedes mit eigenem Gesicht und Haar, alle mit gelbem Halstuch
    "npc_mia": Look("npc/npc_zbinden_kid_concept", 1.24, Face(185), extras=gear.neckerchief(WOLF_SCARF), recolor=[
        ((-40, 330), (0.24, 0.42, 0.50), 0.24, (190, 480))], head=HeadLook(0, FAIR, CHESTNUT, GREEN, "pferdeschwanz", **CHILD)),
    "npc_jonas": Look("npc/npc_zbinden_kid_concept", 1.32, Face(185), extras=gear.neckerchief(WOLF_SCARF), recolor=[
        ((-40, 330), (0.52, 0.17, 0.14), 0.24, (190, 480))], head=HeadLook(3, (0.62, 0.42, 0.29), BLACK_BROWN, BROWN_EYES, "locken", **CHILD)),
    "npc_noa": Look("npc/npc_zbinden_kid_concept", 1.20, Face(185), extras=gear.neckerchief(WOLF_SCARF), recolor=[
        ((-40, 330), (0.27, 0.40, 0.22), 0.24, (190, 480))], head=HeadLook(2, FAIR, BLOND, BLUE, "zwei_zoepfe", **CHILD)),
    "npc_station_master": Look("npc/npc_station_master_concept", 1.78, Face(203), extras=gear.peaked_cap(
        paint(0.10, 0.12, 0.20), paint(0.07, 0.08, 0.13), paint(0.03, 0.03, 0.035)), head=HeadLook(
        5, FAIR, SILVER, BLUE, "gescheitelt", age=0.85, nose=1.12, long=1.05, neck=1.2, beard="schnauz", hat=True)),
    "npc_innkeeper": Look("npc/npc_shopkeeper_concept", 1.75, Face(166), extras=gear.glasses(paint(0.42, 0.30, 0.15), 10.5, 9.5, 1.0), head=HeadLook(
        1, WARM, BROWN, BROWN_EYES, "gescheitelt", age=0.4, jaw=1.02, nose=1.10, long=1.04, neck=1.18)),
    "npc_boat_renter": Look("npc/npc_boat_renter_concept", 1.77, Face(180), extras=gear.flat_cap(paint(0.12, 0.16, 0.27)), head=HeadLook(
        3, TANNED, GREY, BLUE, "gescheitelt", age=0.75, jaw=1.10, nose=1.12, long=1.05, full=2.5, neck=1.35, beard="vollbart", hat=True)),
    # Wandernde (endlose Geschichte)
    "npc_hiker": Look("npc/npc_carer_concept", 1.68, Face(162), recolor=[
        ((-60, 300), (0.20, 0.36, 0.46), 0.32, (165, 456)), ((-14, 215), (0.72, 0.24, 0.18), 0.18, (168, 330))], head=HeadLook(
        2, WARM, BLOND, GREEN, "wellen", age=0.15)),
    "npc_rover": Look("npc/npc_luca_concept", 1.78, Face(166), recolor=[((-60, 300), (0.56, 0.33, 0.13), 0.32, (165, 452))], head=HeadLook(
        5, WARM, CHESTNUT, BLUE, "kurz", jaw=1.08, long=1.06, nose=1.06, neck=1.2, beard="stoppeln")),
    "npc_villager": Look("npc/npc_imhof_concept", 1.73, Face(159), head=HeadLook(
        3, WARM, SILVER, HAZEL, "gescheitelt", age=0.95, nose=1.14, long=1.05, full=1.0, neck=1.15, beard="schnauz")),
}

wanted = os.environ.get("PEOPLE", "")
for name, look in PEOPLE.items():
    if not wanted or name in wanted.split(","):
        person.make(name, look)
