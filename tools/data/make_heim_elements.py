# Erzeugt die Bauelemente für Pfadiheime und Eigenheime: data/heim/elements/<kategorie>.json.
#
# Ausführen: python tools/data/make_heim_elements.py
# Danach die Modelle bauen: python tools/blender/build_models.py heim_elements --import
#
# Ein Element hat: id, name, text, snap (wo es einrastet), size [Breite, Höhe, Tiefe], cost, shape (Bauart aus
# tools/blender/lib/heim_shapes.py) und wahlweise use (was man damit tun kann), tags (für die Raumerkennung), light.
#   snap: floor = Bodenfeld · edge = Feldkante · stairs = zwei Felder · roof = Dachfeld · ladder = ein Feld · eave = Traufkante · free = am Boden oder auf Möbeln ·
#         wall = an der Wand · ceiling = an der Decke
# Einzelne Elemente lassen sich danach auch von Hand im JSON ändern (dieses Skript überschreibt sie aber wieder).

import json
from pathlib import Path

TARGET = Path(__file__).resolve().parents[2] / "data" / "heim" / "elements"
files: dict[str, dict] = {}
current: list = []


def category(key: str, name: str) -> None:
    global current
    current = []
    files[key] = {"category": name, "order": len(files) + 1, "elements": current}


def add(id_: str, name: str, text: str, snap: str, size: tuple, shape: str, options: dict, cost: dict, **more) -> None:
    entry = {"id": "heim_" + id_, "name": name, "text": text, "snap": snap, "size": list(size), "cost": cost, "shape": [shape, options]}
    entry.update(more)
    current.append(entry)


def part(id_: str, name: str, text: str, snap: str, size: tuple, cost: dict, p: list, **more) -> None:
    add(id_, name, text, snap, size, "parts", {"p": p}, cost, **more)


WOOD = {"warm": "Tanne", "hell": "Birke", "honig": "Lärche", "braun": "Eiche", "dunkel": "Nussbaum", "weiss": "weiss", "rot": "rot",
        "blau": "blau", "gruen": "grün", "gelb": "gelb", "grau": "verwittert", "schwarz": "schwarz"}
PAINTED = ("weiss", "rot", "blau", "gruen", "gelb", "schwarz")
CLOTH = {"rot": "rot", "blau": "blau", "gruen": "grün", "gelb": "gelb", "orange": "orange", "violett": "violett", "braun": "braun", "grau": "grau",
         "weiss": "weiss", "beige": "beige", "tuerkis": "türkis", "rosa": "rosa", "schwarz": "schwarz"}


def in_(names: dict, key: str) -> str:
    return f"({names[key]})"


def wood_cost(wood: str, **cost) -> dict:
    return {**cost, "farbe": 1} if wood in PAINTED else cost


# ------------------------------------------------------------------------------------------------ Rohbau
category("waende", "Wände")
STYLES = {"natur": "Tannenbretter", "hell": "Birkenbretter", "dunkel": "Nussbaumbretter", "rot": "Bretter rot", "blau": "Bretter blau", "gruen": "Bretter grün",
          "block": "Blockhaus", "stein": "Bruchstein", "putz": "Verputz", "fachwerk": "Fachwerk"}
KINDS = {"voll": ("Wand", 1.0), "fenster": ("Wand mit Fenster", 1.0), "fenster_breit": ("Wand mit breitem Fenster", 1.0), "tuer": ("Wand mit Tür", 1.0),
         "tor": ("Wand mit Doppeltür", 1.0), "durchgang": ("Wand mit Durchgang", 0.8), "knie": ("Halbhohe Wand", 0.5), "giebel": ("Giebelstück", 0.4),
         "spitz": ("Giebelspitze", 0.3)}
HINT = {"voll": "Trägt das Dach und hält den Wind draussen.", "fenster": "Licht und Aussicht.", "fenster_breit": "Viel Licht für grosse Räume.",
        "tuer": "Geht auf, wenn jemand kommt.", "tor": "Breit genug für Leiterwagen und Kanus.", "durchgang": "Verbindet zwei Räume ohne Tür.",
        "knie": "Als Kniestock unter dem Dach oder als Brüstung.", "giebel": "Schliesst die Wand unter der Dachschräge. Drehen wechselt die Seite.",
        "spitz": "Schliesst die Wand unter dem First."}
for style, style_name in STYLES.items():
    for kind, (kind_name, share) in KINDS.items():
        if style == "stein":
            cost = {"stein": max(1, round(6 * share))}
        elif style == "putz":
            cost = {"stein": max(1, round(3 * share)), "bretter": 1, "farbe": 1}
        elif style == "fachwerk":
            cost = {"holz": max(1, round(3 * share)), "stein": max(1, round(2 * share))}
        elif style == "block":
            cost = {"holz": max(1, round(6 * share))}
        else:
            cost = {"bretter": max(1, round(3 * share)), "naegel": 1}
            if style in PAINTED:
                cost["farbe"] = 1
        high = {"knie": 1.5, "giebel": 1.5, "spitz": 0.75}.get(kind, 3.0)
        more = {"use": "door"} if kind in ("tuer", "tor") else {}
        add(f"wand_{style}_{kind}", f"{kind_name}, {style_name}", HINT[kind], "edge", (2.0, high, 0.2), "wall", {"style": style, "kind": kind}, cost, **more)

category("boeden", "Böden")
for wood in ("warm", "hell", "honig", "braun", "dunkel", "grau", "weiss", "schwarz"):
    add(f"boden_dielen_{wood}", f"Dielenboden {in_(WOOD, wood)}", "Bretter, die unter den Füssen knarren.", "floor", (2, 0.15, 2), "floor",
        {"style": wood, "pattern": "dielen"}, wood_cost(wood, bretter=2))
for wood in ("warm", "hell", "honig", "braun", "dunkel"):
    add(f"boden_parkett_{wood}", f"Parkett {in_(WOOD, wood)}", "Kleine Stäbe im Würfelmuster, für die gute Stube.", "floor", (2, 0.15, 2), "floor",
        {"style": wood, "pattern": "parkett"}, {"bretter": 3})
add("boden_steinplatten", "Steinplatten", "Kühl und fast unzerstörbar. Gut für Keller und Küche.", "floor", (2, 0.15, 2), "floor", {"pattern": "platten"}, {"stein": 4})
for color, name in (("stoff_weiss", "weiss"), ("stein_hell", "hellgrau"), ("ziegel", "Ton"), ("wasser_flach", "hellblau"), ("moos", "moosgrün")):
    add(f"boden_fliesen_{name.lower().replace('ü', 'ue')}", f"Fliesen ({name})", "Leicht zu putzen, auch nach dem Guetzle.", "floor", (2, 0.15, 2), "floor",
        {"style": color, "pattern": "fliesen"}, {"stein": 3})
for color, name in (("stoff_weiss", "weiss"), ("stoff_rot", "rot"), ("stoff_gelb", "gelb")):
    add(f"boden_schach_{name}", f"Schachboden (schwarz-{name})", "Darauf kann man sogar Dame spielen.", "floor", (2, 0.15, 2), "floor",
        {"style": color, "pattern": "schach"}, {"stein": 3, "farbe": 1})
for color, name in (("putz:beton", "Beton"), ("erde", "Lehm"), ("stroh", "Stroh")):
    add(f"boden_{name.lower()}", f"Boden aus {name}", "Schlicht und günstig.", "floor", (2, 0.15, 2), "floor", {"style": color, "pattern": "glatt"}, {"stein": 2} if name == "Beton" else {"fasern": 2})

category("treppen", "Treppen und Stützen")
for wood in ("warm", "hell", "braun", "dunkel", "weiss"):
    add(f"treppe_{wood}", f"Treppe {in_(WOOD, wood)}", "Führt ein Geschoss hinauf. Darüber darf kein Boden liegen.", "stairs", (2, 3, 4), "stairs", {"wood": wood}, wood_cost(wood, bretter=6, naegel=2))
for wood in ("warm", "braun"):
    add(f"leiter_{wood}", f"Leiter {in_(WOOD, wood)}", "Braucht nur ein Feld. Hinauf und hinunter mit «Benutzen».", "ladder", (0.7, 3, 0.4), "ladder", {"wood": wood}, {"holz": 2}, use="climb")
add("treppe_stein", "Steintreppe", "Massiv, wie gemacht für den Keller.", "stairs", (2, 3, 4), "stairs", {"stone": True}, {"stein": 10})
for wood in ("warm", "braun", "dunkel"):
    add(f"stuetze_{wood}", f"Holzstütze {in_(WOOD, wood)}", "Trägt Balkone und Vordächer.", "free", (0.2, 3, 0.2), "post", {"wood": wood}, {"holz": 2})
    add(f"stuetze_bug_{wood}", f"Stütze mit Streben {in_(WOOD, wood)}", "Eine kräftige Stütze mit zwei Streben.", "free", (0.2, 3, 0.2), "post", {"wood": wood, "brace": True}, {"holz": 3})
add("stuetze_stein", "Steinsäule", "Aus Bruchstein gemauert.", "free", (0.45, 3, 0.45), "post", {"stone": True}, {"stein": 5})
add("kaminzug", "Kaminzug", "Leitet den Rauch ein Geschoss nach oben.", "free", (0.7, 3, 0.7), "flue", {}, {"stein": 6})
add("kaminkopf", "Kaminkopf", "Oben auf dem Dach, mit Abdeckplatte.", "free", (0.95, 1.6, 0.95), "flue", {"h": 1.4, "top": True}, {"stein": 5})

category("daecher", "Dächer")
for style, name, cost in (("ziegel", "Ziegel", {"stein": 3, "bretter": 1}), ("schindel", "Holzschindeln", {"holz": 3, "naegel": 1}), ("schiefer", "Schiefer", {"stein": 4, "bretter": 1}),
                          ("stroh", "Stroh", {"fasern": 6, "holz": 1}), ("moos", "Gründach", {"fasern": 4, "bretter": 2})):
    for kind, kind_name, text, high in (("schraege", "Dachschräge", "Steigt pro Feld einen halben Stock. Rückt von selbst an die Schräge darunter an.", 1.5),
                                  ("fenster", "Dachfenster", "Eine Schräge mit Fenster – Licht für den Estrich.", 1.5), ("first", "First", "Das oberste Stück bei ungerader Hausbreite.", 0.75),
                                  ("ecke", "Dachecke", "Für ein Walmdach: von zwei Seiten schräg.", 1.5), ("traufe", "Dachvorsprung", "Kleiner Überstand mit Dachrinne an der Traufe.", 0.45)):
        add(f"dach_{style}_{kind}", f"{kind_name}, {name}", text, "eave" if kind == "traufe" else "roof", (2, high, 2 if kind != "traufe" else 0.7), "roof", {"style": style, "kind": kind}, cost)

category("aussen", "Garten und Geländer")
for kind, name, text in (("stangen", "Stangengeländer", "Aus Rundholz, wie auf dem Lagerplatz."), ("staebe", "Staketengeländer", "Für Balkon und Treppenloch."), ("latten", "Lattenzaun", "Hält Schafe fern und Bälle im Garten."),
                         ("seil", "Seilgeländer", "Zwei Pfosten, zwei Seile."), ("brueste", "Bretterbrüstung", "Geschlossen, mit Windschutz."), ("tor", "Gartentor", "Geht von selbst auf.")):
    for wood in ("warm", "braun", "weiss", "gruen"):
        add(f"gelaender_{kind}_{wood}", f"{name} {in_(WOOD, wood)}", text, "edge", (2, 1.05, 0.12), "railing", {"kind": kind, "wood": wood},
            wood_cost(wood, holz=1, seil=1) if kind == "seil" else wood_cost(wood, holz=2), **({"use": "door"} if kind == "tor" else {}))
add("gartenmauer", "Gartenmauer", "Trockenmauer, in der Eidechsen wohnen.", "edge", (2, 0.95, 0.4), "low_wall", {"kind": "stein"}, {"stein": 4})
add("hecke", "Hecke", "Grün, dicht und gut für Vögel.", "edge", (2, 1.0, 0.5), "low_wall", {"kind": "hecke"}, {"fasern": 4})
for key, name, cells in (("gemuese", "Gemüsebeet", ["round_a", "balsam_b", "round_b"]), ("blumen", "Blumenbeet", ["meadow_a", "meadow_b", "alpine_a"]), ("beeren", "Beerenbeet", ["berries_full_a", "berries_full_b"]),
                         ("kraeuter", "Kräuterbeet", ["herbs_full", "alpine_b"]), ("alpen", "Alpengarten", ["alpine_a", "alpine_b"])):
    add(f"beet_{key}", name, "Mit Holz eingefasst, frisch angepflanzt.", "free", (1.95, 0.7, 1.0), "plant", {"cells": cells, "kind": "beet", "pot": "warm", "size": 0.5}, {"bretter": 1, "fasern": 2}, tags=["garten"])
part("feuerstelle", "Feuerstelle", "Steinkreis mit Glut. Bitte nie unbeaufsichtigt lassen!", "free", (1.3, 0.4, 1.3), {"stein": 4, "holz": 2},
     [["k", "stein" if i % 2 else "stein_hell", 0.34, 0.30, 0.26, round(0.55 * c, 3), round(0.55 * s, 3), 0.1] for i, (c, s) in enumerate([(1, 0), (.77, .64), (.17, .98), (-.5, .87), (-.94, .34), (-.94, -.34), (-.5, -.87), (.17, -.98), (.77, -.64)])]
     + [["l", "holz_dunkel", 0.05, [[-0.3, -0.1, 0.06], [0.3, 0.1, 0.10]]], ["l", "holz_mittel", 0.05, [[-0.1, 0.3, 0.08], [0.1, -0.3, 0.16]]], ["k", "stoff_orange", 0.24, 0.24, 0.34, 0, 0, 0.22], ["k", "stoff_gelb", 0.12, 0.12, 0.22, 0, 0, 0.22]],
     light=[1.0, 0.65, 0.3, 5, 0.6], tags=["feuer"])
part("fahnenmast", "Fahnenmast", "Hier hängt die Fahne eurer Abteilung.", "free", (0.3, 6, 0.3), {"holz": 4, "seil": 2, "stoff": 1},
     [["z", "warm", 0.07, 6.0, 0, 0, 0, 0.045], ["k", "messing", 0.16, 0.16, 0.16, 0, 0, 6.05], ["b", "stoff:rot", 1.2, 0.02, 0.4, 0.66, 0, 5.4], ["b", "stoff:gelb", 1.2, 0.02, 0.4, 0.66, 0, 5.0], ["l", "seil", 0.01, [[0.06, 0.05, 5.8], [0.06, 0.08, 1.0]]]])
part("briefkasten", "Briefkasten", "Für Post aus anderen Abteilungen.", "free", (0.35, 1.3, 0.3), {"holz": 1, "naegel": 1}, [["b", "warm", 0.09, 0.09, 1.0, 0, 0, 0], ["b", "stoff_gelb", 0.32, 0.26, 0.28, 0, 0, 1.0], ["b", "stoff_schwarz", 0.20, 0.01, 0.03, 0, 0.135, 1.18]])
part("brunnen", "Ziehbrunnen", "Mit Kurbel, Seil und Eimer.", "free", (1.4, 2.2, 1.4), {"stein": 8, "holz": 3, "seil": 1},
     [["o", "stein", 0.6, 0.12, 0, 0, z, "z"] for z in (0.1, 0.3, 0.5, 0.7)] + [["z", "wasser_tief", 0.55, 0.02, 0, 0, 0.35], ["b", "warm", 0.1, 0.1, 1.9, -0.62, 0, 0], ["b", "warm", 0.1, 0.1, 1.9, 0.62, 0, 0], ["l", "holz_dunkel", 0.05, [[-0.7, 0, 1.45], [0.8, 0, 1.45]]],
     ["b", "braun", 1.6, 0.6, 0.05, 0, 0.26, 1.9], ["b", "braun", 1.6, 0.6, 0.05, 0, -0.26, 1.95], ["l", "seil", 0.015, [[0, 0, 1.45], [0, 0, 1.0]]], ["d", "eisen", [[0.09, 0], [0.13, 0.22]], 0, 0, 0.78]])
