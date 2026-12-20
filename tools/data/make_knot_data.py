# Einmaliger Startpunkt für die 8 Knoten der Knotenkunde (Block C). Danach im Godot-Editor pflegen –
# dieses Skript NICHT erneut laufen lassen, es würde Änderungen überschreiben.
# Jeder Schritt: (x, y, Kurztext am Punkt, Anleitung). Die Punkte werden auf dem Brett gemischt
# angezeigt – die richtige Reihenfolge ist die Liste hier.
import os
import random

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
PROPS = {"none": 0, "pole": 1, "ring": 2, "two_ropes": 3, "two_poles": 4}

KNOTS = [
    ("samariterknoten", "Samariterknoten", "Zwei gleich dicke Seile verbinden, Dreieckstuch knüpfen.", "two_ropes",
     (0.08, 0.55), 20, ["handwerk", "erste_hilfe"], [
         (0.42, 0.42, "über", "Leg das linke Ende über das rechte."),
         (0.50, 0.66, "unten durch", "Führ es unten herum durch."),
         (0.60, 0.30, "nach oben", "Zieh es nach oben heraus."),
         (0.66, 0.52, "rechts über links", "Jetzt umgekehrt: wieder über das andere Ende."),
         (0.56, 0.78, "durch die Schlaufe", "Durch die Schlaufe stecken."),
         (0.88, 0.48, "festziehen", "Beide Enden gleichmässig festziehen."),
     ]),
    ("achterknoten", "Achterknoten", "Stopper am Seilende, damit nichts durchrutscht.", "none",
     (0.10, 0.70), 20, ["handwerk"], [
         (0.40, 0.70, "Schlaufe legen", "Leg eine Schlaufe."),
         (0.55, 0.35, "über das Seil", "Führ das Ende über das stehende Seil."),
         (0.70, 0.55, "hinten herum", "Hinten herum zurück."),
         (0.45, 0.50, "durch die Schlaufe", "Von vorne durch die erste Schlaufe – eine Acht entsteht."),
         (0.85, 0.30, "festziehen", "Festziehen."),
     ]),
    ("mastwurf", "Mastwurf", "Seil an einem Pfahl oder Baum befestigen, Bünde beginnen.", "pole",
     (0.10, 0.30), 25, ["handwerk", "baukunst"], [
         (0.45, 0.35, "um den Pfahl", "Leg das Seil um den Pfahl."),
         (0.62, 0.48, "überkreuzen", "Vorne über das eigene Seil kreuzen."),
         (0.45, 0.62, "zweite Runde", "Ein zweites Mal um den Pfahl."),
         (0.62, 0.70, "unter der Kreuzung", "Unter der Kreuzung hindurchstecken."),
         (0.88, 0.62, "festziehen", "Festziehen – das Seil hält jetzt am Pfahl."),
     ]),
    ("spierenstich", "Spierenstich", "Zwei Seile verbinden, auch rutschige.", "two_ropes",
     (0.08, 0.45), 25, ["handwerk"], [
         (0.50, 0.38, "neben das andere Seil", "Leg dein Ende neben das andere Seil."),
         (0.62, 0.62, "um das andere Seil", "Führ es einmal um das andere Seil."),
         (0.40, 0.58, "durch die eigene Schlaufe", "Durch die eigene Schlaufe – ein Überhandknoten."),
         (0.30, 0.30, "zweites Ende", "Jetzt das zweite Ende genauso um dein Seil."),
         (0.88, 0.50, "zusammenschieben", "Beide Knoten zusammenschieben."),
     ]),
    ("weberknoten", "Weberknoten", "Ungleich dicke Seile oder Schnüre verbinden.", "two_ropes",
     (0.08, 0.60), 25, ["handwerk"], [
         (0.55, 0.40, "Bucht im dicken Seil", "Leg eine Bucht ins dicke Seil."),
         (0.45, 0.62, "von unten durch", "Das dünne Ende von unten durch die Bucht."),
         (0.70, 0.55, "um die Bucht", "Einmal um die ganze Bucht herum."),
         (0.60, 0.30, "unter sich selbst", "Unter sich selbst durchstecken."),
         (0.90, 0.45, "festziehen", "Festziehen."),
     ]),
    ("zimmermannsstich", "Zimmermannsstich", "Baumstämme ziehen, Bünde lösen sich leicht wieder.", "pole",
     (0.10, 0.65), 30, ["handwerk", "baukunst"], [
         (0.45, 0.40, "um den Stamm", "Führ das Seil um den Stamm."),
         (0.62, 0.55, "um das eigene Seil", "Einmal um das stehende Seil."),
         (0.48, 0.66, "eindrehen", "Das Ende dreimal um sich selbst eindrehen."),
         (0.40, 0.52, "eindrehen", "Weiter eindrehen …"),
         (0.88, 0.48, "anziehen", "Anziehen – je fester man zieht, desto besser hält er."),
     ]),
    ("palstek", "Palstek", "Feste Schlaufe, die sich nicht zuzieht – Rettungsschlinge.", "none",
     (0.10, 0.75), 35, ["handwerk", "erste_hilfe"], [
         (0.45, 0.55, "kleines Auge", "Leg ein kleines Auge ins Seil (der See)."),
         (0.40, 0.30, "von unten durchs Auge", "Der Frosch kommt von unten aus dem See."),
         (0.62, 0.22, "um den Baum", "Er hüpft hinten um den Baum."),
         (0.55, 0.45, "zurück ins Auge", "Und springt zurück in den See."),
         (0.85, 0.55, "festziehen", "Festziehen – die Schlaufe bleibt gleich gross."),
     ]),
    ("kreuzbund", "Kreuzbund", "Zwei Stangen über Kreuz verbinden – für Lagerbauten.", "two_poles",
     (0.15, 0.15), 40, ["handwerk", "baukunst"], [
         (0.40, 0.40, "Mastwurf", "Beginn mit einem Mastwurf an der senkrechten Stange."),
         (0.62, 0.35, "über die Querstange", "Über die Querstange."),
         (0.62, 0.65, "hinter der Senkrechten", "Hinter der senkrechten Stange durch."),
         (0.38, 0.65, "unter die Querstange", "Unter die Querstange (dreimal wiederholen)."),
         (0.50, 0.82, "würgen", "Zwei Würgeschläge zwischen den Stangen."),
         (0.85, 0.85, "Mastwurf zum Schluss", "Mit einem Mastwurf abschliessen."),
     ]),
]


