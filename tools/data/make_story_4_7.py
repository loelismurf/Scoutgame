# Schreibt die Kapitel 4–7 der Hauptgeschichte: Aufgaben (data/quests/main), Kapitel (data/story) und den wiederholbaren
# Pfadi-Samstag mit dem Wolfsrudel. Orte dazu: tools/world/make_story_places.py. Ausführen: python tools/data/make_story_4_7.py
import os

from quest_writer import ROOT, write_quest

STORY = os.path.join(ROOT, "..", "story")
WOLF = {"marker_delay_seconds": 75.0}       # Suchen: Die Markierung kommt erst nach dieser Zeit
CHAPTERS: list[dict] = []


def chapter(title: str, summary: str, completion: str, *quests) -> None:
    """quests: je (Titel, Ziele, Beschreibung, Einstieg, Abschluss, XP, Fähigkeiten, Batzen, weitere Angaben)."""
    number = len(CHAPTERS) + 4
    ids = [f"main_{number}_{k + 1}" for k in range(len(quests))]
    before = {4: "main_3_5"}.get(number) or CHAPTERS[-1]["last"]
    for quest_id, (name, objectives, description, offer, done, xp, skills, batzen, more) in zip(ids, quests):
        write_quest("main", quest_id, name, objectives, description=description, offer=offer, completion=done, required=[before], xp=xp,
                    skills=skills, batzen=batzen, auto_start=True, **more)
        before = quest_id
    CHAPTERS.append({"last": before})
    names = ", ".join(f'"{quest_id}"' for quest_id in ids)
    with open(os.path.join(STORY, f"kapitel_{number}.tres"), "w", encoding="utf-8", newline="\n") as file:
        file.write(f'''[gd_resource type="Resource" script_class="StoryChapterData" format=3]

[ext_resource type="Script" path="res://scripts/data_types/story_chapter_data.gd" id="1_chapter"]

[resource]
script = ExtResource("1_chapter")
number = {number}
id = "kapitel_{number}"
title = "{title}"
summary = "{summary}"
quest_ids = Array[String]([{names}])
completion_text = "{completion}"
''')


