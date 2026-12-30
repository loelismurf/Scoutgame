# Schreibt die Abzeichen der vier Stufen (Spezabzeichen und Etappen) und die Wissensfragen als .tres-Dateien.
#
#   python tools/data/make_stage_badges.py
#
# Quelle der Inhalte sind die Tabellen in stage_badges_content.py. Wer dort etwas ändert, lässt das Skript nochmals
# laufen; es überschreibt data/badges/stufen/ und data/knowledge/ vollständig. Danach tools/i18n/extract_texts.py.
import json
import shutil
import sys
import zlib
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import stage_badges_content as content  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
BADGES = ROOT / "data" / "badges" / "stufen"
KNOWLEDGE = ROOT / "data" / "knowledge"
STAGE_ORDER = {"wolf": 1000, "pfadi": 2000, "pio": 3000, "rover": 4000}


def text(value):
    return json.dumps(value, ensure_ascii=False)


def write(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as file:
        file.write(value)


def parse_tasks(row):
    """«holz 10 | ?sos | kochen 3 : Eigener Text» → [(Text, Zähler, Menge, Zähler, die auch zählen)]"""
    tasks = []
    for part in (piece.strip() for piece in row.split("|")):
        if part.startswith("?"):
            question_id, _, own_text = part[1:].partition(" : ")
            tasks.append((own_text.strip() or content.QUESTIONS[question_id][0], "wissen:" + question_id, 1, ()))
            continue
        head, _, own_text = part.partition(" : ")
        key, _, amount = head.strip().partition(" ")
        stat, standard, *also = content.STATS[key]
        tasks.append((own_text.strip() or standard, stat, int(amount or 1), also))
    stats = [task[1] for task in tasks]
    assert len(set(stats)) == len(stats), "Zähler doppelt: %s" % row
    return tasks


def badge(badge_id, name, description, stage, path, relation, order, tasks):
    subs, refs = [], []
    for index, (task_text, stat, amount, also) in enumerate(tasks, 1):
        subs.append('[sub_resource type="Resource" id="task_%d"]\nscript = ExtResource("2_task")\ntext = %s\nstat = %s\namount = %d\n'
                    % (index, text(task_text), text(stat), amount)
                    + ("also = Array[String]([%s])\n" % ", ".join(text(key) for key in also) if also else ""))
        refs.append('SubResource("task_%d")' % index)
    write(BADGES / stage / (badge_id + ".tres"), '''[gd_resource type="Resource" script_class="BadgeData" format=3]

[ext_resource type="Script" path="res://scripts/data_types/badge_data.gd" id="1_script"]
[ext_resource type="Script" path="res://scripts/data_types/badge_task.gd" id="2_task"]
[ext_resource type="Texture2D" path="res://assets/icons/stages/%s.png" id="icon"]

%s
[resource]
script = ExtResource("1_script")
id = %s
display_name = %s
icon = ExtResource("icon")
description = %s
category = "stufen"
order = %d
stage = "%s"
path = "%s"
relation = "%s"
tasks = Array[ExtResource("2_task")]([%s])
''' % (badge_id, "\n".join(subs), text(badge_id), text(name), text(description), order, stage, path, relation, ", ".join(refs)))


def main():
    for folder in (BADGES, KNOWLEDGE):
        shutil.rmtree(folder, ignore_errors=True)
    count = 0
    for stage, rows in content.STEPS.items():
        for number, (name, description, row) in enumerate(rows, 1):
            badge("%s_etappe_%d" % (stage, number), name, description, stage, "etappe", "", STAGE_ORDER[stage] + number, parse_tasks(row))
            count += 1
    used = set()
    for stage, rows in content.SPEZ.items():
        for number, (key, name, relation, description, row) in enumerate(rows, 1):
            badge("%s_%s" % (stage, key), name, description, stage, "spez", relation, STAGE_ORDER[stage] + 100 + number, parse_tasks(row))
            count += 1
    for rows in list(content.STEPS.values()) + list(content.SPEZ.values()):
        for entry in rows:
            used |= {part.strip()[1:].partition(" : ")[0] for part in entry[-1].split("|") if part.strip().startswith("?")}
    assert used == set(content.QUESTIONS), "Fragen ohne Aufgabe: %s" % (set(content.QUESTIONS) - used)
    examiners = {question_id: npc_id for npc_id, ids in content.EXAMINERS.items() for question_id in ids.split()}
    assert set(examiners) == set(content.QUESTIONS), "Ohne Prüfer: %s" % (set(content.QUESTIONS) ^ set(examiners))
    for question_id, (_task, question, right, wrong_1, wrong_2, explanation) in content.QUESTIONS.items():
        correct = zlib.crc32(question_id.encode()) % 3     # richtige Antwort nicht immer zuoberst
        answers = [wrong_1, wrong_2]
        answers.insert(correct, right)
        write(KNOWLEDGE / (question_id + ".tres"), '''[gd_resource type="Resource" script_class="KnowledgeData" format=3]

[ext_resource type="Script" path="res://scripts/data_types/knowledge_data.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
id = %s
question = %s
answers = Array[String]([%s])
correct = %d
explanation = %s
examiner = %s
''' % (text(question_id), text(question), ", ".join(text(a) for a in answers), correct, text(explanation), text(examiners[question_id])))
    print("%d Abzeichen, %d Wissensfragen" % (count, len(content.QUESTIONS)))


if __name__ == "__main__":
    main()
