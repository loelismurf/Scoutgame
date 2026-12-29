# Schreibt Orte der Geschichte: das Tauflager (kapitel_1.tscn) und alles ab Kapitel 4 (kapitel_4.tscn … kapitel_7.tscn). Sie hängen in tannental.tscn.
# Jede Gruppe ist ein StoryPresence: Sie erscheint und verschwindet mit dem Stand der Geschichte (scripts/story/story_presence.gd).
# Zahlen sind Welt-Koordinaten (x, z); die Höhe kommt beim Laden vom Boden. Gruppen mit lift stehen über dem Boden.
# Ausführen: python tools/world/make_story_places.py   (danach darf man die Szenen auch im Editor ändern)
import math
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
RUIN = (378, -404)          # Mitte des Hofs, wie RUIN in make_world.py
FEST = (18, 26)             # Platz für das Sternenlager zwischen Lagerwiese und Lagerfeldern
TASKS, PROPS, BUILDINGS, ITEMS = "scenes/interactables/", "assets/models/props/", "assets/models/buildings/", "assets/models/items/"


def text(value) -> str:
    """Python-Wert als Text einer Godot-Szene."""
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (list, tuple)):
        return "Array[String]([" + ", ".join(f'"{v}"' for v in value) + "])"
    return f'"{value}"' if isinstance(value, str) else str(value)


class Scene:
    def __init__(self, name: str, about: str) -> None:
        self.name, self.about = name, about
        self.externals: dict[str, tuple[str, str]] = {}
        self.nodes: list[str] = []
        self.shapes: list[float] = []

    def ref(self, kind: str, path: str) -> str:
        key = path.replace("/", "_").replace(".", "_")
        self.externals[key] = (kind, path)
        return f'ExtResource("{key}")'

    def node(self, name: str, parent: str, at: tuple, yaw: float = 0, kind: str = "", scene: str = "", snap: bool = True, lift: float = 0,
             scale: float = 1, raw: str = "", links: str = "", **values) -> str:
        """Ein Node; at = (x, z) relativ zur Gruppe; links = Name eines Werts in raw, der auf einen Node zeigt. Gibt den Pfad für Kinder zurück."""
        origin = f' type="{kind}"' if kind else f' instance={self.ref("PackedScene", scene)}'
        if links:
            origin = f' node_paths=PackedStringArray("{links}")' + origin
        lines = [f'[node name="{name}"{origin} parent="{parent}"' + (' groups=["snap_to_ground"]]' if snap else "]")]
        lines.append(f"position = Vector3({round(at[0], 3)}, {lift}, {round(at[1], 3)})")
        if yaw:
            lines.append(f"rotation_degrees = Vector3(0, {round(yaw, 1)}, 0)")
        if scale != 1:
            lines.append(f"scale = Vector3({scale}, {scale}, {scale})")
        lines += [f"{key} = {text(value)}" for key, value in values.items()] + ([raw] if raw else [])
        if lift and snap:
            lines.append(f"metadata/ground_offset = {lift}")
        self.nodes.append("\n".join(lines))
        return name if parent == "." else f"{parent}/{name}"

    def group(self, name: str, at: tuple, clear: float = 3, **values) -> str:
        """Eine StoryPresence-Gruppe bei (x, z); clear = so weit bleibt der Platz frei von Bäumen."""
        script = "script = " + self.ref("Script", "scripts/story/story_presence.gd")
        lines = [script] + [f"{key} = {text(value)}" for key, value in values.items()] + [f"metadata/keep_clear_radius = {clear}"]
        self.nodes.append(f'[node name="{name}" type="Node3D" parent="." groups=["snap_to_ground"]]\nposition = Vector3({at[0]}, 0, {at[1]})\n' + "\n".join(lines))
        return name

    def npc(self, parent: str, npc: str, at: tuple, look_at: tuple = (0, 0), pose: str = "", says: str = "", seat: str = "", in_scene: bool = False) -> None:
        """Eine Figur, die zu look_at schaut (beides relativ zur Gruppe)."""
        yaw = math.degrees(math.atan2(look_at[0] - at[0], look_at[1] - at[1]))
        raw = "data = " + self.ref("Resource", f"data/npcs/npc_{npc}.tres") + "\nuse_schedule = false"
        if pose:
            raw += f'\npose = &"{pose}"'
        if says:
            raw += f'\nsays = "{says}"'
        if in_scene:
            raw += "\nis_in_scene = true"
        if seat:  # freier Platz daneben (Npc.guest_seat): Name des Markers in derselben Gruppe
            raw += f'\nguest_seat = NodePath("../{seat}")'
        self.node(npc.title().replace("_", ""), parent, at, yaw, scene="scenes/npc/npc.tscn", raw=raw, links="guest_seat" if seat else "")

    def light(self, parent: str, name: str, at: tuple, lift: float, energy: float, reach: float) -> None:
        """Warmes, flackerndes Licht (Feuer, Fackel, Laterne)."""
        self.node(name, parent, at, kind="OmniLight3D", snap=False, lift=lift, raw="script = " + self.ref("Script", "scripts/effects/flicker_light.gd")
                  + f"\nlight_color = Color(1, 0.66, 0.34, 1)\nlight_energy = {energy}\nomni_range = {reach}")

    def location(self, name: str, at: tuple, radius: float) -> None:
        if radius not in self.shapes:
            self.shapes.append(radius)
        raw = "script = " + self.ref("Script", "scripts/world/quest_location.gd") + f'\nlocation_id = "{name}"'
        path = self.node(name.title().replace("_", "") + "Location", ".", at, kind="Area3D", raw=raw)
        self.nodes.append(f'[node name="CollisionShape3D" type="CollisionShape3D" parent="{path}"]\nshape = SubResource("Reach_{self.shapes.index(radius)}")')

    def save(self) -> None:
        head = ["[gd_scene format=3]", "\n".join(f'[ext_resource type="{kind}" path="res://{path}" id="{key}"]' for key, (kind, path) in self.externals.items())]
        head += [f'[sub_resource type="SphereShape3D" id="Reach_{i}"]\nradius = {radius}' for i, radius in enumerate(self.shapes)]
        root = f'[node name="{self.name.title().replace("_", "")}" type="Node3D"]\neditor_description = "{self.about} Erzeugt von tools/world/make_story_places.py."'
        path = os.path.join(ROOT, "scenes", "story", self.name + ".tscn")
        with open(path, "w", encoding="utf-8", newline="\n") as file:
            file.write("\n\n".join(head + [root] + self.nodes) + "\n")