part("wegplatte", "Trittplatten", "Drei flache Steine für den Gartenweg.", "free", (0.9, 0.05, 1.8), {"stein": 1}, [["z", "stein_hell", 0.36, 0.04, 0.1, 0.62, 0], ["z", "stein", 0.33, 0.045, -0.08, 0, 0], ["z", "stein_hell", 0.35, 0.04, 0.1, -0.62, 0]])
part("vogelhaus", "Vogelhaus", "Im Winter gibt es Körner.", "free", (0.5, 1.8, 0.5), {"holz": 1, "bretter": 1}, [["b", "warm", 0.08, 0.08, 1.4, 0, 0, 0], ["b", "honig", 0.5, 0.42, 0.03, 0, 0, 1.4], ["b", "honig", 0.28, 0.26, 0.26, 0, 0, 1.43], ["b", "rot", 0.5, 0.26, 0.03, 0, 0.12, 1.70], ["b", "rot", 0.5, 0.26, 0.03, 0, -0.12, 1.72], ["z", "stoff_schwarz", 0.04, 0.02, 0, 0.13, 1.54]])
part("bienenhotel", "Bienenhotel", "Zimmer frei für Wildbienen.", "free", (0.9, 1.5, 0.3), {"holz": 3, "fasern": 1}, [["b", "warm", 0.07, 0.2, 1.4, x, 0, 0] for x in (-0.42, 0.42)] + [["b", "braun", 0.98, 0.34, 0.05, 0, 0, 1.4]] + [["b", "braun", 0.8, 0.22, 0.03, 0, 0, z] for z in (0.5, 0.95)]
     + [["l", ("holz_mittel", "stroh", "holz_hell")[(i + k) % 3], 0.05, [[-0.34 + i * 0.115, -0.1, 0.6 + k * 0.12], [-0.34 + i * 0.115, 0.1, 0.6 + k * 0.12]]] for i in range(7) for k in range(3)] + [["b", "ziegel", 0.18, 0.18, 0.1, -0.28 + i * 0.19, 0, 1.0 + k * 0.12] for i in range(4) for k in range(3)])
part("kompost", "Kompost", "Aus Rüstabfall wird Erde.", "free", (1.1, 0.8, 1.1), {"holz": 3}, [["b", "grau", 1.1, 0.04, 0.12, 0, y, 0.05 + k * 0.2] for y in (-0.5, 0.5) for k in range(4)] + [["b", "grau", 0.04, 1.1, 0.12, x, 0, 0.15 + k * 0.2] for x in (-0.5, 0.5) for k in range(3)] + [["k", "erde", 1.0, 1.0, 0.7, 0, 0, 0.35], ["k", "gras", 0.2, 0.2, 0.1, 0.2, 0.1, 0.68], ["k", "stoff_orange", 0.1, 0.1, 0.08, -0.15, 0.2, 0.68]])
part("holzbeige", "Holzbeige", "Trockenes Brennholz unter Dach.", "free", (1.8, 1.5, 0.6), {"holz": 6}, [["b", "warm", 0.08, 0.5, 1.4, x, 0, 0] for x in (-0.86, 0.86)] + [["b", "braun", 1.95, 0.7, 0.05, 0, 0, 1.4]]
     + [["l", ("holz_mittel", "rundholz_schnitt", "holz_hell")[(i + k) % 3], 0.085, [[-0.74 + i * 0.185, -0.25, 0.1 + k * 0.17], [-0.74 + i * 0.185, 0.25, 0.1 + k * 0.17]]] for i in range(9) for k in range(6)])
part("sandkasten", "Sandkasten", "Zum Burgenbauen und Spurenlesen.", "free", (1.9, 0.3, 1.9), {"bretter": 2, "stein": 1}, [["b", "warm", 1.9, 0.14, 0.26, 0, y, 0] for y in (-0.88, 0.88)] + [["b", "warm", 0.14, 1.6, 0.26, x, 0, 0] for x in (-0.88, 0.88)] + [["b", "sand", 1.7, 1.7, 0.16, 0, 0, 0], ["z", "stoff_rot", 0.1, 0.16, 0.4, 0.3, 0.16, 0.13], ["z", "sand", 0.2, 0.2, -0.3, -0.2, 0.15, 0.08]])
part("schaukel", "Schaukel", "Hoch, höher, Tannenwipfel!", "free", (2.4, 2.4, 1.4), {"holz": 5, "seil": 3}, [["l", "holz_mittel", 0.06, [[x, -0.65, 0], [x * 0.95, 0, 2.3]]] for x in (-1.1, 1.1)] + [["l", "holz_mittel", 0.06, [[x, 0.65, 0], [x * 0.95, 0, 2.3]]] for x in (-1.1, 1.1)] + [["l", "holz_mittel", 0.07, [[-1.2, 0, 2.3], [1.2, 0, 2.3]]], ["l", "seil", 0.015, [[-0.25, 0, 2.3], [-0.25, 0, 0.5]]], ["l", "seil", 0.015, [[0.25, 0, 2.3], [0.25, 0, 0.5]]], ["b", "warm", 0.6, 0.22, 0.04, 0, 0, 0.47]], use="sit", seat=0.05)
part("veloständer".replace("ä", "ae"), "Veloständer", "Für fünf Velos.", "free", (1.8, 0.8, 0.6), {"holz": 2, "naegel": 2}, [["l", "stahl", 0.02, [[x, -0.25, 0], [x, -0.1, 0.7], [x, 0.1, 0.7], [x, 0.25, 0]]] for x in (-0.8, -0.4, 0, 0.4, 0.8)] + [["l", "stahl", 0.025, [[-0.85, y, 0.03], [0.85, y, 0.03]]] for y in (-0.25, 0.25)])
part("regentonne", "Regentonne", "Sammelt Wasser fürs Beet.", "free", (0.8, 1.0, 0.8), {"holz": 3}, [["d", "holz_mittel", [[0.32, 0], [0.38, 0.45], [0.33, 0.95]], 0, 0, 0], ["o", "eisen", 0.36, 0.015, 0, 0, 0.22, "z"], ["o", "eisen", 0.36, 0.015, 0, 0, 0.72, "z"], ["z", "wasser", 0.31, 0.01, 0, 0, 0.95]])
part("wegweiser", "Wegweiser", "Zeigt zu Küche, Feuer und WC.", "free", (0.9, 1.9, 0.2), {"holz": 1, "bretter": 1}, [["b", "warm", 0.1, 0.1, 1.9, 0, 0, 0], ["b", "honig", 0.7, 0.04, 0.16, 0.2, 0.06, 1.55], ["b", "honig", 0.65, 0.04, 0.16, -0.2, 0.06, 1.33], ["b", "honig", 0.55, 0.04, 0.16, 0.15, 0.06, 1.11]])

# ------------------------------------------------------------------------------------------------ Möbel
category("moebel", "Tische und Sitze")
for wood in ("warm", "hell", "braun", "dunkel", "weiss"):
    add(f"tisch_{wood}", f"Tisch {in_(WOOD, wood)}", "Platz für vier.", "free", (1.4, 0.76, 0.8), "table", {"w": 1.4, "wood": wood}, wood_cost(wood, bretter=2, holz=1), tags=["tisch"])
    add(f"stuhl_{wood}", f"Stuhl {in_(WOOD, wood)}", "Schlicht und stabil.", "free", (0.5, 0.9, 0.5), "chair", {"wood": wood}, wood_cost(wood, bretter=1), use="sit", seat=0.0, tags=["sitz"])
    add(f"bank_{wood}", f"Sitzbank {in_(WOOD, wood)}", "Zusammenrücken, dann passt es.", "free", (1.6, 0.45, 0.4), "bench", {"wood": wood}, wood_cost(wood, bretter=2), use="sit", tags=["sitz"])
    add(f"hocker_{wood}", f"Hocker {in_(WOOD, wood)}", "Klein, leicht, überall dabei.", "free", (0.4, 0.45, 0.4), "chair", {"wood": wood, "kind": "schemel"}, wood_cost(wood, holz=1), use="sit", tags=["sitz"])
for wood in ("warm", "braun", "weiss"):
    add(f"tisch_rund_{wood}", f"Runder Tisch {in_(WOOD, wood)}", "Hier sitzt niemand am Rand.", "free", (1.2, 0.76, 1.2), "table", {"w": 1.2, "wood": wood, "round": True}, wood_cost(wood, bretter=2, holz=1), tags=["tisch"])
    add(f"salontisch_{wood}", f"Salontisch {in_(WOOD, wood)}", "Niedrig, für Tee und Spiele.", "free", (1.0, 0.42, 0.6), "table", {"w": 1.0, "d": 0.6, "h": 0.42, "wood": wood}, wood_cost(wood, bretter=1), tags=["tisch"])
    add(f"schreibtisch_{wood}", f"Schreibtisch {in_(WOOD, wood)}", "Mit Schublade für Stifte.", "free", (1.3, 0.76, 0.65), "table", {"w": 1.3, "d": 0.65, "wood": wood, "legs": "wange", "drawer": True}, wood_cost(wood, bretter=3), tags=["tisch", "schreibtisch"])
    add(f"bank_lehne_{wood}", f"Bank mit Lehne {in_(WOOD, wood)}", "Zum Zurücklehnen.", "free", (1.6, 0.95, 0.45), "bench", {"wood": wood, "back": True}, wood_cost(wood, bretter=3), use="sit", tags=["sitz"])
    add(f"stuhl_sprossen_{wood}", f"Sprossenstuhl {in_(WOOD, wood)}", "Wie in Grossmutters Stube.", "free", (0.5, 0.98, 0.5), "chair", {"wood": wood, "kind": "sprossen"}, wood_cost(wood, bretter=1, holz=1), use="sit", tags=["sitz"])
for color in ("rot", "blau", "gruen", "gelb"):
    add(f"stuhl_polster_{color}", f"Polsterstuhl ({CLOTH[color]})", "Mit weichem Kissen.", "free", (0.5, 0.9, 0.5), "chair", {"wood": "warm", "seat": color}, {"bretter": 1, "stoff": 1}, use="sit", tags=["sitz"])
    add(f"truhenbank_{color}", f"Truhenbank ({CLOTH[color]})", "Unter dem Kissen ist Stauraum.", "free", (1.4, 0.5, 0.4), "bench", {"w": 1.4, "wood": "honig", "cushion": color, "chest": True}, {"bretter": 3, "stoff": 1}, use="sit", tags=["sitz", "stauraum"])
for color in ("rot", "blau", "gruen", "gelb", "braun", "grau"):
    add(f"sofa_{color}", f"Sofa ({CLOTH[color]})", "Hier endet jeder Höck etwas später.", "free", (1.9, 0.85, 0.85), "sofa", {"color": color, "pillows": ["beige", "orange"]}, {"bretter": 2, "stoff": 5}, use="sit", tags=["sitz", "gemuetlich"])
    add(f"sessel_{color}", f"Sessel ({CLOTH[color]})", "Der Lieblingsplatz zum Lesen.", "free", (0.95, 0.85, 0.85), "sofa", {"w": 0.95, "color": color}, {"bretter": 1, "stoff": 3}, use="sit", tags=["sitz", "gemuetlich"])
for color in ("beige", "tuerkis"):
    add(f"palettensofa_{color}", f"Palettensofa ({CLOTH[color]})", "Selbst gebaut aus zwei Paletten.", "free", (1.9, 0.85, 0.9), "sofa", {"color": color, "wood": "grau", "kind": "palette", "pillows": ["rot", "gelb"]}, {"holz": 4, "stoff": 3}, use="sit", tags=["sitz", "gemuetlich"])
for color in ("rot", "blau", "orange", "violett"):
    add(f"sitzsack_{color}", f"Sitzsack ({CLOTH[color]})", "Hineinplumpsen erlaubt.", "free", (0.85, 0.75, 0.85), "beanbag", {"color": color}, {"stoff": 2, "fasern": 2}, use="sit", tags=["sitz", "gemuetlich"])
for color in ("rot", "gelb", "tuerkis"):
    add(f"sitzkissen_{color}", f"Sitzkissen ({CLOTH[color]})", "Für den Kreis am Boden.", "free", (0.6, 0.2, 0.6), "beanbag", {"color": color, "kind": "kissen"}, {"stoff": 1, "fasern": 1}, use="sit", solid=False, tags=["sitz", "gemuetlich"])
add("baumstrunk", "Baumstrunk", "Sitz, Tischchen oder Hackstock.", "free", (0.6, 0.42, 0.6), "beanbag", {"kind": "baumstrunk"}, {"holz": 2}, use="sit", tags=["sitz"])
add("strohballen", "Strohballen", "Piekst ein wenig.", "free", (0.95, 0.42, 0.48), "beanbag", {"kind": "ballen"}, {"fasern": 3}, use="sit", tags=["sitz"])
add("klappstuhl", "Klappstuhl", "Schnell da, schnell weg.", "free", (0.5, 0.86, 0.5), "chair", {"wood": "honig", "kind": "klappstuhl"}, {"bretter": 1}, use="sit", tags=["sitz"])

category("essen", "Essraum")
for wood in ("warm", "hell", "braun", "dunkel"):
    add(f"esstisch_{wood}", f"Langer Esstisch {in_(WOOD, wood)}", "Zwölf Teller finden Platz.", "free", (2.8, 0.76, 0.95), "table", {"w": 2.8, "d": 0.95, "wood": wood, "legs": "kreuz"}, {"bretter": 4, "holz": 2}, tags=["tisch", "esstisch"])
    add(f"essbank_{wood}", f"Lange Essbank {in_(WOOD, wood)}", "Passt zum langen Esstisch.", "free", (2.6, 0.45, 0.4), "bench", {"w": 2.6, "wood": wood}, {"bretter": 3}, use="sit", tags=["sitz"])
for color in ("rot", "blau", "gruen"):
    add(f"esstisch_gedeckt_{color}", f"Festlicher Esstisch ({CLOTH[color]})", "Mit Tischläufer für besondere Tage.", "free", (2.4, 0.78, 0.95), "table", {"w": 2.4, "d": 0.95, "wood": "warm", "cloth": color}, {"bretter": 4, "stoff": 1}, tags=["tisch", "esstisch"])