chapter("Wölfe am Samstag", "Drei Kinder aus dem Dorf wollen Pfadi machen – und du leitest zum ersten Mal eine Übung.",
        "Mia, Jonas und Noa kommen jetzt jeden Samstag um 14 Uhr zum Falkennest. Das Wolfsrudel lebt! Und die Eule schaut wieder öfter Richtung Schlucht …",
    ("Drei auf dem Dorfplatz", [
        ("talk", "Sprich mit Mia auf dem Dorfplatz in Lindwil", "npc_mia"),
        ("talk", "Frag Jonas, was die drei vorhaben", "npc_jonas"),
        ("interact", "Häng beim Anschlagbrett im Dorf einen Zettel auf", "rudel_zettel"),
        ("talk", "Erzähl der Eule von den Kindern", "npc_eule")],
     "Auf dem Dorfplatz warten Mia, Jonas und Noa – angeblich schon seit Stunden.",
     "Vreni hat dir ausgerichtet, dass drei Kinder auf dem Dorfplatz nach dir fragen. Sie wollen wissen, ob das Falkennest wirklich wieder offen ist.",
     "«Wölfe!» Die Eule lacht. «So heissen bei uns die Jüngsten. Früher waren es zwanzig, und ich hatte jeden Samstag Kieselsteine in den Schuhen. Wer leitet, macht drei Dinge: vorbereiten, zuhören, und am Schluss durchzählen.»",
     90, ("organisation", "team"), 20, {}),
    ("Gut vorbereitet", [
        ("talk", "Frag Tante Vreni nach einem Zvieri für die Kinder", "npc_vreni"),
        ("collect", "Näh oder besorg einen Wimpel für das Rudel", "wimpel", 1),
        ("interact", "Hiss den Wimpel beim Falkennest", "rudel_wimpel"),
        ("talk", "Zeig ihn der Eule", "npc_eule")],
     "Ein Rudel braucht einen Wimpel, etwas zu essen und jemanden mit einem Plan.",
     "Am Nähtisch entsteht aus Stoff, Garn und Farbe ein Wimpel. Und Tante Vreni weiss, was Kinder um vier Uhr am liebsten mögen.",
     "Der Wimpel flattert. «Jetzt sieht man von der Strasse aus, dass hier jemand ist», sagt die Eule. «Die drei stehen übrigens schon hinter dem Holzstoss und meinen, ich sähe sie nicht.»",
     100, ("kreativitaet", "organisation"), 20, {"items": [("kekse", 3)]}),
    ("Die erste Übung", [
        ("talk", "Begrüss das Rudel beim Falkennest", "npc_mia"),
        ("minigame", "Zeig am Knotentisch einen Knoten vor", "knot:*", 1),
        ("talk", "Lass Jonas den Knoten nachmachen", "npc_jonas"),
        ("talk", "Zähl durch. Frag Mia, wo Noa ist", "npc_mia")],
     "Begrüssen, etwas zeigen, durchzählen. Was soll da schiefgehen?",
     "Die Kinder warten vor dem Falkennest. Der Knotentisch steht gleich daneben.",
     "«Eins, zwei …» Mia schaut sich um. «Noa wollte doch nur kurz in den Wald. Zum Verstecken. Das ist aber schon eine Weile her.» Jonas zeigt nach Westen. «Dort lang. Mit den Guetzli.»",
     100, ("team", "organisation"), 20, {}),
    ("Wo ist Noa?", [
        ("interact", "Such beim Waldweg nach einer Spur", "spur_kruemel", WOLF),
        ("interact", "Folge dem Weg und such die nächste Spur", "spur_faden", WOLF),
        ("talk", "Schau dich weiter vorn unter den Ästen um", "npc_noa", WOLF),
        ("talk", "Bring die gute Nachricht zu Mia", "npc_mia")],
     "Noa ist im Fuchsenwald verschwunden – mit einem Pullover, der Fäden zieht, und einer Handvoll Guetzli.",
     "Ruhig bleiben, Spuren suchen: Noa ist auf dem Waldweg nach Westen gegangen. Schau links und rechts am Weg.",
     "«Das war das beste Versteck der Welt», sagt Noa, noch mit Laub im Haar. Ihr macht eine Regel ab: Niemand geht allein in den Wald, und wer sich versteckt, hört auf den Pfiff.",
     110, ("orientierung", "natur"), 20, {}),
    ("Samstag ist Pfaditag", [
        ("deliver", "Back Schlangenbrot am Feuer und bring Mia drei Stück", "schlangenbrot", "npc_mia", 3,
         {"reminder": '"Wir haben Hunger wie Wölfe! Bäckst du uns drei Schlangenbrote? Das geht an jeder Feuerstelle, mit Mehl und Milch."'}),
        ("talk", "Frag Noa, wie es war", "npc_noa"),
        ("talk", "Schau, ob es Jonas geschmeckt hat", "npc_jonas"),
        ("interact", "Schreib im Dorf am Anschlagbrett den nächsten Termin dazu", "rudel_zettel")],
     "Zum Schluss gibt es Schlangenbrot am Feuer.",
     "Hungrige Wölfe! Schlangenbrot bäckst du an der Feuerstelle aus Mehl und Milch.",
     "«Nächsten Samstag wieder. Und übernächsten. Und immer», steht jetzt auf dem Zettel. Mia knüpft dir ein Armband aus dem Rest von Noas Wollfaden. «Das haben nur die im Rudel.»",
     130, ("kochen", "team"), 30, {"garments": ["armband_geflochten"]}))

