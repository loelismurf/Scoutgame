# Körper und Gesichter aller Figuren (nur Werte, kein Programm). build_bodies.py rechnet daraus mit MakeHuman die Netze.
#
# Alle Regler laufen von 0 bis 1. age: 0.18 = 9 Jahre, 0.29 = 15, 0.5 = 25, 0.7 = 50, 0.85 = 72.
# gender: 0 = weiblich, 1 = männlich. shape: Formregler von MakeHuman («Bereich/Name»), «*» steht für beide Seiten (l und r).
# smile: Lächeln. lively: wacher Blick. skin: Hautbild (tools/textures/build_human_skins.py). brows: Nummer der Augenbrauen.

from dataclasses import dataclass, field

CAUCASIAN, ASIAN, AFRICAN = (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)


@dataclass
class Body:
    age: float
    gender: float
    weight: float = 0.5
    muscle: float = 0.5
    race: tuple[float, float, float] = CAUCASIAN
    shape: dict[str, float] = field(default_factory=dict)
    proportions: float = 0.62                    # 1 = lange Beine und schmale Hüfte
    tall: float = 0.58                           # schlanker Wuchs; die Grösse in Metern steht im Modellskript
    smile: float = 0.45
    lively: float = 0.35                         # gehobene Brauen und offene Augen, sonst schauen alle streng
    skin: str = "young_m"
    brows: int = 1


# Spielfigur: Pfadi um 15. Dieselbe Grösse und dieselben Kleider für alle; das Gesicht wählt man im Dialog.
PLAYER = Body(0.36, 0.5, 0.40, 0.5)
PLAYER_STURDY = Body(0.36, 0.5, 0.74, 0.55)

# Gesichter der Spielfigur in der Reihenfolge des Dialogs (data/looks/options.tres). Nur hinten verlängern.
FACES: list[Body] = [
    Body(0.34, 0.85, shape={"nose/nose-point-up": 0.3, "chin/chin-width-incr": 0.2, "cheek/*-cheek-volume-incr": 0.2}, brows=1),
    Body(0.34, 0.15, shape={"nose/nose-scale-horiz-decr": 0.3, "eyes/*-eye-scale-incr": 0.25, "mouth/mouth-upperlip-volume-incr": 0.2},
         skin="young_f", brows=2),
    Body(0.35, 0.90, race=(0.3, 0.0, 0.7), shape={"nose/nose-width3-incr": 0.2, "chin/chin-prominent-incr": 0.2}, brows=3),
    Body(0.33, 0.12, race=(0.15, 0.85, 0.0), shape={"cheek/*-cheek-volume-incr": 0.3}, skin="young_f", brows=4),
    Body(0.35, 0.85, race=(0.2, 0.8, 0.0), shape={"chin/chin-triangle": 0.3, "nose/nose-hump-incr": 0.1}, brows=5),
    Body(0.34, 0.12, race=(0.2, 0.0, 0.8), shape={"mouth/mouth-scale-horiz-incr": 0.2, "eyes/*-eye-scale-incr": 0.2}, skin="young_f", brows=6),
    Body(0.36, 0.95, shape={"nose/nose-scale-vert-incr": 0.35, "nose/nose-hump-incr": 0.35, "chin/chin-width-incr": 0.4,
                            "head/head-rectangular": 0.4}, brows=7),
    Body(0.33, 0.10, shape={"nose/nose-point-up": 0.5, "nose/nose-scale-vert-decr": 0.3, "head/head-round": 0.45,
                            "mouth/mouth-scale-horiz-incr": 0.3}, skin="young_f", brows=8),
    Body(0.32, 0.80, 0.62, shape={"head/head-round": 0.5, "nose/nose-width2-incr": 0.3, "cheek/*-cheek-volume-incr": 0.5}, brows=9),
    Body(0.35, 0.15, race=(0.7, 0.3, 0.0), shape={"nose/nose-hump-incr": 0.3, "chin/chin-triangle": 0.4, "head/head-oval": 0.5},
         skin="young_f", brows=10),
]

