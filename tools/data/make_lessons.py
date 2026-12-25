# Schreibt die Kurse der Übungsposten nach data/lessons/. Danach python tools/i18n/extract_texts.py laufen lassen.
#
#   python tools/data/make_lessons.py
#
# Inhalte in eigenen Worten nach den Themen von thilo.scouts.ch (Erste Hilfe, Übermitteln, Draussen sein).
# Schritte: wahl(Frage, richtige Antwort, falsche …), folge(Auftrag, 1., 2., 3. …), text(Frage, Lösung), morsen(Auftrag, Wort).
# Der letzte Wert jedes Schritts ist die Erklärung, die nach der richtigen Antwort erscheint; bild=… siehe LessonPicture.
import json
import os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "lessons")
MORSE = dict(zip("ABCDEFGHIJKLMNOPQRSTUVWXYZ", (".- -... -.-. -.. . ..-. --. .... .. .--- -.- .-.. -- -. --- .--. --.- .-. ... - ..- ...- .-- -..- -.-- --..").split()))
XP = 30


def step(kind, prompt, explanation, options=(), answer="", bild=""):
    return {"kind": kind, "prompt": prompt, "explanation": explanation, "options": list(options), "answer": answer, "picture": bild}


def wahl(frage, *rest, bild=""):
    return step(0, frage, rest[-1], options=rest[:-1], bild=bild)


def folge(auftrag, *rest, bild=""):
    return step(1, auftrag, rest[-1], options=rest[:-1], bild=bild)


def text(frage, loesung, erklaerung, bild=""):
    return step(2, frage, erklaerung, answer=loesung, bild=bild)


def morsen(auftrag, wort, erklaerung):
    return step(3, auftrag, erklaerung, answer=" ".join(MORSE[letter] for letter in wort))


EH = ("erste_hilfe", ["erste_hilfe"])
UE = ("uebermitteln", ["team", "organisation"])
DS = ("draussen", ["orientierung", "ueberleben"])

