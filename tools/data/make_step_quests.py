# Schreibt die Quests zu den Etappen der Wolf- und Pfadistufe (E-167): je vier für Jungwolf, Sternwolf, Zweisternwolf und die
# 1. bis 3. Etappe. Sie hängen nicht an der Hauptgeschichte, nur am Ende der Ausbildung (main_1_6).
#
#   python tools/data/make_step_quests.py
#
# Regeln: Unterschriften («sign») nur für Fragen, die in den Aufgaben derselben Etappe stehen (stage_badges_content.py), sonst stellt
# sie niemand. Ersetzt eine Quest eine Aufgabe aus der Geschichte, steht sie dort in STATS als «zählt auch».
# Danach tools/i18n/extract_texts.py laufen lassen.
from quest_writer import write_quest

FALKENNEST_FIRE = "fire:feuerschale_falkennest"
PRACTISE = {"practice_text": '"Der hat sich gelöst. Üb ihn nochmals an der Knotentafel, dann zeigst du ihn mir wieder."'}


def knots(*ids):
    return {"knot_ids": "Array[String]([" + ", ".join(f'"{i}"' for i in ids) + "])", **PRACTISE}


def compass(degrees, seconds):
    return {"compass_bearing": degrees, "marker_delay_seconds": float(seconds)}