chapter("Über die Schlucht", "Die alte Hängebrücke soll wieder stehen – gebaut vom ganzen Tal.",
        "Zum ersten Mal seit dreissig Jahren führt wieder ein Weg über die Tannbachschlucht. Auf der anderen Seite beginnt der alte Pfad ins Nebeltal.",
    ("Für alle, die hinüberwollen", [
        ("talk", "Frag Förster Rüegg nach gutem Holz für eine Brücke", "npc_rueegg"),
        ("goto", "Geh zur Tannbachschlucht", "schlucht_bruecke"),
        ("interact", "Miss die Schlucht aus", "schlucht_messen"),
        ("talk", "Sprich mit Herrn Gubler vom Hotel über die Brücke", "npc_gubler")],
     "Eine Brücke beginnt mit einem Mass, einem Plan und jemandem, der daran glaubt.",
     "«Eines Tages bauen wir die Brücke wieder auf», hat die Eule gesagt. Warum nicht jetzt? Rüegg kennt jeden Stamm im Wald.",
     "«Zwanzig Meter?» Herr Gubler rechnet. «Wer über eine Hängebrücke wandert, bleibt eine Nacht länger … Auf der Lagerwiese will ich trotzdem meinen Parkplatz. Aber das Seil für eure Brücke, das zahle ich.»",
     110, ("handwerk", "orientierung"), 25, {"items": [("seil", 4)]}),
    ("Das Dorf packt an", [
        ("talk", "Hol Bauer Zbinden auf der Alp dazu", "npc_zbinden_father"),
        ("talk", "Frag Frau Imhof nach Nägeln", "npc_imhof"),
        ("deliver", "Bring Rüegg drei Seile zum Prüfen", "seil", "npc_rueegg", 3,
         {"reminder": '"An einem Seil hängt später ein Mensch, darum schaue ich genau hin. Bring mir drei Seile zum Prüfen. Aus Brennnesselfasern drehst du sie an der Werkbank."'})],
     "Allein baut niemand eine Brücke.",
     "Bauer Zbinden war damals beim Bau dabei. Und in Frau Imhofs Laden steht seit Jahren eine Kiste Nägel, die niemand kauft.",
     "«Die Seile halten.» Rüegg klopft auf einen Stapel Holz. «Zbinden hat Balken geschickt, Imhof die Nägel, und die Bretter sind von mir. Nimm mit, so viel du tragen kannst.»",
     110, ("team", "organisation"), 25, {"items": [("holz", 10), ("bretter", 10), ("seil", 5), ("naegel", 6)]}),
    ("Die Hängebrücke", [
        ("project", "Bau mit dem Tal die Hängebrücke über die Schlucht", "haengebruecke"),
        ("goto", "Geh über die Brücke ans andere Ufer", "schlucht_ost")],
     "Drei Etappen: Pfosten, Tragseile, Bretter. Alle im Tal dürfen mithelfen.",
     "Die Baustelle ist am Brückentor bei der Schlucht. Bring das Material dorthin und pack an. Bretter und Seile machst du an der Werkbank.",
     "Sie schwankt. Sie knarrt. Sie hält! Unter dir rauscht der Tannbach, und vor dir liegt ein Weg, den seit dreissig Jahren niemand gegangen ist.",
     160, ("baukunst", "team"), 40, {}),
    ("Die Einweihung", [
        ("interact", "Schneide am westlichen Tor das Band durch", "bruecke_band"),
        ("talk", "Hör dir an, was Herr Gubler sagt", "npc_gubler"),
        ("talk", "Geh zur Eule", "npc_eule")],
     "Das halbe Tal ist zur Schlucht gekommen.",
     "Am westlichen Brückentor warten die Leute – mit einem Band, einer Schere und sehr vielen Meinungen.",
     "«Hier bin ich in jener Nacht umgekehrt», sagt die Eule leise. «Die Sternenlaterne ist drüben geblieben, in der Ruine Hohenfels. Ich habe nie jemandem erzählt, dass ich weiss, wo sie ist.»",
     130, ("team", "organisation"), 30, {}))