LESSONS = [
    # --- Erste Hilfe -------------------------------------------------------------------------------------------------
    (EH, "eh_notfall", "Im Notfall", "Ein Unfall! Mit dem Ampelschema behältst du einen kühlen Kopf.", [
        folge("In welcher Reihenfolge gehst du vor?", "Rot: Schauen – was ist passiert, wer ist beteiligt?", "Gelb: Denken – welche Gefahr besteht für mich und andere?",
              "Grün: Handeln – sichern, alarmieren, helfen", "Zuerst schauen, dann denken, dann handeln. Wer kopflos losrennt, bringt sich selbst in Gefahr."),
        wahl("Was kommt immer zuerst?", "Die eigene Sicherheit", "Fotos für die Versicherung", "Dem Verletzten etwas zu trinken geben",
             "Nur wer selbst sicher ist, kann helfen. Sichere die Unfallstelle, bevor du näher gehst."),
        text("Welche Nummer hat die Sanität in der Schweiz?", "144", "144 ist die Sanität. Sie sagt dir auch am Telefon, was du tun kannst."),
        wahl("Welche Nummern gehören zu Polizei und Feuerwehr?", "117 Polizei, 118 Feuerwehr", "118 Polizei, 117 Feuerwehr", "145 Polizei, 1414 Feuerwehr",
             "117 Polizei, 118 Feuerwehr. 112 geht in ganz Europa, 1414 ruft die Rega, 145 hilft bei Vergiftungen."),
        folge("Was sagst du am Telefon? Bring die Fragen in eine gute Reihenfolge.", "Wo ist es passiert?", "Was ist passiert?", "Wie viele sind verletzt und wie schwer?",
              "Wer ruft an, und welche Nummer hast du?", "Der Ort zuerst: Bricht die Verbindung ab, kommt trotzdem Hilfe. Und leg erst auf, wenn die Zentrale es sagt."),
    ]),
    (EH, "eh_bewusstlos", "Jemand reagiert nicht", "Eine Person liegt am Boden und bewegt sich nicht. Jetzt zählt jede Minute.", [
        folge("Was machst du der Reihe nach?", "Ansprechen und an den Schultern berühren", "Um Hilfe rufen und 144 alarmieren", "Atmung prüfen: sehen, hören, fühlen",
              "Atmet sie normal: in die Seitenlage bringen", "Ansprechen, alarmieren, Atmung prüfen, handeln. Schick jemanden los, der einen Defibrillator holt."),
        wahl("Warum die Seitenlage?", "Damit die Atemwege frei bleiben, auch wenn die Person erbricht", "Damit die Person besser schläft", "Damit die Beine warm bleiben",
             "In der Seitenlage kann alles aus dem Mund abfliessen. Prüf die Atmung weiter, bis die Sanität da ist."),
        folge("Wie bringst du jemanden in die Seitenlage?", "Neben die Person knien, den nahen Arm nach oben anwinkeln", "Den fernen Handrücken an die nahe Wange legen",
              "Das ferne Knie aufstellen und die Person zu dir drehen", "Kopf vorsichtig nach hinten neigen, Mund nach unten richten",
              "So liegt die Person stabil. Deck sie zu und bleib bei ihr."),
        wahl("Die Person atmet nicht oder nur schnappend. Was tust du?", "Sofort mit der Herzdruckmassage beginnen", "Warten, bis die Sanität kommt", "Wasser ins Gesicht spritzen",
             "Drück fest und schnell in der Mitte der Brust, 100 bis 120 Mal pro Minute. Falsch ist nur, nichts zu tun."),
        text("Wer beatmen kann, wechselt ab: 30 Mal drücken, dann wie viele Male beatmen?", "2", "30 zu 2. Traust du dich nicht zu beatmen, drückst du einfach ohne Pause weiter."),
    ]),
    (EH, "eh_wunden", "Wunden und Blutungen", "Beim Schnitzen abgerutscht oder auf dem Kies gestürzt: Das kommt in jedem Lager vor.", [
        folge("Eine kleine Schürfwunde. Was machst du?", "Hände waschen und Handschuhe anziehen", "Wunde mit sauberem Wasser spülen", "Desinfizieren", "Mit Pflaster oder Verband abdecken",
              "Zuerst sauber machen, dann abdecken. Handschuhe schützen euch beide."),
        folge("Eine Wunde blutet stark. Wie machst du einen Druckverband?", "Die Person hinlegen und die Wunde hochhalten", "Saubere Kompresse fest auf die Wunde drücken",
              "Mit einer Binde umwickeln", "Etwas Festes auf die Stelle legen und straff weiterwickeln", "Der Druck stoppt die Blutung. Bei starker Blutung immer 144 alarmieren."),
        wahl("Ein Ast steckt tief in der Wunde. Was tust du?", "Stecken lassen, polstern und 144 rufen", "Schnell herausziehen", "Abbrechen und weiterwandern",
             "Der Gegenstand dichtet die Wunde ab. Ziehst du ihn heraus, kann es viel stärker bluten."),
        wahl("Nasenbluten! Was hilft?", "Kopf nach vorne, Nasenflügel zudrücken, etwas Kühles in den Nacken", "Kopf in den Nacken legen", "Fest schnäuzen",
             "Mit dem Kopf nach vorne läuft das Blut nicht in den Hals. Hört es nach etwa 20 Minuten nicht auf, muss man zum Arzt."),
        wahl("Wann musst du mit einer Wunde zum Arzt?", "Wenn sie tief ist, klafft oder rot und heiss wird", "Bei jedem Kratzer", "Nie, alles heilt von selbst",
             "Klaffende Wunden müssen innerhalb von wenigen Stunden versorgt werden. Denk auch an die Starrkrampf-Impfung."),
    ]),
    (EH, "eh_unterwegs", "Fuss umgeknickt, Blasen", "Unterwegs passiert es schnell: ein falscher Tritt oder ein neuer Schuh.", [
        folge("Fuss umgeknickt! Die Regel heisst PECH. Was bedeuten die Buchstaben?", "P – Pause machen, nicht weitergehen", "E – Eis oder etwas Kaltes auflegen", "C – Compression: elastisch einbinden",
              "H – Hochlagern", "Pause, Eis, Compression, Hochlagern. Leg Eis nie direkt auf die Haut."),
        wahl("Woran merkst du, dass etwas gebrochen sein könnte?", "Starke Schmerzen, Schwellung, und die Stelle sieht krumm aus", "Die Person hat Hunger", "Der Schuh ist nass",
             "Im Zweifel behandelst du es wie einen Bruch: nicht bewegen, polstern, ruhigstellen, alarmieren."),
        wahl("Du spürst beim Wandern eine heisse Stelle an der Ferse. Was machst du?", "Sofort anhalten und ein Blasenpflaster aufkleben", "Schneller gehen", "Die Schuhe enger schnüren",
             "Vor der Blase ist die beste Zeit! Trockene Socken und eingelaufene Schuhe helfen auch."),
        wahl("Die Blase ist schon da und zu. Was tust du?", "Zu lassen und gepolstert abkleben", "Aufstechen und die Haut abziehen", "Mit Sand einreiben",
             "Die Haut über der Blase schützt vor Keimen. Ist sie offen: reinigen, desinfizieren, abdecken."),
        wahl("Wie trägst du mit wenig Leuten jemanden, der nicht gehen kann, sicher weg?", "Zu zweit auf den verschränkten Händen oder auf einer Blache mit Stangen", "An den Armen ziehen", "Auf den Schultern rennen",
             "Tragt nur so weit wie nötig, macht Pausen und sprecht mit der Person. Bei Verdacht auf eine Rückenverletzung wird nicht bewegt."),
    ]),
    (EH, "eh_hitze_kaelte", "Hitze und Kälte", "Sonne, Feuer, Schnee und Regen: Der Körper mag keine Extreme.", [
        wahl("Jemand hat einen roten, heissen Kopf, Kopfweh und ihm ist schlecht. Was ist es?", "Ein Sonnenstich", "Eine Unterkühlung", "Muskelkater",
             "Zu viel Sonne auf Kopf und Nacken. Ein Hut beugt vor."),
        folge("Was hilft bei Sonnenstich?", "In den Schatten bringen", "Mit erhöhtem Oberkörper hinlegen", "Kopf und Nacken mit feuchten Tüchern kühlen", "Schluckweise trinken lassen",
              "Bleib dabei. Wird die Person verwirrt oder schläfrig: 144."),
        wahl("Finger am heissen Kochtopf verbrannt. Was machst du?", "Mindestens 10 Minuten unter fliessendes, kühles Wasser halten", "Butter oder Zahnpasta darauf streichen", "Eiswürfel direkt darauf pressen",
             "Kühles, nicht eiskaltes Wasser. Hausmittel wie Butter machen es schlimmer. Grosse Verbrennungen gehören in Arzthände."),
        folge("Jemand ist nass, schlottert und ist ganz blass. Was tust du?", "Aus Wind und Regen bringen", "Nasse Kleider ausziehen", "In trockene Kleider, Schlafsack oder Rettungsdecke packen", "Warmen, süssen Tee geben",
              "Langsam aufwärmen. Nicht reiben und nicht herumrennen lassen. Hört das Schlottern auf und wird die Person schläfrig, ist es ein Notfall."),
        wahl("Kleider haben Feuer gefangen. Was rufst du?", "Stehen bleiben, hinlegen, wälzen!", "Renn, so schnell du kannst!", "Wirf die Arme hoch!",
             "Rennen facht die Flammen an. Eine Decke oder Wasser hilft beim Löschen."),
    ]),
    (EH, "eh_natur", "Zecken, Stiche, Baden", "Die meisten Tiere tun dir nichts. Und bei den anderen weisst du, was zu tun ist.", [
        folge("Du findest eine Zecke am Bein. Was machst du?", "Mit einer Pinzette ganz nah an der Haut fassen", "Langsam und gerade herausziehen", "Die Stelle desinfizieren", "Datum aufschreiben und die Stelle beobachten",
              "Je schneller sie weg ist, desto besser. Kein Öl, kein Leim. Wird die Stelle grösser und rot: zum Arzt."),
        wahl("Wie beugst du Zecken vor?", "Lange Hosen, Zeckenspray und am Abend den Körper absuchen", "Barfuss durchs hohe Gras laufen", "Viel Zucker essen",
             "Zecken sitzen in Gräsern und Büschen. Sie mögen Kniekehlen, Achseln und den Haaransatz."),
        wahl("Nach einem Wespenstich schwillt das Gesicht an, und das Atmen fällt schwer. Was tust du?", "Sofort 144 rufen und ein Notfallmedikament geben, falls die Person eines dabei hat", "Abwarten bis morgen", "Einen Spaziergang machen",
             "Das ist eine allergische Reaktion und lebensgefährlich. Frag vor jedem Lager, wer Allergien hat."),
        folge("Jemand ist am Ertrinken. Was machst du?", "Um Hilfe rufen und alarmieren", "Etwas zuwerfen, das schwimmt, oder einen Ast hinhalten", "Nur ausgebildete Personen gehen ins Wasser", "An Land: Atmung prüfen und warm halten",
              "Wer ertrinkt, klammert sich fest. Darum hilfst du vom Ufer aus."),
        wahl("Was gehört in jede Gruppenapotheke?", "Handschuhe, Kompressen, Binden, Pflaster, Desinfektion, Pinzette und Rettungsdecke", "Taschenmesser, Schnur und Landjäger", "Nur Hustensirup",
             "Kontrolliere vor jedem Anlass Inhalt und Ablaufdaten. Medikamente gibst du nie ohne Erlaubnis der Eltern ab."),
    ]),
    # --- Übermitteln -------------------------------------------------------------------------------------------------
    (UE, "ue_morsen", "Morsen: die ersten Zeichen", "Mit kurz und lang schickst du Nachrichten durch Licht, Ton oder Klopfen. Halt die Taste kurz für einen Punkt und lang für einen Strich.", [
        wahl("Wie lang ist ein Strich im Vergleich zum Punkt?", "Dreimal so lang", "Gleich lang", "Zehnmal so lang",
             "Punkt 1, Strich 3. Zwischen zwei Zeichen ist 1 Pause, zwischen Buchstaben 3 und zwischen Wörtern 7."),
        morsen("Sende ein E: ein einziger Punkt.", "E", "E ist der häufigste Buchstabe. Darum hat er das kürzeste Zeichen."),
        morsen("Sende ein T: ein einziger Strich.", "T", "E und T, kurz und lang: Damit fängt alles an."),
        morsen("Sende ein A: kurz, lang.", "A", "Merkhilfe: a-TOM. Kurz, lang."),
        morsen("Sende ein N: lang, kurz.", "N", "Merkhilfe: NO-ra. Das N ist ein umgekehrtes A."),
        morsen("Und jetzt das berühmteste Zeichen der Welt, SOS: drei kurz, drei lang, drei kurz.", "SOS", "Dieses Notzeichen versteht man auf der ganzen Welt. Sende es nur im Ernstfall."),
    ]),
    (UE, "ue_morsen_2", "Morsen: ganze Wörter", "Jetzt wird es schneller. Hör und schau genau hin.", [
        text("Du siehst am anderen Ufer: — — / — — — / — — / — — —. Welches Wort ist es? M hat zwei Striche, O hat drei.", "MOMO", "M und O bestehen nur aus Strichen."),
        text("Du hörst: • — / • • • / —. Welches Wort wird gemorst? Ein S sind drei Punkte.", "AST", "Erst die Buchstaben aufschreiben, dann lesen."),
        morsen("Sende PFADI. P: kurz lang lang kurz, F: kurz kurz lang kurz, A: kurz lang, D: lang kurz kurz, I: kurz kurz.", "PFADI", "Stark! Mit etwas Übung schaffst du es ohne Zettel."),
        wahl("Womit kannst du nachts über den See morsen?", "Mit der Taschenlampe", "Mit einem Halstuch", "Mit einem Knoten", "Licht reicht weit. Halt die Hand davor und lass das Licht kurz oder lang durch."),
        wahl("Du hast dich vertippt. Was sendest du?", "Acht Punkte: Irrtum, ich wiederhole", "Nichts, das merkt keiner", "Nochmals SOS", "Acht Punkte heissen «Irrtum». Danach sendest du das Wort nochmals."),
    ]),
    (UE, "ue_semaphor", "Winken mit Semaphor", "Zwei Flaggen, zwei Arme: So reden Leute über weite Distanz ohne Ton. Du siehst die Figur von vorne.", [
        wahl("Vom A bis zum D wandert ein Arm hoch, der andere bleibt unten. Welcher Buchstabe ist das?", "A", "D", "G", "A: Der Arm links im Bild ist auf der untersten schrägen Stufe.", bild="semaphor:A"),
        wahl("Welcher Buchstabe ist das?", "D", "A", "R", "D: Ein Arm zeigt gerade nach oben.", bild="semaphor:D"),
        wahl("Beide Arme waagrecht. Welcher Buchstabe ist das?", "R", "T", "N", "R: beide Arme gerade zur Seite. Den erkennst du immer.", bild="semaphor:R"),
        text("Lies das ganze Wort. Die ersten Buchstaben kennst du: R und A.", "RAD", "R, A, D. Winke jeden Buchstaben klar und mach dazwischen eine kleine Pause.", bild="semaphor:RAD"),
        wahl("Worauf achtest du beim Winken?", "Arme strecken, ruhig stehen, heller Hintergrund", "So schnell wie möglich wedeln", "Hinter einem Baum stehen", "Sauber geht vor schnell. Such dir einen Platz, wo man dich gut sieht."),
    ]),
    (UE, "ue_funken", "Funken und Buchstabieren", "Im Funk rauscht es. Klare Regeln helfen, dass alle dich verstehen.", [
        folge("Wie sprichst du richtig ins Funkgerät?", "Zuhören, ob der Kanal frei ist", "Taste drücken und einen Moment warten", "Den Gegenüber rufen und den eigenen Namen sagen", "Kurz und deutlich sprechen", "Mit «Antworten» abschliessen und die Taste loslassen",
              "Es kann immer nur jemand gleichzeitig reden. Darum: denken, drücken, warten, sprechen."),
        wahl("Was heisst «Verstanden»?", "Ich habe alles gehört und begriffen", "Ich bin einverstanden", "Ich mache Pause", "Hast du etwas nicht verstanden, sagst du «Wiederholen»."),
        wahl("Du buchstabierst BIBER. Womit beginnst du?", "Berta, Ida", "Bruno, Igel", "Banane, Insel", "In der Schweiz sagt man: Anna, Berta, Cäsar, Daniel, Emil, Friedrich, Gustav, Heinrich, Ida, Jakob …"),
        text("Jemand buchstabiert: Zürich, Emil, Leopold, Theodor. Welches Wort ist es?", "ZELT", "Von jedem Wort zählt der erste Buchstabe."),
        text("Und jetzt: Peter, Rosa, Ulrich, Sophie, Ida, Kaiser. Welcher Knoten ist es?", "PRUSIK", "Den Prusik kannst du an der Knotentafel lernen."),
    ]),
    (UE, "ue_geheimschrift", "Geheimschriften", "Diese Nachricht ist nur für dein Fähnli bestimmt. Damit niemand mitliest, wird sie verschlüsselt.", [
        text("Rückwärts gelesen ergibt es Sinn: REUEFREGAL", "LAGERFEUER", "Einfach, aber schnell durchschaut."),
        text("Jeder Buchstabe ist im Alphabet um eins weitergeschoben: aus A wurde B. Entschlüssle: XPMG", "WOLF", "Schlüssel 1. Schon Cäsar schrieb so, er schob um drei Buchstaben."),
        text("Schieb um drei zurück, wie Cäsar: ZDOG", "WALD", "Z wird W, D wird A, O wird L, G wird D."),
        text("Im Buchstabengitter steht zuerst die Zeile, dann die Spalte. Was heisst 12 45 42 22?", "BURG", "12 = B, 45 = U, 42 = R, 22 = G.", bild="gitter:"),
        wahl("Was macht eine Geheimschrift wirklich sicher?", "Dass nur ihr den Schlüssel kennt", "Dass sie bunt ist", "Dass man sie laut vorliest", "Macht den Schlüssel vorher ab, und schreibt ihn nicht auf dieselbe Karte."),
    ]),
    (UE, "ue_wegzeichen", "Wegzeichen", "Mit Ästen, Steinen oder Kreide hinterlässt du Zeichen für die, die nach dir kommen.", [
        wahl("Was bedeutet dieses Zeichen?", "Hier geht es lang", "Falscher Weg", "Ich bin nach Hause gegangen", "Der Pfeil zeigt die Richtung. Leg ihn gut sichtbar an den Wegrand.", bild="weg:pfeil"),
        wahl("Und dieses?", "Falscher Weg, nicht hier durch", "Schatz vergraben", "Wasser in der Nähe", "Ein Kreuz sperrt den Weg. Kehr um und such den Pfeil.", bild="weg:kreuz"),
        wahl("Dieses Zeichen steht am Schluss der Spur. Was heisst es?", "Ende der Spur, Auftrag beendet", "Achtung, Loch!", "Hier warten", "Kreis mit Punkt: Die Spur ist fertig, wir sind nach Hause gegangen.", bild="weg:ende"),
        wahl("Und was sagt dir dieses Zeichen?", "Drei Schritte in Pfeilrichtung liegt eine Nachricht", "Noch drei Stunden", "Drei Leute sind hier", "Die Zahl sind die Schritte, der Pfeil ist die Richtung.", bild="weg:nachricht"),
        wahl("Was machst du nach dem Spiel mit den Zeichen?", "Wegräumen, damit niemand in die Irre läuft", "Liegen lassen", "Noch mehr davon legen", "Und nie in Bäume ritzen: Kreide oder Äste genügen."),
    ]),
    # --- Draussen sein -----------------------------------------------------------------------------------------------
    (DS, "ds_planung", "Eine Wanderung planen", "Gut geplant ist halb gewandert. Heute rechnest du deine erste Tour aus.", [
        wahl("Was bedeutet diese Markierung?", "Wanderweg: für alle, ohne besondere Ausrüstung", "Bergwanderweg", "Skipiste", "Gelb heisst Wanderweg. Feste Schuhe sind trotzdem gut.", bild="wandern:gelb"),
        wahl("Und diese?", "Bergwanderweg: trittsicher, schwindelfrei, gute Schuhe", "Veloweg", "Spazierweg für Kinderwagen", "Weiss-Rot-Weiss: steil, schmal und manchmal ausgesetzt.", bild="wandern:rot"),
        wahl("Und diese?", "Alpinwanderweg: nur mit Erfahrung und Ausrüstung", "Weg zum See", "Gesperrt", "Weiss-Blau-Weiss führt durch Fels, Schnee oder über Gletscher. Nichts für den Samstagnachmittag.", bild="wandern:blau"),
        text("Leistungskilometer: Pro 100 Meter Aufstieg zählst du einen Kilometer dazu. Wie viele Leistungskilometer sind 8 km mit 400 m Aufstieg?", "12", "8 + 4 = 12. Bei steilem Abstieg kommt pro 150 Meter noch einer dazu."),
        text("Eine Gruppe schafft etwa 4 Leistungskilometer pro Stunde. Wie viele Stunden braucht ihr für 12, ohne Pausen?", "3", "Dazu kommen Pausen und eine Reserve. Plant so, dass ihr lange vor der Dunkelheit da seid."),
        folge("Was machst du vor dem Abmarsch?", "Route auf der Karte wählen", "Zeit berechnen und Umkehrpunkt festlegen", "Wetterbericht prüfen", "Jemandem sagen, wohin ihr geht und wann ihr zurück seid",
              "Weiss jemand Bescheid, wird man euch auch suchen, wenn ihr nicht zurückkommt."),
    ]),
    (DS, "ds_ausruestung", "Kleider und Rucksack", "Es gibt kein schlechtes Wetter, nur einen schlecht gepackten Rucksack.", [
        folge("Das Zwiebelprinzip: Zieh dich von innen nach aussen an.", "Unterste Schicht: dünn, trägt Schweiss weg", "Mittlere Schicht: Faserpelz oder Wolle, hält warm", "Äusserste Schicht: Jacke gegen Wind und Regen",
              "Mehrere dünne Schichten sind besser als eine dicke. Zieh eine aus, bevor du schwitzt."),
        wahl("Wie schwer darf dein Rucksack höchstens sein?", "Etwa ein Viertel deines Körpergewichts", "So schwer wie du", "Das spielt keine Rolle", "Wiegst du 40 Kilo, sind das 10 Kilo. Für Jüngere darf es ruhig weniger sein."),
        wahl("Wohin packst du die schweren Sachen?", "Nah an den Rücken, etwa auf Schulterhöhe", "Ganz unten aussen", "In die Seitentaschen", "So zieht dich der Rucksack nicht nach hinten."),
        wahl("Was muss zuoberst liegen?", "Regenjacke, Znüni und Apotheke", "Der Schlafsack", "Die Badehose", "Was du schnell brauchst, kommt nach oben. Der Schlafsack gehört zuunterst."),
        wahl("Wie bleibt dein Schlafsack trocken?", "In einem wasserdichten Sack im Rucksack", "Aussen angehängt", "Um den Bauch gebunden", "Ein grosser Kehrichtsack tut es auch."),
    ]),
    (DS, "ds_feuer", "Feuer und Biwak", "Ein Feuer wärmt, trocknet und kocht. Aber nur an der richtigen Stelle.", [
        wahl("Wo machst du ein Feuer?", "In einer Feuerstelle, mindestens 5 Meter weg von Bäumen und Zelten", "Unter einer Tanne", "Mitten im trockenen Gras", "Schau zuerst, ob ein Feuerverbot gilt. Bei Trockenheit bleibt das Feuer aus."),
        folge("Bau ein Feuer auf.", "Zunder: Birkenrinde, trockenes Gras", "Dünne Zweige darüber", "Fingerdicke Äste als Pyramide", "Grosse Scheite nachlegen, wenn es brennt", "Vom Kleinen zum Grossen, und immer mit Luft dazwischen."),
        folge("Wie löschst du richtig?", "Glut auseinanderziehen", "Mit Wasser übergiessen", "Umrühren und nochmals giessen", "Mit dem Handrücken prüfen, ob alles kalt ist", "Erst wenn nichts mehr warm ist, geht ihr weg."),
        wahl("Wo stellst du dein Biwak auf?", "Auf einer leicht erhöhten, ebenen Stelle ohne tote Äste darüber", "In einer Mulde", "Im trockenen Bachbett", "In Mulden sammelt sich Wasser, und Bäche steigen schnell an."),
        wahl("Wo darfst du biwakieren?", "Wo es erlaubt ist – frag zuerst die Leute, denen das Land gehört", "Überall", "Im Naturschutzgebiet", "In Schutzgebieten und Wildruhezonen ist es verboten."),
    ]),
    (DS, "ds_wetter", "Wolken und Gewitter", "Wer den Himmel lesen kann, wird seltener nass.", [
        wahl("Kleine weisse Haufenwolken. Was sagen sie?", "Schönes Wetter", "In zehn Minuten schneit es", "Sturm", "Schönwetterwolken. Wachsen sie am Nachmittag in die Höhe, wird es Zeit, aufzupassen.", bild="wolke:haufen"),
        wahl("Feine Federwolken ziehen auf und werden dichter. Was kommt wohl?", "In einem Tag oder zwei schlechteres Wetter", "Sofort ein Gewitter", "Eine Woche Sonne", "Sie sind oft die Vorboten einer Front.", bild="wolke:feder"),
        wahl("Und diese hohe, dunkle Wolke mit Amboss?", "Ein Gewitter – sofort Schutz suchen", "Nebel", "Schönes Wetter", "Eine Gewitterwolke bringt Blitz, Hagel und Sturmböen.", bild="wolke:amboss"),
        text("Zwischen Blitz und Donner zählst du 9 Sekunden. Der Schall braucht etwa 3 Sekunden pro Kilometer. Wie viele Kilometer ist das Gewitter weg?", "3", "9 geteilt durch 3. So nah besteht schon Gefahr: Bring dich jetzt in Sicherheit."),
        wahl("Kein Haus und kein Auto in der Nähe. Was tust du bei Gewitter?", "Weg von Bäumen, Graten und Wasser, in einer Mulde mit geschlossenen Füssen kauern", "Unter den höchsten Baum stehen", "Baden gehen", "Haltet untereinander Abstand, und legt Metallstangen weg. Wartet nach dem letzten Donner 30 Minuten."),
    ]),
    (DS, "ds_wasser", "Am und im Wasser", "Baden gehört zum Lager wie das Lagerfeuer. Mit ein paar Regeln bleibt es ein Spass.", [
        wahl("Wie gehst du ins Wasser?", "Langsam, zuerst abkühlen", "Verschwitzt mit einem Kopfsprung", "Direkt nach einem grossen Essen", "Der Körper muss sich an die Kälte gewöhnen."),
        wahl("Darfst du in trübes, unbekanntes Wasser springen?", "Nein, nie", "Ja, mit den Füssen voran", "Ja, wenn es heiss ist", "Unter der Oberfläche können Steine und Äste liegen."),
        wahl("Wie schwimmst du weit hinaus?", "Nie allein und mit einer Schwimmhilfe", "Allein, dann stört niemand", "Mit der Luftmatratze", "Luftmatratzen sind keine Sicherheit, sie treiben ab."),
        wahl("Im Bach steigt das Wasser plötzlich und wird braun. Was tust du?", "Sofort das Bachbett verlassen", "Weiterspielen", "Einen Damm bauen", "Weiter oben kann es geregnet haben, oder ein Kraftwerk lässt Wasser ab."),
        folge("Was braucht es, damit eine Gruppe baden darf?", "Badestelle zuerst anschauen", "Jemand mit Rettungsausbildung ist dabei", "Paare bilden, die aufeinander achten", "Am Schluss alle zählen", "Zu zweit im Auge behalten: So geht niemand verloren."),
    ]),
    (DS, "ds_himmel", "Richtung finden", "Auch ohne Handy weisst du, wo Norden ist.", [
        folge("Wie richtest du die Karte mit dem Kompass ein?", "Karte flach hinlegen", "Kompass an den Kartenrand legen, der nach Norden zeigt", "Karte mit dem Kompass drehen, bis die Nadel nach Norden zeigt", "Gelände und Karte vergleichen", "Jetzt liegt auf der Karte alles so, wie du es vor dir siehst."),
        wahl("Wo steht die Sonne am Mittag?", "Im Süden", "Im Norden", "Im Westen", "Im Osten geht die Sonne auf, im Süden ist ihr Mittagslauf, im Westen geht sie unter."),
        folge("Wie findest du nachts den Polarstern?", "Den Grossen Wagen suchen", "Die hinteren beiden Kastensterne verbinden", "Diese Strecke fünfmal verlängern", "Dort steht der Polarstern, und darunter ist Norden", "Er steht fast still, während sich alle anderen Sterne um ihn drehen."),
        wahl("Ein heller Punkt am Abendhimmel funkelt nicht. Was ist es wohl?", "Ein Planet, zum Beispiel die Venus", "Ein Glühwürmchen", "Der Polarstern", "Sterne funkeln, Planeten leuchten ruhig."),
        text("Wie viele Planeten kreisen um unsere Sonne?", "8", "Merkur, Venus, Erde, Mars, Jupiter, Saturn, Uranus, Neptun."),
        wahl("Du hast dich verlaufen. Was machst du zuerst?", "Anhalten, ruhig bleiben und zum letzten bekannten Punkt zurückgehen", "Schneller weitergehen", "Querfeldein abkürzen", "Bleibt zusammen. Wird es dunkel, sucht ihr Schutz und macht euch bemerkbar."),
    ]),
    (DS, "ds_natur", "Zu Gast in der Natur", "Der Wald ist das Zuhause von vielen. Wir sind nur zu Besuch.", [
        wahl("Was machst du mit deinem Abfall?", "Alles wieder mitnehmen", "Vergraben", "Ins Feuer werfen", "Ein Zigarettenstummel vergiftet viele Liter Wasser, eine Aludose liegt Hunderte Jahre."),
        wahl("Du findest ein Rehkitz allein im Gras. Was tust du?", "Nicht berühren und leise weggehen", "Mit nach Hause nehmen", "Streicheln", "Die Mutter ist in der Nähe. Riecht das Kitz nach Mensch, nimmt sie es vielleicht nicht mehr an."),
        wahl("Welche Wege nimmst du in einer Wildruhezone?", "Nur die markierten Wege", "Keine, sie sind alle offen", "Quer durch den Wald", "Vor allem im Winter kostet Flucht die Tiere Kraft, die ihnen nachher fehlt."),
        wahl("Was darfst du pflücken?", "Kleine Mengen, die du kennst und die nicht geschützt sind", "Alles, was schön ist", "Ganze Sträucher", "Eine Handvoll reicht. Und essen darfst du nur, was du sicher kennst."),
        folge("Ihr brecht das Lager ab. Was gehört dazu?", "Material abbauen und versorgen", "Löcher zuschütten und Grasziegel einsetzen", "In einer Reihe über den Platz gehen und alles auflesen", "Dem Landbesitzer danke sagen", "Der beste Lagerplatz ist einer, dem man nichts mehr ansieht."),
    ]),
]