def val(text):
    return '"%s"' % text.replace("\\", "\\\\").replace('"', '\\"')


random.seed(20)
for index, (knot_id, name, use, prop, start, xp, skills, steps) in enumerate(KNOTS):
    # Die Punkte auf dem Brett mischen: Die Reihenfolge ergibt sich nicht aus der Lage in der Liste.
    shuffled = list(range(len(steps)))
    random.shuffle(shuffled)
    points = [None] * len(steps)
    labels = [None] * len(steps)
    order = [0] * len(steps)
    for step_number, board_index in enumerate(shuffled):
        x, y, label, _text = steps[step_number]
        points[board_index] = "%s, %s" % (x, y)
        labels[board_index] = val(label)
        order[step_number] = board_index
    path = os.path.join(ROOT, "data", "knots", "%s.tres" % knot_id)
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        handle.write('''[gd_resource type="Resource" script_class="KnotData" format=3]

[ext_resource type="Script" path="res://scripts/data_types/knot_data.gd" id="1_knot"]

[resource]
script = ExtResource("1_knot")
id = %s
display_name = %s
order_index = %d
use_text = %s
prop = %d
rope_start = Vector2(%s, %s)
points = PackedVector2Array(%s)
point_labels = Array[String]([%s])
order = PackedInt32Array(%s)
step_texts = Array[String]([%s])
reward_xp = %d
reward_skills = Array[String]([%s])
''' % (val(knot_id), val(name), index + 1, val(use), PROPS[prop], start[0], start[1], ", ".join(points),
           ", ".join(labels), ", ".join(str(o) for o in order), ", ".join(val(s[3]) for s in steps), xp,
           ", ".join(val(s) for s in skills)))
print("8 Knoten geschrieben")


# Nebenaufgabe «Knotenkunde» bei der Eule (nach der Taufe): die ersten drei Knoten an der Knotentafel.
if __name__ == "__main__":
    import sys
    sys.path.insert(0, os.path.dirname(__file__))
    os.chdir(ROOT)
    from make_alltag_data import quest  # noqa: E402
    quest("data/quests/side/side_knotenkunde.tres", "side_knotenkunde", "Knotenkunde",
          "Die Eule zeigt dir die wichtigsten Pfadi-Knoten.", "side", "npc_eule",
          "Ein Pfadi ohne Knoten ist wie ein Zelt ohne Heringe! An der Knotentafel beim Heim kannst du üben. "
          "Fang mit dem Samariterknoten an.",
          "Samariterknoten, Achterknoten, Mastwurf – damit kannst du schon fast alles bauen. Hier, ein Seil zum Üben.",
          [("minigame", "Knüpfe an der Knotentafel einen Samariterknoten", {"minigame_id": "knot:samariterknoten"}),
           ("minigame", "Knüpfe einen Achterknoten", {"minigame_id": "knot:achterknoten"}),
           ("minigame", "Knüpfe einen Mastwurf", {"minigame_id": "knot:mastwurf"}),
           ("talk", "Zeig der Eule deine Knoten", {"npc_id": "npc_eule"})],
          60, ["handwerk"], 10, False, required=["main_1_4"], reward_items=[("seil", 2)])
    print("Nebenaufgabe Knotenkunde geschrieben")
