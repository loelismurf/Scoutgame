# Schreibt die Pfadileute der Fuchsenrüti (E-145): Figuren, die aussehen und leben wie Spielerinnen und Spieler.
#   data/npcs/npc_<name>.tres           wer sie sind und was sie sagen, samt Aussehen aus dem Baukasten der Spielfigur
#   data/npc_schedules/npc_<name>.tres  was sie wann tun; die Treffpunkte (NpcSpot) stehen in scenes/world/places/fuchsenrueti.tscn
# Ausführen: python tools/data/make_player_npcs.py   (danach darf man die Dateien auch im Editor ändern)
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")
RAIN = ["regen", "gewitter"]

# Name → Gruss, Aussehen (Nummern wie in data/looks/options.tres), Kleider, Tagesplan.
# Tagesplan: (ab Uhr, Treffpunkt ohne «fr_», Zwischenpunkte, Tätigkeit, was sie sagt, Bewegung[, nur bei diesem Wetter]). Treffpunkt leer = eigener Platz.
PEOPLE = {
    "zimt": {
        "greeting": "Hoi! Ich bin Zimt, und das ist die Fuchsenrüti. Wir sind keine Abteilung, nur ein paar Leute mit viel Platz und noch mehr Ideen.",
        "look": dict(body=1, face=1, skin=3, hair="locken", hair_color=1, eyes=1, uniform="rover"),
        "wears": dict(oberteil="pfadihemd_kurz", unterteil="wanderhose_kurz", schuhe="wanderschuhe", hals="krawatte", handgelenk="uhr"),
        "day": [(0, "haus_rot", [], "schläft", "Psst. Um diese Zeit schlafen sogar die Lagerleitungen.", ""),
                (6.5, "", ["tuer_rot"], "schreibt das Programm", "Das nächste Lager steht schon an der Tafel. Mitmachen darf, wer noch keine Abteilung hat.", ""),
                (12, "feuer_1", ["mitte_ost"], "isst Zmittag", "Setz dich! Hier isst niemand allein.", "sit_bench"),
                (13, "", ["mitte_ost"], "schreibt das Programm", "", ""),
                (15.5, "pixel_hilfe", ["mitte_ost"], "hilft beim Hausbau", "Jedes Haus hier haben wir selbst gebaut. Mit denselben Teilen, die du auch hast.", "hammer"),
                (18.5, "feuer_1", [], "sitzt am Feuer", "Am Feuer planen wir die Lager. Die besten Ideen kommen beim dritten Tee.", "sit_bench"),
                (18.5, "haus_rot", ["tuer_rot"], "wartet den Regen ab", "Bei Regen planen wir drinnen. Komm herein!", "", RAIN),
                (22, "haus_rot", ["tuer_rot"], "schläft", "Psst. Um diese Zeit schlafen sogar die Lagerleitungen.", "")]},
    "moos": {
        "greeting": "Ich bin Moos. Wenn es irgendwo nach Zwiebeln riecht, bin ich nicht weit.",
        "look": dict(body=2, face=4, skin=1, hair="kurz", hair_color=3, eyes=3, uniform="pfadi"),
        "wears": dict(oberteil="baeckerschuerze", unterteil="jeans", schuhe="turnschuhe", kopf="wollmuetze"),
        "day": [(0, "haus_rot_2", [], "schläft", "Gäääähn. Zmorge gibt es erst, wenn es hell ist.", ""),
                (6, "", ["tuer_rot", "mitte_nord"], "kocht Zmorge", "Porridge oder Porridge? Du hast die Wahl.", "stir"),
                (9, "holz", ["mitte_nord", "mitte_west"], "spaltet Holz", "Ohne Holz kein Feuer, ohne Feuer keine Suppe.", "chop"),
                (11, "", ["mitte_west", "mitte_nord"], "kocht Zmittag", "Heute gibt es Älplermagronen. Morgen auch. Es sind sehr viele.", "stir"),
                (12, "feuer_2", ["mitte_nord"], "isst Zmittag", "Iss, solange es warm ist!", "sit_bench"),
                (13.5, "", ["mitte_nord"], "wäscht ab", "Wer kocht, muss eigentlich nicht abwaschen. Eigentlich.", "stir"),
                (18.5, "feuer_2", ["mitte_nord"], "sitzt am Feuer", "In der Glut liegen noch Kartoffeln. Nimm dir eine.", "sit_bench"),
                (18.5, "haus_rot_2", ["mitte_nord", "tuer_rot"], "wartet den Regen ab", "Regen gehört in die Suppe, nicht in den Schuh.", "", RAIN),
                (22, "haus_rot_2", ["mitte_nord", "tuer_rot"], "schläft", "Gäääähn. Zmorge gibt es erst, wenn es hell ist.", "")]},
    "pixel": {
        "greeting": "Pixel. Ich baue hier das vierte Haus. Das dritte war eigentlich ein Schrank, aber jetzt wohnt jemand darin.",
        "look": dict(body=0, face=6, skin=5, hair="dutt", hair_color=0, eyes=1, uniform="pfadi"),
        "wears": dict(oberteil="tshirt_lager", unterteil="latzhose", schuhe="wanderschuhe", augen="brille"),
        "day": [(0, "haus_blau", [], "schläft", "Zzz … Kreuzbund … zzz …", ""),
                (7.5, "", ["tuer_blau", "mitte_nord", "mitte_west"], "baut am vierten Haus", "Halt einmal diesen Balken. Nein, den anderen. Ach, geht schon.", "hammer"),
                (12, "feuer_3", ["mitte_west"], "isst Zmittag", "Ich habe drei Stunden lang eine Türe eingesetzt. Sie geht auf der falschen Seite auf.", "sit_bench"),
                (13, "", ["mitte_west"], "baut am vierten Haus", "Wer Knoten kann, kann bauen. Der Rest ist Geduld.", "hammer"),
                (18.5, "feuer_3", ["mitte_west"], "sitzt am Feuer", "Morgen kommt das Dach drauf. Das sage ich seit einer Woche.", "sit_bench"),
                (18.5, "haus_blau", ["mitte_west", "mitte_nord", "tuer_blau"], "wartet den Regen ab", "Und das Dach fehlt immer noch.", "", RAIN),
                (22, "haus_blau", ["mitte_west", "mitte_nord", "tuer_blau"], "schläft", "Zzz … Kreuzbund … zzz …", "")]},
    "kiwi": {
        "greeting": "Ich bin Kiwi! Wer zuerst beim Weg ist? Gut, war nur eine Frage.",
        "companion": ("Ein Abenteuer? Los, ich bin schon unterwegs!", "Das hat Spass gemacht. Ich laufe nach Hause, wörtlich!"),
        "look": dict(body=1, face=3, skin=2, hair="wuschel", hair_color=6, eyes=4, uniform="pfadi"),
        "wears": dict(oberteil="tshirt", unterteil="trainerhose", schuhe="turnschuhe", kopf="stirnband", handgelenk="armband_geflochten"),
        "speed": 2.6,
        "day": [(0, "haus_blau_2", [], "schläft", "Fünf Minuten noch. Dann renne ich wieder.", ""),
                (7, "wegende", ["tuer_blau", "mitte_nord", "mitte_ost", "weg_ost", "weg_kurve"], "macht die Morgenrunde", "Einmal zum Waldrand und zurück, jeden Morgen. Kommst du mit?", ""),
                (8, "", ["weg_kurve", "weg_ost", "mitte_ost", "mitte_west"], "denkt sich ein Spiel aus", "Alle verstecken sich, und ich bin der Fuchs. Oder umgekehrt. Ich bin noch am Überlegen.", ""),
                (12, "feuer_4", ["mitte_west"], "isst Zmittag", "Wer zuerst fertig ist, hat verloren. Moos hat die Regel erfunden.", "sit_bench"),
                (13, "lager", ["mitte_west", "weg_west"], "steckt ein Spielfeld ab", "Dort drüben ist unser Lagerplatz. Ich verstecke schon einmal die Posten.", "look_out"),
                (17, "wegende", ["weg_west", "mitte_west", "mitte_ost", "weg_ost", "weg_kurve"], "macht die Abendrunde", "Die zweite Runde ist immer die schönere.", ""),
                (18.5, "feuer_4", ["weg_kurve", "weg_ost", "mitte_ost"], "sitzt am Feuer", "Kennst du das Spiel mit den leisen Füchsen? Man muss nur sehr leise sein. Darum gewinne ich nie.", "sit_bench"),
                (18.5, "haus_blau_2", ["weg_kurve", "weg_ost", "mitte_ost", "mitte_nord", "tuer_blau"], "wartet den Regen ab", "Drinnen rennen darf ich nicht mehr. Seit der Sache mit der Lampe.", "", RAIN),
                (22, "haus_blau_2", ["mitte_nord", "tuer_blau"], "schläft", "Fünf Minuten noch. Dann renne ich wieder.", "")]},
    "tinte": {
        "greeting": "Tinte. Ich schreibe auf, was in unseren Lagern passiert. Dich habe ich auch schon notiert.",
        "look": dict(body=0, face=5, skin=0, hair="bob", hair_color=9, eyes=5, uniform="pfadi"),
        "wears": dict(oberteil="pulli_strick", unterteil="wanderrock", schuhe="wanderschuhe", ruecken="rucksack_klein"),
        "day": [(0, "", [], "zählt Sterne", "Nachts ist der Wald am ehrlichsten. Hör einmal hin.", "look_out"),
                (2, "haus_gruen", ["mitte_sued", "tuer_gruen"], "schläft", "Ich schlafe nicht. Ich denke mit geschlossenen Augen.", ""),
                (9, "bank", ["tuer_gruen"], "schreibt am Lagerbuch", "«Tag drei: Kiwi hat die Fahne gefunden. Sie war in Kiwis Rucksack.» So etwas schreibe ich auf.", "sit_bench"),
                (12, "feuer_5", ["mitte_sued"], "isst Zmittag", "Ich schreibe über alles. Sogar über die Magronen.", "sit_bench"),
                (13, "bank", ["mitte_sued"], "schreibt am Lagerbuch", "Wer in einem Lager dabei war, steht in diesem Buch. Für immer.", "sit_bench"),
                (18.5, "feuer_5", ["mitte_sued"], "sitzt am Feuer", "Wenn das Feuer kleiner wird, werden die Geschichten grösser.", "sit_bench"),
                (18.5, "haus_gruen", ["tuer_gruen"], "wartet den Regen ab", "Regen auf dem Dach ist das beste Schreibwetter.", "", RAIN),
                (22, "", ["mitte_sued"], "zählt Sterne", "Nachts ist der Wald am ehrlichsten. Hör einmal hin.", "look_out"),
                (22, "haus_gruen", ["tuer_gruen"], "schläft", "Ich schlafe nicht. Ich denke mit geschlossenen Augen.", "", RAIN)]},
    "lio": {
        "greeting": "Hoi, ich bin Lio. Einen Pfadinamen habe ich noch nicht, ich bin erst seit letzter Woche hier. Mein Haus ist im Moment noch ein Zelt.",
        "look": dict(body=0, face=8, skin=4, hair="gescheitelt", hair_color=0, eyes=2, uniform="pfadi"),
        "wears": dict(oberteil="windjacke", unterteil="jeans", schuhe="turnschuhe", kopf="cap"),
        "day": [(0, "zelt", [], "schläft", "Im Zelt hört man jeden Igel. Jeden.", "doze"),
                (7, "", ["mitte_sued", "mitte_ost"], "schaut sich um", "Alle hier waren einmal neu. Das sagt Zimt, und ich glaube es fast.", ""),
                (10, "holz_lio", ["mitte_ost", "mitte_west"], "stapelt Holz", "Moos sagt, ein Holzstapel verrät, wer ihn gebaut hat. Meiner ist ein bisschen schief.", "gather"),
                (12, "feuer_6", ["mitte_west"], "isst Zmittag", "Ich habe noch nie so viele Magronen gesehen.", "sit_bench"),
                (13, "", ["mitte_ost"], "übt Knoten", "Der Samariter geht schon. Beim Achter verliere ich immer das Ende.", ""),
                (18.5, "feuer_6", ["mitte_ost"], "sitzt am Feuer", "Vielleicht bekomme ich beim nächsten Lager auch einen Namen. Pssst.", "sit_bench"),
                (18.5, "zelt", ["mitte_ost", "mitte_sued"], "wartet den Regen ab", "Das Zelt ist dicht! Fast.", "sit_ground", RAIN),
                (22, "zelt", ["mitte_sued"], "schläft", "Im Zelt hört man jeden Igel. Jeden.", "doze")]},
}


