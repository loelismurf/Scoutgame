# Erzeugt die Startdaten der endlosen Geschichte (E-039) in data/story/endless/:
#   weaver.tres (Einstellungen, Figuren, Flurnamen), themes/, plots/, sites/
#
#   python tools/data/make_endless_story_data.py
#
# Nur einmal gedacht (wie make_story_data.py): Danach werden die Dateien im Godot-Editor gepflegt.
# Läuft das Skript erneut, überschreibt es die Dateien – eigene Änderungen gehen dann verloren.
#
# Textregeln (siehe documentation/gameplay/endlose-geschichte.md):
#   - Platzhalter: {giver} {wanderer} {fund} {Fund} {ort} {Ort} {richtung} {thema} {menge} {gegenstand}
#     Dativ: {zum_ort} («zur alten Mauer …»), {beim_ort} / {Beim_ort} («beim alten Biwak …»), {ort_dativ},
#     {fund_dativ}
#   - {fund} und {ort} nur dort, wo «die …»/«das …» passt (Nominativ oder Akkusativ), sonst die Dativformen.
#   - Fundstücke und Ortsnamen sind weiblich oder sächlich; Flurnamen männlich oder sächlich («am …»).
import os

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "data", "story", "endless")

GATHER = ["holz", "stein", "fasern", "beeren"]


