# Einmaliger Startpunkt für den Lager-Durchstich (Block C): Regeln, Kategorien, Aktivitätstypen, Lagervorlage,
# Abbau-Quest, Luca & Ayla, Lagerabzeichen. Danach im Godot-Editor bzw. in der JSON-Datei pflegen –
# dieses Skript NICHT erneut laufen lassen, es würde Änderungen überschreiben.
import json
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
os.chdir(os.path.join(os.path.dirname(__file__), "..", ".."))
from make_alltag_data import OBJ_SCRIPTS, quest, val, write  # noqa: E402


def activity_type(type_id, name, desc, objectives, xp, skills):
    ext = ['[ext_resource type="Script" path="res://scripts/data_types/camp_activity_type.gd" id="1_type"]',
           '[ext_resource type="Script" path="res://scripts/quests/quest_objective.gd" id="2_objective"]']
    ids = {}

    def ext_id(path, kind):
        if path not in ids:
            ids[path] = "%d_%s" % (len(ext) + 1, os.path.basename(path).split(".")[0])
            ext.append('[ext_resource type="%s" path="%s" id="%s"]' % (kind, path, ids[path]))
        return ids[path]

    subs = []
    for index, (kind, description, args) in enumerate(objectives):
        lines = ['[sub_resource type="Resource" id="Objective_%d"]' % index,
                 'script = ExtResource("%s")' % ext_id(OBJ_SCRIPTS[kind], "Script"),
                 "description = %s" % val(description)]
        for key, value in args.items():
            if key == "building":
                lines.append('building = ExtResource("%s")' % ext_id("res://data/buildings/%s.tres" % value, "Resource"))
            else:
                lines.append("%s = %s" % (key, val(value)))
        subs.append("\n".join(lines))
    body = ["[resource]", 'script = ExtResource("1_type")', "id = %s" % val(type_id),
            "display_name = %s" % val(name), "description = %s" % val(desc),
            'objectives = Array[ExtResource("2_objective")]([%s])' % ", ".join(
                'SubResource("Objective_%d")' % i for i in range(len(objectives))),
            "reward_xp = %d" % xp, "reward_skills = Array[String]([%s])" % ", ".join(val(s) for s in skills)]
    write("data/camps/activity_types/%s.tres" % type_id,
          '[gd_resource type="Resource" script_class="CampActivityType" format=3]\n\n' + "\n".join(ext)
          + "\n\n" + "\n\n".join(subs) + "\n\n" + "\n".join(body) + "\n")


activity_type("gelaendespiel", "Geländespiel", "Rund ums Lager ist ein Posten versteckt. Finde ihn und bring die Fahne zurück ins Lager!",
              [("go_to", "Finde den Posten in der Umgebung (Karte!)", {"location_id": "camp_posten_wald"}),
               ("interact", "Hol das Zeichen beim Posten", {"interaction_id": "camp_posten"}),
               ("interact", "Bring es zur Lagerfahne", {"interaction_id": "camp_fahne"})],
              60, ["orientierung", "team"])
activity_type("lagerbau", "Lagerbau", "Der Lagerplatz braucht eine Sitzbank am Feuer. Bau sie dort, wo es dir gefällt.",
              [("build", "Bau in deinem Lager eine Sitzbank", {"building": "sitzbank"}),
               ("talk", "Zeig Luca die Bank", {"npc_id": "npc_luca"})],
              70, ["baukunst", "handwerk"])
activity_type("kochen", "Kochen", "Zmittag für alle! An der Kochstelle wird gekocht – Ayla hilft.",
              [("interact", "Koch an der Kochstelle", {"interaction_id": "camp_kochstelle"}),
               ("talk", "Ruf Ayla zum Essen", {"npc_id": "npc_ayla"})],
              50, ["kochen", "team"])
activity_type("knotenkurs", "Knotenkurs", "Luca will zwei Knoten von dir sehen – an der Knotentafel im Lager.",
              [("minigame", "Knüpf zwei Knoten an der Knotentafel", {"minigame_id": "knot:*", "amount": 2}),
               ("talk", "Zeig Luca deine Knoten", {"npc_id": "npc_luca"})],
              50, ["handwerk"])
activity_type("nachtwanderung", "Nachtwanderung", "Mit Fackel auf die höchste Stelle der Umgebung – von dort sieht man die Sterne.",
              [("go_to", "Wandere zur Aussicht in der Nähe des Lagers", {"location_id": "camp_aussicht"}),
               ("talk", "Erzähl Ayla, was du gesehen hast", {"npc_id": "npc_ayla"})],
              60, ["natur", "orientierung"])

write("data/camps/category_mapping.tres", '''[gd_resource type="Resource" script_class="CampCategoryMapping" format=3]

[ext_resource type="Script" path="res://scripts/data_types/camp_category_mapping.gd" id="1_mapping"]

[resource]
script = ExtResource("1_mapping")
types = Dictionary[String, String]({
"ES": "kochen",
"LA": "gelaendespiel",
"LP": "lagerbau",
"LS": "knotenkurs"
})
''')