chapter("Der vergessene Pfad", "Der alte Weg ins Nebeltal ist verschüttet, und in der Ruine Hohenfels wartet ein Rätsel.",
        "Der Weg ins Nebeltal ist offen, und der Nebel lichtet sich. In deinen Händen liegt die Laterne vom letzten Sternenlager.",
    ("Geröll auf dem Weg", [
        ("goto", "Folge dem alten Weg hinter der Brücke nach Osten", "alter_weg"),
        ("interact", "Räum das Geröll weg", "steinschlag_1"),
        ("interact", "Räum den nächsten Haufen weg", "steinschlag_2"),
        ("interact", "Räum den letzten Haufen weg", "steinschlag_3")],
     "Das Unwetter von damals hat den Weg verschüttet.",
     "Hinter der Brücke führt der alte Weg dem Hang entlang nach Osten. Irgendwo dort soll ein Steinschlag liegen.",
     "Der Weg ist frei. Unter dem letzten Stein lag ein verrosteter Pfadiknopf. Jemand hat hier vor dir gegraben.",
     120, ("natur", "ueberleben"), 25, {}),
    ("Steinmännchen", [
        ("interact", "Bau am Weg ein Steinmännchen", "steinmann_1"),
        ("interact", "Bau vor dem Aufstieg ein zweites", "steinmann_2"),
        ("goto", "Steig auf den Nebelgrat", "nebelgrat")],
     "Wo kein Wegweiser steht, zeigen Steinmännchen den Weg.",
     "Damit die Nächsten den Weg finden: Schichte an zwei Stellen ein Steinmännchen auf, das man von weitem sieht.",
     "Vom Grat schaust du auf ein Meer aus Nebel. Nur ein halber Turm ragt heraus. Hohenfels!",
     120, ("orientierung", "natur"), 25, {}),
    ("Im Nebel", [
        ("collect", "Nimm eine Fackel mit (Werkbank)", "fackel", 1),
        ("goto", "Steig ins Nebeltal hinunter zur Ruine Hohenfels", "hohenfels"),
        ("interact", "Lies die Inschrift im Hof", "hohenfels_inschrift")],
     "Im Nebeltal sieht man kaum die eigene Hand. Der Weg führt trotzdem ans Ziel.",
     "Bleib auf dem Weg, dann findest du die Ruine auch im dichtesten Nebel. Eine Fackel hilft gegen das mulmige Gefühl.",
     "Auf dem Stein steht: «Wo der Bach entspringt, geh los. Unter den Ästen wird es still. Über dir kreist einer, der alles sieht. Und wer ihm nachschaut, findet das Licht.»",
     120, ("ueberleben", "orientierung"), 25, {}),
    ("Vier Steine", [
        ("sequence", "Drück die vier Zeichensteine in der richtigen Reihenfolge", ["stein_wasser", "stein_tanne", "stein_adler", "stein_sonne"], {"marker_delay_seconds": 240.0}),
        ("interact", "Öffne die Truhe im Turm", "hohenfels_truhe"),
        ("talk", "Erzähl der Eule, was du gefunden hast", "npc_eule")],
     "«Wo der Bach entspringt, geh los. Unter den Ästen wird es still. Über dir kreist einer, der alles sieht. Und wer ihm nachschaut, findet das Licht.»",
     "Im Hof stehen vier Steine mit Zeichen. Die Inschrift erzählt von einem Weg, und jeder Satz passt zu einem Stein.",
     "Die Eule hält die Laterne lange fest. «Damit ist an jedem Sternenlager jemand aus dem Rudel über den Grat gegangen, von dort drüben bis zur Lagerwiese. Und das ganze Tal hat gewartet, bis man das Licht sah.» Sie schaut dich an. «Was meinst du?»",
     160, ("orientierung", "ueberleben"), 40, {}))