def q(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def arr(values):
    return "Array[String]([%s])" % ", ".join(q(v) for v in values)


def write(rel, text):
    path = os.path.join(OUT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)


# --------------------------------------------------------------------------------------------
# Einstellungen
# --------------------------------------------------------------------------------------------

WEAVER = {
    "givers": ["npc_vreni", "npc_rueegg", "npc_imhof", "npc_gisler", "npc_eule"],
    "wanderer_names": ["Wanderin Ursina", "Hirt Mattia", "Kartografin Flurina", "Pilzkenner Beat",
                       "Malerin Seraina", "Rover Gian", "Bergführerin Leonie", "Imker Reto",
                       "Fotografin Nadja", "Botanikerin Corina", "Alt-Pfadi «Dachs»", "Sternengucker Luzi"],
    "wanderer_greetings": [
        "Grüezi! Schön, dass hier draussen jemand vorbeikommt.",
        "Ah, eine Pfadi! Allzeit bereit, nicht wahr?",
        "Hier ist es so still – man hört sogar die Ameisen.",
        "Ich mache nur kurz Rast. Der Weg ist weiter, als er auf der Karte aussieht.",
        "Schau dich ruhig um. Ich verrate dir auch, was ich gesehen habe.",
    ],
    "wanderer_swatches": ["stoff_braun", "stoff_orange", "stoff_grau", "stoff_blau", "stoff_gelb", "hemd_beige"],
    "place_names": ["Krähenfels", "Moosbühl", "Hirschboden", "Tannenbühl", "Lärchenstutz", "Dachsgraben",
                    "Erlenried", "Birkenmoos", "Wolfsboden", "Steinriegel", "Föhrenrank", "Rabenstein",
                    "Fuchsloch", "Heidenbühl", "Sonnenrain", "Eichenkopf"],
    "finale_items": ["kekse", "zopf", "wanderstock", "fackel"],
}


def make_weaver():
    items = WEAVER["finale_items"]
    ext = ['[ext_resource type="Script" path="res://scripts/data_types/story_weaver_config.gd" id="1_config"]',
           '[ext_resource type="Resource" path="res://data/world/tannental.tres" id="2_world"]',
           '[ext_resource type="Script" path="res://scripts/data_types/item_data.gd" id="9_item_data"]']
    for index, item in enumerate(items):
        ext.append('[ext_resource type="Resource" path="res://data/items/%s.tres" id="%d_%s"]' % (item, index + 3, item))
    item_refs = ", ".join('ExtResource("%d_%s")' % (index + 3, item) for index, item in enumerate(items))
    swatches = ", ".join('&"%s"' % name for name in WEAVER["wanderer_swatches"])
    text = '[gd_resource type="Resource" script_class="StoryWeaverConfig" format=3]\n\n' + "\n".join(ext) + "\n\n"
    text += "[resource]\nscript = ExtResource(\"1_config\")\n"
    text += 'discoveries_unlock_quest = "main_1_5"\ndiscovery_count = 3\nepisodes_per_story = 3\n'
    text += "givers = %s\n" % arr(WEAVER["givers"])
    text += "wanderer_names = %s\n" % arr(WEAVER["wanderer_names"])
    text += "wanderer_greetings = %s\n" % arr(WEAVER["wanderer_greetings"])
    text += "wanderer_swatches = Array[StringName]([%s])\n" % swatches
    text += "place_names = %s\n" % arr(WEAVER["place_names"])
    text += 'reference_phrase = "vom Pfadiheim"\nreference_point = Vector2(0, -20)\nmax_distance = 370.0\n'
    text += 'world = ExtResource("2_world")\n'
    text += 'finale_items = Array[ExtResource("9_item_data")]([%s])\n' % item_refs
    write("weaver.tres", text)


# --------------------------------------------------------------------------------------------
# Themen: worum sich eine ganze Geschichte dreht
# --------------------------------------------------------------------------------------------

THEMES = [
    {
        "id": "alter_wimpel",
        "titles": ["Der verschwundene Wimpel", "Die Spur des alten Wimpels"],
        "keepsakes": ["die zerrissene Wimpelecke mit einem Falken darauf", "die Wimpelschnur mit drei Knoten"],
        "intros": ["{giver} winkt dich zu sich: «Schau, was ich gefunden habe – {fund}. Das gehörte bestimmt zum Wimpel des alten Falkennests. Der Rest muss noch irgendwo im Tal sein.»",
                   "{giver} hält dir {fund} hin: «Die Eule sagt, der Wimpel sei damals in einer Sturmnacht verschwunden. Vielleicht findest du heraus, wohin.»"],
        "teasers": ["Die Spur ist noch warm. {wanderer} scheint mehr zu wissen, als er oder sie zugibt …",
                    "Ein Stück fehlt noch. Irgendwo im Tal wartet der nächste Hinweis."],
        "finales": ["Der alte Wimpel ist wieder vollständig – geflickt, gewaschen und bereit fürs nächste Lager. {giver} hat feuchte Augen: «Das Falkennest lebt.»",
                    "Zusammen mit {fund_dativ} ergibt alles einen Sinn: Der Wimpel wurde nie gestohlen, sondern versteckt – damit er eines Tages wiedergefunden wird. Von dir."],
        "skills": ["orientierung", "team"],
    },
    {
        "id": "rote_kreuz_karte",
        "titles": ["Die Karte mit dem roten Kreuz", "Das Geheimnis der alten Wanderkarte"],
        "keepsakes": ["die vergilbte Wanderkarte mit einem roten Kreuz", "die Skizze mit Kompasszahlen"],
        "intros": ["{giver} breitet {fund} vor dir aus: «Das lag zwischen alten Zeitungen. Siehst du das Kreuz? Und die Zahlen daneben? Das ist eine Peilung!»",
                   "«Kannst du Karten lesen?», fragt {giver} und zeigt dir {fund}. «Ich nicht so gut. Aber da hat jemand etwas markiert.»"],
        "teasers": ["Die Karte zeigt noch eine zweite Markierung – viel kleiner, fast verwischt.",
                    "Eine Zahl auf der Karte passt nicht. Vielleicht ist es gar keine Peilung, sondern ein Datum?"],
        "finales": ["Am Ende der Peilungen liegt kein Schatz aus Gold – sondern ein altes Lagerbuch voller Wanderrouten. Für eine Pfadi ist das mehr wert.",
                    "Das rote Kreuz markierte den Ort, an dem die alte Abteilung jedes Jahr ihr Lager eröffnet hat. Jetzt kennst du ihn auch."],
        "skills": ["orientierung", "natur"],
    },
    {
        "id": "zeitkapsel",
        "titles": ["Die Zeitkapsel des Falkennests", "Briefe aus einer anderen Zeit"],
        "keepsakes": ["die verrostete Blechdose", "die Liste mit alten Pfadinamen"],
        "intros": ["{giver} schüttelt {fund}. Es klappert. «Die Eule erzählt, die alte Abteilung habe einmal eine Zeitkapsel vergraben. Vielleicht ist das ein Teil davon?»",
                   "«Rate mal, was beim Aufräumen aufgetaucht ist», sagt {giver} und zeigt dir {fund}. «Da steht: ‹Öffnen, wenn das Falkennest wieder Leben hat.›»"],
        "teasers": ["In der Kapsel fehlt etwas. Ein Brief verweist auf einen weiteren Ort.",
                    "Einer der alten Pfadinamen taucht immer wieder auf. Wer war das wohl?"],
        "finales": ["Die Zeitkapsel ist vollständig: Briefe, Fotos und ein Halstuchknoten. Die alte Abteilung grüsst die neue – also dich.",
                    "Ganz unten in der Kapsel liegt ein Zettel: «Wer das liest, gehört jetzt dazu.» {giver} lacht: «Das wussten wir ja schon.»"],
        "skills": ["kreativitaet", "team"],
    },
    {
        "id": "nach_dem_sturm",
        "titles": ["Nach dem Sturm", "Die lange Gewitternacht"],
        "keepsakes": ["die abgerissene Zeltplane", "die verbogene Sturmlaterne"],
        "intros": ["Der Sturm letzte Nacht hat einiges durcheinandergewirbelt. {giver} hält {fund} hoch: «Das ist bis ins Dorf geflogen! Irgendwo draussen braucht jemand Hilfe.»",
                   "{giver} sieht besorgt aus: «Nach dem Gewitter hat man {fund} am Wegrand gefunden. Hoffentlich ist niemandem etwas passiert.»"],
        "teasers": ["Der Sturm hat noch mehr Spuren hinterlassen. Weiter hinten im Tal sieht es nicht besser aus.",
                    "Es ist nicht der letzte Schaden. Aber zusammen schafft man das."],
        "finales": ["Alles ist wieder an seinem Platz. {wanderer} bedankt sich und verspricht, beim nächsten Gewitter rechtzeitig Schutz zu suchen.",
                    "Das Tal hat sich vom Sturm erholt – auch dank dir. {giver} meint: «So funktioniert ein Dorf: Man hilft einander.»"],
        "skills": ["ueberleben", "handwerk"],
    },
    {
        "id": "geheimschrift",
        "titles": ["Die Botschaft in Geheimschrift", "Wer schreibt hier Rätsel?"],
        "keepsakes": ["die Nachricht in Geheimschrift", "die Postkarte ohne Absender"],
        "intros": ["{giver} gibt dir {fund}: «Lauter Striche und Punkte. Ist das nicht so ein Pfadi-Code?»",
                   "«Die lag heute im Briefkasten», sagt {giver} und reicht dir {fund}. «Kein Absender, nur ein gezeichneter Falke.»"],
        "teasers": ["Der nächste Teil der Botschaft ist woanders versteckt – die Spur führt weiter.",
                    "Die Schrift wird klarer. Noch ein Hinweis, dann lässt sich alles entziffern."],
        "finales": ["Die Botschaft ist entschlüsselt: eine Einladung zu einem Lagerfeuer der Ehemaligen. Und du stehst auf der Gästeliste.",
                    "Hinter der Geheimschrift steckte {wanderer} – ein Spiel für alle, die gerne Rätsel lösen. Du hast gewonnen."],
        "skills": ["kreativitaet", "orientierung"],
    },
    {
        "id": "stille_quelle",
        "titles": ["Die stille Quelle", "Wasser für das Tal"],
        "keepsakes": ["die alte Wasserkarte des Tals", "die Messlatte mit Wasserständen"],
        "intros": ["{giver} zeigt auf {fund}: «Früher gab es überall im Tal Quellen. Heute finden wir die Hälfte nicht mehr. Hilfst du mir suchen?»",
                   "«Die Brunnen im Dorf führen weniger Wasser», sagt {giver} und rollt {fund} aus. «Vielleicht ist oben irgendwo etwas verstopft.»"],
        "teasers": ["Eine Quelle läuft wieder – aber das Wasser kommt noch von weiter oben.",
                    "Das Rätsel ist halb gelöst. Die nächste Quelle wartet."],
        "finales": ["Die Quellen sprudeln wieder, die Dorfbrunnen laufen. {giver} stellt dir ein Glas frisches Wasser hin: «Auf das Tal!»",
                    "Mit {fund_dativ} und deinen Notizen weiss jetzt das ganze Dorf, wo das Wasser herkommt – und wie man es schützt."],
        "skills": ["natur", "organisation"],
    },
]


def make_themes():
    for theme in THEMES:
        text = '[gd_resource type="Resource" script_class="StoryThemeData" format=3]\n\n'
        text += '[ext_resource type="Script" path="res://scripts/data_types/story_theme_data.gd" id="1_theme"]\n\n'
        text += '[resource]\nscript = ExtResource("1_theme")\n'
        text += 'id = %s\n' % q(theme["id"])
        text += "title_patterns = %s\n" % arr(theme["titles"])
        text += "keepsakes = %s\n" % arr(theme["keepsakes"])
        text += "intro_patterns = %s\n" % arr(theme["intros"])
        text += "teaser_patterns = %s\n" % arr(theme["teasers"])
        text += "finale_patterns = %s\n" % arr(theme["finales"])
        text += "reward_skills = %s\n" % arr(theme["skills"])
        write("themes/%s.tres" % theme["id"], text)


# --------------------------------------------------------------------------------------------
# Handlungsbausteine: Ablauf einer Episode oder eines Entdeckungsortes
# --------------------------------------------------------------------------------------------

def step(kind, texts, items=None, amount=(1, 3)):
    return {"kind": kind, "texts": texts, "items": items or [], "amount": amount}


PLOTS = [
    # --- Auftakt ---
    {"id": "seltsamer_fund", "roles": ["opening"],
     "titles": ["Ein seltsamer Fund", "Was hat das zu bedeuten?"],
     "offers": ["Woher kommt {fund}? Ein Hinweis zeigt {zum_ort}, {richtung}."],
     "completions": ["{giver} hört gespannt zu. «Dann hatte ich also recht – da steckt mehr dahinter!»"],
     "steps": [step("go_to_site", ["Finde {ort}, {richtung}"]),
               step("interact_site", ["Untersuche, was dort liegt", "Schau dir die Stelle genau an"]),
               step("talk_giver", ["Erzähl {giver}, was du gefunden hast"])]},
    {"id": "geruecht", "roles": ["opening"],
     "titles": ["Man erzählt sich …", "Ein Gerücht im Dorf"],
     "offers": ["Im Dorf erzählt man sich, dass {wanderer} {beim_ort} etwas gesehen hat. {Ort} liegt {richtung}."],
     "completions": ["«Das passt zusammen», murmelt {giver}. «Wir sind auf der richtigen Spur.»"],
     "steps": [step("go_to_site", ["Geh {zum_ort}, {richtung}"]),
               step("talk_wanderer", ["Frag {wanderer}, was hier los war"]),
               step("talk_giver", ["Berichte {giver}, was {wanderer} erzählt hat"])]},
    {"id": "aufbruch", "roles": ["opening"],
     "titles": ["Aufbruch mit Proviant", "Gut vorbereitet ist halb gewonnen"],
     "offers": ["Bevor du losziehst: Pfadis gehen nie ohne Proviant. Danach geht es {zum_ort}, {richtung}."],
     "completions": ["{giver} nickt zufrieden. «Allzeit bereit. Genau so.»"],
     "steps": [step("bring_giver", ["Sammle {menge} {gegenstand} als Proviant"], ["beeren", "holz"], (2, 4)),
               step("go_to_site", ["Wandere {zum_ort}, {richtung}"]),
               step("interact_site", ["Such nach Hinweisen auf {fund}"])]},
    # --- Mitte ---
    {"id": "spurensuche", "roles": ["middle"],
     "titles": ["Spurensuche", "Fussabdrücke im Moos"],
     "offers": ["Die nächste Spur führt {zum_ort}, {richtung}. Halte die Augen offen!"],
     "completions": ["Die Spuren sind eindeutig: Hier war vor kurzem noch jemand."],
     "steps": [step("go_to_site", ["Folge der Spur {zum_ort}, {richtung}"]),
               step("interact_site", ["Lies die Spuren am Boden", "Such nach weiteren Hinweisen"]),
               step("talk_wanderer", ["Frag {wanderer}, ob jemand vorbeigekommen ist"])]},
    {"id": "tauschhandel", "roles": ["middle"],
     "titles": ["Ein Tausch unter Wandernden", "Hilfe gegen Hilfe"],
     "offers": ["{wanderer} wartet {beim_ort}, {richtung}, und weiss etwas über {fund}. Aber zuerst braucht {wanderer} deine Hilfe."],
     "completions": ["«Abgemacht ist abgemacht», sagt {wanderer} und verrät dir, was er oder sie weiss."],
     "steps": [step("go_to_site", ["Triff {wanderer} {beim_ort}, {richtung}"]),
               step("talk_wanderer", ["Hör dir an, was {wanderer} braucht"]),
               step("bring_wanderer", ["Sammle {menge} {gegenstand} für {wanderer}"], GATHER, (2, 5))]},
    {"id": "reparatur", "roles": ["middle", "finale"], "kinds": ["ruine", "biwak", "quelle", "wegkreuz"],
     "titles": ["Etwas ist kaputt", "Pfadis packen an"],
     "offers": ["{Beim_ort}, {richtung}, ist etwas kaputtgegangen. Ohne Reparatur kommt man nicht weiter."],
     "completions": ["Geflickt! Und beim Arbeiten ist dir etwas aufgefallen, das mit {fund_dativ} zu tun hat."],
     "steps": [step("go_to_site", ["Geh {zum_ort}, {richtung}"]),
               step("interact_site", ["Schau dir den Schaden an"]),
               step("collect", ["Sammle {menge} {gegenstand} für die Reparatur"], ["holz", "stein"], (3, 5)),
               step("interact_site", ["Flick den Schaden"])]},
    {"id": "botengang", "roles": ["middle"],
     "titles": ["Eine wichtige Nachricht", "Botengang durchs Tal"],
     "offers": ["{giver} hat eine Nachricht für {wanderer}. Man trifft sich {beim_ort}, {richtung}."],
     "completions": ["{wanderer} liest die Nachricht zweimal. «Danke. Jetzt weiss ich, wo ich weitersuchen muss.»"],
     "steps": [step("talk_giver", ["Hol die Nachricht bei {giver} ab"]),
               step("go_to_site", ["Bring die Nachricht {zum_ort}, {richtung}"]),
               step("talk_wanderer", ["Gib {wanderer} die Nachricht"])]},
    {"id": "aussichtspunkt", "roles": ["middle"], "kinds": ["steinmannli", "wegkreuz"],
     "titles": ["Von oben sieht man mehr", "Zeichen am Wegrand"],
     "offers": ["Ein altes Zeichen {beim_ort}, {richtung}, soll die Richtung zum nächsten Hinweis zeigen."],
     "completions": ["Das Zeichen ist eindeutig. {giver} wird staunen."],
     "steps": [step("go_to_site", ["Finde {ort}, {richtung}"]),
               step("interact_site", ["Entziffere das Zeichen"]),
               step("talk_giver", ["Erzähl {giver}, wohin das Zeichen zeigt"])]},
    # --- Finale ---
    {"id": "aufloesung", "roles": ["finale"],
     "titles": ["Des Rätsels Lösung", "Am Ziel"],
     "offers": ["Alle Hinweise zeigen {zum_ort}, {richtung}. Dort muss sich das Rätsel um {fund} lösen."],
     "completions": ["Geschafft! {giver} kann kaum glauben, was du herausgefunden hast."],
     "steps": [step("go_to_site", ["Geh {zum_ort}, {richtung}"]),
               step("interact_site", ["Öffne, was dort verborgen liegt"]),
               step("talk_wanderer", ["Zeig {wanderer}, was du gefunden hast"]),
               step("talk_giver", ["Bring {giver} die gute Nachricht"])]},
    {"id": "danke_zvieri", "roles": ["finale"],
     "titles": ["Ein Zvieri zum Dank", "Zum Schluss: gemeinsam feiern"],
     "offers": ["Das Rätsel um {fund} ist fast gelöst. Zum Abschluss lädt {wanderer} zu einem Zvieri {beim_ort} ein – bring etwas mit!"],
     "completions": ["Beim Zvieri erzählt {wanderer} die ganze Geschichte. Jetzt passt alles zusammen."],
     "steps": [step("go_to_site", ["Geh {zum_ort}, {richtung}"]),
               step("bring_wanderer", ["Sammle {menge} {gegenstand} fürs Zvieri"], ["beeren"], (3, 5)),
               step("talk_giver", ["Erzähl {giver} das Ende der Geschichte"])]},
    # --- Entdeckungsorte ---
    {"id": "platz_aufraeumen", "roles": ["discovery"], "kinds": ["biwak", "feuerstelle", "quelle", "ruine"],
     "titles": ["Hier sieht's aus!", "Ein Platz zum Wohlfühlen"],
     "offers": ["{Ort} ist ganz verwahrlost. Mit ein bisschen Arbeit wird daraus wieder ein schöner Rastplatz."],
     "completions": ["Der Platz ist wieder einladend. Wer hier vorbeikommt, wird sich freuen."],
     "skills": ["handwerk", "natur"],
     "steps": [step("interact_site", ["Räum den Platz auf"]),
               step("collect", ["Sammle {menge} {gegenstand}"], ["holz", "stein"], (2, 4)),
               step("interact_site", ["Richte den Platz wieder her"])]},
    {"id": "wanderer_braucht_hilfe", "roles": ["discovery"],
     "titles": ["Jemand braucht Hilfe", "Eine Pause am Wegrand"],
     "offers": ["{Beim_ort} rastet {wanderer} und sieht ziemlich erschöpft aus."],
     "completions": ["{wanderer} strahlt: «Was für ein Glück, dass du vorbeigekommen bist!»"],
     "skills": ["team", "ueberleben"],
     "steps": [step("talk_wanderer", ["Frag {wanderer}, was los ist"]),
               step("bring_wanderer", ["Sammle {menge} {gegenstand} für {wanderer}"], GATHER, (2, 4))]},
    {"id": "altes_zeichen", "roles": ["discovery"], "kinds": ["steinmannli", "wegkreuz"],
     "titles": ["Ein altes Zeichen", "Wer war zuerst hier?"],
     "offers": ["{Ort} trägt ein Pfadi-Zeichen, das schon fast verblasst ist. Wer hat es wohl hinterlassen?"],
     "completions": ["Das Zeichen bedeutet «Gutes Wasser in der Nähe». Gut zu wissen!"],
     "skills": ["orientierung", "kreativitaet"],
     "steps": [step("interact_site", ["Untersuche das Zeichen"]),
               step("collect", ["Sammle {menge} {gegenstand}, um das Zeichen zu erneuern"], ["stein", "fasern"], (2, 3)),
               step("interact_site", ["Erneuere das Zeichen"])]},
    {"id": "geschichte_am_ort", "roles": ["discovery"],
     "titles": ["Eine Geschichte aus alten Zeiten", "Was dieser Ort erzählt"],
     "offers": ["{wanderer} sitzt {beim_ort} und erzählt jedem, der zuhört, von früher."],
     "completions": ["Was für eine Geschichte! Du wirst {ort} nicht so schnell vergessen."],
     "skills": ["natur", "kreativitaet"],
     "steps": [step("talk_wanderer", ["Hör {wanderer} zu"]),
               step("interact_site", ["Schau dir an, wovon {wanderer} erzählt"]),
               step("talk_wanderer", ["Erzähl {wanderer}, was du entdeckt hast"])]},
]


def make_plots():
    for plot in PLOTS:
        items = sorted({item for s in plot["steps"] for item in s["items"]})
        ext = ['[ext_resource type="Script" path="res://scripts/data_types/story_plot_data.gd" id="1_plot"]',
               '[ext_resource type="Script" path="res://scripts/data_types/story_plot_step.gd" id="2_step"]',
               '[ext_resource type="Script" path="res://scripts/data_types/item_data.gd" id="9_item_data"]']
        ids = {}
        for index, item in enumerate(items):
            ids[item] = "%d_%s" % (index + 3, item)
            ext.append('[ext_resource type="Resource" path="res://data/items/%s.tres" id="%s"]' % (item, ids[item]))
        subs = []
        for index, s in enumerate(plot["steps"]):
            sub = '[sub_resource type="Resource" id="Step_%d"]\nscript = ExtResource("2_step")\n' % index
            sub += 'kind = %s\n' % q(s["kind"])
            sub += "description_patterns = %s\n" % arr(s["texts"])
            if s["items"]:
                sub += 'items = Array[ExtResource("9_item_data")]([%s])\n' % ", ".join('ExtResource("%s")' % ids[i] for i in s["items"])
                sub += "amount_min = %d\namount_max = %d\n" % s["amount"]
            subs.append(sub)
        text = '[gd_resource type="Resource" script_class="StoryPlotData" format=3]\n\n' + "\n".join(ext) + "\n\n"
        text += "\n".join(subs) + "\n"
        text += '[resource]\nscript = ExtResource("1_plot")\n'
        text += "id = %s\n" % q(plot["id"])
        text += "roles = %s\n" % arr(plot["roles"])
        text += "title_patterns = %s\n" % arr(plot["titles"])
        text += "offer_patterns = %s\n" % arr(plot["offers"])
        text += "completion_patterns = %s\n" % arr(plot["completions"])
        text += 'steps = Array[ExtResource("2_step")]([%s])\n' % ", ".join('SubResource("Step_%d")' % i for i in range(len(plot["steps"])))
        text += "site_kinds = %s\n" % arr(plot.get("kinds", []))
        text += "reward_skills = %s\n" % arr(plot.get("skills", []))
        write("plots/%s.tres" % plot["id"], text)


# --------------------------------------------------------------------------------------------
# Ortsarten
# --------------------------------------------------------------------------------------------

SITES = [
    {"id": "ruine", "labels": ["die alte Mauer am {flur}", "die verfallene Hütte beim {flur}"], "prompt": "Untersuchen"},
    {"id": "biwak", "labels": ["das verlassene Biwak am {flur}", "das alte Zeltlager beim {flur}"], "prompt": "Nachsehen"},
    {"id": "quelle", "labels": ["die Quelle beim {flur}", "die vergessene Brunnenstube am {flur}"], "prompt": "Anpacken"},
    {"id": "wegkreuz", "labels": ["die Weggabelung am {flur}", "das alte Wegkreuz beim {flur}"], "prompt": "Wegweiser prüfen"},
    {"id": "feuerstelle", "labels": ["die alte Feuerstelle am {flur}", "die Feuerstelle beim {flur}"], "prompt": "Holz aufschichten"},
    {"id": "steinmannli", "labels": ["das Steinmannli am {flur}", "das Wegzeichen beim {flur}"], "prompt": "Zeichen ansehen"},
]


def make_sites():
    for site in SITES:
        text = '[gd_resource type="Resource" script_class="StorySiteData" format=3]\n\n'
        text += '[ext_resource type="Script" path="res://scripts/data_types/story_site_data.gd" id="1_site"]\n'
        text += '[ext_resource type="PackedScene" path="res://scenes/story/sites/site_%s.tscn" id="2_scene"]\n\n' % site["id"]
        text += '[resource]\nscript = ExtResource("1_site")\n'
        text += "id = %s\n" % q(site["id"])
        text += "label_patterns = %s\n" % arr(site["labels"])
        text += 'scene = ExtResource("2_scene")\n'
        text += "prompt_text = %s\n" % q(site["prompt"])
        write("sites/%s.tres" % site["id"], text)


if __name__ == "__main__":
    make_weaver()
    make_themes()
    make_plots()
    make_sites()
    print("Daten der endlosen Geschichte geschrieben nach", OUT)