def task(scene: Scene, parent: str, model: str, name: str, at: tuple, interaction: str, prompt: str, yaw: float = 0, **values) -> None:
    scene.node(name, parent, at, yaw, scene=TASKS + model + ".tscn", interaction_id=interaction, prompt_text=prompt, **values)


def around(direction: tuple, forward: float, side: float) -> tuple:
    """Ort (x, z), von der Mitte aus so weit in diese Richtung und so weit seitlich."""
    return direction[0] * forward - direction[1] * side, direction[1] * forward + direction[0] * side


# --- Kapitel 1: Die Taufe im Lager ------------------------------------------------------------------------------------------
# Die Ziele von main_1_4 der Reihe nach: 0 Eule, 1 hingehen, 2 Suppe, 3 Luca am Feuer, dann Filmszene «Nacht», 4–6 Fackeln,
# 7 Becher, 8 Pfadiname, dann Filmszene «Name», 9 Krawatte. Filmszenen: data/story/scenes/taufe_*.tres.

CAMP, CIRCLE = (-64, -82), (-104, -104)                     # Lager und Taufkreis: zwei flache Stellen im Fuchsenwald
TORCHES = (("Mut", (-76, -84)), ("Achtsamkeit", (-84, -95)), ("Freundschaft", (-95, -97)))
COMING = (0.79, 0.61)                                       # aus dieser Richtung kommt man in den Taufkreis
s = Scene("kapitel_1", "Orte zu Kapitel 1, Aufgabe «Die Taufe»: Lager im Fuchsenwald, Fackelweg und Taufkreis.")
camp_time = {"from_quest": "main_1_4", "from_step": 1, "until_quest": "main_1_4", "lingers_within": 90.0}


def step(first: int, last: int, *people: str) -> dict:
    """Vom Ziel first bis vor das Ziel last (99 = bis die Aufgabe erledigt ist); diese Leute sind so lange nicht im Dorf."""
    return {"from_quest": "main_1_4", "from_step": first, "until_quest": "main_1_4", "until_step": last, "replaces_npcs": ["npc_" + p for p in people]}