def quote(value):
    return json.dumps(value, ensure_ascii=False)


def main():
    os.makedirs(OUT, exist_ok=True)
    numbers = {}
    for (topic, skills), lesson_id, name, intro, steps in LESSONS:
        numbers[topic] = numbers.get(topic, 0) + 1
        parts = ['[gd_resource type="Resource" script_class="LessonData" format=3]\n',
                 '[ext_resource type="Script" path="res://scripts/data_types/lesson_data.gd" id="1_lesson"]',
                 '[ext_resource type="Script" path="res://scripts/data_types/lesson_step.gd" id="2_step"]\n']
        for index, item in enumerate(steps, 1):
            parts += ['[sub_resource type="Resource" id="step_%d"]' % index, 'script = ExtResource("2_step")', "kind = %d" % item["kind"],
                      "prompt = " + quote(item["prompt"])]
            if item["options"]:
                assert len(set(item["options"])) == len(item["options"]) >= 3, lesson_id
                parts.append("options = Array[String]([%s])" % ", ".join(quote(option) for option in item["options"]))
            for key in ("answer", "picture"):
                if item[key]:
                    parts.append("%s = %s" % (key, quote(item[key])))
            parts.append("explanation = %s\n" % quote(item["explanation"]))
        parts += ["[resource]", 'script = ExtResource("1_lesson")', "id = " + quote(lesson_id), "topic = " + quote(topic), "display_name = " + quote(name),
                  "order_index = %d" % numbers[topic], "intro = " + quote(intro),
                  'steps = Array[ExtResource("2_step")]([%s])' % ", ".join('SubResource("step_%d")' % (n + 1) for n in range(len(steps))),
                  "reward_xp = %d" % XP, "reward_skills = Array[String]([%s])" % ", ".join(quote(skill) for skill in skills), ""]
        with open(os.path.join(OUT, lesson_id + ".tres"), "w", encoding="utf-8", newline="\n") as handle:
            handle.write("\n".join(parts))
    print("%d Kurse" % len(LESSONS), numbers)


if __name__ == "__main__":
    main()
