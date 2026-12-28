#!/usr/bin/env python3
"""Erzeugt die besseren Ausführungen von Beil, Säge und Pickel (Stufe 2 und 3) samt Rezepten.

Grundausführung bleiben die von Hand gepflegten Dateien data/items/beil.tres, saege.tres und pickel.tres. Daraus entstehen
data/items/<werkzeug>_2.tres, <werkzeug>_3.tres und die gleichnamigen Rezepte in data/recipes/ (Werkbank, das alte Werkzeug wird verbraucht).
Aufruf im Projektordner: python tools/data/make_tool_levels.py
"""
import re
from pathlib import Path

# Stufe → (Schlagkraft, Mehrertrag, Fähigkeit Handwerk, Zutaten ausser dem alten Werkzeug, Beschreibung)
LEVELS = {
    2: (1.35, 0.2, 3, {"holz": 4, "stein": 4, "naegel": 4}, "Frisch geschliffen, mit verkeiltem Stiel. Arbeitet ein Drittel schneller als das einfache Werkzeug und gibt etwas mehr Material."),
    3: (1.8, 0.4, 5, {"holz": 6, "harz": 3, "bergkristall": 1}, "Mit Bergkristall geschliffen und mit Harz gegen Nässe geschützt. Das beste Werkzeug im ganzen Land: schnell und sparsam."),
}
NAMES = {
    "beil": ("Beil", {2: "Gutes Beil", 3: "Meisterbeil"}),
    "saege": ("Säge", {2: "Gute Säge", 3: "Meistersäge"}),
    "pickel": ("Pickel", {2: "Guter Pickel", 3: "Meisterpickel"}),
}


def write(path, text):
    with open(path, "w", encoding="utf-8", newline="\n") as file:
        file.write(text)


def item(base, level):
    name = NAMES[base][1][level]
    power, bonus, _, _, text = LEVELS[level]
    source = Path(f"data/items/{base}.tres").read_text(encoding="utf-8")
    before = base if level == 2 else f"{base}_{level - 1}"
    source = source.replace('\n\n[resource]', f'\n[ext_resource type="Resource" path="res://data/items/{before}.tres" id="before"]\n\n[resource]', 1)
    source = source.replace(f'id = "{base}"\n', f'id = "{base}_{level}"\n', 1)
    source = re.sub(r'display_name = ".*?"', f'display_name = "{name}"', source, count=1)
    source = re.sub(r'description = ".*?"', f'description = "{text}"', source, count=1)
    source = re.sub(r'buy_price = \d+', 'buy_price = 0', source)
    source = re.sub(r'sell_price = \d+', 'sell_price = 0', source)
    write(f"data/items/{base}_{level}.tres", source.rstrip("\n") + f'\nupgrade_of = ExtResource("before")\nwork_power = {power}\nbonus_yield = {bonus}\n')


def recipe(base, level):
    _, _, skill, costs, _ = LEVELS[level]
    before = base if level == 2 else f"{base}_{level - 1}"
    amounts = {before: 1, **costs}
    ext = ['[ext_resource type="Script" path="res://scripts/data_types/recipe_data.gd" id="1_recipe_data"]',
           '[ext_resource type="Script" path="res://scripts/data_types/item_amount.gd" id="2_item_amount"]']
    ext += [f'[ext_resource type="Resource" path="res://data/items/{i}.tres" id="i_{i}"]' for i in [*amounts, f"{base}_{level}"]]
    subs = [f'[sub_resource type="Resource" id="Amount_{i}"]\nscript = ExtResource("2_item_amount")\nitem = ExtResource("i_{i}")\namount = {n}\n'
            for i, n in {**amounts, f"{base}_{level}": 1}.items()]
    listed = ", ".join(f'SubResource("Amount_{i}")' for i in amounts)
    write(f"data/recipes/{base}_{level}.tres", '[gd_resource type="Resource" script_class="RecipeData" format=3]\n\n' + "\n".join(ext) + "\n\n" + "\n".join(subs)
          + f'''
[resource]
script = ExtResource("1_recipe_data")
id = "{base}_{level}"
display_name = "{NAMES[base][1][level]} machen"
safety_hint_id = "werkzeug"
station_id = "werkbank"
ingredients = Array[ExtResource("2_item_amount")]([{listed}])
result = SubResource("Amount_{base}_{level}")
required_skill = "handwerk"
required_level = {skill}
''')


if __name__ == "__main__":
    for tool in NAMES:
        for stage in LEVELS:
            item(tool, stage)
            recipe(tool, stage)
    print("6 Werkzeuge und 6 Rezepte geschrieben")