turn = s.group("Abzweigung", (-60.5, -31), **camp_time)
s.node("Wimpel", turn, (0, 0), 200, scene=PROPS + "pennant_pole.glb", snap=False, scale=0.8)
s.node("Tafel", turn, (1.6, 0.6), 0, scene=TASKS + "info_sign.tscn", title="Zum Lager",
       message="Hier hinein! Immer geradeaus zwischen den Tannen durch, bis zum Lagertor. Wer Hunger hat, riecht es schon.")
s.location("tauflager", CAMP, 11)
tents = s.group("Tauflager", CAMP, 13, **camp_time)
s.node("Lagertor", tents, (0.6, 11.4), 0, scene=BUILDINGS + "camp_gate.glb")
s.node("Feuerstelle", tents, (0, 0), scene=BUILDINGS + "feuerstelle.glb", snap=False)
s.node("Feuer", tents, (0, 0), scene="scenes/effects/fire.tscn", snap=False, lift=0.12)
s.light(tents, "Feuerlicht", (0, 0), 1.2, 3.4, 13.0)
for number, turned in enumerate((45, 135, 225, 315)):
    away = math.radians(turned)
    s.node(f"Sitz{number}", tents, (math.sin(away) * 2.7, math.cos(away) * 2.7), turned, scene=PROPS + "rest_log.glb")
task(s, tents, "task_camp_kitchen", "Kueche", (6.2, -5.4), "taufe_suppe", "Suppe umrühren", math.degrees(math.atan2(-6.2, 5.4)))
s.node("Gruppenzelt", tents, (-7.4, -5.6), math.degrees(math.atan2(7.4, 5.6)), scene=BUILDINGS + "tent_group.glb")
for number, spot in enumerate(((8.4, 2.6), (6.0, 7.6), (-8.2, 4.4), (-5.2, 8.4))):
    s.node(f"Zelt{number}", tents, spot, math.degrees(math.atan2(-spot[0], -spot[1])), scene=BUILDINGS + "tent_2p.glb")
s.node("Wimpelkette", tents, (-0.6, -8.6), 0, scene=BUILDINGS + "pennant_line.glb")
s.node("Holz", tents, (2.8, -7.0), -20, scene=BUILDINGS + "woodpile.glb")
people = s.group("LagerLeute", CAMP, **step(1, 4, "luca", "ayla", "jonas", "mia", "noa"))
seat = lambda turned, side: around((math.sin(math.radians(turned)), math.cos(math.radians(turned))), 2.7, side)
s.npc(people, "luca", seat(45, 0.5), pose="sit_bench", says="Hoi! Schön, dass du da bist. Hilf zuerst Ayla in der Küche, dann halte ich dir hier einen Platz frei.", seat="Platz", in_scene=True)
s.node("Platz", people, seat(45, -0.5), 45, kind="Marker3D")
s.npc(people, "ayla", (4.7, -5.3), (6.2, -5.4), says="Rühr du mal, sonst brennt es an! Ich suche noch das Salz. Oder war das der Zucker?", in_scene=True)
s.npc(people, "mia", seat(135, 0.5), pose="sit_bench", says="Ich darf heute so lange aufbleiben, wie ich will. Fast.", in_scene=True)
s.npc(people, "jonas", seat(225, 0.5), pose="sit_bench", says="Ich habe die Zelte abgespannt. Mit meiner Schnur. Sie halten sogar.", in_scene=True)
s.npc(people, "noa", seat(315, 0.0), pose="sit_bench", says="Pst. Ich weiss, was nachher passiert. Ich sage aber nichts.", in_scene=True)
for number, (word, spot) in enumerate(TORCHES):
    place = s.group("Fackel" + word, spot, 3, **camp_time)
    s.node("Stein", place, (0, 0), 30 * number, scene="assets/models/kits/kit_stein_pillar.glb", snap=False, scale=0.8)
    s.node("Fackel", place, (0, 0), scene=ITEMS + "fackel.glb", snap=False, lift=1.16, scale=1.9)
    task(s, place, "task_point", "Anzuenden", (0, 0), "taufe_" + word.lower(), "Fackel anzünden")
    flame = s.group("Flamme" + word, spot, 2, **{**camp_time, "from_step": 5 + number})
    s.node("Flamme", flame, (0, 0), scene="scenes/effects/flame.tscn", snap=False, lift=1.74, scale=0.55)
    s.light(flame, "Licht", (0, 0), 2.0, 2.6, 9.0)
