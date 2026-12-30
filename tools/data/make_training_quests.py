# Schreibt den Abschluss der Ausbildung (main_1_6), die erste Reise und die Pfadi-Aufgaben in den Dörfern.
#
#   python tools/data/make_training_quests.py
from quest_writer import write_quest

write_quest("main", "main_1_6", "Bereit fürs Abenteuer", [
    ("minigame", "Knüpf an der Knotentafel den Samariterknoten", "knot:samariterknoten",
        {"reminder": '"Ein Knoten fehlt dir noch: der Samariter. Die Knotentafel steht gleich dort vorne."'}),
    ("minigame", "Mach einen Kurs am Übungsposten", "lesson:*",
        {"reminder": '"Der Knoten sitzt. Jetzt noch ein Kurs am Übungsposten, dann hast du alles beisammen."'}),
    ("talk", "Hol dir bei der Eule den Abschluss der Ausbildung", "npc_eule"),
], description="Zwei Dinge fehlen dir noch, dann stehen dir alle Wege offen.",
    offer="Du hast gesucht, Feuer gemacht und dem ganzen Tal geholfen. Jetzt noch ein Knoten und ein Kurs, dann ist deine Ausbildung fertig. Die Knotentafel und der Übungsposten stehen gleich neben dem Heim.",
    completion="Das wars, du bist bereit! Die Strassen aus dem Tal sind offen. In jedem Dorf gibt es Pfadis, und überall ist Platz für ein eigenes Heim. Mein Falkennest bleibt der Treffpunkt für alle.\n\nDas Wichtigste fehlt dir noch: ein Pfadiname. Den bekommst du am Feuer, wenn du in einem Lager dabei warst.",
    required=["start_wegweiser", "start_schilf", "start_steinmann", "start_tafel", "start_steinring"], xp=80, skills=["team", "handwerk"], batzen=20,
    auto_start=True, extra={"summary": '"Knüpf den Samariterknoten und mach einen Kurs am Übungsposten."'})

write_quest("side", "side_erste_reise", "Hinaus ins Land", [
    ("visit_village", "Geh in ein anderes Dorf", 1),
    ("interact", "Schau in einem Dorf auf die Vereinstafel", "vereinstafel"),
    ("minigame", "Mach einen Kurs an einem Übungsposten", "lesson:*"),
], description="Pfadi gibt es nicht nur in Lindwil.",
    offer="Die Strassen aus dem Tal sind offen! Besuch das nächste Dorf. Mit {key:next_village} zeigt dir ein Pfeil den Weg. Auf der Vereinstafel siehst du, welche Abteilungen es gibt.",
    completion="So sieht es in jedem Dorf aus: Feuerstelle, Knotentafel, Übungsposten. Such dir mit deiner Gruppe einen schönen Platz, hier oder sonst wo im Land, und baut dort euer eigenes Pfadiheim.",
    required=["main_1_6"], xp=70, skills=["orientierung"], batzen=20, auto_start=True)