# Etappe: (Figur, Erfahrung, Batzen, [(Kürzel, Titel, Beschreibung, Angebot, Abschluss, Fähigkeiten, Ziele)])
STEPS = {
    "wolf_etappe_1": ("npc_ayla", 40, 10, [
        ("knoten", "Zwei Knoten fürs Rudel", "Wer ins Rudel kommt, lernt zuerst zwei Knoten.",
         "Jeder Jungwolf kann zwei Knoten: den Samariterknoten und den Weberknoten. Den einen kennst du schon. Üb den anderen an der Knotentafel und zeig mir dann, was hängen geblieben ist.",
         "Der hält! Mit diesen zwei kommst du durch die halbe Wolfszeit.", ["handwerk"], [
             ("minigame", "Knüpf an der Knotentafel den Weberknoten", "knot:weberknoten"),
             ("knot_exam", "Zeig Ayla einen der beiden Knoten", "npc_ayla", knots("samariterknoten", "weberknoten")),
         ]),
        ("helfen", "Pflaster und Notruf", "Kleine Unfälle passieren in jedem Rudel. Gut, wenn jemand weiss, was zu tun ist.",
         "Gestern hatte Noa Nasenbluten, und alle haben etwas anderes gerufen. Mach am Übungsposten einen Kurs in Erster Hilfe und hol dir dann die Unterschriften für Nasenbluten, den Sanikasten und die Notrufnummern.",
         "Jetzt weiss im Rudel jemand Bescheid. Das beruhigt mich sehr.", ["erste_hilfe"], [
             ("minigame", "Mach einen Kurs in Erster Hilfe am Übungsposten", "lesson:eh_*"),
             ("sign", "Hol dir drei Unterschriften: Nasenbluten, Sanikasten, Notrufnummern", ["nasenbluten", "sanikasten", "notrufnummern"]),
             ("talk", "Erzähl Ayla davon", "npc_ayla"),
         ]),
        ("botschaft", "Zettel ohne Worte", "Ein Rudel braucht Botschaften, die nur das Rudel lesen kann.",
         "Beim Geländespiel hat das andere Rudel unsere Zettel gelesen. Lern am Übungsposten eine Geheimschrift. Die Eule fragt dich danach aus, und der Stationsvorstand weiss alles über SOS.",
         "Das liest uns keiner mehr mit. Der nächste Zettel ist für dich!", ["team"], [
             ("minigame", "Mach am Übungsposten den Kurs zur Geheimschrift", "lesson:ue_geheimschrift"),
             ("sign", "Hol dir zwei Unterschriften: Geheimschrift und SOS", ["geheimschrift", "sos"]),
             ("talk", "Sag Ayla Bescheid", "npc_ayla"),
         ]),
        ("znueni", "Znüni am Feuer", "In der Outdoorküche packen alle mit an.",
         "In meiner Küche fehlt eine helfende Pfote! Sammle Kräuter, koch über dem Feuer einen Tee und bring ihn mir. Aber zuerst rufst du das Rudel zusammen: mit Gesten, ohne ein Wort.",
         "Mmh, genau richtig. Und alle sind gekommen, ohne dass jemand schreien musste.", ["kochen", "team"], [
             ("count", "Mach drei Gesten, damit das Rudel dich sieht", "emotes_sent", 3),
             ("collect", "Sammle 2 Kräuter", "kraeuter", 2),
             ("craft", "Koch über einem Feuer einen Kräutertee", "kraeutertee"),
             ("deliver", "Bring Ayla den Tee", "kraeutertee", "npc_ayla", 1),
         ]),
    ]),
    "wolf_etappe_2": ("npc_ayla", 50, 10, [
        ("stock", "Ein Stock für lange Wege", "Ein Sternwolf ist gut zu Fuss, am liebsten mit eigenem Stock.",
         "Meinen Wanderstock habe ich geschnitzt, als ich so weit war wie du. Mach dir an der Werkbank auch einen und lauf ihn gleich ein: einen ganzen Kilometer!",
         "Der liegt gut in der Hand. Jetzt noch ein paar Kerben, für jede Wanderung eine.", ["handwerk", "orientierung"], [
             ("craft", "Schnitz an der Werkbank einen Wanderstock", "wanderstock"),
             ("count", "Geh damit einen Kilometer zu Fuss", "walked_m", 1000),
             ("talk", "Zeig Ayla deinen Stock", "npc_ayla"),
         ]),
        ("feuer", "Welches Holz, welches Feuer", "Gutes Feuer beginnt beim Holz.",
         "Nasses Holz raucht nur. Bring mir zehn Stück gutes Brennholz, dann zeig mir ein Feuer in der Feuerschale. Förster Rüegg fragt dich nach dem Holz und ich nach den Feuerarten.",
         "Kein Rauch, schöne Flammen. So koche ich gern!", ["ueberleben"], [
             ("collect", "Sammle 10 Holz", "holz", 10),
             ("minigame", "Mach Feuer in der Feuerschale beim Falkennest", FALKENNEST_FIRE),
             ("sign", "Hol dir zwei Unterschriften: Brennholz und Feuerarten", ["brennholz", "feuer_arten"]),
             ("deliver", "Bring Ayla das Holz", "holz", "npc_ayla", 10),
         ]),
        ("natur", "Was wächst denn da?", "Im Fuchsenwald gibt es mehr als nur Tannen.",
         "Kannst du eine Buche von einer Birke unterscheiden? Geh mit offenen Augen auf den Aussichtspunkt, fotografier unterwegs ein Tier und lass dich dann von Förster Rüegg ausfragen.",
         "Das Bild kommt in die Küche. Und den Wald siehst du jetzt mit anderen Augen, stimmts?", ["natur"], [
             ("goto", "Geh auf den Aussichtspunkt", "aussichtspunkt"),
             ("minigame", "Fotografier ein Tier", "photo:*"),
             ("sign", "Hol dir zwei Unterschriften: Bäume und geschützte Pflanzen", ["baeume", "geschuetzt"]),
             ("talk", "Zeig Ayla das Bild", "npc_ayla"),
         ]),
        ("morsen", "Kurz, lang, kurz", "Mit Licht und Ton kann man weiter reden als mit der Stimme.",
         "In der Nacht schicke ich dem Rudel manchmal Lichtzeichen. Lern am Übungsposten morsen und hol dir beim Stationsvorstand die Unterschrift. Und weil wir gerade dabei sind: Ein Lied am Feuer ist auch eine Botschaft.",
         "Kurz, kurz, kurz: verstanden! Heute Abend blinke ich zurück.", ["team", "kreativitaet"], [
             ("minigame", "Mach am Übungsposten den Morsekurs", "lesson:ue_morsen"),
             ("sign", "Hol dir die Unterschrift fürs Morsen", ["morsen"]),
             ("minigame", "Stimm an einem Feuer ein Lied an", "song:*"),
             ("talk", "Erzähl Ayla davon", "npc_ayla"),
         ]),
    ]),
    "wolf_etappe_3": ("npc_ayla", 60, 15, [
        ("karte", "Karte lesen wie die Grossen", "Wer Karten lesen kann, führt das Rudel an.",
         "Du bist schon fast ein Pfadi. Dann findest du auch das hier: Such auf der Karte ({key:toggle_map}) den Hügel gleich östlich vom Falkennest, von dem man das ganze Tal sieht, und zeig auf ihn. Danach gehst du hin.",
         "Zuerst auf dem Papier, dann mit den Füssen. Genau so geht das!", ["orientierung"], [
             ("map", "Such den Aussichtspunkt auf der Karte und zeig auf ihn", "wolf_aussicht", {"map_position": "Vector2(26, -11)", "tolerance": "22.0"}),
             ("goto", "Geh hin", "aussichtspunkt"),
             ("interact", "Lies die Tafel dort oben", "aussichtstafel"),
             ("talk", "Erzähl Ayla, was du gesehen hast", "npc_ayla"),
         ]),
        ("beeren", "Aus Wald und Wiese", "Was im Tal wächst, schmeckt am besten.",
         "Heute gibt es Dessert! Sammle Beeren und koch daraus ein Kompott. Den Apfel dazu bekommst du im Dorfladen. Und erzähl mir, was man mit Lebensmitteln im Lager alles falsch machen kann.",
         "Das Rudel hat den Topf ausgeleckt. Mehr Lob gibt es nicht.", ["kochen", "natur"], [
             ("collect", "Sammle 4 Beeren", "beeren", 4),
             ("craft", "Koch über einem Feuer ein Beerenkompott", "beerenkompott"),
             ("sign", "Hol dir die Unterschrift zu den Lebensmitteln", ["lebensmittel"]),
             ("deliver", "Bring Ayla das Kompott", "beerenkompott", "npc_ayla", 1),
         ]),
        ("spiel", "Du erklärst, alle spielen", "Ein gutes Spiel braucht jemanden, der es gut erklärt.",
         "Heute darfst du das Spiel aussuchen. Luca weiss, wie man fair spielt und wie aus Fangen ein Piratenspiel wird. Dann geh zu Mia ins Dorf und mach es ihr vor, mit Händen und Füssen.",
         "Mia erzählt schon allen davon. Nächstes Mal bin ich die Piratin!", ["team", "organisation"], [
             ("sign", "Hol dir zwei Unterschriften: Fairplay und Spiel anpassen", ["fairplay", "spiel_anpassen"]),
             ("talk", "Erklär Mia dein Spiel", "npc_mia"),
             ("count", "Mach es mit fünf Gesten vor", "emotes_sent", 5),
             ("talk", "Sag Ayla, wie es war", "npc_ayla"),
         ]),
        ("freude", "Kleine Freuden", "Zum Pfadigesetz gehört, anderen eine Freude zu machen.",
         "Bald kommst du in die Pfadistufe. Dort gibt es ein Gesetz und ein Versprechen, aber keine Strafen. Lass dir von der Eule erklären, warum. Und dann tust du zweimal etwas für andere, vom Gute-Tat-Brett.",
         "Hast du die Gesichter gesehen? Darum machen wir das.", ["team"], [
             ("sign", "Hol dir zwei Unterschriften: Pfadigesetz und Versprechen", ["pfadigesetz", "versprechen"]),
             ("count", "Erledige zwei gute Taten vom Brett", "good_deeds", 2),
             ("talk", "Erzähl Ayla davon", "npc_ayla"),
         ]),
    ]),
    "pfadi_etappe_1": ("npc_luca", 60, 15, [
        ("feuer", "Tee über dem eigenen Feuer", "Ein eigenes Feuer, ein eigener Topf: So beginnt die Pfadistufe.",
         "Willkommen bei den Pfadis! Hier macht niemand das Feuer für dich. Frag Förster Rüegg, worauf man achten muss, dann feuerst du selbst ein und kochst einen Tee. Für zwei, bitte.",
         "Schmeckt nach Rauch, also perfekt. Schön, dass du da bist.", ["ueberleben", "kochen"], [
             ("sign", "Hol dir die Unterschrift zu den Feuerregeln", ["feuer_regeln"]),
             ("minigame", "Mach Feuer in der Feuerschale beim Falkennest", FALKENNEST_FIRE),
             ("craft", "Koch über einem Feuer einen Kräutertee", "kraeutertee"),
             ("deliver", "Bring Luca den Tee", "kraeutertee", "npc_luca", 1),
         ]),
        ("knoten", "Der Mastwurf sitzt", "Mit dem Mastwurf beginnt jeder Lagerbau.",
         "Ohne Mastwurf steht kein Lagertor. Knüpf ihn an der Knotentafel, mach mir ein Seil und zeig mir dann, was du kannst. Ich nehme aber irgendeinen Knoten dran!",
         "Sitzt. Beim nächsten Lagerbau stehst du neben mir.", ["handwerk"], [
             ("minigame", "Knüpf an der Knotentafel den Mastwurf", "knot:mastwurf"),
             ("craft", "Stell an der Werkbank ein Seil her", "seil"),
             ("knot_exam", "Zeig Luca den Knoten, den er sehen will", "npc_luca", knots("samariterknoten", "weberknoten", "mastwurf")),
         ]),
        ("notfall", "Wenn etwas passiert", "Im Notfall zählt, dass jemand weiss, was zuerst kommt.",
         "Letztes Jahr ist im Lager jemand vom Baum gefallen. Alles ging gut aus, weil zwei von uns ruhig geblieben sind. Mach den Notfallkurs und hol dir die Unterschriften: Unfall, Alarmieren, Verbrennung.",
         "Schauen, denken, handeln. Mit dir gehe ich überall hin.", ["erste_hilfe"], [
             ("minigame", "Mach am Übungsposten den Kurs zum Notfall", "lesson:eh_notfall"),
             ("sign", "Hol dir drei Unterschriften: Unfall, Alarmieren, Verbrennung", ["unfall", "alarmieren", "verbrennung"]),
             ("talk", "Besprich es mit Luca", "npc_luca"),
         ]),
        ("wanderung", "Zwei Kilometer und ein Steg", "Die erste Wanderung mit der Pfadistufe.",
         "Pfadis gehen zu Fuss. Zuerst erzählst du mir, was in den Rucksack gehört, dann läufst du zwei Kilometer. Das Ziel ist der Steg am Birkensee. Wer mag, hält die Füsse ins Wasser.",
         "Keine Blasen? Dann hast du richtig gepackt.", ["orientierung"], [
             ("sign", "Hol dir die Unterschrift zum Wandern", ["wandern"]),
             ("count", "Geh zwei Kilometer zu Fuss", "walked_m", 2000),
             ("goto", "Geh zum Steg am Birkensee", "birkensee_steg"),
             ("talk", "Melde dich bei Luca zurück", "npc_luca"),
         ]),
    ]),
    "pfadi_etappe_2": ("npc_luca", 70, 20, [
        ("karte", "Höhenkurven lügen nicht", "Eine gute Karte zeigt auch, wie steil es wird.",
         "Heute planst du. Der Stationsvorstand erklärt dir Massstab, Höhenkurven und Koordinaten. Dann suchst du auf der Karte ({key:toggle_map}) die Alp Sonnenegg, ganz im Norden vom Tal, und gehst hinauf.",
         "Zuerst die Karte, dann der Berg. So kommt man an, wo man hinwill.", ["orientierung"], [
             ("sign", "Hol dir drei Unterschriften: Massstab, Höhenkurven, Koordinaten", ["massstab", "hoehenkurven", "koordinaten"]),
             ("map", "Such die Alp Sonnenegg auf der Karte und zeig auf sie", "pfadi_alp", {"map_position": "Vector2(-61.5, -312)", "tolerance": "35.0"}),
             ("goto", "Geh hinauf zur Alp Sonnenegg", "alp_sonnenegg"),
             ("talk", "Melde dich bei Luca zurück", "npc_luca"),
         ]),
        ("kueche", "Kochen für die Gruppe", "Hungrige Pfadis sind keine geduldigen Pfadis.",
         "Unsere Gruppe hat Hunger, und Ayla ist mit dem Rudel unterwegs. Hol Holz, mach Feuer und koch drei Mal etwas. Was, ist mir egal, Hauptsache warm.",
         "Alle satt, sogar ich. Du darfst wieder kochen!", ["kochen", "organisation"], [
             ("collect", "Hol 8 Holz", "holz", 8),
             ("minigame", "Mach Feuer in der Feuerschale beim Falkennest", FALKENNEST_FIRE),
             ("count", "Koch drei Mal etwas über einem Feuer", "crafted_at:feuerstelle", 3),
             ("talk", "Ruf Luca zum Essen", "npc_luca"),
         ]),
        ("sanitaet", "Sanität im Einsatz", "Ein Verband muss halten, auch wenn es schnell gehen muss.",
         "Im nächsten Lager brauchen wir jemanden für die Sanität. Mach die Kurse zu Wunden und zur Bewusstlosigkeit. Vreni fragt dich nachher nach Druckverband, Wunden und Seitenlage.",
         "Du bekommst die Sanitasche. Hoffentlich bleibt sie zu.", ["erste_hilfe"], [
             ("minigame", "Mach am Übungsposten den Kurs zu Wunden", "lesson:eh_wunden"),
             ("minigame", "Mach am Übungsposten den Kurs zur Bewusstlosigkeit", "lesson:eh_bewusstlos"),
             ("sign", "Hol dir drei Unterschriften: Druckverband, Wunde, Seitenlage", ["druckverband", "wunde", "seitenlage"]),
             ("talk", "Hol dir bei Luca die Sanitasche ab", "npc_luca"),
         ]),
        ("knoten", "Knoten, an denen man hängt", "Bei der Seilbrücke muss jeder Knoten halten.",
         "Für eine Seilbrücke reichen drei Knoten: Mastwurf, Achterknoten und Palstek. An ihnen hängt am Schluss ein Mensch. Üb die zwei neuen an der Knotentafel und zeig mir dann einen davon.",
         "Daran würde ich mich hängen. Das ist das grösste Lob, das ich habe.", ["handwerk"], [
             ("minigame", "Knüpf an der Knotentafel den Achterknoten", "knot:achterknoten"),
             ("minigame", "Knüpf an der Knotentafel den Palstek", "knot:palstek"),
             ("knot_exam", "Zeig Luca den Knoten, den er sehen will", "npc_luca", knots("mastwurf", "achterknoten", "palstek")),
         ]),
    ]),
    "pfadi_etappe_3": ("npc_luca", 90, 25, [
        ("kompass", "Nur der Nadel nach", "Mit dem Kompass findet man ein Ziel, das man nicht sieht.",
         "Karte weg, Kompass raus! Hast du keinen, gibt es ihn im Dorfladen. Zuerst erklärst du mir Azimut und Einschneiden. Dann gehst du von hier in Richtung 121 Grad, bis du nicht mehr weiterkannst, ohne nass zu werden.",
         "Trocken geblieben und richtig angekommen. Die Nadel lügt nie, höchstens neben einem Sackmesser.", ["orientierung"], [
             ("collect", "Nimm einen Kompass mit", "kompass", 1),
             ("sign", "Hol dir zwei Unterschriften: Azimut und Einschneiden", ["azimut", "einschneiden"]),
             ("goto", "Geh mit dem Kompass vom Falkennest in Richtung 121°", "birkensee_steg", compass(121, 240)),
             ("talk", "Sag Luca, wo du gelandet bist", "npc_luca"),
         ]),
        ("lauf", "Drei Posten, keine Karte", "Ein Orientierungslauf, bei dem nur der Kompass hilft.",
         "Ich habe einen Lauf gesteckt. Erster Posten: vom Falkennest 329 Grad, der Steinmann auf dem Fuchsenhubel. Zweiter Posten: von dort 55 Grad, hinauf zur Alp. Auf der Karte ist nichts eingezeichnet, erst wenn du lange suchst.",
         "Alle Posten gefunden! Nächstes Mal steckst du den Lauf, und ich suche.", ["orientierung", "ueberleben"], [
             ("collect", "Nimm einen Kompass mit", "kompass", 1),
             ("goto", "Posten 1: vom Falkennest in Richtung 329°", "fuchsenhubel", compass(329, 300)),
             ("goto", "Posten 2: vom Fuchsenhubel in Richtung 55°", "alp_sonnenegg", compass(55, 240)),
             ("talk", "Zurück ans Ziel, zu Luca", "npc_luca"),
         ]),
        ("rudel", "Ein Nachmittag fürs Rudel", "Wer viel kann, gibt es weiter.",
         "Ayla braucht heute frei. Übernimmst du das Rudel? Hol Mia ab, zeig den Kleinen einen Knoten und geh mit ihnen auf den Aussichtspunkt. Du bist verantwortlich, dass alle wieder heimkommen.",
         "Alle da, alle zufrieden, und Mia redet nur noch von dir. Du kannst leiten.", ["team", "organisation"], [
             ("talk", "Hol Mia im Dorf ab", "npc_mia", {"done_text": '"Du leitest heute? Super! Zeigst du uns einen Knoten? Und dann auf den Hügel, wer zuerst oben ist!"'}),
             ("minigame", "Zeig dem Rudel an der Knotentafel einen Knoten", "knot:*"),
             ("goto", "Geh mit dem Rudel auf den Aussichtspunkt", "aussichtspunkt"),
             ("talk", "Bring Mia nach Hause", "npc_mia", {"done_text": '"Schon fertig? Das war der beste Nachmittag! Sag Luca, du sollst wiederkommen."'}),
             ("talk", "Berichte Luca", "npc_luca"),
         ]),
        ("verantwortung", "Auf dich kann man zählen", "Verantwortung heisst: da sein, wenn es darauf ankommt.",
         "Zur dritten Etappe gehört, dass andere sich auf dich verlassen können. Vreni erklärt dir, wie man jemanden transportiert und überwacht. Die Eule fragt nach dem Sinn des Pfadigesetzes. Und dann: drei gute Taten, ohne dass es jemand merkt.",
         "Gemerkt habe ich es natürlich doch. Danke. Auf dich kann man zählen.", ["erste_hilfe", "team"], [
             ("sign", "Hol dir drei Unterschriften: Transport, Überwachen, Sinn des Gesetzes", ["transport", "ueberwachen", "gesetz_sinn"]),
             ("count", "Erledige drei gute Taten vom Brett", "good_deeds", 3),
             ("talk", "Sprich mit Luca", "npc_luca"),
         ]),
    ]),
}

for badge_id, (giver, xp, batzen, quests) in STEPS.items():
    short = badge_id.replace("_etappe_", "")
    for key, title, description, offer, completion, skills, objectives in quests:
        write_quest("scout", f"step_{short}_{key}", title, objectives, description=description, giver=giver, offer=offer, completion=completion,
                    required=["main_1_6"], xp=xp, skills=skills, batzen=batzen, extra={"step_badge": f'"{badge_id}"'}, folder="steps")