for (person, says), (word, spot), last in zip((("jonas", "Meine Schnur hält die Fackel fest. Und falls du zitterst: Das ist die Kälte. Ganz sicher."),
                                              ("ayla", "Hörst du den Bach? Und den Wind? Wer still ist, hört den ganzen Wald."),
                                              ("noa", "Du hast mich gesehen. Gut so. Heute wollte ich, dass man mich sieht.")), TORCHES, (6, 7, 9)):
    guard = s.group("Bei" + word, (spot[0] + 1.1, spot[1] - 0.9), 2, **step(4, last, person))
    s.npc(guard, person, (0, 0), (2.4, 2.0), says=says, in_scene=True)
    s.node("Laterne", guard, (0.5, -0.3), scene=ITEMS + "laterne_hand.glb", snap=False, lift=0.37)
    s.light(guard, "Laternenlicht", (0.5, 0), 0.6, 1.1, 5.0)
ring = s.group("Taufkreis", CIRCLE, 10, **camp_time)
s.node("Feuerstelle", ring, (0, 0), scene=BUILDINGS + "feuerstelle.glb", snap=False, scale=1.3)
s.node("Stein", ring, around(COMING, 3.3, 0), 20, scene="assets/models/kits/kit_stein_pillar.glb", snap=False, scale=0.85)
task(s, ring, "task_point", "Becher", around(COMING, 3.3, 0), "taufe_becher", "Taufbecher trinken")
for number, turned in enumerate((150, 210, 270)):
    away = math.radians(turned)
    s.node(f"Sitz{number}", ring, (math.sin(away) * 4.6, math.cos(away) * 4.6), turned, scene=PROPS + "rest_log.glb")
ringfire = s.group("Ratsfeuer", CIRCLE, 3, **{**camp_time, "from_step": 4})
s.node("Feuer", ringfire, (0, 0), scene="scenes/effects/fire.tscn", snap=False, lift=0.15, scale=1.4)
s.light(ringfire, "Licht", (0, 0), 1.4, 4.0, 14.0)
cup = s.group("Taufbecher", CIRCLE, 2, **step(1, 8))
s.node("Becher", cup, around(COMING, 3.3, 0), 40, scene=ITEMS + "kraeutertee.glb", snap=False, lift=0.94, scale=1.5)
# Rund ums Feuer; der Winkel zählt ab der Richtung, aus der man kommt. Dort bleibt es offen.
before = {guest: around(COMING, 3.5 * math.cos(math.radians(angle)), 3.5 * math.sin(math.radians(angle)))
          for guest, angle in {"eule": 32, "noa": 66, "luca": 98, "ayla": 130, "mia": -46, "vreni": -80, "jonas": -114}.items()}
lines = {"vreni": "Ich bringe nur den Kuchen. Und ja, ich habe auch einmal so einen Becher getrunken.", "luca": "Du machst das super. Nur noch der Becher!",
         "mia": "Ich bin ganz, ganz still.", "jonas": "Drei Fackeln. Ich habe mitgezählt.", "ayla": "Der Tee ist von mir. Der Honig ist von Mia. Entschuldigung."}
for name, first, guests in (("Runde", 4, ("eule", "vreni", "luca", "mia")), ("RundeJonas", 6, ("jonas",)), ("RundeAyla", 7, ("ayla",))):
    group = s.group(name, CIRCLE, 3, **step(first, 9, *guests))
    for guest in guests:
        s.npc(group, guest, before[guest], around(COMING, 5.5, 0), says=lines.get(guest, ""), in_scene=True)
party = s.group("Jubel", CIRCLE, 3, **{**step(9, 99, *before), "lingers_within": 60.0})
cheers = {"eule": "", "vreni": "Das kommt heute noch auf eine Postkarte. In ganz grossen Buchstaben.", "luca": "Der Name passt. Ich hätte denselben genommen!",
          "mia": "Ich weiss auch schon, wie ich einmal heisse. Es ist aber geheim.", "jonas": "Ich habe deinen Namen schon ins Lagerbuch geschrieben. Mit Datum.",
          "ayla": "Es gibt noch Suppe. Für frisch Getaufte zuerst!", "noa": "Dein Name klingt gut, wenn man ihn flüstert."}
for guest, spot in before.items():
    s.npc(party, guest, spot, around(COMING, 5.5, 0), says=cheers[guest], in_scene=True)
