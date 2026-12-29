# Schreibt Orte der Geschichte: die Taufplätze der Lager (scenes/camp/taufplatz*.tscn) und alles ab Kapitel 4 (scenes/story/kapitel_4.tscn …
# kapitel_7.tscn; sie hängen in tannental.tscn).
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
    def __init__(self, name: str, about: str, folder: str = "story", script: str = "") -> None:
        self.name, self.about, self.folder, self.script = name, about, folder, script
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

    def npc(self, parent: str, npc: str, at: tuple, look_at: tuple = (0, 0), pose: str = "", says: str = "", seat: str = "", in_scene: bool = False,
            daily: bool = False) -> None:
        """Eine Figur, die zu look_at schaut (beides relativ zur Gruppe). daily = sie lebt nach ihrem Tagesplan."""
        yaw = math.degrees(math.atan2(look_at[0] - at[0], look_at[1] - at[1]))
        raw = "data = " + self.ref("Resource", f"data/npcs/npc_{npc}.tres") + ("" if daily else "\nuse_schedule = false")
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
        script = "\nscript = " + self.ref("Script", self.script) if self.script else ""
        head = ["[gd_scene format=3]", "\n".join(f'[ext_resource type="{kind}" path="res://{path}" id="{key}"]' for key, (kind, path) in self.externals.items())]
        head += [f'[sub_resource type="SphereShape3D" id="Reach_{i}"]\nradius = {radius}' for i, radius in enumerate(self.shapes)]
        root = f'[node name="{self.name.title().replace("_", "")}" type="Node3D"]\neditor_description = "{self.about} Erzeugt von tools/world/make_story_places.py."' + script
        path = os.path.join(ROOT, "scenes", self.folder, self.name + ".tscn")
        with open(path, "w", encoding="utf-8", newline="\n") as file:
            file.write("\n\n".join(head + [root] + self.nodes) + "\n")


def task(scene: Scene, parent: str, model: str, name: str, at: tuple, interaction: str, prompt: str, yaw: float = 0, **values) -> None:
    scene.node(name, parent, at, yaw, scene=TASKS + model + ".tscn", interaction_id=interaction, prompt_text=prompt, **values)


def around(direction: tuple, forward: float, side: float) -> tuple:
    """Ort (x, z), von der Mitte aus so weit in diese Richtung und so weit seitlich."""
    return direction[0] * forward - direction[1] * side, direction[1] * forward + direction[0] * side


# --- Die Taufe am letzten Abend eines Lagers (E-144) ------------------------------------------------------------------------
# Ein Taufplatz steht beim Lager der Person, die getauft wird (scripts/camp/camp_baptism.gd). Mitte = Ratsfeuer, +z zeigt zum
# Lager; dessen Mitte liegt camp_rules.baptism_distance entfernt. Es gibt ihn einmal pro Gastgeber, denn überall ist jemand
# anderes dabei. Die Ziele von camp_taufe der Reihe nach: 0 ans Lagerfeuer setzen, dann Filmszene «Nacht», 1–3 Fackeln,
# 4 Becher, 5 Pfadiname, dann Filmszene «Name», 6 Eule. Filmszenen: data/story/scenes/taufe_*.tres.

TORCHES = (("Mut", (2.5, 28)), ("Achtsamkeit", (-2.5, 19)), ("Freundschaft", (1.5, 10)))
COMING = (0, 1)                                             # aus dieser Richtung kommt man in den Taufkreis
STONE = around(COMING, 3.3, 0)