part("gedeck", "Gedeck", "Teller, Becher, Besteck.", "free", (0.45, 0.12, 0.3), {"stein": 1}, [["d", "papier", [[0.07, 0], [0.13, 0.02]], 0, 0, 0], ["z", "stoff_rot", 0.04, 0.09, 0.19, -0.07, 0], ["b", "stahl", 0.015, 0.17, 0.006, -0.18, 0, 0], ["b", "stahl", 0.015, 0.17, 0.006, 0.16, 0.05, 0]], solid=False, tags=["geschirr"])
part("suppentopf", "Suppentopf", "Es gibt Gerstensuppe.", "free", (0.45, 0.35, 0.35), {"stein": 1, "naegel": 1}, [["d", "kupfer", [[0.15, 0], [0.16, 0.2]], 0, 0, 0], ["z", "stoff_orange", 0.15, 0.01, 0, 0, 0.18], ["l", "stahl", 0.01, [[0.05, 0, 0.18], [0.18, 0.08, 0.36]]]], solid=False, tags=["geschirr"])
part("brotkorb", "Brotkorb", "Frisch aus dem Holzofen.", "free", (0.4, 0.2, 0.3), {"fasern": 1}, [["d", "stroh", [[0.13, 0], [0.18, 0.09]], 0, 0, 0], ["k", "holz_mittel", 0.26, 0.13, 0.12, 0, 0.03, 0.11], ["k", "holz_hell", 0.12, 0.12, 0.09, 0.06, -0.09, 0.10]], solid=False, tags=["geschirr"])
part("fruechteschale", "Früchteschale", "Äpfel, Birnen und eine Traube.", "free", (0.36, 0.2, 0.36), {"holz": 1}, [["d", "holz_dunkel", [[0.07, 0], [0.17, 0.08]], 0, 0, 0]] + [["k", c, 0.09, 0.09, 0.09, x, y, 0.11] for c, x, y in (("stoff_rot", 0.06, 0.03), ("stoff_gelb", -0.06, 0.04), ("gras", 0, -0.07), ("beere", 0.02, 0.09))], solid=False, tags=["geschirr"])
part("teekrug", "Teekrug mit Bechern", "Hagebuttentee für alle.", "free", (0.5, 0.3, 0.3), {"stein": 1}, [["d", "wasser_flach", [[0.07, 0], [0.09, 0.1], [0.05, 0.2]], 0, 0, 0], ["l", "wasser_flach", 0.012, [[-0.08, 0, 0.17], [-0.15, 0, 0.12], [-0.08, 0, 0.05]]], ["z", "stoff_blau", 0.035, 0.08, 0.17, 0.05, 0], ["z", "stoff_gelb", 0.035, 0.08, 0.2, -0.07, 0]], solid=False, tags=["geschirr"])
part("fonduecaquelon", "Fonduecaquelon", "Figugegl!", "free", (0.4, 0.35, 0.4), {"stein": 2}, [["d", "eisen", [[0.14, 0], [0.12, 0.02], [0.03, 0.04]], 0, 0, 0], ["k", "stoff_orange", 0.06, 0.06, 0.06, 0, 0, 0.06], ["d", "stoff_rot", [[0.12, 0], [0.16, 0.12]], 0, 0, 0.11], ["z", "stoff_gelb", 0.15, 0.01, 0, 0, 0.21], ["l", "stahl", 0.006, [[0.08, 0, 0.2], [0.24, 0.08, 0.34]]], ["l", "stahl", 0.006, [[-0.06, 0.04, 0.2], [-0.2, 0.14, 0.34]]]], solid=False, tags=["geschirr"])
part("geburtstagskuchen", "Geburtstagskuchen", "Wer hat heute Geburtstag?", "free", (0.4, 0.35, 0.4), {"fasern": 2}, [["z", "papier", 0.19, 0.015, 0, 0, 0], ["z", "stoff_braun", 0.16, 0.12, 0, 0, 0.015], ["z", "stoff_weiss", 0.165, 0.03, 0, 0, 0.13]] + [["z", c, 0.008, 0.08, x, y, 0.16] for c, x, y in (("stoff_rot", 0.09, 0), ("stoff_blau", -0.09, 0), ("stoff_gelb", 0, 0.09), ("stoff_gruen", 0, -0.09), ("stoff_violett", 0, 0))], solid=False, tags=["geschirr"])
part("essensglocke", "Essensglocke", "Wer läutet, muss auch abtrocknen.", "wall", (0.3, 0.4, 0.3), {"stein": 1, "seil": 1}, [["b", "braun", 0.1, 0.03, 0.3, 0, 0.015, -0.1], ["l", "eisen", 0.012, [[0, 0.03, 0.15], [0, 0.18, 0.15]]], ["d", "messing", [[0.11, 0], [0.07, 0.08], [0.03, 0.15]], 0, 0.16, -0.02], ["l", "seil", 0.008, [[0, 0.16, 0], [0, 0.16, -0.25]]]], use="info", info="Ding, dong! Das Essen ist bereit.")
add("geschirrvitrine", "Geschirrvitrine", "Das gute Geschirr hinter Glas.", "free", (1.1, 1.9, 0.45), "cabinet", {"w": 1.1, "d": 0.45, "wood": "braun", "glass": True, "drawers": 1}, {"bretter": 4, "naegel": 1}, tags=["stauraum", "geschirr"])
add("geschirrregal", "Geschirrregal", "Teller, Tassen, Schüsseln.", "free", (1.2, 1.9, 0.34), "shelf", {"wood": "warm", "fill": ["geschirr"]}, {"bretter": 3, "stein": 1}, tags=["stauraum", "geschirr"])

category("kueche", "Küche")
for wood, top in (("weiss", "warm"), ("gruen", "braun"), ("honig", "stein"), ("blau", "hell")):
    for kind, name, text, tag in (("", "Küchenschrank", "Platz für Pfannen.", "arbeitsflaeche"), ("schubladen", "Schubladenschrank", "Besteck, Kellen und der Büchsenöffner.", "arbeitsflaeche"), ("spuele", "Spültrog", "Mit Wasserhahn. Abwaschen ist Ämtli.", "spuele"), ("herd", "Kochherd", "Vier Platten für grosse Töpfe.", "herd")):
        add(f"kueche_{kind or 'schrank'}_{wood}", f"{name} {in_(WOOD, wood)}", text, "free", (1.0, 0.9, 0.62), "counter", {"wood": wood, "top": top, "kind": kind}, wood_cost(wood, bretter=2, stein=1), tags=["kueche", tag],
            **({"use": "craft:feuerstelle"} if kind == "herd" else {}))
    add(f"kueche_haenger_{wood}", f"Hängeschrank {in_(WOOD, wood)}", "Über der Arbeitsfläche.", "wall", (1.0, 0.7, 0.35), "parts",
        {"p": [["b", wood, 1.0, 0.33, 0.7, 0, 0.17, -0.35], ["b", wood, 0.47, 0.03, 0.64, -0.245, 0.345, -0.32], ["b", wood, 0.47, 0.03, 0.64, 0.245, 0.345, -0.32], ["k", "messing", 0.035, 0.035, 0.035, -0.05, 0.37, -0.2], ["k", "messing", 0.035, 0.035, 0.035, 0.05, 0.37, -0.2]]}, wood_cost(wood, bretter=2), tags=["stauraum"])
add("holzherd", "Holzherd", "Kocht und heizt zugleich.", "free", (1.1, 0.95, 0.68), "counter", {"w": 1.1, "kind": "holzherd"}, {"stein": 4, "naegel": 2}, use="craft:feuerstelle", tags=["kueche", "herd", "feuer"], light=[1.0, 0.6, 0.3, 3, 0.4])
add("backofen", "Backofen", "Für Zopf, Pizza und Guetzli.", "free", (0.7, 0.9, 0.62), "counter", {"w": 0.7, "kind": "backofen", "wood": "stahl", "top": "stein"}, {"stein": 3, "naegel": 1}, use="craft:feuerstelle", tags=["kueche", "herd"])
add("kuehlschrank", "Kühlschrank", "Milch, Butter und der Rest vom Zvieri.", "free", (0.7, 1.8, 0.62), "counter", {"w": 0.7, "kind": "kuehlschrank"}, {"bretter": 2, "naegel": 3}, tags=["kueche", "vorrat"])
add("kuehlschrank_rot", "Kühlschrank (rot)", "Derselbe, nur schneller.", "free", (0.7, 1.8, 0.62), "counter", {"w": 0.7, "kind": "kuehlschrank", "wood": "rot"}, {"bretter": 2, "naegel": 3, "farbe": 1}, tags=["kueche", "vorrat"])
add("abwaschmaschine", "Abwaschmaschine", "Macht das Ämtli kürzer.", "free", (0.7, 0.9, 0.62), "counter", {"w": 0.7, "kind": "abwasch"}, {"bretter": 1, "naegel": 3}, tags=["kueche"])
add("kuecheninsel", "Kücheninsel", "Rundherum haben alle Platz zum Rüsten.", "free", (1.8, 0.9, 0.72), "counter", {"w": 1.8, "kind": "theke", "wood": "weiss", "top": "braun"}, {"bretter": 4, "farbe": 1}, tags=["kueche", "arbeitsflaeche"])
add("kiosktheke", "Kiosktheke", "Sirup, Schoggi und Postkarten.", "free", (1.8, 0.9, 0.72), "counter", {"w": 1.8, "kind": "theke", "wood": "warm"}, {"bretter": 4}, tags=["theke"])
add("gewuerzregal", "Gewürzregal", "Von Anis bis Zimt.", "wall", (0.8, 0.5, 0.14), "shelf", {"w": 0.8, "h": 0.3, "d": 0.14, "rows": 2, "wall": True, "fill": ["gewuerze"]}, {"bretter": 1, "fasern": 1}, tags=["kueche", "vorrat"])
add("pfannenleiste", "Pfannenleiste", "Pfannen und Kellen griffbereit.", "wall", (1.1, 0.6, 0.15), "hooks", {"w": 1.1, "things": ["pfanne", "kelle", "pfanne", "kelle"]}, {"holz": 1, "naegel": 2}, tags=["kueche"])
add("vorratsregal", "Vorratsregal", "Konfi, Bohnen und Linsen.", "free", (1.2, 1.9, 0.34), "shelf", {"wood": "honig", "fill": ["glaeser", "koerbe", "glaeser", "flaschen"]}, {"bretter": 3, "fasern": 1}, tags=["vorrat", "stauraum"])
part("schneidebrett", "Schneidebrett", "Mit Rüebli und Messer.", "free", (0.4, 0.1, 0.28), {"bretter": 1}, [["b", "honig", 0.4, 0.26, 0.025, 0, 0, 0], ["l", "stoff_orange", 0.02, [[-0.1, 0.03, 0.045], [0.08, 0.06, 0.04]]], ["l", "stoff_orange", 0.018, [[-0.1, -0.03, 0.045], [0.06, 0.0, 0.04]]], ["b", "stahl", 0.16, 0.03, 0.006, 0.05, -0.08, 0.026], ["b", "stoff_schwarz", 0.09, 0.025, 0.02, -0.08, -0.08, 0.026]], solid=False, tags=["kueche"])
part("ruehrschuessel", "Rührschüssel", "Teig naschen verboten. Eigentlich.", "free", (0.32, 0.25, 0.32), {"stein": 1}, [["d", "stoff_weiss", [[0.08, 0], [0.16, 0.13]], 0, 0, 0], ["z", "papier", 0.14, 0.01, 0, 0, 0.10], ["l", "holz_mittel", 0.012, [[0, 0, 0.1], [0.17, 0.06, 0.25]]]], solid=False, tags=["kueche"])
part("kaffeemaschine", "Kaffeekanne", "Für die Leitenden am Morgen.", "free", (0.25, 0.3, 0.2), {"naegel": 1}, [["d", "stahl", [[0.07, 0], [0.055, 0.12], [0.06, 0.13], [0.065, 0.22], [0.02, 0.25]], 0, 0, 0], ["l", "stoff_schwarz", 0.012, [[-0.06, 0, 0.21], [-0.12, 0, 0.18], [-0.11, 0, 0.1]]], ["k", "stoff_schwarz", 0.03, 0.03, 0.03, 0, 0, 0.26]], solid=False, tags=["kueche"])
part("kehrichteimer", "Abfalleimer mit Trennung", "Papier, Glas, Rest.", "free", (0.95, 0.65, 0.35), {"bretter": 1, "naegel": 1}, [["b", c, 0.28, 0.3, 0.55, x, 0, 0] for c, x in (("stoff_blau", -0.31), ("stoff_gruen", 0), ("stoff_grau", 0.31))] + [["b", "stoff_schwarz", 0.3, 0.32, 0.04, x, 0, 0.55] for x in (-0.31, 0, 0.31)])
part("mehlsack", "Mehlsack", "25 Kilo Zopfmehl.", "free", (0.5, 0.7, 0.4), {"stoff": 1, "fasern": 2}, [["k", "stoff:beige", 0.5, 0.38, 0.62, 0, 0, 0.3], ["z", "stoff:beige", 0.09, 0.14, 0, 0, 0.56, 0.13], ["o", "seil", 0.09, 0.012, 0, 0, 0.6, "z"]], tags=["vorrat"])

category("hoeck", "Höckzimmer")
for wood in ("warm", "braun", "dunkel"):
    add(f"sitzungstisch_{wood}", f"Sitzungstisch {in_(WOOD, wood)}", "Hier plant ihr das nächste Lager.", "free", (2.4, 0.76, 1.2), "table", {"w": 2.4, "d": 1.2, "wood": wood, "legs": "wange"}, {"bretter": 5}, use="camp", tags=["tisch", "sitzungstisch"])
add("sitzungstisch_rund", "Runder Höcktisch", "Alle sehen sich, alle reden mit.", "free", (1.7, 0.76, 1.7), "table", {"w": 1.7, "round": True, "legs": "saeule", "wood": "honig"}, {"bretter": 4, "holz": 1}, use="camp", tags=["tisch", "sitzungstisch"])
for kind, name, text, use in (("weiss", "Whiteboard", "Für Skizzen, Listen und grosse Ideen.", "camp"), ("kreide", "Wandtafel", "Quietscht nur manchmal.", "camp"), ("kork", "Pinnwand", "Fotos, Einladungen, Fundsachen.", "guild:chronik"), ("plan", "Wochenplan", "Wer macht was, und wann?", "camp"), ("aemtli", "Ämtliplan", "Abwaschen, wischen, Holz holen.", "camp")):
    add(f"tafel_{kind}", name, text, "wall", (1.7, 1.1, 0.1), "board", {"kind": kind}, {"bretter": 2, "farbe": 1}, use=use, tags=["tafel"])
for kind, name in (("weiss", "Whiteboard auf Füssen"), ("kreide", "Wandtafel auf Füssen"), ("kork", "Stellwand")):
    add(f"stelltafel_{kind}", name, "Lässt sich dorthin stellen, wo die Gruppe sitzt.", "free", (1.5, 1.95, 0.6), "board", {"kind": kind, "w": 1.4, "stand": True}, {"bretter": 2, "holz": 1}, use="camp" if kind != "kork" else "guild:chronik", tags=["tafel"])
