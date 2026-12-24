# Einmaliger Startpunkt für die Daten der Alltagssysteme (Block C): Gegenstände, Läden, Jobs,
# gute Taten, Figuren. Danach werden die Dateien im Godot-Editor gepflegt – dieses Skript NICHT erneut
# laufen lassen, es würde Änderungen überschreiben.
import os

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")


def write(rel, text):
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def val(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(v)
    return '"%s"' % v.replace('"', '\\"').replace("\n", "\\n")


# --- Quests (Jobs und gute Taten) -----------------------------------------------------------------
OBJ_SCRIPTS = {
    "collect": "res://scripts/quests/objectives/collect_objective.gd",
    "deliver": "res://scripts/quests/objectives/deliver_objective.gd",
    "interact": "res://scripts/quests/objectives/interact_objective.gd",
    "talk": "res://scripts/quests/objectives/talk_objective.gd",
    "go_to": "res://scripts/quests/objectives/go_to_objective.gd",
    "craft": "res://scripts/quests/objectives/craft_objective.gd",
    "build": "res://scripts/quests/objectives/build_objective.gd",
    "pfadiname": "res://scripts/quests/objectives/pfadiname_objective.gd",
    "minigame": "res://scripts/quests/objectives/minigame_objective.gd",
}


def quest(rel, qid, title, desc, category, giver, offer, done, objectives, xp, skills, batzen, repeatable,
          required=(), auto_start=False, reward_items=()):
    ext = ['[ext_resource type="Script" path="res://scripts/data_types/quest_data.gd" id="1_quest"]',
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
            if key in ("item", "grant_item"):
                lines.append('%s = ExtResource("%s")' % (key, ext_id("res://data/items/%s.tres" % value, "Resource")))
            elif key == "building":
                lines.append('building = ExtResource("%s")' % ext_id("res://data/buildings/%s.tres" % value, "Resource"))
            else:
                lines.append("%s = %s" % (key, val(value)))
        subs.append("\n".join(lines))
    reward_refs = []
    for index, (item_id, amount) in enumerate(reward_items):
        amount_script = ext_id("res://scripts/data_types/item_amount.gd", "Script")
        subs.append("\n".join(['[sub_resource type="Resource" id="Reward_%d"]' % index,
                                'script = ExtResource("%s")' % amount_script,
                                'item = ExtResource("%s")' % ext_id("res://data/items/%s.tres" % item_id, "Resource"),
                                "amount = %d" % amount]))
        reward_refs.append('SubResource("Reward_%d")' % index)
    body = [
        "[resource]", 'script = ExtResource("1_quest")', "id = %s" % val(qid), "title = %s" % val(title),
        "description = %s" % val(desc), "category = %s" % val(category), "giver_npc_id = %s" % val(giver),
        "offer_text = %s" % val(offer), "completion_text = %s" % val(done),
        "objectives = Array[ExtResource(\"2_objective\")]([%s])" % ", ".join(
            'SubResource("Objective_%d")' % i for i in range(len(objectives))),
        "required_quests = Array[String]([%s])" % ", ".join(val(r) for r in required),
        "auto_start = %s" % val(auto_start),
        "repeatable = %s" % val(repeatable), "reward_xp = %d" % xp,
        "reward_skills = Array[String]([%s])" % ", ".join(val(s) for s in skills),
        "reward_batzen = %d" % batzen,
    ]
    if reward_refs:
        body.append('reward_items = Array[ExtResource("%s")]([%s])' % (
            ext_id("res://scripts/data_types/item_amount.gd", "Script"), ", ".join(reward_refs)))
    write(rel, '[gd_resource type="Resource" script_class="QuestData" format=3]\n\n' + "\n".join(ext)
          + "\n\n" + "\n\n".join(subs) + "\n\n" + "\n".join(body) + "\n")



def run():
    # --- Gegenstände: neue Dateien und Preise für bestehende ---------------------------------------
    NEW_ITEMS = [
        # id, Name, Beschreibung, Farbe, Kategorie, kaufen, verkaufen, Energie
        ("brot", "Brot", "Ein Ruchbrot aus der Bäckerei Gisler. Gibt Energie.", "0.62, 0.42, 0.22", "food", 4, 0, 25),
        ("zopf", "Zopf", "Ein frischer Butterzopf – der Sonntag in Brotform. Gibt viel Energie.", "0.85, 0.62, 0.3", "food", 9, 0, 40),
        ("kekse", "Kekse", "Selbstgebackene Kekse. Ein kleines Dankeschön.", "0.75, 0.55, 0.35", "food", 3, 0, 15),
        ("apfel", "Apfel", "Ein Apfel vom Hofladen.", "0.75, 0.15, 0.12", "food", 2, 0, 10),
        ("naegel", "Nägel", "Eine Handvoll Nägel aus dem Dorfladen.", "0.55, 0.57, 0.6", "material", 2, 0, 0),
        ("stoff", "Stoff", "Robuster Baumwollstoff für Zelte und Wimpel.", "0.85, 0.8, 0.65", "material", 6, 0, 0),
        ("farbe", "Farbe", "Ein Töpfchen Farbe für Deko und Wimpel.", "0.2, 0.45, 0.8", "material", 5, 0, 0),
    ]
    for item_id, name, desc, color, cat, buy, sell, energy in NEW_ITEMS:
        write("data/items/%s.tres" % item_id, '''[gd_resource type="Resource" script_class="ItemData" format=3]

    [ext_resource type="Script" path="res://scripts/data_types/item_data.gd" id="1_item"]

    [resource]
    script = ExtResource("1_item")
    id = "%s"
    display_name = "%s"
    description = "%s"
    color = Color(%s, 1)
    buy_price = %d
    sell_price = %d
    category = "%s"
    energy = %d
    ''' % (item_id, name, desc, color, buy, sell, cat, energy))

    PRICES = {  # bestehende Gegenstände: (kaufen, verkaufen, Energie)
        "beeren": (0, 1, 5), "bretter": (0, 2, 0), "seil": (8, 3, 0), "wanderstock": (0, 12, 0),
        "fackel": (0, 6, 0), "zeltpflock": (0, 2, 0),
    }
    for item_id, (buy, sell, energy) in PRICES.items():
        path = os.path.join(ROOT, "data/items/%s.tres" % item_id)
        text = open(path, encoding="utf-8").read().rstrip("\n")
        text += "\nbuy_price = %d\nsell_price = %d\n" % (buy, sell)
        if energy:
            text += "energy = %d\n" % energy
        write("data/items/%s.tres" % item_id, text)

    # --- Figuren ------------------------------------------------------------------------------------
    NPCS = [
        ("npc_imhof", "Frau Imhof", "Grüessech! Im Dorfladen gibt es fast alles – und was es nicht gibt, braucht man nicht.", "stoff_rot"),
        ("npc_gisler", "Bäcker Gisler", "Morgens um fünf ist die Welt noch in Ordnung. Willst du mal mithelfen?", "stoff_weiss"),
    ]
    for npc_id, name, greeting, swatch in NPCS:
        write("data/npcs/%s.tres" % npc_id, '''[gd_resource type="Resource" script_class="NpcData" format=3]

    [ext_resource type="Script" path="res://scripts/data_types/npc_data.gd" id="1_npc_data"]

    [resource]
    script = ExtResource("1_npc_data")
    id = "%s"
    display_name = "%s"
    greeting = "%s"
    body_swatch = &"%s"
    ''' % (npc_id, name, greeting, swatch))


    # Jobs: eine Schicht = wiederholbare Quest. Lohn kommt aus data/jobs/ (nicht reward_batzen).
    quest("data/quests/job/job_baeckerei.tres", "job_baeckerei", "Schicht in der Bäckerei",
          "Hilf Bäcker Gisler: Teig kneten, Brote in den Ofen, ab in den Brotkorb.", "job", "npc_gisler",
          "Schön, dass du hilfst! Zuerst den Teig kneten, dann ab in den Ofen und die fertigen Brote in den Korb. Zweimal, dann gibt es Lohn.",
          "Super gemacht! Hier dein Lohn – und nimm ruhig ein Stück Brot mit, wenn du Hunger hast.",
          [("interact", "Teig kneten (Teigtisch)", {"interaction_id": "baeckerei_teig"}),
           ("interact", "Brote in den Ofen schieben", {"interaction_id": "baeckerei_ofen"}),
           ("interact", "Brote in den Korb legen", {"interaction_id": "baeckerei_korb"}),
           ("interact", "Noch einmal Teig kneten", {"interaction_id": "baeckerei_teig"}),
           ("interact", "Zweites Blech in den Ofen", {"interaction_id": "baeckerei_ofen"}),
           ("interact", "Brote in den Korb legen", {"interaction_id": "baeckerei_korb"}),
           ("talk", "Bei Bäcker Gisler abmelden", {"npc_id": "npc_gisler"})],
          40, ["kochen", "handwerk"], 0, True)
    quest("data/quests/job/job_wegpflege.tres", "job_wegpflege", "Wegpflege im Fuchsenwald",
          "Räum für Förster Rüegg die heruntergefallenen Äste vom Waldweg.", "job", "npc_rueegg",
          "Nach dem letzten Wind liegen Äste auf dem Waldweg. Räum sie zur Seite – die Gemeinde zahlt dafür einen Lohn.",
          "Der Weg ist wieder frei, merci! Hier ist dein Lohn von der Gemeinde.",
          [("interact", "Äste beim Waldrand wegräumen", {"interaction_id": "wegpflege_ast_1"}),
           ("interact", "Äste bei der Wegbiegung wegräumen", {"interaction_id": "wegpflege_ast_2"}),
           ("interact", "Äste im Wald wegräumen", {"interaction_id": "wegpflege_ast_3"}),
           ("interact", "Die letzten Äste wegräumen", {"interaction_id": "wegpflege_ast_4"}),
           ("talk", "Förster Rüegg Bescheid geben", {"npc_id": "npc_rueegg"})],
          40, ["ueberleben", "natur"], 0, True)

    # Gute Taten: Kategorie «daily», hängen am Gute-Tat-Brett. Batzen kommen aus data/balancing/good_deeds.tres.
    DEEDS = [
        ("gt_einkauf_huber", "Einkäufe für Herrn Huber", "Herr Huber kann nicht mehr so gut tragen.",
         "Herr Huber hat seine Einkäufe bei Frau Imhof vergessen. Bring sie ihm vorbei!", "Merci vielmal – das war lieb von dir!",
         [("talk", "Die Einkäufe bei Frau Imhof abholen", {"npc_id": "npc_imhof"}),
          ("interact", "Den Korb vor Herrn Hubers Tür stellen", {"interaction_id": "huber_tuer"}),
          ("talk", "Frau Imhof erzählen, dass es geklappt hat", {"npc_id": "npc_imhof"})], ["team"]),
        ("gt_abfall_bach", "Abfall am Tannbach", "Am Bachufer liegt Abfall herum.",
         "Am Tannbach hat jemand Abfall liegen lassen. Sammle ihn ein!", "Der Bach sieht wieder schön aus. Danke!",
         [("interact", "Abfall beim Wegkreuz aufheben", {"interaction_id": "abfall_bach_1"}),
          ("interact", "Abfall weiter oben am Bach aufheben", {"interaction_id": "abfall_bach_2"}),
          ("interact", "Abfall an der Biegung aufheben", {"interaction_id": "abfall_bach_3"}),
          ("talk", "Förster Rüegg Bescheid geben", {"npc_id": "npc_rueegg"})], ["natur"]),
        ("gt_wegweiser", "Umgefallener Wegweiser", "Am Wanderweg Nord liegt ein Wegweiser im Gras.",
         "Am Wanderweg Richtung Berge ist ein Wegweiser umgefallen. Stell ihn wieder auf!", "Jetzt verläuft sich niemand mehr. Gut gemacht!",
         [("interact", "Den Wegweiser aufrichten", {"interaction_id": "wegweiser_nord"}),
          ("talk", "Förster Rüegg Bescheid geben", {"npc_id": "npc_rueegg"})], ["orientierung"]),
        ("gt_holz_eule", "Holz für die Eule", "Die Eule braucht Holz für die Feuerschale.",
         "Die Eule hat kein Holz mehr für das nächste Lagerfeuer. Bring ihr ein paar Scheite!", "Wunderbar, damit reicht es für zwei Abende.",
         [("collect", "Hole 4 Holz im Wald", {"item": "holz", "amount": 4}),
          ("deliver", "Bring das Holz der Eule", {"item": "holz", "amount": 4, "npc_id": "npc_eule"})], ["ueberleben"]),
        ("gt_beeren_gisler", "Beeren für die Bäckerei", "Bäcker Gisler will Beerenkuchen backen.",
         "Bäcker Gisler fehlen Beeren für den Kuchen. Bring ihm welche aus dem Wald!", "Daraus wird ein feiner Kuchen. Danke!",
         [("collect", "Sammle 3 Beeren", {"item": "beeren", "amount": 3}),
          ("deliver", "Bring die Beeren zu Bäcker Gisler", {"item": "beeren", "amount": 3, "npc_id": "npc_gisler"})], ["kochen"]),
        ("gt_vogelhaus", "Das Vogelhaus am Dorfplatz", "Am Vogelhaus fehlt ein Brett.",
         "Das Vogelhaus am Dorfplatz ist kaputt. Frau Imhof hat Werkzeug – bring ihr ein Brett und flick es!", "Die Meisen werden sich freuen!",
         [("deliver", "Bring Frau Imhof 1 Brett", {"item": "bretter", "amount": 1, "npc_id": "npc_imhof"}),
          ("interact", "Das Vogelhaus flicken", {"interaction_id": "vogelhaus_dorfplatz"})], ["handwerk"]),
        ("gt_brunnen", "Laub im Dorfbrunnen", "Im Dorfbrunnen schwimmt Laub.",
         "Im Brunnen auf dem Dorfplatz schwimmt Laub. Fisch es heraus, damit das Wasser sauber bleibt!", "So glänzt der Brunnen wieder.",
         [("interact", "Laub aus dem Brunnen fischen", {"interaction_id": "brunnen_laub"}),
          ("talk", "Frau Imhof Bescheid geben", {"npc_id": "npc_imhof"})], ["team"]),
    ]
    for qid, title, desc, offer, done, objectives, skills in DEEDS:
        quest("data/quests/daily/%s.tres" % qid, qid, title, desc, "daily", "", offer, done, objectives,
              20, skills, 0, True)

    # --- Läden -------------------------------------------------------------------------------------
    def shop(shop_id, name, npc_id, items, buys):
        ext = ['[ext_resource type="Script" path="res://scripts/data_types/shop_data.gd" id="1_shop"]',
               '[ext_resource type="Script" path="res://scripts/data_types/item_data.gd" id="2_item"]']
        refs = []
        for index, item_id in enumerate(items):
            ext.append('[ext_resource type="Resource" path="res://data/items/%s.tres" id="%d_%s"]' % (item_id, index + 3, item_id))
            refs.append('ExtResource("%d_%s")' % (index + 3, item_id))
        write("data/shops/%s.tres" % shop_id, '[gd_resource type="Resource" script_class="ShopData" format=3]\n\n'
              + "\n".join(ext) + '''

    [resource]
    script = ExtResource("1_shop")
    id = "%s"
    display_name = "%s"
    npc_id = "%s"
    items_for_sale = Array[ExtResource("2_item")]([%s])
    buys_categories = Array[String]([%s])
    ''' % (shop_id, name, npc_id, ", ".join(refs), ", ".join(val(c) for c in buys)))


    shop("dorfladen", "Dorfladen Imhof", "npc_imhof", ["apfel", "kekse", "naegel", "seil", "stoff", "farbe"], ["tool", "material"])
    shop("baeckerei", "Bäckerei Gisler", "npc_gisler", ["brot", "zopf", "kekse"], ["food"])

    # --- Jobs ------------------------------------------------------------------------------------------
    def job(job_id, name, quest_rel, open_from, open_to, level_names):
        write("data/jobs/%s.tres" % job_id, '''[gd_resource type="Resource" script_class="JobData" format=3]

    [ext_resource type="Script" path="res://scripts/data_types/job_data.gd" id="1_job"]
    [ext_resource type="Resource" path="res://%s" id="2_quest"]

    [resource]
    script = ExtResource("1_job")
    id = "%s"
    display_name = "%s"
    shift_quest = ExtResource("2_quest")
    level_thresholds = Array[int]([0, 3, 8])
    wages = Array[int]([40, 50, 60])
    level_names = Array[String]([%s])
    open_from_hour = %d
    open_to_hour = %d
    ''' % (quest_rel, job_id, name, ", ".join(val(n) for n in level_names), open_from, open_to))


    job("baeckerei", "Bäckerei Gisler", "data/quests/job/job_baeckerei.tres", 5, 14, ["Aushilfe", "Bäckerlehrling", "Zopfmeister/in"])
    job("wegpflege", "Wegpflege", "data/quests/job/job_wegpflege.tres", 7, 19, ["Helfer/in", "Wegwart/in", "Waldläufer/in"])

    # --- Bedürfnis Energie und Regeln des Gute-Tat-Bretts ---------------------------------------------------
    write("data/needs/energy.tres", '''[gd_resource type="Resource" script_class="NeedData" format=3]

    [ext_resource type="Script" path="res://scripts/data_types/need_data.gd" id="1_need"]

    [resource]
    script = ExtResource("1_need")
    id = "energy"
    display_name = "Energie"
    description = "Sinkt langsam bei körperlicher Arbeit. Essen und Rasten füllen sie wieder auf. Offline sinkt nichts."
    max_value = 100.0
    low_threshold = 20.0
    activity_costs = Dictionary[String, float]({"build": 6.0, "craft": 2.0, "gather": 1.0, "task": 2.0})
    rest_amount = 15.0
    low_speed_factor = 0.85
    ''')
    write("data/balancing/good_deeds.tres", '''[gd_resource type="Resource" script_class="GoodDeedConfig" format=3]

    [ext_resource type="Script" path="res://scripts/data_types/good_deed_config.gd" id="1_config"]

    [resource]
    script = ExtResource("1_config")
    start_count = 3
    per_day = 3
    max_count = 6
    batzen_per_deed = 5
    ''')
    print("ok")


if __name__ == "__main__":
    run()