def baptism(name: str, about: str, helpers: tuple, guests: dict, cheers: dict) -> None:
    """Schreibt scenes/camp/<name>.tscn.
    helpers: zu jeder Fackel (Person, was sie sagt). Die ersten zwei gehen danach in die Runde, die dritte kommt erst zum Jubel.
    guests: Person → (Winkel in der Runde, was sie vor der Taufe sagt). Der Winkel zählt ab COMING; dort bleibt es offen.
    cheers: Person → was sie danach sagt."""
    s = Scene(name, about, folder="camp", script="scripts/camp/baptism_site.gd")
    all_night = {"from_quest": "camp_taufe", "from_step": 1, "until_quest": "camp_taufe", "lingers_within": 26.0}

    def step(first: int, last: int, *people: str) -> dict:
        """Vom Ziel first bis vor das Ziel last (99 = bis zum Schluss); diese Leute sind so lange nirgends sonst."""
        return {"from_quest": "camp_taufe", "from_step": first, "until_quest": "camp_taufe", "until_step": last, "replaces_npcs": ["npc_" + p for p in people]}

    for number, (word, spot) in enumerate(TORCHES):
        place = s.group("Fackel" + word, spot, 3, **all_night)
        s.node("Stein", place, (0, 0), 30 * number, scene="assets/models/kits/kit_stein_pillar.glb", snap=False, scale=0.8)
        s.node("Fackel", place, (0, 0), scene=ITEMS + "fackel.glb", snap=False, lift=1.16, scale=1.9)
        task(s, place, "task_point", "Anzuenden", (0, 0), "taufe_" + word.lower(), "Fackel anzünden")
        flame = s.group("Flamme" + word, spot, 2, **{**all_night, "from_step": 2 + number})
        s.node("Flamme", flame, (0, 0), scene="scenes/effects/flame.tscn", snap=False, lift=1.74, scale=0.55)
        s.light(flame, "Licht", (0, 0), 2.0, 2.6, 9.0)
    for (person, says), (word, spot), last in zip(helpers, TORCHES, (3, 4, 6)):
        guard = s.group("Bei" + word, (spot[0] + 1.1, spot[1] - 0.9), 2, **step(1, last, person))
        s.npc(guard, person, (0, 0), (0.6, 3.0), says=says, in_scene=True)
        s.node("Laterne", guard, (0.5, -0.3), scene=ITEMS + "laterne_hand.glb", snap=False, lift=0.37)
        s.light(guard, "Laternenlicht", (0.5, 0), 0.6, 1.1, 5.0)
    ring = s.group("Taufkreis", (0, 0), 10, **all_night)
    s.node("Feuerstelle", ring, (0, 0), scene=BUILDINGS + "feuerstelle.glb", snap=False, scale=1.3)
    s.node("Stein", ring, STONE, 20, scene="assets/models/kits/kit_stein_pillar.glb", snap=False, scale=0.85)
    task(s, ring, "task_point", "Becher", STONE, "taufe_becher", "Taufbecher trinken")
    for number, turned in enumerate((112, 180, 248)):
        away = math.radians(turned)
        s.node(f"Sitz{number}", ring, (math.sin(away) * 4.9, math.cos(away) * 4.9), turned, scene=PROPS + "rest_log.glb")
    s.node("Feuer", ring, (0, 0), scene="scenes/effects/fire.tscn", snap=False, lift=0.15, scale=1.4)
    s.light(ring, "Licht", (0, 0), 1.4, 4.0, 14.0)
    cup = s.group("Taufbecher", (0, 0), 2, **step(1, 5))
    s.node("Becher", cup, STONE, 40, scene=ITEMS + "kraeutertee.glb", snap=False, lift=0.94, scale=1.5)

    spots = {guest: around(COMING, 3.5 * math.cos(math.radians(angle)), 3.5 * math.sin(math.radians(angle))) for guest, (angle, _) in guests.items()}
    late = {helpers[0][0]: 3, helpers[1][0]: 4, helpers[2][0]: 99}
    at_once = [guest for guest in guests if guest not in late]
    for title, first, people in [("Runde", 1, at_once)] + [("Runde" + p.title(), late[p], [p]) for p in guests if late.get(p, 99) < 99]:
        group = s.group(title, (0, 0), 3, **step(first, 6, *people))
        for guest in people:
            s.npc(group, guest, spots[guest], around(COMING, 5.5, 0), says=guests[guest][1], in_scene=True)
    party = s.group("Jubel", (0, 0), 3, **{**step(6, 99, *guests), "lingers_within": 26.0})
    for guest, spot in spots.items():
        s.npc(party, guest, spot, around(COMING, 5.5, 0), says=cheers.get(guest, ""), in_scene=True)
    s.node("Applaus", party, (0, 0), kind="Node3D", snap=False, raw="script = " + s.ref("Script", "scripts/story/story_cheer.gd"))
    # Hinter dem Feuer: Wer danach ins Lager zurückgeht, lässt die Nacht hinter sich.
    night = s.group("Nacht", (0, -6), 2, **{**all_night, "lingers_within": 32.0})
    s.node("Himmel", night, (0, 0), kind="Node3D", snap=False, raw="script = " + s.ref("Script", "scripts/story/story_night.gd")
           + "\nradius = 75.0\nweather = " + s.ref("Resource", "data/weather/sonnig.tres"))
    s.save()