part("flipchart", "Flipchart", "Blatt um Blatt zum Lagerthema.", "free", (0.8, 1.8, 0.7), {"holz": 2, "stoff": 1}, [["l", "holz_mittel", 0.02, [[-0.35, 0.25, 0], [-0.1, 0, 1.8]]], ["l", "holz_mittel", 0.02, [[0.35, 0.25, 0], [0.1, 0, 1.8]]], ["l", "holz_mittel", 0.02, [[0, -0.35, 0], [0, 0, 1.75]]], ["b", "holz_hell", 0.75, 0.03, 0.95, 0, 0.13, 0.8], ["b", "papier", 0.68, 0.01, 0.88, 0, 0.152, 0.84], ["b", "stoff_blau", 0.4, 0.006, 0.03, -0.08, 0.16, 1.55], ["b", "stoff_rot", 0.5, 0.006, 0.02, 0, 0.16, 1.4], ["b", "stoff_gruen", 0.3, 0.006, 0.02, -0.1, 0.16, 1.3]], use="camp", tags=["tafel"])
add("ordnerregal", "Ordnerregal", "Jedes Lager hat seinen Ordner.", "free", (1.2, 1.9, 0.34), "shelf", {"wood": "hell", "fill": ["ordner"]}, {"bretter": 3, "stoff": 1}, tags=["stauraum", "akten"])
add("aktenschrank", "Aktenschrank", "Vier Schubladen voll Vereinsgeschichte.", "free", (0.6, 1.3, 0.55), "cabinet", {"w": 0.6, "h": 1.3, "d": 0.55, "doors": 0, "drawers": 4, "wood": "gruen"}, {"bretter": 2, "naegel": 2}, tags=["stauraum", "akten"])
part("laptop", "Laptop", "Für die Lagerplanung. Spiele sind drin, aber versteckt.", "free", (0.36, 0.26, 0.3), {"naegel": 2}, [["b", "stahl", 0.34, 0.23, 0.015, 0, 0, 0], ["b", "stoff_schwarz", 0.30, 0.12, 0.003, 0, 0, 0.015], ["b", "stahl", 0.34, 0.015, 0.23, 0, -0.12, 0.015], ["b", "wasser_flach", 0.31, 0.004, 0.19, 0, -0.111, 0.035]], use="camp", solid=False, tags=["technik"])
part("beamer", "Beamer", "Wirft Lagerfotos an die Wand.", "ceiling", (0.4, 0.4, 0.35), {"naegel": 3, "stoff": 1}, [["l", "stahl", 0.02, [[0, 0, 0], [0, 0, -0.25]]], ["b", "stoff_weiss", 0.36, 0.28, 0.12, 0, 0, -0.37], ["l", "stoff_schwarz", 0.045, [[0.08, 0.13, -0.31], [0.08, 0.17, -0.31]]]], tags=["technik"], light=[0.8, 0.9, 1.0, 3, 0.3])
part("leinwand", "Leinwand", "Film ab!", "wall", (2.0, 1.4, 0.1), {"stoff": 3, "holz": 1}, [["l", "stahl", 0.04, [[-1.0, 0.05, 0.65], [1.0, 0.05, 0.65]]], ["b", "stoff_weiss", 1.9, 0.01, 1.25, 0, 0.05, -0.6], ["l", "stoff_schwarz", 0.015, [[-0.95, 0.05, -0.6], [0.95, 0.05, -0.6]]]], tags=["technik"])
part("abstimmungsurne", "Abstimmungsurne", "Eine Person, eine Stimme.", "free", (0.35, 0.35, 0.3), {"bretter": 1}, [["b", "honig", 0.32, 0.26, 0.3, 0, 0, 0], ["b", "stoff_schwarz", 0.16, 0.02, 0.004, 0, 0, 0.3], ["b", "papier", 0.1, 0.003, 0.1, 0, 0, 0.27]], use="guild:mitglieder", solid=False, tags=["akten"])
part("materialkiste_abteilung", "Materiallager", "Das Lager eurer Abteilung: einlagern und entnehmen.", "free", (1.2, 0.75, 0.7), {"bretter": 4, "naegel": 2}, [["b", "warm", 1.2, 0.68, 0.55, 0, 0, 0.05], ["b", "braun", 1.26, 0.74, 0.07, 0, 0, 0.6], ["b", "eisen", 0.07, 0.75, 0.62, -0.42, 0, 0.05], ["b", "eisen", 0.07, 0.75, 0.62, 0.42, 0, 0.05], ["b", "messing", 0.14, 0.03, 0.14, 0, 0.37, 0.46]], use="storage", tags=["stauraum", "materiallager"])

category("verkleiden", "Verkleidungsraum")
add("kostuemschrank", "Kostümschrank", "Pirat, Fee oder Drache? Hier änderst du dein Aussehen.", "free", (1.4, 2.0, 0.55), "cabinet", {"w": 1.4, "h": 2.0, "d": 0.55, "wood": "braun", "paint": "rot"}, {"bretter": 5, "farbe": 1}, use="look", tags=["kleider", "verkleiden"])
add("kleiderschrank", "Kleiderschrank", "Für Hemden, Hosen und Regenjacken.", "free", (1.2, 1.95, 0.55), "cabinet", {"w": 1.2, "h": 1.95, "d": 0.55, "wood": "warm", "drawers": 1}, {"bretter": 4}, use="look", tags=["kleider", "stauraum"])
add("kleiderschrank_weiss", "Kleiderschrank (weiss)", "Hell und geräumig.", "free", (1.2, 1.95, 0.55), "cabinet", {"w": 1.2, "h": 1.95, "d": 0.55, "wood": "weiss", "drawers": 1}, {"bretter": 4, "farbe": 1}, use="look", tags=["kleider", "stauraum"])
def rack(colors):
    p = [["l", "stahl", 0.02, [[x, -0.25, 0.03], [x, 0, 0.1], [x, 0, 1.6]]] for x in (-0.75, 0.75)] + [["l", "stahl", 0.02, [[x, 0.25, 0.03], [x, 0, 0.1]]] for x in (-0.75, 0.75)] + [["l", "stahl", 0.02, [[-0.78, 0, 1.6], [0.78, 0, 1.6]]]]
    for i, c in enumerate(colors):
        x = -0.6 + i * 1.2 / (len(colors) - 1)
        p += [["l", "holz_mittel", 0.01, [[x, -0.18, 1.48], [x, 0, 1.56], [x, 0.18, 1.48]]], ["b", "stoff:" + c, 0.08, 0.40, 0.75, x, 0, 0.74]]
    return p
part("kleiderstange_bunt", "Kleiderstange, Kostüme", "Umhänge, Röcke und ein halber Löwe.", "free", (1.6, 1.7, 0.55), {"holz": 1, "stoff": 5}, rack(["rot", "gelb", "violett", "tuerkis", "orange", "gruen", "rosa"]), use="look", tags=["kleider", "verkleiden"])
part("kleiderstange_hemden", "Kleiderstange, Pfadihemden", "Frisch gebügelt.", "free", (1.6, 1.7, 0.55), {"holz": 1, "stoff": 5}, rack(["beige", "beige", "blau", "beige", "gruen", "beige"]), use="look", tags=["kleider"])
part("verkleidungskiste", "Verkleidungskiste", "Je tiefer man wühlt, desto verrückter.", "free", (1.1, 0.9, 0.7), {"bretter": 3, "stoff": 2}, [["b", "honig", 1.0, 0.6, 0.5, 0, 0, 0], ["b", "honig", 1.0, 0.05, 0.5, 0, -0.34, 0.45], ["b", "eisen", 0.05, 0.62, 0.5, -0.35, 0, 0.002], ["b", "eisen", 0.05, 0.62, 0.5, 0.35, 0, 0.002], ["k", "stoff:rot", 0.45, 0.4, 0.3, -0.22, 0, 0.5], ["k", "stoff:gelb", 0.4, 0.42, 0.28, 0.2, 0.05, 0.52], ["k", "stoff:violett", 0.3, 0.3, 0.3, 0, -0.1, 0.55], ["b", "stoff:tuerkis", 0.25, 0.04, 0.4, 0.25, 0.32, 0.15]], use="look", tags=["verkleiden"])
for wood in ("braun", "weiss"):
    add(f"wandspiegel_{wood}", f"Wandspiegel {in_(WOOD, wood)}", "Sitzt die Krawatte?", "wall", (0.7, 1.6, 0.08), "mirror", {"wood": wood}, wood_cost(wood, bretter=1, stein=1), use="look", tags=["spiegel"])
add("standspiegel", "Standspiegel", "Zeigt dich von Kopf bis Fuss.", "free", (0.75, 1.75, 0.5), "mirror", {"wood": "warm", "stand": True}, {"bretter": 1, "holz": 1, "stein": 1}, use="look", tags=["spiegel"])
add("schminkspiegel", "Schminkspiegel mit Lampen", "Wie im Theater.", "wall", (1.1, 0.9, 0.1), "mirror", {"w": 1.0, "h": 0.75, "wood": "weiss", "bulbs": True}, {"bretter": 1, "stein": 1, "fasern": 1}, use="look", tags=["spiegel", "verkleiden"], light=[1.0, 0.9, 0.7, 4, 0.5])
add("rundspiegel", "Runder Spiegel", "Mit Messingrand.", "wall", (0.7, 0.7, 0.08), "mirror", {"round": True}, {"stein": 1, "naegel": 1}, use="look", tags=["spiegel"])
part("schminktisch", "Schminktisch", "Farben, Pinsel und Glitzer.", "free", (1.1, 0.95, 0.5), {"bretter": 3, "farbe": 1}, [["b", "weiss", 1.1, 0.5, 0.05, 0, 0, 0.72], ["b", "weiss", 0.3, 0.45, 0.7, -0.38, 0, 0], ["b", "weiss", 0.05, 0.45, 0.72, 0.5, 0, 0], ["k", "messing", 0.03, 0.03, 0.03, -0.38, 0.24, 0.55], ["k", "messing", 0.03, 0.03, 0.03, -0.38, 0.24, 0.3], ["z", "stoff_blau", 0.045, 0.1, 0.35, -0.08, 0.77], ["l", "holz_mittel", 0.006, [[0.35, -0.08, 0.8], [0.38, -0.06, 0.96]]], ["l", "holz_dunkel", 0.006, [[0.34, -0.08, 0.8], [0.31, -0.1, 0.95]]]] + [["z", c, 0.035, 0.02, x, 0.08, 0.77] for c, x in (("stoff_rot", -0.15), ("stoff_gelb", -0.05), ("stoff_gruen", 0.05), ("stoff_violett", 0.15))], use="look", tags=["verkleiden", "tisch"])
for kind, name, color in (("fuchs", "Fuchsmaske", "stoff_orange"), ("baer", "Bärenmaske", "stoff_braun"), ("eule", "Eulenmaske", "holz_mittel"), ("katze", "Katzenmaske", "stoff_grau"), ("mond", "Mondmaske", "blume_gelb"), ("koenig", "Königsmaske", "haut_2")):
    add(f"maske_{kind}", name, "Aus Pappmaché, selbst gemacht.", "wall", (0.32, 0.5, 0.2), "mask", {"kind": kind, "color": color}, {"fasern": 1, "farbe": 1}, tags=["maske", "verkleiden"])
add("hutregal", "Hutregal", "Zylinder, Kappen und ein Piratenhut.", "wall", (1.2, 0.8, 0.32), "shelf", {"w": 1.2, "h": 0.45, "d": 0.32, "rows": 2, "wall": True, "fill": ["huete"]}, {"bretter": 1, "stoff": 2}, tags=["kleider", "verkleiden"])
add("schuhregal", "Schuhregal", "Wanderschuhe unten, Finken oben.", "free", (1.2, 0.8, 0.34), "shelf", {"h": 0.8, "rows": 3, "fill": ["schuhe"]}, {"bretter": 2}, tags=["kleider", "garderobe"])
for color in ("rot", "blau", "violett"):
    add(f"buehnenvorhang_{color}", f"Bühnenvorhang ({CLOTH[color]})", "Vorhang auf für den Lagerabend.", "wall", (2.0, 2.4, 0.12), "drape", {"w": 1.9, "h": 2.3, "color": color, "kind": "buehne"}, {"stoff": 4, "holz": 1}, tags=["buehne", "verkleiden"])
part("buehnenpodest", "Bühnenpodest", "Hier wird man gesehen.", "free", (2.0, 0.3, 2.0), {"bretter": 4, "holz": 2}, [["b", "warm", 0.245, 2.0, 0.04, -0.875 + i * 0.25, 0, 0.26] for i in range(8)] + [["b", "braun", 1.98, 0.04, 0.26, 0, y, 0] for y in (-0.97, 0.97)] + [["b", "braun", 0.04, 1.9, 0.26, x, 0, 0] for x in (-0.97, 0.97)], tags=["buehne"])
part("naehmaschine_tisch", "Nähtisch", "Kostüme, Krawatten und Zelte flicken.", "free", (1.2, 1.1, 0.6), {"bretter": 3, "naegel": 2, "stoff": 1}, [["b", "warm", 1.2, 0.6, 0.05, 0, 0, 0.72], ["l", "eisen", 0.02, [[-0.45, -0.2, 0], [-0.45, 0.2, 0.7]]], ["l", "eisen", 0.02, [[-0.45, 0.2, 0], [-0.45, -0.2, 0.7]]], ["l", "eisen", 0.02, [[0.45, -0.2, 0], [0.45, 0.2, 0.7]]], ["l", "eisen", 0.02, [[0.45, 0.2, 0], [0.45, -0.2, 0.7]]], ["b", "eisen", 0.8, 0.25, 0.02, 0, 0, 0.1],
     ["b", "stoff_schwarz", 0.42, 0.16, 0.04, 0.1, 0, 0.77], ["b", "stoff_schwarz", 0.08, 0.1, 0.22, 0.26, 0, 0.8], ["b", "stoff_schwarz", 0.38, 0.09, 0.08, 0.1, 0, 1.0], ["b", "stoff_schwarz", 0.06, 0.08, 0.12, -0.06, 0, 0.9], ["o", "messing", 0.07, 0.01, 0.33, 0, 1.0, "x"], ["b", "stoff:rot", 0.35, 0.3, 0.012, -0.25, 0.05, 0.77]], use="craft:naehtisch", tags=["verkleiden", "werkstatt"])
part("schneiderpuppe", "Schneiderpuppe", "Hält immer still.", "free", (0.5, 1.6, 0.45), {"holz": 1, "stoff": 2}, [["z", "holz_dunkel", 0.2, 0.04, 0, 0, 0], ["z", "holz_dunkel", 0.025, 0.8, 0, 0, 0.03], ["k", "stoff:beige", 0.36, 0.26, 0.36, 0, 0, 0.9], ["k", "stoff:beige", 0.4, 0.26, 0.5, 0, 0, 1.22], ["z", "stoff:beige", 0.06, 0.12, 0, 0, 1.42], ["k", "holz_dunkel", 0.12, 0.12, 0.05, 0, 0, 1.55], ["b", "stoff:blau", 0.3, 0.02, 0.06, 0, 0.13, 1.35]], tags=["verkleiden"])
part("paravent", "Umkleidewand", "Dahinter wird gewechselt.", "free", (1.7, 1.75, 0.5), {"holz": 2, "stoff": 3}, [["b", "warm", 0.56, 0.03, 1.7, x, y, 0.03, a] for x, y, a in ((-0.52, 0, 20), (0, 0, -20), (0.52, 0, 20))] + [["b", "stoff:tuerkis", 0.44, 0.05, 1.4, x, y, 0.2, a] for x, y, a in ((-0.52, 0, 20), (0, 0, -20), (0.52, 0, 20))], tags=["verkleiden"])

category("buecher", "Bilderbücher und Bibliothek")
for wood in ("warm", "hell", "braun", "dunkel", "weiss"):
    add(f"buecherregal_{wood}", f"Bücherregal {in_(WOOD, wood)}", "Voll bis oben.", "free", (1.2, 1.9, 0.34), "shelf", {"wood": wood}, wood_cost(wood, bretter=3, stoff=1), use="read", tags=["buecher", "stauraum"])
add("buecherregal_breit", "Breites Bücherregal", "Fast eine Bibliothek.", "free", (1.9, 2.2, 0.36), "shelf", {"w": 1.9, "h": 2.2, "d": 0.36, "rows": 6, "wood": "braun"}, {"bretter": 5, "stoff": 2}, use="read", tags=["buecher", "stauraum"])
add("buecherregal_tief", "Niedriges Bücherregal", "Damit auch die Wölfli alles erreichen.", "free", (1.4, 0.9, 0.34), "shelf", {"w": 1.4, "h": 0.9, "rows": 3, "fill": ["bilderbuecher"]}, {"bretter": 2, "stoff": 1}, use="read", tags=["buecher", "bilderbuecher"])
add("buecherbord", "Bücherbord", "Für die Lieblingsbücher.", "wall", (1.0, 0.4, 0.24), "shelf", {"w": 1.0, "d": 0.24, "rows": 1, "wall": True}, {"bretter": 1}, use="read", tags=["buecher"])
add("comicregal", "Comicregal", "Zerlesen, also beliebt.", "free", (0.8, 1.4, 0.3), "shelf", {"w": 0.8, "h": 1.4, "d": 0.3, "rows": 4, "wood": "gelb", "fill": ["bilderbuecher"]}, {"bretter": 2, "farbe": 1}, use="read", tags=["buecher", "bilderbuecher"])
BOOKS = [("fuchs", "Der Fuchs im Nebel", "stoff_orange", "fuchs"), ("eule", "Eulina kann nicht schlafen", "wasser_tief", "eule"), ("berge", "Der Berg, der niesen musste", "wasser_flach", "berge"), ("see", "Das Boot ohne Ruder", "stoff_blau", "see"),
         ("wald", "Wer wohnt im hohlen Baum?", "gras_dunkel", "wald"), ("zelt", "Eine Nacht im Zelt", "stoff_violett", "zelt"), ("sonne", "Die Sonne macht Ferien", "stoff_gelb", "sonne"), ("blume", "Die mutige Blume", "stoff_rot", "blume"),
         ("karte", "Die Schatzkarte vom Tannental", "stoff_braun", "karte"), ("gruppe", "Vier Freunde und ein Knoten", "stoff_gruen", "gruppe")]