def strings(values: list) -> str:
    return "Array[String]([" + ", ".join(f'"{v}"' for v in values) + "])"


def save(folder: str, name: str, parts: list) -> None:
    with open(os.path.join(ROOT, folder, f"npc_{name}.tres"), "w", encoding="utf-8", newline="\n") as file:
        file.write("\n\n".join(parts) + "\n")


def write_schedule(name: str, person: dict) -> None:
    entries = []
    for number, (hour, spot, via, activity, say, move, *weather) in enumerate(person["day"]):
        lines = [f'[sub_resource type="Resource" id="Entry_{number}"]', 'script = ExtResource("2_entry")', f"from_hour = {float(hour)}"]
        if spot:
            lines.append(f'spot_id = "fr_{spot}"')
        if via:
            lines.append("via = " + strings(["fr_" + v for v in via]))
        lines.append(f'activity = "{activity}"')
        if say:
            lines.append(f'say = "{say}"')
        if move:
            lines.append(f'move = &"{move}"')
        if weather:
            lines.append("only_weathers = " + strings(weather[0]))
        entries.append("\n".join(lines))
    refs = ", ".join(f'SubResource("Entry_{number}")' for number in range(len(entries)))
    main = f'[resource]\nscript = ExtResource("1_schedule")\nentries = Array[ExtResource("2_entry")]([{refs}])'
    if "speed" in person:
        main += f'\nwalk_speed = {person["speed"]}'
    save("npc_schedules", name, ['[gd_resource type="Resource" script_class="NpcSchedule" format=3]',
        '[ext_resource type="Script" path="res://scripts/data_types/npc_schedule.gd" id="1_schedule"]\n'
        '[ext_resource type="Script" path="res://scripts/data_types/npc_schedule_entry.gd" id="2_entry"]', *entries, main])