for quest_id, title, giver, objectives, description, offer, completion, skills in [
    ("dorf_erste_hilfe", "Pflaster, Binde, kühler Kopf", "dorf_nachbar", [("minigame", "Mach einen Kurs in Erster Hilfe am Übungsposten", "lesson:eh_*"), ("talk", "Erzähl im Dorf, was du gelernt hast", "dorf_nachbar")],
     "Im Dorf soll jemand wissen, was bei einem Unfall zu tun ist.", "Letzte Woche ist einer vom Velo gefallen, und alle standen nur da. Machst du am Übungsposten einen Kurs und erzählst uns davon?",
     "Schauen, denken, handeln. Das hänge ich mir an den Kühlschrank!", ["erste_hilfe"]),
    ("dorf_morsen", "Geheime Botschaft", "dorf_kind", [("minigame", "Mach einen Kurs im Übermitteln am Übungsposten", "lesson:ue_*"), ("talk", "Zeig dem Kind, was du kannst", "dorf_kind")],
     "Ein Kind möchte Botschaften schicken, die sonst niemand versteht.", "Meine Schwester liest immer meine Zettel! Lernst du etwas mit Morsen oder Geheimschrift und zeigst es mir?",
     "Kurz, lang, kurz … Das versteht sie nie!", ["team"]),
    ("dorf_draussen", "Gut unterwegs", "dorf_wanderer", [("minigame", "Mach einen Kurs zu Draussen sein am Übungsposten", "lesson:ds_*"), ("talk", "Besprich die Tour", "dorf_wanderer")],
     "Wer wandert, sollte Wetter, Karte und Rucksack kennen.", "Ich will morgen in die Berge, aber mein Rucksack drückt, und die Wolken gefallen mir nicht. Machst du einen Kurs am Übungsposten und hilfst mir planen?",
     "Früher losgehen, leichter packen und jemandem Bescheid sagen. Danke!", ["orientierung"]),
    ("dorf_hoeck", "Höck am Dorffeuer", "dorf_baeuerin", [("collect", "Hole 4 Holz", "holz", 4), ("minigame", "Mach Feuer in der Feuerstelle des Dorfes", "fire:vereinsfeuer"), ("minigame", "Zeig einen Knoten an der Knotentafel", "knot:*"), ("talk", "Erzähl vom Höck", "dorf_baeuerin")],
     "Ein Abend am Feuer für alle Pfadis im Dorf.", "Heute Abend kommen die Pfadis aus der Umgebung ans Dorffeuer. Kannst du es vorbereiten und den Jüngeren einen Knoten zeigen?",
     "Das war ein schöner Abend. Ihr seid jederzeit willkommen!", ["ueberleben", "team"]),
]:
    write_quest("side", quest_id, title, objectives, description=description, giver=giver, offer=offer, completion=completion,
                xp=40, skills=skills, batzen=15, repeatable=True)

# Offene Lager der Fuchsenrüti (E-146): die Einladung dorthin und der Abschluss jedes offenen Lagers
write_quest("side", "side_fuchsenrueti", "Zu Gast in der Fuchsenrüti", [
    ("goto", "Folge dem Weg in den Fuchsenwald bis zur Fuchsenrüti", "fuchsenrueti"),
    ("talk", "Sprich mit Zimt", "npc_zimt", {"reminder": '"Da bist du ja! Unsere Lager stehen an der Tafel. Such dir eines aus, dann geht es los."'}),
    ("camp", "Erlebe ein ganzes Lager (ein eigenes zählt auch)", ""),
], description="Im Fuchsenwald wohnen ein paar Pfadis, die Lager für alle machen, die keine Abteilung haben.",
    offer="Im Fuchsenwald, gleich hinter den Bauparzellen, wohnen ein paar Pfadis ohne Abteilung. Sie machen Lager für alle, die auch keine haben. Geh einmal vorbei!",
    completion="Dein Lagerbuch hat jetzt eine erste Seite. In der Fuchsenrüti bist du immer willkommen. Und wenn du einmal selbst ein Lager leiten willst: Gründe eine Abteilung oder such dir eine.",
    required=["main_1_6"], xp=80, skills=["team"], batzen=15, auto_start=True,
    extra={"summary": '"Besuch die Fuchsenrüti und mach bei einem Lager mit."'})
write_quest("camp", "offen_abschluss", "Bis zum nächsten Lager", [
    ("interact", "Hilf mit, die Zelte abzubauen", "camp_zelte"),
    ("interact", "Räum den Lagerplatz auf", "camp_aufraeumen"),
    ("talk", "Verabschiede dich von Zimt", "npc_zimt"),
], description="Das Programm ist fertig. Jetzt gehört der Platz wieder dem Wald.", offer="Erst die Zelte, dann der Abfall, dann das Tschüsssagen. Das Letzte dauert immer am längsten.",
    completion="Schön, dass du dabei warst! Tinte schreibt dich ins Lagerbuch. Komm wieder, wann du willst.", repeatable=True, xp=40, skills=["natur", "team"])