for key, title, color, motif in BOOKS:
    add(f"bilderbuch_{key}", f"Bilderbuch «{title}»", "Aufschlagen und vorlesen.", "free", (0.28, 0.08, 0.34), "parts", {"p": [["b", color, 0.26, 0.32, 0.03, 0, 0, 0], ["b", "papier", 0.25, 0.30, 0.022, 0.008, 0, 0.004], ["b", "stoff_weiss", 0.18, 0.12, 0.002, 0, 0.05, 0.03], ["b", "stoff_schwarz", 0.14, 0.012, 0.003, 0, 0.07, 0.03], ["b", "stoff_schwarz", 0.10, 0.012, 0.003, 0, 0.03, 0.03]]},
        {"stoff": 1, "farbe": 1}, use=f"book:{key}", solid=False, tags=["bilderbuecher"])
part("leseecke", "Leseecke", "Matratze, Kissen und ein Betthimmel.", "free", (1.6, 2.1, 1.3), {"stoff": 5, "holz": 1}, [["b", "stoff:blau", 1.6, 1.2, 0.2, 0, 0, 0], ["k", "stoff:gelb", 0.5, 0.25, 0.4, -0.4, -0.42, 0.38], ["k", "stoff:rot", 0.5, 0.25, 0.4, 0.15, -0.42, 0.38], ["k", "stoff:orange", 0.4, 0.4, 0.15, 0.5, 0.2, 0.26], ["l", "holz_mittel", 0.03, [[0, -0.55, 0], [0, -0.55, 2.1]]], ["z", "stoff:tuerkis", 0.75, 0.7, 0, -0.1, 1.4, 0.05]], use="sit", tags=["bilderbuecher", "sitz", "gemuetlich"])
part("buecherwagen", "Bücherwagen", "Rollt die Bücher zu den Kindern.", "free", (0.9, 0.9, 0.45), {"bretter": 2, "stoff": 1}, [["b", "rot", 0.9, 0.42, 0.03, 0, 0, z] for z in (0.18, 0.55)] + [["b", "rot", 0.03, 0.42, 0.72, x, 0, 0.16] for x in (-0.44, 0.44)] + [["l", "stoff_schwarz", 0.07, [[x, y - 0.02, 0.08], [x, y + 0.02, 0.08]]] for x in (-0.36, 0.36) for y in (-0.16, 0.16)]
     + [["b", c, 0.04, 0.24, 0.24, -0.36 + i * 0.055, 0, 0.21 + k * 0.37] for k in range(2) for i, c in enumerate(("stoff_blau", "stoff_gelb", "stoff_gruen", "stoff_rot", "stoff_weiss", "stoff_violett", "stoff_orange", "stoff_blau", "stoff_gruen", "stoff_gelb", "stoff_braun", "stoff_rot"))], use="read", tags=["bilderbuecher"])
part("globus", "Globus", "Wo ist die Schweiz? Ganz klein, in der Mitte.", "free", (0.35, 0.5, 0.35), {"stein": 1, "farbe": 1}, [["z", "holz_dunkel", 0.12, 0.03, 0, 0, 0], ["z", "messing", 0.015, 0.1, 0, 0, 0.03], ["k", "wasser", 0.3, 0.3, 0.3, 0, 0, 0.28], ["k", "gras", 0.14, 0.08, 0.16, 0.03, 0.115, 0.32], ["k", "stoff_gelb", 0.1, 0.1, 0.12, -0.10, 0.06, 0.22], ["o", "messing", 0.165, 0.008, 0, 0, 0.28, "y"]], solid=False, tags=["wissen"])
part("liederbuch", "Liederbuch auf Ständer", "Aufgeschlagen beim Lagerlied.", "free", (0.5, 1.2, 0.4), {"holz": 1, "stoff": 1}, [["z", "holz_dunkel", 0.18, 0.03, 0, 0, 0], ["z", "holz_dunkel", 0.025, 1.0, 0, 0, 0.03], ["b", "holz_mittel", 0.5, 0.05, 0.34, 0, 0, 0.98], ["b", "papier", 0.21, 0.02, 0.27, -0.11, 0.035, 1.02], ["b", "papier", 0.21, 0.02, 0.27, 0.11, 0.035, 1.02]] + [["b", "stoff_schwarz", 0.16, 0.004, 0.006, x, 0.047, 1.07 + i * 0.045] for x in (-0.11, 0.11) for i in range(5)], use="book:lieder", tags=["musik", "buecher"])

category("spielen", "Spiel und Musik")
part("toeggelikasten", "Töggelikasten", "Drehen gilt nicht.", "free", (1.5, 0.95, 0.8), {"bretter": 4, "naegel": 3}, [["b", "braun", 1.4, 0.75, 0.25, 0, 0, 0.62], ["b", "gras", 1.25, 0.62, 0.005, 0, 0, 0.87], ["b", "braun", 1.4, 0.05, 0.1, 0, 0.36, 0.85], ["b", "braun", 1.4, 0.05, 0.1, 0, -0.36, 0.85]] + [["b", "braun", 0.08, 0.08, 0.62, x, y, 0] for x in (-0.6, 0.6) for y in (-0.3, 0.3)] + [["l", "stahl", 0.01, [[-0.5 + i * 0.2, -0.5, 0.94], [-0.5 + i * 0.2, 0.5, 0.94]]] for i in range(6)] + [["b", "stoff_rot" if i % 2 else "stoff_blau", 0.03, 0.04, 0.09, -0.5 + i * 0.2, y, 0.88] for i in range(6) for y in (-0.2, 0, 0.2)], use="info", info="Tor! Es steht 7 zu 7. Noch eine Runde?", tags=["spiel"])
part("pingpongtisch", "Pingpongtisch", "Rundlauf mit der ganzen Gruppe.", "free", (2.6, 0.95, 1.4), {"bretter": 4, "farbe": 1}, [["b", "stoff_gruen", 2.6, 1.4, 0.04, 0, 0, 0.72], ["b", "stoff_weiss", 2.6, 0.02, 0.003, 0, 0, 0.76], ["b", "stoff_weiss", 0.01, 1.5, 0.15, 0, 0, 0.76]] + [["b", "eisen", 0.05, 0.05, 0.72, x, y, 0] for x in (-1.0, 1.0) for y in (-0.5, 0.5)] + [["z", "stoff_rot", 0.08, 0.012, 0.8, 0.3, 0.762], ["z", "stoff_blau", 0.08, 0.012, -0.8, -0.3, 0.762], ["k", "stoff_weiss", 0.04, 0.04, 0.04, 0.5, 0, 0.78]], use="info", info="Ping, pong, ping … knapp daneben!", tags=["spiel"])
part("schachspiel", "Schachspiel", "Weiss beginnt.", "free", (0.45, 0.15, 0.45), {"bretter": 1}, [["b", "holz_dunkel", 0.44, 0.44, 0.025, 0, 0, 0]] + [["b", "holz_hell", 0.05, 0.05, 0.002, -0.175 + i * 0.05, -0.175 + k * 0.05, 0.025] for i in range(8) for k in range(8) if (i + k) % 2] + [["z", "papier" if k < 2 else "stoff_schwarz", 0.014, 0.05 if k in (1, 2) else 0.08, -0.175 + i * 0.05, (-0.175, -0.125, 0.125, 0.175)[k], 0.026, 0.008] for i in range(8) for k in range(4)], use="info", info="Der Springer springt um die Ecke. Schach!", solid=False, tags=["spiel"])
part("brettspiel", "Brettspiel", "Mensch, ärgere dich – aber nur kurz.", "free", (0.45, 0.08, 0.45), {"bretter": 1, "farbe": 1}, [["b", "stoff_gelb", 0.42, 0.42, 0.015, 0, 0, 0]] + [["b", c, 0.11, 0.11, 0.003, x, y, 0.015] for c, x, y in (("stoff_rot", -0.13, -0.13), ("stoff_blau", 0.13, -0.13), ("stoff_gruen", 0.13, 0.13), ("stoff_schwarz", -0.13, 0.13))] + [["z", c, 0.012, 0.035, x, y, 0.018, 0.005] for c, x, y in (("stoff_rot", 0, 0.05), ("stoff_blau", 0.08, 0), ("stoff_gruen", -0.05, -0.02))] + [["b", "papier", 0.025, 0.025, 0.025, 0.02, -0.12, 0.015]], use="info", info="Eine Sechs! Du darfst nochmals würfeln.", solid=False, tags=["spiel"])
part("dartscheibe", "Klettdart", "Pfeile mit Klett, ganz ohne Spitzen.", "wall", (0.6, 0.6, 0.1), {"stoff": 1, "holz": 1}, [["l", c, r, [[0, y, 0], [0, y + 0.012, 0]]] for c, r, y in (("stoff_schwarz", 0.3, 0.01), ("stoff_weiss", 0.24, 0.022), ("stoff_rot", 0.17, 0.034), ("stoff_weiss", 0.1, 0.046), ("stoff_rot", 0.045, 0.058))] + [["l", "stoff_blau", 0.012, [[0.08, 0.05, 0.1], [0.08, 0.17, 0.1]]], ["l", "stoff_gelb", 0.012, [[-0.02, 0.06, -0.02], [-0.02, 0.18, -0.02]]]], use="info", info="Volltreffer!", tags=["spiel"])
add("spieleregal", "Spieleregal", "Regentage können kommen.", "free", (1.2, 1.5, 0.36), "shelf", {"h": 1.5, "d": 0.36, "rows": 4, "wood": "honig", "fill": ["spiele"]}, {"bretter": 3}, tags=["spiel", "stauraum"])
part("kletterwand", "Kletterwand", "Nur bis zur roten Linie!", "wall", (1.9, 2.4, 0.2), {"bretter": 4, "naegel": 4}, [["b", "hell", 1.9, 0.05, 2.4, 0, 0.03, -1.2]] + [["k", c, 0.13, 0.12, 0.09, -0.75 + (i * 0.47) % 1.5, 0.08, -1.05 + i * 0.17] for i, c in enumerate(("stoff_rot", "stoff_gelb", "stoff_blau", "stoff_gruen", "stoff_orange", "stoff_violett", "stoff_rot", "stoff_gelb", "stoff_blau", "stoff_gruen", "stoff_orange", "stoff_violett", "stoff_rot"))] + [["b", "markierung_rot", 1.9, 0.01, 0.03, 0, 0.058, 0.95]], tags=["spiel"])
part("schaukelpferd", "Schaukelpferd", "Heisst Zottel.", "free", (0.35, 0.85, 1.0), {"holz": 3, "farbe": 1}, [["l", "holz_dunkel", 0.03, [[x, -0.5, 0.12], [x, -0.2, 0.03], [x, 0.2, 0.03], [x, 0.5, 0.12]]] for x in (-0.13, 0.13)] + [["l", "holz_mittel", 0.03, [[x, y, 0.05], [x * 0.7, y * 0.8, 0.42]]] for x in (-0.13, 0.13) for y in (-0.22, 0.22)] + [["k", "holz_hell", 0.26, 0.62, 0.26, 0, 0, 0.5], ["k", "holz_hell", 0.16, 0.2, 0.42, 0, 0.27, 0.68], ["k", "holz_hell", 0.14, 0.28, 0.15, 0, 0.38, 0.82], ["b", "stoff:rot", 0.28, 0.26, 0.04, 0, -0.03, 0.6], ["b", "stoff_braun", 0.03, 0.06, 0.3, 0, 0.17, 0.62], ["l", "stoff_braun", 0.03, [[0, -0.3, 0.55], [0, -0.42, 0.3]]]], use="sit", tags=["spiel"])
part("baukloetze", "Bauklötze", "Erst der Turm, dann das Poltern.", "free", (0.7, 0.4, 0.5), {"holz": 1}, [["b", c, 0.1, 0.1, 0.1, x, y, z, a] for c, x, y, z, a in (("stoff_rot", 0, 0, 0, 0), ("stoff_gelb", 0.01, 0, 0.1, 15), ("stoff_blau", 0, 0.01, 0.2, 40), ("stoff_gruen", 0.2, 0.08, 0, 30), ("holz_hell", -0.22, -0.05, 0, 10), ("stoff_orange", -0.18, 0.12, 0, 60), ("stoff_blau", 0.18, -0.14, 0, 5))] + [["z", "holz_mittel", 0.05, 0.1, -0.05, 0.18, 0, 0.002]], solid=False, tags=["spiel"])
part("teddy", "Teddy", "Tröstet bei Heimweh.", "free", (0.35, 0.45, 0.3), {"stoff": 1, "fasern": 1}, [["k", "stoff:braun", 0.25, 0.2, 0.26, 0, 0, 0.13], ["k", "stoff:braun", 0.21, 0.19, 0.2, 0, 0.01, 0.33], ["k", "stoff:beige", 0.1, 0.07, 0.08, 0, 0.1, 0.31], ["k", "stoff_schwarz", 0.03, 0.03, 0.02, 0, 0.135, 0.33]] + [["k", "stoff:braun", 0.08, 0.05, 0.08, x, 0, 0.43] for x in (-0.08, 0.08)] + [["k", "stoff:braun", 0.09, 0.16, 0.09, x, 0.12, 0.05] for x in (-0.09, 0.09)] + [["k", "stoff:braun", 0.08, 0.1, 0.17, x, 0.03, 0.18] for x in (-0.13, 0.13)] + [["k", "stoff_schwarz", 0.02, 0.02, 0.02, x, 0.095, 0.37] for x in (-0.04, 0.04)], solid=False, tags=["spiel", "gemuetlich"])
part("ballkorb", "Ballkorb", "Fussball, Volleyball, Frisbee.", "free", (0.7, 0.7, 0.7), {"fasern": 2, "stoff": 1}, [["d", "stroh", [[0.25, 0], [0.32, 0.4]], 0, 0, 0], ["k", "stoff_weiss", 0.24, 0.24, 0.24, 0.1, 0.05, 0.45], ["k", "stoff_orange", 0.25, 0.25, 0.25, -0.13, 0.02, 0.44], ["k", "stoff_blau", 0.22, 0.22, 0.22, 0.02, -0.14, 0.44]], tags=["spiel"])
part("klavier", "Klavier", "Ein Ton klemmt, das ist sein Charme.", "free", (1.5, 1.25, 0.7), {"bretter": 6, "naegel": 3}, [["b", "dunkel", 1.45, 0.35, 1.2, 0, -0.15, 0.02], ["b", "dunkel", 1.45, 0.4, 0.12, 0, 0.18, 0.58], ["b", "dunkel", 1.52, 0.42, 0.04, 0, -0.14, 1.22], ["b", "papier", 1.3, 0.16, 0.02, 0, 0.27, 0.70]] + [["b", "stoff_schwarz", 0.025, 0.1, 0.02, -0.6 + i * 0.05, 0.24, 0.715] for i in range(25) if i % 7 not in (2, 6)] + [["b", "dunkel", 0.08, 0.08, 0.58, x, 0.32, 0] for x in (-0.66, 0.66)] + [["b", "papier", 0.34, 0.02, 0.24, 0, 0.05, 0.86]], use="info", info="Plim, plam – und schon singen alle mit.", tags=["musik"])
part("gitarre", "Gitarre auf Ständer", "Drei Akkorde reichen für jedes Lagerlied.", "free", (0.45, 1.1, 0.4), {"holz": 2, "fasern": 1}, [["l", "eisen", 0.012, [[-0.15, 0.12, 0], [0, -0.05, 0.3], [0.15, 0.12, 0]]], ["k", "holz_mittel", 0.4, 0.11, 0.38, 0, 0, 0.32], ["k", "holz_mittel", 0.3, 0.11, 0.3, 0, 0, 0.55], ["l", "stoff_schwarz", 0.05, [[0, 0.045, 0.48], [0, 0.057, 0.48]]], ["b", "holz_dunkel", 0.05, 0.03, 0.42, 0, 0.03, 0.66], ["b", "holz_dunkel", 0.08, 0.025, 0.13, 0, 0.025, 1.05]], use="info", info="G-Dur, C-Dur, D-Dur. Das Lagerlied sitzt.", tags=["musik"])
part("trommel", "Trommel", "Bum, bum, zum Essen!", "free", (0.45, 0.6, 0.45), {"holz": 1, "stoff": 1}, [["d", "stoff_rot", [[0.18, 0], [0.21, 0.28], [0.19, 0.55]], 0, 0, 0], ["z", "papier", 0.19, 0.012, 0, 0, 0.55], ["o", "seil", 0.195, 0.014, 0, 0, 0.52, "z"], ["o", "seil", 0.185, 0.014, 0, 0, 0.04, "z"]], use="info", info="Bum-bum-tschak! Der ganze Raum wippt mit.", tags=["musik"])
part("alphorn", "Alphorn", "Drei Meter Heimat.", "free", (0.5, 0.75, 3.0), {"holz": 5}, [["l", "holz_hell", 0.035, [[0, -1.45, 0.62], [0, 0, 0.35], [0, 0.95, 0.14]]], ["l", "holz_hell", 0.06, [[0, 0.9, 0.15], [0, 1.15, 0.12], [0, 1.32, 0.2]]], ["d", "holz_hell", [[0.07, 0], [0.15, 0.24]], 0, 1.34, 0.18], ["b", "holz_dunkel", 0.3, 0.05, 0.32, 0, 0, 0]], use="info", info="Der tiefe Ton rollt durchs ganze Tal.", tags=["musik"])
part("plattenspieler", "Plattenspieler", "Knistert gemütlich.", "free", (0.45, 0.2, 0.36), {"bretter": 1, "naegel": 1}, [["b", "braun", 0.44, 0.35, 0.1, 0, 0, 0], ["z", "stoff_schwarz", 0.15, 0.01, -0.03, 0, 0.1], ["z", "stoff_rot", 0.05, 0.012, -0.03, 0, 0.1], ["l", "stahl", 0.006, [[0.17, -0.12, 0.13], [0.16, 0.03, 0.13], [0.08, 0.07, 0.12]]]], use="info", info="Eine alte Platte: Lieder vom Lagerfeuer.", solid=False, tags=["musik"])