def write_npc(name: str, person: dict) -> None:
    look = "\n".join(f'{key} = "{value}"' if isinstance(value, str) else f"{key} = {value}" for key, value in person["look"].items())
    worn = ",\n".join(f'&"{slot}": "{garment}"' for slot, garment in person["wears"].items())
    main = [f'[resource]\nscript = ExtResource("1_npc_data")\nid = "npc_{name}"\ndisplay_name = "{name.title()}"\ngreeting = "{person["greeting"]}"',
            'look = SubResource("Look")', 'schedule = ExtResource("3_schedule")']
    if "companion" in person:
        main.append('can_accompany = true\naccompany_text = "%s"\ndismiss_text = "%s"' % person["companion"])
    save("npcs", name, ['[gd_resource type="Resource" script_class="NpcData" format=3]',
        '[ext_resource type="Script" path="res://scripts/data_types/npc_data.gd" id="1_npc_data"]\n'
        '[ext_resource type="Script" path="res://scripts/data_types/character_look.gd" id="2_look"]\n'
        f'[ext_resource type="Resource" path="res://data/npc_schedules/npc_{name}.tres" id="3_schedule"]',
        f'[sub_resource type="Resource" id="Look"]\nscript = ExtResource("2_look")\n{look}\ngarments = Dictionary[StringName, String]({{\n{worn}\n}})',
        "\n".join(main)])


for person_name, data in PEOPLE.items():
    write_schedule(person_name, data)
    write_npc(person_name, data)
print(f"{len(PEOPLE)} Pfadileute geschrieben.")