chapter("Das Sternenlager", "Nach dreissig Jahren feiert das Tannental wieder zusammen – wenn aus der Lagerwiese kein Parkplatz wird.",
        "Das Sternenlager gehört wieder zum Tannental. Die Laterne brennt jetzt auf dem Falkenhügel. Und im Tal gibt es immer jemanden, der eine Geschichte für dich hat.",
    ("Parkplatz oder Wiese", [
        ("talk", "Frag Herrn Gubler nach seinem Parkplatz", "npc_gubler"),
        ("interact", "Such beim Falkennest im Lagerbuch nach alten Fotos", "lagerbuch_foto"),
        ("talk", "Zeig Herrn Gubler, was du gefunden hast", "npc_gubler")],
     "Auf der Lagerwiese soll ein Parkplatz entstehen. Genau dort, wo immer das Sternenlager war.",
     "Herr Gubler hat die Pläne schon in der Tasche. Er ist kein schlechter Mensch, er macht sich Sorgen um das Dorf. Red mit ihm.",
     "Herr Gubler schaut das Foto lange an: ein Bub mit schiefer Krawatte trägt die Laterne über den Grat. «Das bin ja ich …» Er faltet den Plan zusammen. «Parkieren kann man auch beim Bahnhof. Wann ist das Fest?»",
     130, ("team", "organisation"), 30, {}),
    ("Das ganze Tal ist eingeladen", [
        ("talk", "Lad auf der Alp Frau Zbinden ein", "npc_zbinden_mother"),
        ("talk", "Lad Rüegg ein", "npc_rueegg"),
        ("talk", "Lad Frau Imhof ein", "npc_imhof"),
        ("deliver", "Bring Bäcker Gisler Kräuter für das Festbrot", "kraeuter", "npc_gisler", 3,
         {"reminder": '"Fürs Festbrot brauche ich 3 Kräuter. Bringst du mir welche? Sie wachsen auf den Wiesen rund ums Dorf."'})],
     "Ein Talfest ohne Tal ist nur ein Fest.",
     "Sag es allen weiter: Das Sternenlager findet wieder statt! Und Gisler backt, wenn du ihm Kräuter bringst.",
     "«Sternenlager!», ruft Gisler durch die ganze Backstube. «Ich mache den grossen Zopf. Den ganz grossen.»",
     120, ("organisation", "kochen"), 30, {}),
    ("Die Festwiese", [
        ("interact", "Häng bei der Lagerwiese Wimpel auf", "fest_wimpel"),
        ("interact", "Schichte den Feuerstoss", "fest_holz"),
        ("interact", "Deck die Tische", "fest_tische"),
        ("talk", "Frag Luca, ob noch etwas fehlt", "npc_luca")],
     "Wimpel, Feuerholz, lange Tische: Die Wiese wird zum Festplatz.",
     "Gleich südlich der Lagerwiese ist genug Platz für alle. Das Material liegt schon dort.",
     "Luca zählt an den Fingern ab: «Wimpel, Holz, Tische, Zopf … Es fehlt nur noch das Licht.»",
     130, ("organisation", "kreativitaet"), 30, {}),
    ("Die Laterne über den Grat", [
        ("interact", "Zünd in der Ruine Hohenfels die Sternenlaterne an", "laterne_anzuenden"),
        ("goto", "Trag sie über den Nebelgrat", "nebelgrat"),
        ("goto", "Trag sie über die Hängebrücke", "schlucht_bruecke"),
        ("goto", "Bring sie zur Festwiese", "festwiese")],
     "Wie früher: von der Ruine über den Grat und über die Brücke bis zur Lagerwiese.",
     "Die Eule hat die Laterne nach Hohenfels bringen lassen. Dort beginnt der Weg, und die ganze Wiese wartet auf dein Licht. Am schönsten ist er am Abend.",
     "Zuerst ist es still. Dann ruft jemand: «Das Licht! Das Licht kommt!»",
     170, ("ueberleben", "orientierung"), 40, {"carried": "sternenlaterne", "extra": {"carried_from_step": 1}}),
    ("Unter den Sternen", [
        ("interact", "Zünd mit der Laterne das Feuer an", "fest_feuer"),
        ("minigame", "Spiel auf der Gitarre das Lied vom Sternenlager", "song:sternenlager", 1),
        ("talk", "Setz dich zur Eule", "npc_eule")],
     "Das ganze Tal sitzt um ein Feuer.",
     "Alle sind da. Jemand muss das Feuer anzünden, und jemand muss anfangen zu singen. Rat mal, wer.",
     "«Weisst du, was in jener Nacht das Schlimmste war?», fragt die Eule. «Nicht die Brücke. Dass niemand mehr gefragt hat, wann das nächste Sternenlager ist.» Neben ihr beugt sich Noa vor. «Wann ist das nächste Sternenlager?» Die Eule lacht, bis ihr die Tränen kommen.",
     300, ("team", "kreativitaet"), 60, {"garments": ["tshirt_lager"], "carried": "sternenlaterne"}))

write_quest("side", "side_rudelsamstag", "Samstag beim Rudel", [
    ("minigame", "Zeig dem Rudel am Knotentisch einen Knoten", "knot:*", 1),
    ("goto", "Lauf mit dem Rudel auf den Falkenhügel", "aussichtspunkt"),
    ("talk", "Verabschiede dich von Mia", "npc_mia")],
    description="Jeden Samstagnachmittag trifft sich das Wolfsrudel beim Falkennest.", giver="npc_mia", required=["main_4_5"],
    offer="Du kommst! Heute wollen wir einen neuen Knoten lernen und dann um die Wette auf den Falkenhügel. Wer zuletzt oben ist, muss abwaschen!",
    completion="Das war der beste Samstag! Also … bis zum nächsten.", xp=45, skills=("team", "organisation"), batzen=10, repeatable=True,
    extra={"only_weekdays": "Array[int]([5])", "only_from_hour": 14, "only_to_hour": 18})