category("schlafen", "Schlafen und Waschen")
for color in ("rot", "blau", "gruen", "gelb"):
    add(f"bett_{color}", f"Bett ({CLOTH[color]})", "Mit warmer Decke.", "free", (1.0, 0.85, 2.05), "bed", {"color": color}, {"bretter": 3, "stoff": 2}, use="sleep", tags=["bett"])
    add(f"kajuetenbett_{color}", f"Kajütenbett ({CLOTH[color]})", "Wer schläft oben?", "free", (1.05, 1.7, 2.05), "bed", {"color": color, "kind": "kajuete"}, {"bretter": 5, "holz": 2, "stoff": 3}, use="sleep", tags=["bett"])
add("hochbett", "Hochbett mit Pult", "Oben träumen, unten zeichnen.", "free", (1.05, 1.8, 2.05), "bed", {"kind": "hoch", "wood": "hell", "color": "tuerkis"}, {"bretter": 5, "holz": 2, "stoff": 2}, use="sleep", tags=["bett"])
add("himmelbett", "Himmelbett", "Mit Vorhängen wie im Schloss.", "free", (1.5, 2.1, 2.1), "bed", {"w": 1.4, "kind": "himmel", "wood": "dunkel", "color": "rot"}, {"bretter": 4, "holz": 2, "stoff": 6}, use="sleep", tags=["bett"])
add("doppelbett", "Doppelbett", "Breit und gemütlich.", "free", (1.7, 0.85, 2.05), "bed", {"w": 1.6, "wood": "braun", "color": "beige"}, {"bretter": 4, "stoff": 4}, use="sleep", tags=["bett"])
for color in ("orange", "tuerkis"):
    add(f"matratze_{color}", f"Matratze ({CLOTH[color]})", "Fürs Matratzenlager.", "free", (0.9, 0.3, 2.0), "bed", {"kind": "matratze", "color": color}, {"stoff": 2, "fasern": 2}, use="sleep", tags=["bett"])
part("haengematte", "Hängematte", "Schaukelt dich in den Mittagsschlaf.", "free", (0.9, 1.3, 2.6), {"holz": 3, "seil": 2, "stoff": 2}, [["l", "holz_mittel", 0.04, [[0, y * 1.25, 1.25], [0, y * 0.9, 0.04], [0, 0, 0.04]]] for y in (-1, 1)] + [["b", "holz_mittel", 0.8, 0.07, 0.06, 0, y, 0] for y in (-0.9, 0.9)] + [["l", "seil", 0.012, [[0, y * 1.25, 1.2], [x, y * 0.8, 0.72]]] for y in (-1, 1) for x in (-0.3, 0, 0.3)] + [["b", "stoff:" + c, 0.75, 0.27, 0.03, 0, y, z] for c, y, z in (("rot", -0.7, 0.62), ("beige", -0.42, 0.52), ("rot", -0.14, 0.47), ("beige", 0.14, 0.47), ("rot", 0.42, 0.52), ("beige", 0.7, 0.62))], use="sleep", tags=["bett", "gemuetlich"])
add("nachttisch", "Nachttisch", "Für Buch und Taschenlampe.", "free", (0.45, 0.55, 0.4), "cabinet", {"w": 0.45, "h": 0.55, "d": 0.4, "doors": 0, "drawers": 2}, {"bretter": 1}, tags=["stauraum"])
add("kommode", "Kommode", "Drei tiefe Schubladen.", "free", (1.1, 0.9, 0.5), "cabinet", {"w": 1.1, "h": 0.9, "doors": 0, "drawers": 3, "wood": "honig"}, {"bretter": 3}, tags=["stauraum", "kleider"])
add("waschtisch", "Waschtisch", "Zähne putzen, drei Minuten!", "free", (0.8, 1.2, 0.62), "counter", {"w": 0.8, "kind": "spuele", "wood": "hell", "top": "stein_hell"}, {"bretter": 2, "stein": 2}, tags=["bad", "spuele"])
part("badewanne", "Badewanne", "Mit Löwenfüssen und Schaum.", "free", (0.85, 0.65, 1.7), {"stein": 4, "farbe": 1}, [["b", "stoff_weiss", 0.8, 1.6, 0.12, 0, 0, 0.12]] + [["b", "stoff_weiss", 0.1, 1.6, 0.42, x, 0, 0.2] for x in (-0.36, 0.36)] + [["b", "stoff_weiss", 0.7, 0.1, 0.42, 0, y, 0.2] for y in (-0.76, 0.76)] + [["b", "wasser_flach", 0.64, 1.44, 0.04, 0, 0, 0.45]]
     + [["k", "messing", 0.12, 0.12, 0.16, x, y, 0.07] for x in (-0.32, 0.32) for y in (-0.68, 0.68)] + [["k", "schnee", 0.3, 0.4, 0.16, x, y, 0.52] for x, y in ((-0.1, 0.2), (0.12, -0.1), (0, 0.5), (-0.05, -0.4))] + [["l", "messing", 0.018, [[0, -0.78, 0.6], [0, -0.78, 0.8], [0, -0.62, 0.8]]]], tags=["bad"])
part("dusche", "Dusche", "Warmwasser, solange es reicht.", "free", (0.95, 2.1, 0.95), {"stein": 3, "naegel": 2, "stoff": 1}, [["b", "stoff_weiss", 0.95, 0.95, 0.08, 0, 0, 0], ["b", "wasser_flach", 0.95, 0.03, 2.0, 0, -0.46, 0.08], ["b", "wasser_flach", 0.03, 0.95, 2.0, -0.46, 0, 0.08], ["l", "stahl", 0.014, [[0.1, -0.43, 0.9], [0.1, -0.43, 2.0], [0.1, -0.2, 2.05]]], ["z", "stahl", 0.1, 0.02, 0.1, -0.18, 2.02], ["l", "stahl", 0.012, [[-0.45, 0.45, 2.0], [0.46, 0.45, 2.0]]], ["b", "stoff:tuerkis", 0.3, 0.05, 1.75, 0.3, 0.45, 0.22]], tags=["bad"])
part("wc", "WC", "Bitte Deckel zu.", "free", (0.45, 0.85, 0.7), {"stein": 3}, [["d", "stoff_weiss", [[0.13, 0], [0.11, 0.2], [0.2, 0.4]], 0, 0.08, 0], ["z", "holz_mittel", 0.205, 0.03, 0, 0.08, 0.4], ["b", "stoff_weiss", 0.42, 0.18, 0.4, 0, -0.24, 0.42], ["k", "stahl", 0.05, 0.05, 0.03, 0, -0.24, 0.83]], use="sit", tags=["bad"])
part("waschmaschine", "Waschmaschine", "Nach dem Lager läuft sie drei Tage durch.", "free", (0.65, 0.88, 0.62), {"stein": 1, "naegel": 4}, [["b", "stoff_weiss", 0.62, 0.58, 0.86, 0, 0, 0], ["l", "stahl", 0.2, [[0, 0.28, 0.42], [0, 0.31, 0.42]]], ["l", "wasser_tief", 0.155, [[0, 0.3, 0.42], [0, 0.32, 0.42]]], ["b", "stoff_grau", 0.6, 0.02, 0.12, 0, 0.29, 0.72], ["k", "stahl", 0.07, 0.04, 0.07, 0.2, 0.31, 0.78]], tags=["bad", "waschkueche"])
part("waescheleine", "Wäscheständer", "Socken trocknen immer zuletzt.", "free", (1.5, 1.0, 0.7), {"holz": 2, "seil": 1, "stoff": 1}, [["l", "holz_hell", 0.018, [[x, -0.3, 0], [x, 0.3, 0.95]]] for x in (-0.7, 0.7)] + [["l", "holz_hell", 0.018, [[x, 0.3, 0], [x, -0.3, 0.95]]] for x in (-0.7, 0.7)] + [["l", "seil", 0.007, [[-0.7, y, 0.94], [0.7, y, 0.94]]] for y in (-0.3, 0.3)] + [["b", "stoff:" + c, 0.24, 0.02, 0.4, x, y, 0.54] for c, x, y in (("beige", -0.45, 0.3), ("blau", -0.1, 0.3), ("rot", 0.3, 0.3), ("weiss", -0.3, -0.3), ("gelb", 0.1, -0.3))], tags=["waschkueche"])
part("handtuchhalter", "Handtuchhalter", "Jedes hat seinen Haken.", "wall", (0.9, 0.7, 0.12), {"holz": 1, "stoff": 1}, [["l", "holz_mittel", 0.014, [[-0.42, 0.08, 0.2], [0.42, 0.08, 0.2]]], ["b", "stoff:blau", 0.32, 0.04, 0.5, -0.2, 0.08, -0.28], ["b", "stoff:weiss", 0.32, 0.04, 0.42, 0.18, 0.08, -0.2]] + [["b", "holz_mittel", 0.03, 0.1, 0.05, x, 0.05, 0.18] for x in (-0.42, 0.42)], tags=["bad"])

# ------------------------------------------------------------------------------------------------ Licht und Schmuck
category("licht", "Licht und Wärme")
WARM = [1.0, 0.82, 0.55]
for color in ("beige", "rot", "gruen", "blau"):
    add(f"tischlampe_{color}", f"Tischlampe ({CLOTH[color]})", "An- und ausschalten mit «Benutzen».", "free", (0.28, 0.48, 0.28), "lamp", {"kind": "tisch", "color": color}, {"holz": 1, "stoff": 1}, use="lamp", solid=False, light=WARM + [4, 0.7], light_at=[0, 0.5, 0], tags=["licht"])
    add(f"stehlampe_{color}", f"Stehlampe ({CLOTH[color]})", "Warmes Licht neben dem Sofa.", "free", (0.42, 1.65, 0.42), "lamp", {"kind": "steh", "color": color}, {"holz": 1, "stoff": 1}, use="lamp", light=WARM + [6, 1.0], light_at=[0, 1.6, 0], tags=["licht"])
    add(f"haengelampe_{color}", f"Hängelampe ({CLOTH[color]})", "Über dem Tisch am schönsten.", "ceiling", (0.5, 0.7, 0.5), "lamp", {"kind": "haenge", "color": color}, {"stoff": 1, "naegel": 1}, use="lamp", light=WARM + [7, 1.2], light_at=[0, -0.8, 0], tags=["licht"])
for color in ("rot", "gelb", "tuerkis"):
    add(f"lampion_{color}", f"Lampion ({CLOTH[color]})", "Vom letzten Sommerfest.", "ceiling", (0.42, 0.85, 0.42), "lamp", {"kind": "lampion", "color": color}, {"stoff": 1, "fasern": 1}, use="lamp", light=WARM + [5, 0.8], light_at=[0, -0.9, 0], tags=["licht", "fest"])
add("laterne", "Laterne", "Für drinnen und draussen.", "free", (0.2, 0.36, 0.2), "lamp", {"kind": "laterne"}, {"naegel": 2}, use="lamp", solid=False, light=WARM + [5, 0.8], light_at=[0, 0.4, 0], tags=["licht"])
add("haengelaterne", "Hängelaterne", "Schwankt leise, wenn jemand geht.", "ceiling", (0.2, 0.8, 0.2), "lamp", {"kind": "haengelaterne"}, {"naegel": 2, "seil": 1}, use="lamp", light=WARM + [5, 0.8], light_at=[0, -0.85, 0], tags=["licht"])
add("kerze", "Kerze", "Nie allein brennen lassen.", "free", (0.12, 0.22, 0.12), "lamp", {"kind": "kerze", "color": "weiss"}, {"fasern": 1}, use="lamp", solid=False, light=[1.0, 0.7, 0.4, 2.5, 0.4], light_at=[0, 0.3, 0], tags=["licht"])
add("kerzenstaender", "Drei Kerzen", "Für die Besinnung am Abend.", "free", (0.36, 0.28, 0.14), "lamp", {"kind": "kerzen", "color": "rot"}, {"fasern": 2, "naegel": 1}, use="lamp", solid=False, light=[1.0, 0.7, 0.4, 3, 0.5], light_at=[0, 0.4, 0], tags=["licht"])
add("wandlampe", "Wandlampe", "Weist nachts den Weg zum WC.", "wall", (0.2, 0.3, 0.27), "lamp", {"kind": "wand"}, {"stoff": 1, "naegel": 1}, use="lamp", light=WARM + [5, 0.8], light_at=[0, 0.25, 0.3], tags=["licht"])
add("wandfackel", "Wandfackel", "Passt in jeden Gewölbekeller.", "wall", (0.2, 0.7, 0.3), "lamp", {"kind": "fackel"}, {"holz": 1, "fasern": 1}, use="lamp", light=[1.0, 0.6, 0.3, 5, 0.9], light_at=[0, 0.4, 0.3], tags=["licht"])
add("kronleuchter", "Kronleuchter", "Aus einem alten Wagenrad.", "ceiling", (1.1, 0.8, 1.1), "lamp", {"kind": "leuchter"}, {"holz": 2, "naegel": 3, "fasern": 2}, use="lamp", light=WARM + [9, 1.5], light_at=[0, -0.75, 0], tags=["licht"])
add("lichterkette", "Lichterkette", "Warmweiss.", "wall", (1.9, 0.35, 0.1), "lamp", {"kind": "kette"}, {"seil": 1, "naegel": 1}, use="lamp", light=WARM + [4, 0.6], light_at=[0, 0, 0.3], tags=["licht", "fest"])
add("lichterkette_bunt", "Lichterkette (bunt)", "Für Disco und Waldweihnacht.", "wall", (1.9, 0.35, 0.1), "lamp", {"kind": "kette", "color": "bunt"}, {"seil": 1, "naegel": 1, "farbe": 1}, use="lamp", light=[1.0, 0.75, 0.7, 4, 0.6], light_at=[0, 0, 0.3], tags=["licht", "fest"])
for kind, name, text, cost, size, light in (("kamin", "Cheminée", "Das Herz der Stube.", {"stein": 12, "holz": 2}, (1.9, 3.0, 1.0), 1.4), ("kachelofen", "Kachelofen", "Hält die Wärme bis zum Morgen.", {"stein": 10, "farbe": 1}, (1.25, 1.9, 0.9), 0.7), ("schwedenofen", "Schwedenofen", "Klein und schnell warm.", {"stein": 3, "naegel": 4}, (0.65, 3.0, 0.65), 0.9)):
    add(kind, name, text, "free", size, "hearth", {"kind": kind}, cost, use="lamp", light=[1.0, 0.6, 0.3, 6, light], light_at=[0, 0.6, 0.7], tags=["feuer"])