s.node("Applaus", party, (0, 0), kind="Node3D", snap=False, raw="script = " + s.ref("Script", "scripts/story/story_cheer.gd"))
night = s.group("Nacht", (-84, -93), 2, **{**camp_time, "from_step": 4})
s.node("Himmel", night, (0, 0), kind="Node3D", snap=False, raw="script = " + s.ref("Script", "scripts/story/story_night.gd")
       + "\nradius = 62.0\nweather = " + s.ref("Resource", "data/weather/sonnig.tres"))
s.save()

# --- Kapitel 4: Wölfe am Samstag ------------------------------------------------------------------------------------------

s = Scene("kapitel_4", "Orte zu Kapitel 4 «Wölfe am Samstag».")
task(s, ".", "task_point", "Anschlag", (6.6, 121), "rudel_zettel", "Zettel aufhängen", only_when_needed=True)
note = s.group("Zettel", (7.72, 121.4), from_quest="main_4_1", from_step=3)
s.node("Text", note, (0, 0), -90, kind="Label3D", snap=False, lift=1.25,
       raw="script = " + s.ref("Script", "scripts/world/world_label.gd") + '\npixel_size = 0.0022\ndouble_sided = false\nmodulate = Color(0.45, 0.1, 0.05, 1)\noutline_size = 0\ntext = "Wolfsrudel!\nSamstag, 14 Uhr,\nbeim Falkennest"\nfont_size = 40')
task(s, ".", "task_point", "Wimpelmast", (6.4, -11.2), "rudel_wimpel", "Wimpel hissen", only_when_needed=True)
mast = s.group("Rudelwimpel", (6.4, -11.2), from_quest="main_4_2", from_step=3)
s.node("Mast", mast, (0, 0), 200, scene=PROPS + "pennant_pole.glb", snap=False, scale=0.75)
pack = s.group("Rudel", (-4.6, -7.4), 4, from_quest="main_4_3", until_quest="main_4_5", replaces_npcs=["npc_mia", "npc_jonas"])
s.npc(pack, "mia", (-1.1, -0.9), (0.6, 1.4), says="Wir sind ein Rudel! Darf ich vorne gehen?")
s.npc(pack, "jonas", (-1.5, 0.8), (0.8, 0.6), says="Ich habe Schnur dabei. Und ein Ersatzgwunderli. Und Schnur.")
first = s.group("NoaUebung", (-3.4, -7.9), from_quest="main_4_3", until_quest="main_4_3", until_step=3, replaces_npcs=["npc_noa"])
s.npc(first, "noa", (0, 0), (-1.2, 0.8), says="Wann kommt der Wald?")
back = s.group("NoaZurueck", (-3.4, -7.9), from_quest="main_4_4", from_step=3, until_quest="main_4_5", replaces_npcs=["npc_noa"])
s.npc(back, "noa", (0, 0), (-1.2, 0.8), says="Das nächste Mal sage ich, wohin ich gehe. Aber es war ein sehr gutes Versteck.")
crumbs = s.group("Spur1", (-24.5, -20.4), from_quest="main_4_3", from_step=3, until_quest="main_4_4", until_step=99)
task(s, crumbs, "task_crumbs", "Kruemel", (0, 0), "spur_kruemel", "Krümel anschauen")
yarn = s.group("Spur2", (-45, -27), from_quest="main_4_3", from_step=3, until_quest="main_4_4", until_step=99)
task(s, yarn, "task_yarn", "Faden", (0, 0), "spur_faden", "Faden anschauen")
hideout = s.group("Versteck", (-59, -17), 4, from_quest="main_4_3", from_step=3, until_quest="main_4_4", until_step=3, replaces_npcs=["npc_noa"])
s.node("Aeste1", hideout, (-1.0, 0.7), 35, scene=PROPS + "fallen_branches.glb", scale=1.2)
s.node("Aeste2", hideout, (1.1, 0.9), 140, scene=PROPS + "fallen_branches.glb", scale=1.2)
s.npc(hideout, "noa", (0, 0), (0.4, 3), "sit_ground", "Psst! Ich bin ein Fuchs.")
s.save()

# --- Kapitel 5: Über die Schlucht -----------------------------------------------------------------------------------------

