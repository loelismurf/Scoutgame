# Einmaliger Startpunkt für die Daten der Story-Kapitel 1–3 (Block C). Danach im Godot-Editor pflegen –
# dieses Skript NICHT erneut laufen lassen, es würde Änderungen überschreiben.
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from make_alltag_data import quest, write, val  # noqa: E402  (gleiche Hilfsfunktionen)

for item_id, name, desc, color, cat in [
    ("lagerbuch", "Altes Lagerbuch", "Das Lagerbuch der Abteilung Falkennest: Fotos, Lieder, Knotenskizzen und eine Karte mit rätselhaften Zeichen.", "0.45, 0.3, 0.18", "decoration"),
    ("halstuch_eule", "Eules Halstuch", "Ein verblichenes rot-weisses Halstuch. Es riecht nach Lagerfeuer.", "0.8, 0.25, 0.2", "clothing"),
    ("pfadikrawatte", "Pfadi-Krawatte", "Deine erste Krawatte – das Halstuch der Abteilung Falkennest.", "0.75, 0.2, 0.2", "clothing"),
]:
    write("data/items/%s.tres" % item_id, '''[gd_resource type="Resource" script_class="ItemData" format=3]

[ext_resource type="Script" path="res://scripts/data_types/item_data.gd" id="1_item"]

[resource]
script = ExtResource("1_item")
id = "%s"
display_name = "%s"
description = "%s"
color = Color(%s, 1)
max_stack = 1
category = "%s"
''' % (item_id, name, desc, color, cat))

write("data/npcs/npc_vreni.tres", '''[gd_resource type="Resource" script_class="NpcData" format=3]

[ext_resource type="Script" path="res://scripts/data_types/npc_data.gd" id="1_npc_data"]

[resource]
script = ExtResource("1_npc_data")
id = "npc_vreni"
display_name = "Tante Vreni"
greeting = "Da bist du ja! Fühl dich wie zu Hause – und wenn du Hunger hast: Bäcker Gisler hat den besten Zopf im Tal."
body_swatch = &"stoff_blau"
''')

write("data/story/pfadinamen.tres", '''[gd_resource type="Resource" script_class="PfadinameList" format=3]

[ext_resource type="Script" path="res://scripts/data_types/pfadiname_list.gd" id="1_names"]

[resource]
script = ExtResource("1_names")
names = Array[String](["Luchs", "Funke", "Kompass", "Biber", "Specht", "Wiesel", "Falke", "Fuchs", "Eichhorn", "Murmeli", "Glühwurm", "Igel", "Lerche", "Gämsi", "Kauz", "Dachs"])
''')


def main(qid, title, desc, offer, done, objectives, xp, skills, batzen, required, rewards=None):
    quest("data/quests/main/%s.tres" % qid, qid, title, desc, "main", "", offer, done, objectives,
          xp, skills, batzen, False, required=required, auto_start=True, reward_items=rewards or [])


main("main_1_1", "Ankunft in Lindwil", "Du verbringst den Sommer bei Tante Vreni in Lindwil.",
     "Willkommen im Tannental! Folge der Dorfstrasse nach Lindwil – Tante Vreni wartet beim Haus nordöstlich vom Dorfplatz.",
     "Schau mal, was ich im Estrich gefunden habe – das gehörte der Eule. Bring es ihr, sie sitzt fast jeden Tag beim alten Pfadiheim.",
     [("go_to", "Geh ins Dorf Lindwil", {"location_id": "lindwil_dorfplatz"}),
      ("talk", "Begrüsse Tante Vreni", {"npc_id": "npc_vreni"}),
      ("interact", "Räum die alte Kiste aus dem Estrich aus", {"interaction_id": "estrich_kiste", "grant_item": "lagerbuch"}),
      ("talk", "Zeig Tante Vreni, was du gefunden hast", {"npc_id": "npc_vreni"})],
     60, ["orientierung"], 10, [])
main("main_1_2", "Die Eule", "Margrit «Eule» Brunner war die letzte Leiterin der Abteilung Falkennest.",
     "Im Lagerbuch steht ein Name: Margrit «Eule» Brunner. Bring ihr das Buch zum alten Pfadiheim am Waldrand.",
     "Mein altes Lagerbuch! Weisst du was? Im Heim liegt noch mein Halstuch. Die Tür klemmt, aber du schaffst das.",
     [("talk", "Bring das Lagerbuch zur Eule beim Pfadiheim", {"npc_id": "npc_eule"}),
      ("go_to", "Drück die klemmende Tür des Pfadiheims auf", {"location_id": "falkennest_verwildert"})],
     60, ["team"], 0, ["main_1_1"])