add("heizkoerper", "Heizkörper", "Darauf trocknen Handschuhe.", "free", (1.2, 0.75, 0.15), "hearth", {"kind": "heizung"}, {"naegel": 4}, tags=["waerme"])

category("schmuck", "Schmuck")
MOTIFS = {"berge": "Berge", "see": "Birkensee", "wald": "Wald", "zelt": "Zelt bei Nacht", "sonne": "Sonnenaufgang", "gruppe": "Gruppenfoto", "karte": "Alte Karte", "blume": "Bergblume", "fuchs": "Fuchs", "eule": "Eule"}
for motif, name in MOTIFS.items():
    add(f"bild_{motif}", f"Bild «{name}»", "Im Holzrahmen.", "wall", (0.78, 0.58, 0.05), "picture", {"motif": motif}, {"holz": 1, "farbe": 1}, tags=["bild"])
    add(f"poster_{motif}", f"Grosses Wandbild «{name}»", "Füllt eine ganze Wand.", "wall", (1.5, 1.1, 0.05), "picture", {"motif": motif, "w": 1.4, "h": 1.0, "wood": "hell"}, {"stoff": 1, "farbe": 2}, tags=["bild"])
for name, colors, kind, label in (("rot", ["rot", "beige"], "streifen", "Streifenteppich (rot)"), ("blau", ["blau", "weiss", "tuerkis"], "streifen", "Streifenteppich (blau)"), ("gruen", ["gruen", "gelb"], "streifen", "Streifenteppich (grün)"), ("rand_rot", ["rot", "beige", "braun"], "rand", "Stubenteppich (rot)"),
                                  ("rand_blau", ["blau", "beige", "blau"], "rand", "Stubenteppich (blau)"), ("rand_gruen", ["gruen", "beige", "orange"], "rand", "Stubenteppich (grün)"), ("karo", ["gelb", "weiss"], "karo", "Karoteppich"), ("karo_violett", ["violett", "rosa"], "karo", "Karoteppich (violett)")):
    add(f"teppich_{name}", label, "Warm an den Füssen.", "free", (2.0, 0.02, 1.4), "rug", {"w": 2.0, "d": 1.4, "colors": colors, "kind": kind}, {"stoff": 2}, solid=False, tags=["teppich"])
for name, colors, label in (("bunt", ["rot", "orange", "gelb", "gruen", "blau"], "Runder Teppich (bunt)"), ("natur", ["braun", "beige", "weiss"], "Runder Teppich (natur)"), ("wald", ["gruen", "beige", "gruen"], "Runder Teppich (Wald)")):
    add(f"teppich_rund_{name}", label, "Für den Kreis.", "free", (2.0, 0.03, 2.0), "rug", {"w": 2.0, "colors": colors, "kind": "rund"}, {"stoff": 2}, solid=False, tags=["teppich"])
add("fell", "Kunstfell", "Flauschig und ganz ohne Schaf.", "free", (1.3, 0.04, 1.5), "rug", {"colors": ["weiss"], "kind": "fell"}, {"stoff": 2}, solid=False, tags=["teppich", "gemuetlich"])
part("fussmatte", "Fussmatte", "Schuhe abputzen!", "free", (0.8, 0.02, 0.5), {"fasern": 2}, [["b", "stroh", 0.8, 0.5, 0.018, 0, 0, 0], ["b", "stoff_braun", 0.7, 0.03, 0.002, 0, 0.18, 0.018], ["b", "stoff_braun", 0.7, 0.03, 0.002, 0, -0.18, 0.018]], solid=False, tags=["garderobe"])
for color in ("rot", "blau", "gruen", "gelb", "weiss"):
    add(f"vorhang_{color}", f"Vorhang ({CLOTH[color]})", "Rahmt das Fenster ein.", "wall", (1.7, 1.6, 0.12), "drape", {"w": 1.5, "h": 1.6, "color": color}, {"stoff": 2, "holz": 1}, tags=["vorhang"])
for color, second in (("rot", "weiss"), ("blau", "gelb"), ("gruen", "weiss"), ("violett", "gelb")):
    add(f"banner_{color}", f"Banner ({CLOTH[color]})", "Zeigt, wer hier zuhause ist.", "wall", (0.9, 1.6, 0.06), "drape", {"w": 0.8, "h": 1.5, "color": color, "second": second, "kind": "banner"}, {"stoff": 2}, tags=["fahne"])
for color, second in (("rot", "gelb"), ("blau", "weiss"), ("gruen", "orange")):
    add(f"fahne_{color}", f"Wandfahne ({CLOTH[color]}/{CLOTH[second]})", "In den Farben einer Krawatte.", "wall", (1.3, 0.85, 0.06), "drape", {"w": 1.2, "h": 0.8, "color": color, "second": second, "kind": "fahne"}, {"stoff": 2}, tags=["fahne"])
add("wimpelkette", "Wimpelkette", "Zwölf Wimpel, jeder von Hand genäht.", "wall", (1.9, 0.4, 0.06), "drape", {"w": 1.9, "color": "rot", "second": "gruen", "kind": "wimpel"}, {"stoff": 1, "seil": 1}, tags=["fest", "fahne"])
add("quilt", "Lagerdecke an der Wand", "Ein Flicken aus jedem Lager.", "wall", (1.5, 1.5, 0.06), "drape", {"w": 1.4, "h": 1.4, "color": "rot", "second": "beige", "kind": "quilt"}, {"stoff": 4}, tags=["bild"])
PLANTS = [("farn", "Zimmerfarn", ["round_b"], 0.7, "ziegel", 0.15, "topf"), ("gummibaum", "Gummibaum", ["beech"], 1.4, "stoff_weiss", 0.2, "topf"), ("ahorn", "Ahorn im Topf", ["maple"], 1.5, "ziegel_dunkel", 0.22, "topf"), ("kraeuter", "Kräutertopf", ["herbs_full"], 0.32, "ziegel", 0.08, "topf"),
          ("alpenrose", "Alpenrose im Topf", ["alpine_a", "alpine_b"], 0.42, "stoff_blau", 0.1, "topf"), ("gras", "Ziergras", ["reeds_a"], 0.9, "stein_dunkel", 0.15, "topf"), ("wiesenblumen", "Vase mit Wiesenblumen", ["meadow_a", "meadow_b"], 0.36, "wasser_flach", 0.08, "vase"), ("trockenblumen", "Vase mit Trockenblumen", ["dry_a", "dry_b"], 0.5, "stoff_braun", 0.09, "vase")]
for key, name, cells, size, pot, r, kind in PLANTS:
    add(f"pflanze_{key}", name, "Einmal pro Woche giessen.", "free", (r * 2.4, size + r, r * 2.4), "plant", {"cells": cells, "size": size, "pot": pot, "r": r, "kind": kind}, {"fasern": 1, "stein": 1}, solid=size > 0.6, tags=["pflanze"])
for key, name, cells in (("efeu", "Hängepflanze", ["hazel_a", "hazel_b"]), ("farn", "Hängefarn", ["round_a", "round_b"])):
    add(f"ampel_{key}", name, "Hängt an drei Schnüren.", "ceiling", (0.6, 1.0, 0.6), "plant", {"cells": cells, "size": 0.55, "r": 0.14, "kind": "ampel"}, {"fasern": 1, "seil": 1}, tags=["pflanze"])
add("blumenkiste", "Blumenkiste", "Geranien fürs Fensterbrett.", "free", (0.95, 0.5, 0.3), "plant", {"kind": "kasten"}, {"bretter": 1, "fasern": 1}, solid=False, tags=["pflanze"])
part("wanduhr", "Wanduhr", "Zeigt immer Zvierizeit.", "wall", (0.4, 0.4, 0.06), {"holz": 1, "naegel": 1}, [["l", "holz_dunkel", 0.19, [[0, 0.005, 0], [0, 0.035, 0]]], ["l", "papier", 0.165, [[0, 0.03, 0], [0, 0.04, 0]]], ["b", "stoff_schwarz", 0.014, 0.006, 0.12, 0, 0.042, 0], ["b", "stoff_schwarz", 0.09, 0.006, 0.014, -0.04, 0.042, -0.007], ["k", "messing", 0.025, 0.02, 0.025, 0, 0.045, 0]])
part("kuckucksuhr", "Kuckucksuhr", "Er kommt, wenn niemand hinschaut.", "wall", (0.4, 0.75, 0.25), {"holz": 2, "naegel": 1}, [["b", "holz_dunkel", 0.28, 0.18, 0.3, 0, 0.09, -0.05], ["b", "holz_mittel", 0.38, 0.22, 0.04, 0, 0.1, 0.25], ["b", "holz_mittel", 0.26, 0.22, 0.05, 0, 0.1, 0.29], ["l", "papier", 0.08, [[0, 0.18, 0.05], [0, 0.19, 0.05]]], ["b", "stoff_schwarz", 0.06, 0.02, 0.06, 0, 0.18, 0.16], ["l", "messing", 0.005, [[-0.06, 0.1, -0.05], [-0.06, 0.1, -0.35]]], ["l", "messing", 0.005, [[0.06, 0.1, -0.05], [0.06, 0.1, -0.28]]], ["k", "nadeln", 0.05, 0.05, 0.1, -0.06, 0.1, -0.38], ["k", "nadeln", 0.05, 0.05, 0.1, 0.06, 0.1, -0.31]], use="info", info="Kuckuck! Kuckuck!")
add("pokalregal", "Pokalregal", "Seifenkistenrennen, dritter Platz.", "wall", (1.1, 0.8, 0.25), "shelf", {"w": 1.1, "h": 0.42, "d": 0.24, "rows": 2, "wall": True, "wood": "braun", "fill": ["pokale"]}, {"bretter": 1, "naegel": 3}, use="guild:chronik", tags=["chronik"])
part("steinmann", "Kleiner Steinmann", "Vom letzten Gipfel mitgebracht.", "free", (0.25, 0.4, 0.25), {"stein": 1}, [["k", c, w, w * 0.9, 0.09, 0, 0, z] for c, w, z in (("stein", 0.24, 0.04), ("stein_hell", 0.19, 0.12), ("stein", 0.15, 0.195), ("stein_dunkel", 0.11, 0.265), ("stein_hell", 0.07, 0.325))], solid=False)
part("sparschwein", "Sparschwein", "Für den Lagerfonds.", "free", (0.25, 0.2, 0.15), {"stein": 1, "farbe": 1}, [["k", "stoff:rosa", 0.21, 0.14, 0.14, 0, 0, 0.11], ["l", "haut_1", 0.03, [[0.09, 0, 0.11], [0.125, 0, 0.11]]], ["b", "stoff_schwarz", 0.05, 0.01, 0.003, 0, 0, 0.179]] + [["z", "haut_1", 0.018, 0.05, x, y, 0] for x in (-0.06, 0.06) for y in (-0.035, 0.035)], solid=False)

category("lager", "Garderobe, Keller und Estrich")
for wood in ("warm", "braun", "weiss"):
    add(f"garderobe_{wood}", f"Garderobe {in_(WOOD, wood)}", "Jacken, Hut und Krawatten.", "wall", (1.4, 0.8, 0.2), "hooks", {"w": 1.4, "wood": wood, "things": ["jacke:rot", "jacke:gruen", "hut:braun", "krawatte:gelb", "jacke:blau"]}, wood_cost(wood, holz=1, naegel=2), tags=["garderobe", "kleider"])
    add(f"hakenleiste_{wood}", f"Hakenleiste {in_(WOOD, wood)}", "Noch frei für eure Sachen.", "wall", (1.0, 0.2, 0.12), "hooks", {"wood": wood}, wood_cost(wood, holz=1, naegel=1), tags=["garderobe"])
add("krawattenleiste", "Krawattenleiste", "Pfadikrawatten aus allen Ecken des Landes.", "wall", (1.2, 0.5, 0.15), "hooks", {"w": 1.2, "things": ["krawatte:rot", "krawatte:blau", "krawatte:gelb", "krawatte:gruen", "krawatte:violett"]}, {"holz": 1, "stoff": 2}, use="look", tags=["garderobe", "chronik"])
add("werkzeugleiste", "Werkzeugleiste", "Säge, Seil und ein Lappen.", "wall", (1.2, 0.6, 0.15), "hooks", {"w": 1.2, "things": ["saege", "seil", "tuch:rot", "saege"]}, {"holz": 1, "naegel": 2}, tags=["werkstatt"])
add("seilleiste", "Seilleiste", "Jedes Seil sauber aufgenommen.", "wall", (1.2, 0.6, 0.15), "hooks", {"w": 1.2, "things": ["seil", "seil", "seil", "seil"]}, {"holz": 1, "seil": 3}, use="knots", tags=["knoten", "werkstatt"])
for wood in ("warm", "grau"):
    add(f"lagerregal_{wood}", f"Lagerregal {in_(WOOD, wood)}", "Zelte, Kisten und Blachen.", "free", (1.6, 2.0, 0.5), "shelf", {"w": 1.6, "h": 2.0, "d": 0.5, "rows": 4, "wood": wood, "back": False, "fill": ["kisten", "lager", "stoffe"]}, {"bretter": 4, "naegel": 2}, tags=["stauraum", "lagerraum"])