s = Scene("kapitel_5", "Orte zu Kapitel 5 «Über die Schlucht»: Bauplatz der Hängebrücke und die Einweihung.")
s.node("Haengebruecke", ".", (59.0, -322), kind="Marker3D",
       raw="script = " + s.ref("Script", "scripts/building/community_site.gd") + "\nbuilding = " + s.ref("Resource", "data/buildings/haengebruecke.tres"))
task(s, ".", "task_point", "Messpunkt", (57.6, -324.2), "schlucht_messen", "Schlucht ausmessen", only_when_needed=True)
s.location("schlucht_ost", (82.5, -322), 4)
party = s.group("Einweihung", (53.9, -322), 6, from_quest="main_5_4", until_quest="main_5_4", lingers_within=60.0,
                replaces_npcs=["npc_eule", "npc_gubler", "npc_zbinden_father", "npc_luca", "npc_mia", "npc_jonas", "npc_noa"])
s.npc(party, "eule", (1.2, -2.9), (4, 0), says="Dreissig Jahre habe ich diese Schlucht nur von hier aus angeschaut.")
s.npc(party, "gubler", (0.4, 2.9), (4, 0), says="Vierzig Wandernde am Tag, vorsichtig gerechnet. Und ein Kaffee pro Person …")
s.npc(party, "zbinden_father", (-0.9, 2.2), (4, 0), says="Die Balken halten. Ich habe sie dreimal nachgezählt.")
s.npc(party, "luca", (-0.4, -2.2), (4, 0), says="Wer zuerst drüben ist!")
s.npc(party, "mia", (2.6, 2.4), (5, 0), says="Darf ich hüpfen? Nur einmal?")
s.npc(party, "jonas", (2.4, -2.0), (5, 0), says="Vierundsechzig Bretter. Ich habe gezählt.")
s.npc(party, "noa", (1.6, 1.7), (5, 0), says="Unten sieht man das Wasser. Ganz weit unten.")
ribbon = s.group("Band", (57.4, -322), from_quest="main_5_4", until_quest="main_5_4", until_step=1)
task(s, ribbon, "task_ribbon", "Band", (0, 0), "bruecke_band", "Band durchschneiden", 90)
s.save()

# --- Kapitel 6: Der vergessene Pfad ---------------------------------------------------------------------------------------

s = Scene("kapitel_6", "Orte zu Kapitel 6 «Der vergessene Pfad»: Geröll, Steinmännchen, Ruine Hohenfels mit Rätsel, Nebel.")
s.location("alter_weg", (196, -298), 7)
for number, spot, turn in ((1, (205.4, -298.9), 10), (2, (208.4, -296.9), 80), (3, (211.4, -298.2), 200)):
    heap = s.group(f"Geroell{number}", spot, until_quest="main_6_1", until_step=number + 1)
    task(s, heap, "task_rockfall", "Steine", (0, 0), f"steinschlag_{number}", "Geröll wegräumen", turn)
for number, spot, model, step in ((1, (253, -298.4), "cairn_a", 1), (2, (343.5, -321), "cairn_c", 2)):
    task(s, ".", "task_point", f"Steinplatz{number}", spot, f"steinmann_{number}", "Steinmännchen bauen", only_when_needed=True)
    cairn = s.group(f"Steinmann{number}", spot, from_quest="main_6_2", from_step=step)
    s.node("Model", cairn, (0, 0), 40 * number, scene=f"assets/models/places/{model}.glb", snap=False)
s.location("nebelgrat", (360, -358), 7)
s.location("hohenfels", (RUIN[0], RUIN[1] + 5), 5)
task(s, ".", "task_inscription", "Inschrift", (RUIN[0] + 1.8, RUIN[1] - 5.6), "hohenfels_inschrift", "Inschrift lesen")
for name, sign, at in (("Adler", "adler", (-3.4, -0.4)), ("Wasser", "wasser", (3.8, -2.6)), ("Tanne", "tanne", (4.4, 2.4)), ("Sonne", "sonne", (-3.6, 3.4))):
    yaw = math.degrees(math.atan2(-at[0], -at[1]))
    s.node("Stein" + name, ".", (RUIN[0] + at[0], RUIN[1] + at[1]), yaw, scene=TASKS + "riddle_stone.tscn", interaction_id="stein_" + sign,
           prompt_text="Stein drücken", raw="sign_picture = " + s.ref("Texture2D", f"assets/icons/signs/zeichen_{sign}.png"))