main("main_1_3", "Ein verwildertes Heim", "Drinnen ist seit Jahren niemand mehr gewesen.",
     "Staub, Spinnweben und Brombeerranken, die durchs Fenster gewachsen sind. Irgendwo hier muss das Halstuch sein.",
     "Mein Halstuch … nach all den Jahren. Danke dir!",
     [("interact", "Schneide die Brombeerranken zurück", {"interaction_id": "heim_brombeeren"}),
      ("interact", "Öffne die alte Truhe", {"interaction_id": "heim_truhe", "grant_item": "halstuch_eule"}),
      ("deliver", "Bring das Halstuch der Eule", {"item": "halstuch_eule", "amount": 1, "npc_id": "npc_eule"})],
     80, ["natur", "handwerk"], 0, ["main_1_2"])
main("main_1_4", "Die Taufe", "Wer zur Abteilung gehört, bekommt einen Pfadinamen.",
     "Die Eule will dir einen Pfadinamen geben – so, wie es früher am Lagerfeuer Brauch war.",
     "Willkommen in der Abteilung Falkennest! Diese Krawatte gehört jetzt dir.",
     [("talk", "Sprich mit der Eule am Pfadiheim", {"npc_id": "npc_eule"}),
      ("pfadiname", "Wähle deinen Pfadinamen", {"npc_id": "npc_eule"})],
     60, ["team"], 0, ["main_1_3"], rewards=[("pfadikrawatte", 1)])
main("main_1_5", "Feuer im Kamin", "Ein Heim ohne Feuer ist kein Heim.",
     "Zum Abschluss machen wir ein Feuer in der Feuerschale. Aber nur mit trockenem Holz – und Wasser steht bereit!",
     "So ein Feuer hat das Falkennest lange nicht mehr gesehen. Das Lagerbuch ist wieder aufgeschlagen.",
     [("collect", "Hole 4 Holz im Wald", {"item": "holz", "amount": 4}),
      ("interact", "Zünde das Feuer in der Feuerschale an", {"interaction_id": "feuerschale_falkennest"}),
      ("talk", "Setz dich zur Eule ans Feuer", {"npc_id": "npc_eule"})],
     80, ["ueberleben"], 15, ["main_1_4"])

main("main_2_1", "Das Dach flicken", "Durch das Dach des Heims regnet es herein.",
     "Ins Heim regnet es herein. Stell an der Werkbank Bretter her und flick das Dach – die Leiter steht schon da.",
     "Dicht! Jetzt bleibt es drinnen trocken.",
     [("craft", "Stell 4 Bretter an der Werkbank her", {"item": "bretter", "amount": 4}),
      ("interact", "Flick das Dach (Leiter beim Heim)", {"interaction_id": "heim_dach"}),
      ("talk", "Erzähl es der Eule", {"npc_id": "npc_eule"})],
     90, ["baukunst", "handwerk"], 20, ["main_1_6"])
main("main_2_2", "Das Dorf hilft mit", "Allein schafft man kein Heim – das ganze Dorf soll wissen, dass das Falkennest wieder lebt.",
     "Geh ins Dorf und erzähl, dass das Falkennest wieder offen ist. Bäcker Gisler freut sich bestimmt über ein paar Beeren.",
     "Frau Imhof bringt alte Vorhänge, Gisler backt fürs erste Treffen, und Rüegg hilft beim Holz. So geht Pfadi!",
     [("talk", "Erzähl Frau Imhof vom Heim", {"npc_id": "npc_imhof"}),
      ("deliver", "Bring Bäcker Gisler 3 Beeren", {"item": "beeren", "amount": 3, "npc_id": "npc_gisler"}),
      ("talk", "Frag Förster Rüegg um Hilfe", {"npc_id": "npc_rueegg"}),
      ("talk", "Erzähl der Eule, wer alles hilft", {"npc_id": "npc_eule"})],
     90, ["team", "organisation"], 20, ["main_2_1"])