PEOPLE: dict[str, Body] = {
    # Hauptfiguren
    "npc_luca": Body(0.34, 0.95, 0.47, 0.55, shape={"nose/nose-scale-vert-incr": 0.2, "chin/chin-width-incr": 0.3}, brows=1),
    "npc_ayla": Body(0.33, 0.08, 0.46, race=(0.6, 0.15, 0.25), shape={"eyes/*-eye-scale-incr": 0.2, "nose/nose-hump-incr": 0.2},
                     skin="young_f", brows=2),
    "npc_eule": Body(0.80, 0.10, 0.52, shape={"nose/nose-hump-incr": 0.4, "head/head-oval": 0.4}, smile=0.55, skin="old_f", brows=4),
    "npc_vreni": Body(0.86, 0.10, 0.66, shape={"head/head-round": 0.6, "cheek/*-cheek-volume-incr": 0.5}, smile=0.6, skin="old_f", brows=6),
    "npc_imhof": Body(0.72, 0.10, 0.62, shape={"nose/nose-width2-incr": 0.3, "chin/chin-width-incr": 0.3}, smile=0.5, skin="middle_f", brows=8),
    "npc_gisler": Body(0.66, 0.95, 0.76, 0.55, shape={"nose/nose-volume-incr": 0.5, "head/head-round": 0.4,
                                                     "cheek/*-cheek-volume-incr": 0.4}, smile=0.5, skin="middle_m", brows=5),
    "npc_rueegg": Body(0.70, 0.98, 0.56, 0.62, shape={"nose/nose-hump-incr": 0.5, "nose/nose-scale-vert-incr": 0.3,
                                                     "head/head-rectangular": 0.4}, skin="middle_m", brows=7),
    # Weitere Leute im Tal
    "npc_gubler": Body(0.76, 0.95, 0.44, 0.42, shape={"head/head-rectangular": 0.5, "nose/nose-scale-vert-incr": 0.4}, smile=0.15,
                       skin="old_m", brows=9),
    "npc_zbinden_father": Body(0.58, 0.95, 0.56, 0.66, shape={"chin/chin-width-incr": 0.5, "head/head-square": 0.4}, skin="middle_m", brows=11),
    "npc_zbinden_mother": Body(0.55, 0.08, 0.50, 0.55, shape={"cheek/*-cheek-bones-incr": 0.3}, smile=0.45, skin="middle_f", brows=10),
    "npc_zbinden_kid": Body(0.185, 0.80, 0.50, shape={"nose/nose-point-up": 0.3}, smile=0.5, brows=1),
    "npc_mia": Body(0.175, 0.20, 0.50, shape={"cheek/*-cheek-volume-incr": 0.3}, smile=0.5, skin="young_f", brows=2),
    "npc_jonas": Body(0.195, 0.85, 0.44, race=(0.6, 0.4, 0.0), smile=0.35, brows=3),
    "npc_noa": Body(0.170, 0.40, 0.56, shape={"head/head-round": 0.4}, smile=0.5, skin="young_f", brows=8),
    "npc_station_master": Body(0.68, 0.95, 0.62, shape={"nose/nose-volume-incr": 0.2, "chin/chin-prominent-incr": 0.3}, skin="middle_m", brows=5),
    "npc_innkeeper": Body(0.60, 0.95, 0.70, 0.55, shape={"head/head-round": 0.4, "nose/nose-width3-incr": 0.3}, smile=0.5, skin="middle_m", brows=11),
    "npc_boat_renter": Body(0.78, 0.98, 0.56, 0.6, shape={"nose/nose-hump-incr": 0.3, "nose/nose-volume-incr": 0.4}, skin="old_m", brows=7),
    # Wandernde (endlose Geschichte)
    "npc_hiker": Body(0.55, 0.08, 0.48, race=(0.4, 0.0, 0.6), shape={"eyes/*-eye-scale-incr": 0.15}, smile=0.45, skin="middle_f", brows=6),
    "npc_rover": Body(0.40, 0.95, 0.46, 0.58, race=(0.35, 0.65, 0.0), shape={"chin/chin-triangle": 0.2}, brows=3),
    "npc_villager": Body(0.62, 0.95, 0.60, 0.5, race=(0.8, 0.0, 0.2), shape={"nose/nose-width2-incr": 0.3, "head/head-oval": 0.4},
                         skin="middle_m", brows=9),
}