task(s, ".", "task_chest", "Truhe", (RUIN[0] - 5.4, RUIN[1] - 5.2), "hohenfels_truhe", "Truhe öffnen", 47)
fog = s.node("Nebel", ".", (402, -418), kind="Node3D", raw="script = " + s.ref("Script", "scripts/world/fog_zone.gd") + '\nradius = 92.0\nheight = 13.0\ndensity = 0.045\nthins_after_quest = "main_6_4"')
for number, height in enumerate((12.0, 14.5)):
    s.nodes.append(f'[node name="Nebelmeer{number}" type="MeshInstance3D" parent="{fog}"]\nposition = Vector3(0, {height}, 0)\nrotation_degrees = Vector3(0, {number * 77}, 0)\ncast_shadow = 0\nmesh = {s.ref("Resource", "assets/materials/effects/fog_sheet.tres")}')
s.save()

# --- Kapitel 7: Das Sternenlager ------------------------------------------------------------------------------------------

s = Scene("kapitel_7", "Orte zu Kapitel 7 «Das Sternenlager»: Lagerbuch, geschmückte Festwiese, Laternenweg.")
book = s.group("LagerbuchTisch", (-3.6, -8.6), from_quest="main_7_1", until_quest="main_7_1", until_step=2)
task(s, book, "task_table", "Tisch", (0, 0), "lagerbuch_foto", "Im Lagerbuch blättern", 200)
s.node("Buch", book, (0, 0), 200, scene=ITEMS + "lagerbuch.glb", snap=False, lift=0.86, scale=1.5)
for name, spot, prompt in (("wimpel", (-6.4, -2.6), "Wimpel aufhängen"), ("holz", (0, 0), "Feuerstoss schichten"), ("tische", (6.6, 1.2), "Tische decken")):
    task(s, ".", "task_point", "Fest" + name.title(), (FEST[0] + spot[0], FEST[1] + spot[1]), "fest_" + name, prompt, only_when_needed=True)
near = {"until_quest": "main_7_5", "lingers_within": 80.0}
flags = s.group("Wimpelschmuck", FEST, 10, from_quest="main_7_3", from_step=1, **near)
for number, (at, yaw) in enumerate((((-6.2, -4.2), 55), ((-6.8, 3.4), 118), ((6.4, -4.6), 125), ((0, -5.6), 0))):
    s.node(f"Wimpel{number}", flags, at, yaw, scene=BUILDINGS + "pennant_line.glb")
s.node("Mast", flags, (7.8, -2.2), 210, scene=PROPS + "pennant_pole.glb")
wood = s.group("Feuerstoss", FEST, from_quest="main_7_3", from_step=2, **near)
s.node("Feuerstelle", wood, (0, 0), scene=BUILDINGS + "feuerstelle.glb", snap=False, scale=1.5)
for number, turn in enumerate((90, 210, 330)):
    away = math.radians(turn)
    s.node(f"Sitz{number}", wood, (math.sin(away) * 3.0, math.cos(away) * 3.0), turn, scene=PROPS + "rest_log.glb")
tables = s.group("Festtische", (FEST[0] + 6.6, FEST[1] + 1.8), from_quest="main_7_3", from_step=3, **near)
for number, z in enumerate((-1.1, 1.4)):
    s.node(f"Tisch{number}", tables, (0, z), 90, scene=BUILDINGS + "picnic_table.glb")
    for item, dx, dz in (("zopf", -0.1, -0.5), ("bratfisch", 0.1, 0.1), ("beerenkompott", -0.12, 0.55)):
        s.node(f"{item.title()}{number}", tables, (dx, z + dz), 90 + 30 * number, scene=ITEMS + item + ".glb", snap=False, lift=0.77, scale=1.2)