main("main_2_3", "Eine Feuerstelle fürs Heim", "Zu einem Pfadiheim gehört eine richtige Feuerstelle.",
     "Bau eine Feuerstelle aus Steinen, wo es dir gefällt. Nur nicht auf dem Weg. Mit B öffnest du das Baumenü.",
     "Eine Feuerstelle, ein Dach, Freunde im Dorf – das Falkennest hat wieder ein Zuhause.",
     [("build", "Bau eine Feuerstelle", {"building": "feuerstelle"}),
      ("talk", "Zeig sie der Eule", {"npc_id": "npc_eule"})],
     90, ["baukunst"], 25, ["main_2_2"])

main("main_3_1", "Die Karte spricht", "Im Lagerbuch ist eine Karte mit drei rätselhaften Zeichen.",
     "Die Eule zeigt dir die Karte im Lagerbuch: drei Wegzeichen im Fuchsenwald. Öffne die Karte mit M.",
     "Das erste Zeichen! Ein Pfeil und eine Zahl …",
     [("talk", "Lass dir von der Eule die Karte erklären", {"npc_id": "npc_eule"}),
      ("go_to", "Finde das erste Wegzeichen am Waldweg (Karte: Zeichen 1)", {"location_id": "wegzeichen_1"}),
      ("interact", "Schau dir das Wegzeichen genau an", {"interaction_id": "wegzeichen_1"})],
     100, ["orientierung", "natur"], 20, ["main_2_3"])
main("main_3_2", "Dem Kompass nach", "Das erste Zeichen zeigt eine Richtung.",
     "Auf dem ersten Wegzeichen steht: «Richtung 290°, bis zum Fuchsbau». Nimm den Kompass (unten auf dem Bildschirm).",
     "Gefunden! Das zweite Zeichen liegt direkt beim Fuchsbau.",
     [("go_to", "Geh mit dem Kompass Richtung 290° zum Fuchsbau", {"location_id": "wegzeichen_2"}),
      ("interact", "Schau dir das zweite Wegzeichen an", {"interaction_id": "wegzeichen_2"})],
     100, ["orientierung"], 20, ["main_3_1"])
main("main_3_3", "Das dritte Zeichen", "Das letzte Zeichen liegt am Weg zu den Bergen.",
     "Das zweite Zeichen zeigt nach Nordosten zum Wanderweg in die Berge. Das letzte Zeichen wartet dort.",
     "Drei Wegzeichen – und sie zeigen alle zur Schlucht. Da steckt noch mehr dahinter …",
     [("go_to", "Finde das dritte Wegzeichen am Wanderweg Nord", {"location_id": "wegzeichen_3"}),
      ("interact", "Schau dir das dritte Wegzeichen an", {"interaction_id": "wegzeichen_3"}),
      ("talk", "Erzähl der Eule von den drei Zeichen", {"npc_id": "npc_eule"})],
     120, ["orientierung", "natur"], 30, ["main_3_2"])

for number, title, summary, quest_ids, done in [
    (1, "Das Lagerbuch", "Ankommen, die Eule kennenlernen, das Heim finden und den Pfadinamen erhalten.",
     ["main_1_1", "main_1_2", "main_1_3", "main_1_4", "main_1_5"],
     "Das Falkennest ist wieder offen. Und du hast jetzt einen Pfadinamen."),
    (2, "Ein Dach über dem Kopf", "Das Heim notdürftig reparieren, erste Bauten, das Dorf um Hilfe bitten.",
     ["main_2_1", "main_2_2", "main_2_3"],
     "Das Heim hat ein Dach, eine Feuerstelle und Freunde im Dorf."),
    (3, "Die Karte spricht", "Die Zeichen im Lagerbuch mit Karte und Kompass entschlüsseln.",
     ["main_3_1", "main_3_2", "main_3_3"],
     "Drei Wegzeichen im Fuchsenwald – und alle zeigen zur Schlucht. Fortsetzung folgt …"),
]:
    write("data/story/kapitel_%d.tres" % number, '''[gd_resource type="Resource" script_class="StoryChapterData" format=3]

[ext_resource type="Script" path="res://scripts/data_types/story_chapter_data.gd" id="1_chapter"]

[resource]
script = ExtResource("1_chapter")
number = %d
id = "kapitel_%d"
title = %s
summary = %s
quest_ids = Array[String]([%s])
completion_text = %s
''' % (number, number, val(title), val(summary), ", ".join(val(q) for q in quest_ids), val(done)))
print("ok")