add("korbregal", "Korbregal", "Alles hat seinen Korb.", "free", (1.2, 1.5, 0.4), "shelf", {"h": 1.5, "d": 0.4, "rows": 4, "wood": "hell", "fill": ["koerbe"]}, {"bretter": 3, "fasern": 3}, tags=["stauraum"])
add("steinsammlung", "Steinsammlung", "Kristalle, Ammoniten und ein ganz normaler Kiesel.", "free", (1.0, 1.4, 0.3), "shelf", {"w": 1.0, "h": 1.4, "d": 0.3, "rows": 4, "wood": "dunkel", "fill": ["steine"]}, {"bretter": 2, "stein": 2}, use="info", info="Der blaue Stein stammt vom Grauhorn.", tags=["wissen", "stauraum"])
add("stoffregal", "Stoffregal", "Für Kostüme und Wimpel.", "free", (1.2, 1.5, 0.4), "shelf", {"h": 1.5, "d": 0.4, "rows": 4, "fill": ["stoffe", "wolle"]}, {"bretter": 2, "stoff": 3}, tags=["stauraum", "verkleiden"])
add("weinregal", "Mostregal", "Süssmost vom Herbst.", "free", (1.2, 1.5, 0.34), "shelf", {"h": 1.5, "rows": 4, "wood": "braun", "fill": ["flaschen"]}, {"bretter": 3}, tags=["vorrat", "lagerraum"])
part("fass", "Holzfass", "Darin gärt das Sauerkraut.", "free", (0.75, 0.95, 0.75), {"holz": 3, "naegel": 1}, [["d", "holz_mittel", [[0.28, 0], [0.36, 0.45], [0.28, 0.92]], 0, 0, 0], ["o", "eisen", 0.32, 0.016, 0, 0, 0.18, "z"], ["o", "eisen", 0.33, 0.016, 0, 0, 0.72, "z"]], tags=["vorrat", "lagerraum"])
part("kartoffelkiste", "Kartoffelkiste", "Reicht für dreissig Raclettes.", "free", (0.9, 0.55, 0.6), {"holz": 2}, [["b", "grau", 0.9, 0.03, 0.12, 0, y, 0.03 + k * 0.15] for y in (-0.28, 0.28) for k in range(3)] + [["b", "grau", 0.03, 0.55, 0.12, x, 0, 0.03 + k * 0.15] for x in (-0.43, 0.43) for k in range(3)] + [["k", "holz_hell", 0.14, 0.11, 0.1, -0.32 + (i % 5) * 0.16, -0.16 + (i // 5) * 0.16, 0.40 + 0.03 * (i % 2)] for i in range(15)] + [["b", "holz_dunkel", 0.84, 0.52, 0.34, 0, 0, 0.02]], tags=["vorrat", "lagerraum"])
part("kistenstapel", "Kistenstapel", "Aufschrift: «Lager 1987, nicht öffnen».", "free", (1.1, 1.2, 0.7), {"holz": 4}, [["b", "warm", 0.6, 0.55, 0.45, -0.25, 0, 0], ["b", "honig", 0.5, 0.5, 0.4, 0.32, 0.03, 0, 8], ["b", "braun", 0.55, 0.5, 0.4, -0.15, 0, 0.45, -6], ["b", "warm", 0.35, 0.35, 0.28, -0.1, 0, 0.85, 14]], use="info", info="Zuoberst liegt ein altes Lagerfoto. Alle lachen.", tags=["lagerraum", "estrich"])
part("schatztruhe", "Schatztruhe", "Knarrt wie im Piratenfilm.", "free", (1.0, 0.75, 0.6), {"bretter": 3, "naegel": 2}, [["b", "braun", 0.95, 0.55, 0.4, 0, 0, 0], ["l", "holz_dunkel", 0.27, [[-0.475, 0, 0.42], [0.475, 0, 0.42]]], ["o", "messing", 0.275, 0.02, -0.3, 0, 0.42, "x"], ["o", "messing", 0.275, 0.02, 0.3, 0, 0.42, "x"], ["b", "messing", 0.13, 0.03, 0.15, 0, 0.275, 0.32]], use="info", info="Leer – bis auf einen Zettel: «Der Schatz seid ihr.»", tags=["estrich", "stauraum"])
part("reisekoffer", "Alte Reisekoffer", "Mit Aufklebern aus aller Welt.", "free", (0.8, 0.75, 0.45), {"bretter": 1, "stoff": 2}, [["b", "stoff_braun", 0.75, 0.42, 0.24, 0, 0, 0], ["b", "stoff_rot", 0.65, 0.38, 0.2, 0.02, 0, 0.24, 5], ["b", "nadeln", 0.5, 0.32, 0.17, -0.03, 0, 0.44, -8], ["b", "stoff_gelb", 0.12, 0.005, 0.1, -0.2, 0.212, 0.08], ["b", "wasser_flach", 0.1, 0.005, 0.1, 0.15, 0.212, 0.06], ["l", "stoff_schwarz", 0.012, [[-0.08, 0.21, 0.15], [-0.05, 0.24, 0.15], [0.05, 0.24, 0.15], [0.08, 0.21, 0.15]]]], tags=["estrich"])
part("spinnrad", "Altes Spinnrad", "Von der Urgrossmutter der Heimchefin.", "free", (0.6, 1.0, 1.0), {"holz": 4, "naegel": 1}, [["o", "holz_dunkel", 0.34, 0.025, 0, -0.2, 0.6, "x"]] + [["l", "holz_dunkel", 0.01, [[0, -0.2 - 0.33 * c, 0.6 - 0.33 * s], [0, -0.2 + 0.33 * c, 0.6 + 0.33 * s]]] for c, s in ((1, 0), (0, 1), (0.7, 0.7), (0.7, -0.7))] + [["l", "holz_mittel", 0.025, [[x, -0.2, 0.65], [x, -0.35, 0]]] for x in (-0.12, 0.12)] + [["l", "holz_mittel", 0.03, [[0, -0.3, 0.32], [0, 0.4, 0.45]]], ["l", "holz_mittel", 0.025, [[0, 0.38, 0], [0, 0.38, 0.85]]], ["k", "stoff_weiss", 0.16, 0.16, 0.26, 0, 0.38, 0.9]], tags=["estrich"])
part("spinnennetz", "Spinnennetz", "Sie war zuerst da.", "wall", (0.7, 0.7, 0.05), {"fasern": 1}, [["l", "stoff_weiss", 0.004, [[0.35, 0.02, 0.35], [0.35 - 0.68 * c, 0.02, 0.35 - 0.68 * s]]] for c, s in ((1, 0.03), (0.92, 0.38), (0.71, 0.71), (0.38, 0.92), (0.03, 1))] + [["l", "stoff_weiss", 0.003, [[0.35 - r, 0.02, 0.35], [0.35 - r * 0.85, 0.02, 0.35 - r * 0.35], [0.35 - r * 0.66, 0.02, 0.35 - r * 0.66], [0.35 - r * 0.35, 0.02, 0.35 - r * 0.85], [0.35, 0.02, 0.35 - r]]] for r in (0.2, 0.35, 0.5, 0.62)] + [["k", "stoff_schwarz", 0.04, 0.03, 0.04, 0.08, 0.03, 0.05]], tags=["estrich"])
part("teleskop", "Teleskop", "Heute sieht man die Ringe des Saturns.", "free", (0.8, 1.6, 0.9), {"holz": 2, "stein": 1, "naegel": 2}, [["l", "holz_mittel", 0.02, [[c * 0.4, s * 0.4, 0], [0, 0, 1.1]]] for c, s in ((0, 1), (0.87, -0.5), (-0.87, -0.5))] + [["l", "messing", 0.06, [[0, -0.35, 0.98], [0, 0.45, 1.42]]], ["l", "stoff_schwarz", 0.07, [[0, 0.4, 1.39], [0, 0.5, 1.45]]], ["l", "stoff_schwarz", 0.03, [[0, -0.45, 0.93], [0, -0.34, 0.99]]]], use="info", info="Der Himmel ist klar. Du findest den Grossen Bären.", tags=["wissen", "estrich"])
part("werkbank", "Werkbank", "Sägen, hobeln, leimen.", "free", (1.7, 0.95, 0.7), {"bretter": 4, "holz": 2, "naegel": 2}, [["b", "warm", 1.7, 0.7, 0.09, 0, 0, 0.78]] + [["b", "braun", 0.12, 0.12, 0.78, x, y, 0] for x in (-0.72, 0.72) for y in (-0.25, 0.25)] + [["b", "braun", 1.5, 0.55, 0.04, 0, 0, 0.2], ["b", "braun", 0.3, 0.1, 0.16, -0.55, 0.39, 0.68], ["l", "eisen", 0.02, [[-0.55, 0.44, 0.76], [-0.55, 0.56, 0.76]]], ["l", "holz_hell", 0.01, [[-0.65, 0.54, 0.76], [-0.45, 0.54, 0.76]]], ["b", "eisen", 0.12, 0.04, 0.04, 0.3, 0.1, 0.87], ["b", "holz_hell", 0.03, 0.26, 0.03, 0.3, 0, 0.87], ["b", "honig", 0.5, 0.3, 0.2, 0.35, -0.05, 0.24]], use="craft:werkbank", tags=["werkstatt"])
part("knotentisch", "Knotentisch", "Seile und Pfosten zum Üben.", "free", (1.2, 1.1, 0.7), {"bretter": 2, "seil": 3}, [["b", "warm", 1.2, 0.7, 0.05, 0, 0, 0.7]] + [["b", "warm", 0.08, 0.08, 0.7, x, y, 0] for x in (-0.5, 0.5) for y in (-0.26, 0.26)] + [["z", "holz_mittel", 0.03, 0.35, x, -0.2, 0.75] for x in (-0.35, 0.35)] + [["l", "seil", 0.015, [[-0.35, -0.2, 0.95], [-0.1, -0.16, 0.86], [0.1, -0.24, 0.88], [0.35, -0.2, 0.95]]], ["o", "seil", 0.12, 0.016, 0, 0.15, 0.77, "z"], ["o", "seil", 0.1, 0.016, 0.02, 0.15, 0.795, "z"]], use="knots", tags=["knoten"])
part("erste_hilfe", "Erste-Hilfe-Kasten", "Pflaster, Verband, Zeckenzange.", "wall", (0.45, 0.45, 0.18), {"bretter": 1, "stoff": 1}, [["b", "stoff_weiss", 0.42, 0.15, 0.4, 0, 0.075, -0.2], ["b", "stoff_gruen", 0.07, 0.01, 0.24, 0, 0.155, -0.12], ["b", "stoff_gruen", 0.24, 0.01, 0.07, 0, 0.155, -0.035]], use="info", info="Alles da: Pflaster, Verband, Dreiecktuch, Zeckenzange. Notruf: 144.", tags=["sicherheit"])
part("feuerloescher", "Feuerlöscher", "Hoffentlich nie gebraucht.", "wall", (0.25, 0.6, 0.25), {"stein": 1, "naegel": 2}, [["d", "stoff_rot", [[0.08, 0], [0.085, 0.38], [0.03, 0.46]], 0, 0.11, -0.28], ["b", "stoff_schwarz", 0.1, 0.05, 0.05, 0, 0.12, 0.17], ["l", "stoff_schwarz", 0.012, [[0.04, 0.12, 0.18], [0.11, 0.13, 0.08], [0.1, 0.14, -0.12]]], ["b", "papier", 0.09, 0.01, 0.12, 0, 0.19, -0.1]], use="info", info="Sicherung ziehen, auf den Brandherd richten, drücken. Und zuerst: Alle hinaus, 118 anrufen.", tags=["sicherheit"])
part("leiterwagen", "Leiterwagen", "Zieht Zelte, Harassen und müde Wölfli.", "free", (0.75, 0.7, 1.3), {"holz": 5, "naegel": 2}, [["b", "warm", 0.55, 1.1, 0.04, 0, 0, 0.3]] + [["b", "warm", 0.04, 1.1, 0.07, x, 0, z] for x in (-0.3, 0.3) for z in (0.4, 0.55)] + [["o", "holz_dunkel", 0.2, 0.025, x, y, 0.22, "x"] for x in (-0.36, 0.36) for y in (-0.38, 0.38)] + [["l", "holz_dunkel", 0.02, [[x, y, 0.03], [x, y, 0.41]]] for x in (-0.36, 0.36) for y in (-0.38, 0.38)] + [["l", "holz_mittel", 0.02, [[0, 0.55, 0.3], [0, 0.95, 0.65]]]], tags=["lagerraum"])
part("zeltsaecke", "Zeltsäcke", "Vier Gruppenzelte, trocken verpackt.", "free", (1.1, 0.55, 0.9), {"stoff": 3, "seil": 1}, [["l", "zeltplane", 0.16, [[x, -0.42, 0.16], [x, 0.42, 0.16]]] for x in (-0.34, 0, 0.34)] + [["l", "nadeln", 0.15, [[-0.17, -0.4, 0.42], [-0.17, 0.4, 0.42]]]], tags=["lagerraum"])
part("rucksack", "Gepackter Rucksack", "Bereit für die Zweitageswanderung.", "free", (0.45, 0.75, 0.4), {"stoff": 2, "seil": 1}, [["k", "rucksack", 0.42, 0.32, 0.62, 0, 0, 0.31], ["b", "stoff_rot", 0.3, 0.12, 0.2, 0, 0.14, 0.1], ["l", "stoff_blau", 0.08, [[-0.22, 0, 0.68], [0.22, 0, 0.68]]], ["l", "stoff_schwarz", 0.015, [[-0.1, -0.13, 0.55], [-0.12, -0.2, 0.35], [-0.1, -0.13, 0.12]]], ["l", "stoff_schwarz", 0.015, [[0.1, -0.13, 0.55], [0.12, -0.2, 0.35], [0.1, -0.13, 0.12]]]], tags=["lagerraum"])
part("besen", "Besen und Schaufel", "Das beliebteste Ämtli.", "free", (0.5, 1.4, 0.3), {"holz": 1, "fasern": 1}, [["l", "holz_mittel", 0.014, [[-0.1, 0, 0.1], [-0.1, -0.1, 1.4]]], ["b", "stroh", 0.3, 0.07, 0.12, -0.1, 0, 0], ["b", "stoff_blau", 0.24, 0.2, 0.02, 0.15, 0.05, 0.005], ["b", "stoff_blau", 0.24, 0.02, 0.07, 0.15, -0.05, 0.01]], solid=False, tags=["putzen"])
part("sauna", "Fassliege", "Aus einem halben Fass, erstaunlich bequem.", "free", (0.8, 0.6, 1.7), {"holz": 4}, [["l", "holz_mittel", 0.04, [[-0.38 + i * 0.095, -0.8, 0.45 + 0.25 * (abs(i - 4) / 4) ** 2], [-0.38 + i * 0.095, 0.8, 0.32 + 0.25 * (abs(i - 4) / 4) ** 2]]] for i in range(9)] + [["b", "braun", 0.7, 0.08, 0.36, 0, y, 0] for y in (-0.6, 0.6)], use="sleep", tags=["gemuetlich"])
part("chronikbuch", "Chronik der Abteilung", "Blättert in euren Erinnerungen.", "free", (0.45, 0.12, 0.35), {"stoff": 2, "farbe": 1}, [["b", "stoff_braun", 0.44, 0.32, 0.02, 0, 0, 0], ["b", "papier", 0.2, 0.3, 0.03, -0.105, 0, 0.02], ["b", "papier", 0.2, 0.3, 0.03, 0.105, 0, 0.02], ["b", "stoff_blau", 0.12, 0.09, 0.002, -0.105, 0.06, 0.05], ["b", "stoff_gruen", 0.12, 0.09, 0.002, 0.105, -0.05, 0.05], ["b", "stoff_rot", 0.02, 0.36, 0.004, 0.01, 0, 0.05]], use="guild:chronik", solid=False, tags=["chronik"])

total = 0
seen: set = set()
TARGET.mkdir(parents=True, exist_ok=True)
for key, content in files.items():
    for element in content["elements"]:
        if element["id"] in seen:
            raise SystemExit("Doppelte id: " + element["id"])
        seen.add(element["id"])
    rows = ",\n".join("    " + json.dumps(e, ensure_ascii=False) for e in content["elements"])
    text = '{\n  "category": %s,\n  "order": %d,\n  "elements": [\n%s\n  ]\n}\n' % (json.dumps(content["category"], ensure_ascii=False), content["order"], rows)
    with open(TARGET / f"{key}.json", "w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)
    print(f"{key:12s} {len(content['elements']):4d}")
    total += len(content["elements"])
print(f"{total} Elemente")