ready = s.group("LaterneBereit", (RUIN[0], RUIN[1] + 0.6), from_quest="main_7_4", until_quest="main_7_4", until_step=1)
task(s, ready, "task_point", "Anzuenden", (0, 0), "laterne_anzuenden", "Laterne anzünden")
s.node("Sockel", ready, (0, 0), scene="assets/models/kits/kit_stein_pillar.glb", snap=False)
s.node("Laterne", ready, (0, 0), scene=ITEMS + "laterne_hand.glb", snap=False, lift=1.46)
way = {"from_quest": "main_7_4", "from_step": 1, "until_quest": "main_7_4"}
ridge = s.group("AmGrat", (356.6, -353), replaces_npcs=["npc_rueegg"], **way)
s.npc(ridge, "rueegg", (0, 0), (6, -6), says="Geh nur. Ich leuchte dir den Rücken.")
s.node("Fackel", ridge, (1.1, -0.6), scene=TASKS + "lantern.tscn")
gate = s.group("AnDerBruecke", (51.4, -325.2), replaces_npcs=["npc_zbinden_father", "npc_zbinden_mother", "npc_zbinden_kid"], **way)
s.npc(gate, "zbinden_father", (0, 0), (2, 3), says="Wie damals. Genau wie damals.")
s.npc(gate, "zbinden_mother", (-1.3, 0.2), (1, 3), says="Wir kommen gleich nach, sobald die Kühe versorgt sind!")
s.npc(gate, "zbinden_kid", (0.9, 1.0), (1.4, 3), says="Darf ich sie einmal halten? Nur ganz kurz?")
s.location("festwiese", FEST, 7)
guests = ["eule", "vreni", "gisler", "imhof", "rueegg", "gubler", "zbinden_father", "zbinden_mother", "zbinden_kid", "luca", "ayla", "mia", "jonas", "noa"]
lines = {"eule": "Hörst du? So klingt ein ganzes Tal.", "vreni": "Ich wusste es, als du mit dem staubigen Lagerbuch vom Estrich kamst.",
         "gisler": "Der Zopf ist für alle. Das zweite Stück auch.", "imhof": "Die Vorhänge vom Heim sind jetzt Festdecken. Praktisch, nicht?",
         "rueegg": "Der Wald schläft. Er hat gesagt, wir dürfen etwas lauter sein.", "gubler": "Kein einziges Auto auf dieser Wiese. Schön, oder?",
         "zbinden_father": "Meine Kühe hören mit. Bis hinauf auf die Alp.", "zbinden_mother": "Nächstes Mal bringe ich Käse für hundert Leute mit.",
         "zbinden_kid": "Ich schlafe heute im Zelt! Ich schlafe heute gar nicht!", "luca": "Du spielst, ich singe. Oder umgekehrt, wenn dir deine Ohren lieb sind.",
         "ayla": "Das ist das Lied aus dem Lagerbuch. Ich habe Gänsehaut.", "mia": "Wenn ich gross bin, trage ich die Laterne!",
         "jonas": "Sechsundsiebzig Sterne. Bis jetzt.", "noa": "Der grosse Stern dort ist meiner."}
crowd = s.group("Gaeste", FEST, from_quest="main_7_5", until_quest="main_7_5", lingers_within=80.0, replaces_npcs=["npc_" + g for g in guests])
for number, guest in enumerate(guests):
    angle = math.tau * (number + 0.5) / len(guests)
    sits = guest in ("luca", "ayla", "mia", "jonas", "noa", "zbinden_kid")
    reach = 4.2 if sits else 5.2
    s.npc(crowd, guest, (math.sin(angle) * reach, math.cos(angle) * reach), pose="sit_ground" if sits else "", says=lines[guest])
s.node("Gitarre", crowd, (1.9, 2.2), 40, scene=TASKS + "song_spot.tscn")
unlit = s.group("FeuerAnzuenden", FEST, from_quest="main_7_5", until_quest="main_7_5", until_step=1)
task(s, unlit, "task_point", "Anzuenden", (0, 0), "fest_feuer", "Feuer mit der Laterne anzünden")
fire = s.group("Festfeuer", FEST, from_quest="main_7_5", from_step=1, **near)
s.node("Feuer", fire, (0, 0), scene="scenes/effects/fire.tscn", snap=False, lift=0.15, scale=1.6)
s.node("Licht", fire, (0, 0), kind="OmniLight3D", snap=False, lift=1.4,
       raw="script = " + s.ref("Script", "scripts/effects/flicker_light.gd") + "\nlight_color = Color(1, 0.62, 0.3, 1)\nlight_energy = 4.0\nomni_range = 14.0")
star = s.group("SternenlaterneAufDemHuegel", (28.6, -12.2), 2, from_quest="main_7_5", from_step=99)
s.node("Sockel", star, (0, 0), scene="assets/models/kits/kit_stein_pillar.glb", snap=False)
s.node("Laterne", star, (0, 0), scene="scenes/effects/star_lantern.tscn", snap=False, lift=1.46)
s.save()
print("scenes/story/kapitel_1 und kapitel_4 … kapitel_7 geschrieben.")
