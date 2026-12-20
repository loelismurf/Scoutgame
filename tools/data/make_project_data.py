# Einmaliger Startpunkt für das gemeinsame Bauen (Block D): Bauplan «Waldhütte» mit 4 Etappen
# (Material laut Konzept 7: 60 Holz, 20 Bretter, 10 Seil, 6 Stein). Danach im Godot-Editor pflegen –
# dieses Skript NICHT erneut laufen lassen, es würde Änderungen überschreiben.
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from make_alltag_data import val, write  # noqa: E402

STAGES = [
    ("Fundament", "Steine setzen", [("stein", 6), ("holz", 10)], 6, "Fundament"),
    ("Rahmen", "Balken hämmern", [("holz", 30), ("seil", 4)], 8, "Rahmen"),
    ("Wände", "Bretter annageln", [("bretter", 20), ("holz", 10)], 8, "Waende"),
    ("Dach", "Dach decken, Kreuzbund knüpfen", [("holz", 10), ("seil", 6)], 6, "Dach"),
]

ext = ['[ext_resource type="Script" path="res://scripts/data_types/building_data.gd" id="1_building"]',
       '[ext_resource type="Script" path="res://scripts/data_types/item_amount.gd" id="2_amount"]',
       '[ext_resource type="Script" path="res://scripts/data_types/build_stage_data.gd" id="3_stage"]',
       '[ext_resource type="PackedScene" path="res://scenes/buildings/waldhuette.tscn" id="4_scene"]']
items = {}
for _, _, costs, _, _ in STAGES:
    for item_id, _ in costs:
        if item_id not in items:
            items[item_id] = "%d_%s" % (len(ext) + 1, item_id)
            ext.append('[ext_resource type="Resource" path="res://data/items/%s.tres" id="%s"]' % (item_id, items[item_id]))
subs = []
stage_ids = []
for s_index, (name, work, costs, steps, part) in enumerate(STAGES):
    cost_ids = []
    for c_index, (item_id, amount) in enumerate(costs):
        cid = "Amount_%d_%d" % (s_index, c_index)
        cost_ids.append(cid)
        subs.append('[sub_resource type="Resource" id="%s"]\nscript = ExtResource("2_amount")\nitem = ExtResource("%s")\namount = %d\n'
                    % (cid, items[item_id], amount))
    sid = "Stage_%d" % s_index
    stage_ids.append(sid)
    subs.append('[sub_resource type="Resource" id="%s"]\nscript = ExtResource("3_stage")\ndisplay_name = %s\nwork_text = %s\n'
                'costs = Array[ExtResource("2_amount")]([%s])\nwork_steps = %d\npart_node = %s\n'
                % (sid, val(name), val(work), ", ".join('SubResource("%s")' % c for c in cost_ids), steps, val(part)))
body = ['[resource]', 'script = ExtResource("1_building")', 'id = "waldhuette"', 'display_name = "Waldhütte"',
        'description = %s' % val("Eine Hütte am Waldrand – gebaut in 4 Etappen, gern mit Hilfe."),
        'costs = Array[ExtResource("2_amount")]([])', 'scene = ExtResource("4_scene")',
        'footprint = Vector3(5.4, 4.5, 5.4)',
        'stages = Array[ExtResource("3_stage")]([%s])' % ", ".join('SubResource("%s")' % s for s in stage_ids),
        'required_skill = "baukunst"', 'required_level = 4']
write("data/buildings/waldhuette.tres", '[gd_resource type="Resource" script_class="BuildingData" format=3]\n\n'
      + "\n".join(ext) + "\n\n" + "\n".join(subs) + "\n" + "\n".join(body) + "\n")
print("Waldhütte geschrieben")