baptism("taufplatz", "Taufplatz für ein Lager mit der Falkennest: Fackelweg und Ratsfeuer.",
        (("jonas", "Meine Schnur hält die Fackel fest. Und falls du zitterst: Das ist die Kälte. Ganz sicher."),
         ("ayla", "Hörst du den Wind? Wer still ist, hört das ganze Land."),
         ("noa", "Du hast mich gesehen. Gut so. Heute wollte ich, dass man mich sieht.")),
        {"eule": (32, ""), "noa": (66, ""), "luca": (98, "Du machst das super. Nur noch der Becher!"),
         "ayla": (130, "Der Tee ist von mir. Der Honig ist von Mia. Entschuldigung."), "mia": (-46, "Ich bin ganz, ganz still."),
         "vreni": (-80, "Ich bringe nur den Kuchen. Und ja, ich habe auch einmal so einen Becher getrunken."),
         "jonas": (-114, "Drei Fackeln. Ich habe mitgezählt.")},
        {"vreni": "Das kommt heute noch auf eine Postkarte. In ganz grossen Buchstaben.", "luca": "Der Name passt. Ich hätte denselben genommen!",
         "mia": "Ich weiss auch schon, wie ich einmal heisse. Es ist aber geheim.", "jonas": "Ich habe deinen Namen schon ins Lagerbuch geschrieben. Mit Datum.",
         "ayla": "Es gibt noch Suppe. Für frisch Getaufte zuerst!", "noa": "Dein Name klingt gut, wenn man ihn flüstert."})

baptism("taufplatz_fuchsenrueti", "Taufplatz für die offenen Lager der Fuchsenrüti: Fackelweg und Ratsfeuer.",
        (("kiwi", "Ich habe dich kommen gehört. Du mich nicht, oder? Schritt für Schritt, du kannst das."),
         ("moos", "Riechst du das? Nasses Moos und Harz. So riecht nur dieser Wald."),
         ("tinte", "Ich schreibe heute nichts auf. Manche Nächte merkt man sich auch so.")),
        {"eule": (32, ""), "tinte": (66, ""), "zimt": (98, "Zu uns kommen alle ohne Namen. Aber niemand geht ohne."),
         "moos": (130, "Der Tee ist von mir. Ohne Zwiebeln. Diesmal."), "pixel": (-46, "Den Stein habe ich gerade gestellt. Mit Wasserwaage."),
         "lio": (-80, "Ich schaue ganz genau zu. Beim nächsten Mal bin vielleicht ich dran."), "kiwi": (-114, "Ich stehe still. Schau, ich stehe wirklich still!")},
        {"zimt": "Willkommen im Kreis. Und egal, wo du später dazugehörst: Dein Name kommt mit.", "moos": "Jetzt gibt es Kartoffeln aus der Glut. Du zuerst!",
         "pixel": "Ich ritze deinen Namen in den Balken vom vierten Haus. Falls es je fertig wird.", "kiwi": "Dein Name lässt sich super durch den Wald rufen. Ich habe es ausprobiert!",
         "tinte": "Morgen schreibe ich ihn ins Lagerbuch. Mit der guten Tinte.", "lio": "Der passt so gut zu dir! Jetzt bin ich noch gespannter auf meinen."})


# --- Die Fuchsenrüti (E-145) ---------------------------------------------------------------------------------------------------
# Das Dorf der Pfadileute im Fuchsenwald: sechs Figuren, die leben wie Spielerinnen und Spieler. Ihre Häuser bestehen aus denselben
# Bauteilen wie die Heime. Boden, Wege und Bauschutz: Flächen «Fuchsen…» in make_world.py. Tagespläne: tools/data/make_player_npcs.py.
# Nebenan liegt der Platz ihrer offenen Lager (E-146); Zelte und Leute stellt dort der Server auf, solange jemand ein Lager besucht.

RUETI, RUETI_CAMP, RUETI_CIRCLE = (-122, 60), (-172, 62), (-217, 62)      # Mitten wie in make_world.py
HUT = "data/heim/blueprints/huette.json"


def rueti(x: float, z: float) -> tuple:
    """Ort im Dorf, von der Feuerstelle aus."""
    return RUETI[0] + x, RUETI[1] + z


def round_the_fire(angle: float, away: float, side: float = 0) -> tuple:
    """Ort rund ums Feuer: Winkel 0 = Süden, 90 = Osten; side = seitlich verschoben."""
    a = math.radians(angle)
    return rueti(math.sin(a) * away + math.cos(a) * side, math.cos(a) * away - math.sin(a) * side)