write("data/camps/camp_rules.tres", '''[gd_resource type="Resource" script_class="CampRules" format=3]

[ext_resource type="Script" path="res://scripts/data_types/camp_rules.gd" id="1_rules"]

[resource]
script = ExtResource("1_rules")
slot_names = Array[String](["Morgen", "Nachmittag", "Abend"])
slot_hours = Array[float]([9.0, 14.0, 19.0])
min_blocks = 3
min_days_used = 2
consumed_categories = Array[String](["food"])
completion_xp = 150
completion_batzen = 30
completion_skills = Array[String](["team", "organisation"])
teardown_quest = "camp_abbau"
npc_participants = Array[String](["Luca", "Ayla", "Eule"])
''')

template = {
    "id": "wochenendlager_falkennest",
    "title": "Wochenendlager Falkennest",
    "motto": "Die verschollene Expedition",
    "location": "Lagerwiese Birkenried",
    "periods": [{"description": "Wochenende", "days": 2}],
    "categories": [{"short": "LS", "name": "Lagersport"}, {"short": "LA", "name": "Lageraktivität"},
                   {"short": "LP", "name": "Lagerprogramm"}, {"short": "ES", "name": "Essen"}],
    "activities": [
        {"id": "zmittag", "title": "Zmittag über dem Feuer", "category": "ES"},
        {"id": "gelaendespiel", "title": "Geländespiel: Die Spur der Expedition", "category": "LA",
         "activityType": "gelaendespiel"},
        {"id": "lagerbau", "title": "Lagerbau: Sitzbank am Feuer", "category": "LP"},
        {"id": "knotenkurs", "title": "Knotenkurs mit Luca", "category": "LS"},
        {"id": "nachtwanderung", "title": "Nachtwanderung zum Falkenhügel", "category": "LA",
         "activityType": "nachtwanderung"},
    ],
    "scheduleEntries": [
        {"activity": "zmittag", "day": 1, "slot": 1},
        {"activity": "gelaendespiel", "day": 1, "slot": 2},
        {"activity": "knotenkurs", "day": 2, "slot": 0},
        {"activity": "nachtwanderung", "day": 2, "slot": 2},
    ],
    "materialItems": [
        {"activity": "zmittag", "article": "Brot", "quantity": 2, "gameItemId": "brot"},
        {"activity": "zmittag", "article": "Äpfel", "quantity": 2, "gameItemId": "apfel"},
        {"activity": "gelaendespiel", "article": "Seil für den Posten", "quantity": 1, "gameItemId": "seil"},
        {"activity": "lagerbau", "article": "Holz", "quantity": 6, "gameItemId": "holz"},
        {"activity": "lagerbau", "article": "Bretter", "quantity": 2, "gameItemId": "bretter"},
        {"activity": "knotenkurs", "article": "Übungsseil", "quantity": 1, "gameItemId": "seil"},
        {"activity": "nachtwanderung", "article": "Fackel", "quantity": 1, "gameItemId": "fackel"},
    ],
}
os.makedirs("data/camps/templates", exist_ok=True)
with open("data/camps/templates/wochenendlager_falkennest.json", "w", encoding="utf-8", newline="\n") as handle:
    json.dump(template, handle, ensure_ascii=False, indent=2)
    handle.write("\n")

quest("data/quests/camp/camp_abbau.tres", "camp_abbau", "Lager abbauen", "Zum Schluss gehört der Platz wieder der Natur.",
      "camp", "", "Zelte abbauen, Platz aufräumen – so, dass man nicht merkt, dass hier ein Lager war.",
      "Sauber! Die Wiese sieht aus, als wäre nie jemand da gewesen.",
      [("interact", "Bau die Zelte ab", {"interaction_id": "camp_zelte"}),
       ("interact", "Räum den Lagerplatz auf", {"interaction_id": "camp_aufraeumen"}),
       ("talk", "Verabschiede dich von Luca", {"npc_id": "npc_luca"})],
      40, ["natur", "team"], 0, True)

for npc_id, name, greeting, swatch in [
    ("npc_luca", "Luca", "Hoi! Ich bin Luca von der Abteilung Falkennest. Wenn du solo unterwegs bist: Du gehörst trotzdem zu uns!", "stoff_gruen"),
    ("npc_ayla", "Ayla", "Ayla, freut mich! Ich koche im Lager – und ich kenne jeden Stern über dem Tannental.", "stoff_gelb"),
]:
    write("data/npcs/%s.tres" % npc_id, '''[gd_resource type="Resource" script_class="NpcData" format=3]

[ext_resource type="Script" path="res://scripts/data_types/npc_data.gd" id="1_npc_data"]

[resource]
script = ExtResource("1_npc_data")
id = "%s"
display_name = "%s"
greeting = %s
body_swatch = &"%s"
''' % (npc_id, name, val(greeting), swatch))

write("data/badges/lager_wochenende_falkennest.tres", '''[gd_resource type="Resource" script_class="BadgeData" format=3]

[ext_resource type="Script" path="res://scripts/data_types/badge_data.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
id = "lager_wochenende_falkennest"
display_name = "Die verschollene Expedition"
description = "Lagerabzeichen: Wochenendlager Falkennest abgeschlossen."
category = "lager"
stat = "camp:wochenendlager_falkennest"
amount = 1
secret = false
order = 21
''')
print("Lagerdaten geschrieben")
