# Hilfe für die Werkzeuge in diesem Ordner: schreibt eine Aufgabe (QuestData) als .tres-Datei.
# Ziele als Tupel: (Art, Text, Ziel[, Anzahl][, {weitere Felder}]). Arten siehe OBJECTIVES.
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "quests")

# Art → (Skript, Feldname des Ziels, ist das Ziel eine Ressource?)
OBJECTIVES = {
    "talk": ("talk_objective", "npc_id"), "goto": ("go_to_objective", "location_id"), "interact": ("interact_objective", "interaction_id"),
    "collect": ("collect_objective", "item"), "deliver": ("deliver_objective", "item"), "craft": ("craft_objective", "item"),
    "build": ("build_objective", "building"), "minigame": ("minigame_objective", "minigame_id"),
    "visit_village": ("visit_village_objective", "amount"), "camp": ("camp_objective", ""),
    "project": ("project_objective", "building"), "sequence": ("sequence_objective", "interaction_ids"),
    "sign": ("signature_objective", "question_ids"), "count": ("count_objective", "counter"),
    "knot_exam": ("knot_exam_objective", "npc_id"), "map": ("map_objective", "mark_id"),
}


def write_quest(category: str, quest_id: str, title: str, objectives: list, *, description="", giver="", offer="", completion="",
                required=(), xp=0, skills=(), batzen=0, items=(), garments=(), auto_start=False, repeatable=False, carried="", extra=None, folder="") -> None:
    externals = {"quest": ("Script", "scripts/data_types/quest_data.gd"), "objective": ("Script", "scripts/quests/quest_objective.gd")}
    subs, refs, rewards = [], [], []
    for number, (kind, text, target, *rest) in enumerate(objectives):
        script, field = OBJECTIVES[kind]
        more = rest.pop() if rest and isinstance(rest[-1], dict) else {}
        externals[kind] = ("Script", f"scripts/quests/objectives/{script}.gd")
        value = f'"{target}"' if isinstance(target, str) else str(target) if isinstance(target, int) else "Array[String]([" + ", ".join(f'"{t}"' for t in target) + "])"
        if field in ("item", "building"):
            source = "items" if field == "item" else "buildings"
            externals["r_" + target] = ("Resource", f"data/{source}/{target}.tres")
            value = f'ExtResource("r_{target}")'
        lines = [f'[sub_resource type="Resource" id="Objective_{number}"]', f'script = ExtResource("{kind}")', f'description = "{text}"', *([f"{field} = {value}"] if field else [])]
        if kind == "deliver":
            lines.append(f'npc_id = "{rest.pop(0)}"')
        if rest:
            lines.append(f"amount = {rest[0]}")
        lines += [f"{key} = {value}" for key, value in more.items()]
        subs.append("\n".join(lines))
        refs.append(f'SubResource("Objective_{number}")')
    for number, (item, amount) in enumerate(items):
        externals["amount"] = ("Script", "scripts/data_types/item_amount.gd")
        externals["r_" + item] = ("Resource", f"data/items/{item}.tres")
        subs.append(f'[sub_resource type="Resource" id="Reward_{number}"]\nscript = ExtResource("amount")\nitem = ExtResource("r_{item}")\namount = {amount}')
        rewards.append(f'SubResource("Reward_{number}")')
    names = lambda values: "Array[String]([" + ", ".join(f'"{v}"' for v in values) + "])"
    main = ['[resource]', 'script = ExtResource("quest")', f'id = "{quest_id}"', f'title = "{title}"', f'description = "{description}"', f'category = "{category}"']
    for key, value in (("giver_npc_id", giver), ("offer_text", offer), ("completion_text", completion)):
        if value:
            main.append(f'{key} = "{value}"')
    if required:
        main.append("required_quests = " + names(required))
    main.append('objectives = Array[ExtResource("objective")]([' + ", ".join(refs) + "])")
    if rewards:
        main.append('reward_items = Array[ExtResource("amount")]([' + ", ".join(rewards) + "])")
    if garments:
        externals["garment"] = ("Script", "scripts/data_types/garment_data.gd")
        for name in garments:
            externals["g_" + name] = ("Resource", f"data/looks/garments/{name}.tres")
        main.append('reward_garments = Array[ExtResource("garment")]([' + ", ".join(f'ExtResource("g_{name}")' for name in garments) + "])")
    if carried:
        externals["r_" + carried] = ("Resource", f"data/items/{carried}.tres")
        main.append(f'carried_item = ExtResource("r_{carried}")')
    if auto_start:
        main.append("auto_start = true")
    if repeatable:
        main.append("repeatable = true")
    main.append(f"reward_xp = {xp}")
    if skills:
        main.append("reward_skills = " + names(skills))
    if batzen:
        main.append(f"reward_batzen = {batzen}")
    main += [f"{key} = {value}" for key, value in (extra or {}).items()]
    head = "\n".join(f'[ext_resource type="{kind}" path="res://{path}" id="{key}"]' for key, (kind, path) in externals.items())
    text = f'[gd_resource type="Resource" script_class="QuestData" format=3]\n\n{head}\n\n' + "\n\n".join(subs) + "\n\n" + "\n".join(main) + "\n"
    with open(os.path.join(ROOT, folder or category, quest_id + ".tres"), "w", encoding="utf-8", newline="\n") as file:
        file.write(text)