def spot(scene: Scene, name: str, at: tuple, yaw: float = 0) -> None:
    """Treffpunkt für die Tagespläne (NpcSpot); wer dort ist, schaut Richtung yaw."""
    scene.node("Ort" + name.title().replace("_", ""), ".", at, yaw, kind="Marker3D", raw="script = " + scene.ref("Script", "scripts/world/npc_spot.gd") + f'\nspot_id = "fr_{name}"')


def hut(scene: Scene, name: str, angle: float, swaps: dict, pieces: int = 0) -> None:
    """Ein Haus auf dem Kreis ums Feuer, die Türe zeigt zur Mitte. Dazu die Treffpunkte vor der Türe und drinnen."""
    away = 13.5
    raw = "script = " + scene.ref("Script", "scripts/story/story_room.gd") + f'\nplan = "res://{HUT}"\nseen_to = 190.0\nswaps = Dictionary[String, String]({{\n' \
        + ",\n".join(f'"{old}": "{new}"' for old, new in swaps.items()) + "\n})"
    if pieces:
        raw += f"\npiece_limit = {pieces}"
    scene.node("Haus" + name.title(), ".", round_the_fire(angle, away), angle, kind="Node3D", raw=raw + "\nmetadata/keep_clear_radius = 6.0")
    if not pieces:  # die Türe sitzt einen Meter neben der Hausmitte
        spot(scene, "tuer_" + name, round_the_fire(angle, away - 3.4, -1), angle + 180)
        spot(scene, "haus_" + name, round_the_fire(angle, away + 0.3, -0.6), angle + 180)
        spot(scene, "haus_" + name + "_2", round_the_fire(angle, away - 0.6, 1.6), angle + 180)


s = Scene("fuchsenrueti", "Die Fuchsenrüti, das Dorf der Pfadileute.", folder="world/places")
s.node("Feuerstelle", ".", RUETI, scene="scenes/buildings/feuerstelle.tscn", quest_interaction_id="feuer_fuchsenrueti", tended_by="npc_moos")
for number, angle in enumerate((90, 18, 162, 234, 306)):    # zwei Baumstämme für Gäste, drei für die Leute im Dorf
    if number < 2:
        s.node(f"Sitz{number}", ".", round_the_fire(angle, 3.0), angle + 180, scene=TASKS + "rest_log.tscn")
        continue
    s.node(f"Baumstamm{number}", ".", round_the_fire(angle, 3.0), angle, scene=PROPS + "rest_log.glb")
    for side in (0, 1):
        spot(s, f"feuer_{(number - 2) * 2 + side + 1}", round_the_fire(angle, 3.0, side - 0.5), angle + 180)

hut(s, "rot", 150, {"natur": "rot", "schindel": "ziegel"})
hut(s, "blau", 210, {"natur": "blau", "schindel": "schiefer", "rot": "blau"})
hut(s, "gruen", 30, {"natur": "gruen", "schindel": "moos"})
hut(s, "rohbau", 330, {"natur": "hell"}, pieces=16)
# Lios Zelt
s.node("Zelt", ".", rueti(0.5, 15.5), 180, scene="scenes/buildings/camp/tent_2p.tscn")
spot(s, "zelt", rueti(-1.7, 13.4), 180)

# Ankommen: Tafeln am Weg
s.node("Dorftafel", ".", rueti(17.5, -2.8), 90, scene=TASKS + "info_sign.tscn", title="Fuchsenrüti",
       message="Hier wohnen Zimt, Moos, Pixel, Kiwi, Tinte und Lio. Die Häuser haben sie selbst gebaut. Sie gehören zu keiner Abteilung und machen Lager für alle, die auch keine haben. Setz dich ans Feuer, du bist willkommen!")
s.node("Lagertafel", ".", rueti(11.5, -3.6), 0, scene="scenes/camp/camp_board.tscn", host_id="fuchsenrueti")
s.node("Vereinstafel", ".", rueti(8.6, -4.4), 20, scene="scenes/guilds/guild_board.tscn")
s.node("Uebungsposten", ".", rueti(10.5, 4.2), 190, scene=TASKS + "lesson_post.tscn", topic="draussen")
s.node("Knotentafel", ".", rueti(14, 4.6), 180, scene=TASKS + "knot_table.tscn")
s.node("Fahnenmast", ".", rueti(5.6, -5.4), scene="scenes/buildings/camp/flagpole.tscn")
s.node("Laterne", ".", rueti(15.5, 2.4), scene=PROPS + "lantern_post.glb")
s.node("Briefkasten", ".", rueti(17, 2.6), 90, scene=PROPS + "mailbox.glb")
s.node("Wegweiser", ".", (-64.2, 49.2), scene="scenes/world/landmarks/wegweiser.tscn",
       raw='destinations = Dictionary[String, Vector2]({\n"Fuchsenrüti": Vector2(-122, 60),\n"Falkennest": Vector2(0, -22),\n"Lindwil": Vector2(0, 115)\n})')

# Arbeiten und Essen
s.node("Kueche", ".", rueti(0, -8.6), 0, scene="assets/models/buildings/camp_kitchen.glb", raw="metadata/keep_clear_radius = 4.0")
s.node("Tisch1", ".", rueti(-4.6, -7.2), 20, scene="scenes/buildings/camp/picnic_table.tscn")
s.node("Tisch2", ".", rueti(4.4, 7.4), 75, scene="scenes/buildings/camp/picnic_table.tscn")
s.node("Werkbank", ".", rueti(-9.4, 6.4), 100, scene=TASKS + "workbench.tscn")
s.node("Saegebock", ".", rueti(-10.4, 9.6), 30, scene=PROPS + "sawhorse.glb")
s.node("Schubkarre", ".", rueti(-1.6, 9.8), 60, scene=PROPS + "wheelbarrow.glb")
s.node("Holzstapel", ".", rueti(-14.5, -4), 90, scene="assets/models/buildings/woodpile.glb")
s.node("Fass", ".", rueti(-12, -7.6), scene=PROPS + "barrel.glb")
s.node("Kiste", ".", rueti(-2.6, -9.6), 15, scene=PROPS + "crate.glb")
s.node("Bank", ".", round_the_fire(30, 10.6, 2.4), 30, scene=PROPS + "rest_log.glb")
s.node("Wimpel", ".", rueti(-17.5, 0), 90, scene="scenes/buildings/camp/pennant_line.tscn")

spot(s, "bank", round_the_fire(30, 10.6, 2.4), 210)
spot(s, "holz", rueti(-12.4, -3.6), 270)
spot(s, "holz_lio", rueti(-12.6, -5), 270)
spot(s, "pixel_hilfe", rueti(-3.2, 9.4), 310)
spot(s, "lager", rueti(-31, 3.4), 270)
for name, at in (("mitte_ost", (5.4, 1.4)), ("mitte_west", (-5.4, 0)), ("mitte_nord", (1.6, -5.6)), ("mitte_sued", (2.4, 5.8)), ("weg_west", (-19, 1)),
                 ("weg_ost", (24, 1)), ("weg_kurve", (38, 5)), ("wegende", (54, -8))):
    spot(s, name, rueti(*at))

for person, at, look_at in (("zimt", (9.6, -1.6), (12, 0)), ("moos", (0, -7.6), (0, -9)), ("pixel", (-6.2, 9), (-7, 11)), ("kiwi", (-9.4, -0.8), (0, 0)),
                            ("tinte", (-14, 5), (-20, 9)), ("lio", (13, 2.2), (20, 0))):
    s.npc(".", person, rueti(*at), rueti(*look_at), daily=True)

# Der Platz der offenen Lager und der Ratskreis: Hier wächst nichts, damit alles Platz hat (Zelte und Fackeln stellt der Server auf).
s.node("Lagerplatz", ".", RUETI_CAMP, kind="Marker3D", raw="metadata/keep_clear_radius = 14.0")
s.node("Lagerschild", ".", (RUETI_CAMP[0] + 14.5, RUETI_CAMP[1] - 3), 90, scene=TASKS + "info_sign.tscn", title="Lagerplatz",
       message="Hier stehen die Zelte, wenn die Fuchsenrüti ein Lager macht. Was gerade läuft, steht an der Lagertafel im Dorf.")
s.node("Ratskreis", ".", RUETI_CIRCLE, kind="Marker3D", raw="metadata/keep_clear_radius = 9.0")
for number, (_, torch) in enumerate(TORCHES):               # +z des Taufplatzes zeigt nach Osten zum Lager
    s.node(f"Lichtung{number}", ".", (RUETI_CIRCLE[0] + torch[1], RUETI_CIRCLE[1] - torch[0]), kind="Marker3D", raw="metadata/keep_clear_radius = 4.0")
s.location("fuchsenrueti", RUETI, 17)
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
print("scenes/camp/taufplatz*.tscn, scenes/world/places/fuchsenrueti.tscn und scenes/story/kapitel_4 … kapitel_7 geschrieben.")
