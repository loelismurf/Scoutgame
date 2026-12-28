# Schreibt das Pfadibüchlein (Theorie zum Nachlesen) nach data/handbook/. Danach python tools/i18n/extract_texts.py.
#
#   python tools/data/make_handbook.py
#
# seite(Kennung, Titel, Text, fragen="…", bilder=[…], karte="…")
#   Kennung = Kurs aus data/lessons/, dann steht die Seite als Theorie vor den Aufgaben des Kurses. Andere Kennungen sind
#             Seiten nur zum Nachlesen.
#   fragen  = Wissensfragen aus data/knowledge/, die man mit dieser Seite beantworten kann. Jede Frage gehört auf genau eine Seite.
#   bilder  = Zeichnungen unter dem Text, [Zeichnung, Legende] (siehe LessonPicture).
#   karte   = Karte zum Drucken (PrintSheet.SHEETS).
# Im Text: Absätze mit Leerzeile trennen, «- » am Zeilenanfang wird ein Punkt, *Wort* wird fett.
import json
import os
import re

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "data", "handbook")


def seite(page_id, title, text, fragen="", bilder=(), karte=""):
    text = re.sub(r"\*(.+?)\*", r"[b]\1[/b]", text.strip())
    text = re.sub(r"^- ", "•  ", text, flags=re.M)
    return {"id": page_id, "title": title, "text": text, "questions": fragen.split(), "pictures": bilder, "sheet": karte}


BOOK = [
    ("Erste Hilfe", [
        seite("eh_notfall", "Im Notfall", """
Bei einem Unfall hilft dir die Ampel. Sie bremst dich zuerst, damit du nicht kopflos losrennst.

*1 Rot: Schauen.* Was ist passiert? Wer ist beteiligt? Verschaff dir einen Überblick.
*2 Gelb: Denken.* Welche Gefahr besteht für dich, für die Verletzten und für andere? Deine eigene Sicherheit kommt zuerst.
*3 Grün: Handeln.* Unfallstelle sichern, alarmieren, erste Hilfe leisten.

*Die Nummern in der Schweiz*
- 144 Sanität
- 117 Polizei
- 118 Feuerwehr
- 1414 Rega (Rettung aus der Luft)
- 145 Vergiftungen
- 112 europäischer Notruf

*So läuft der Anruf ab*
- *Wo* ist es passiert? Ortschaft, Strasse, Hausnummer, Stockwerk oder ein auffälliger Punkt. Viele Handys schicken den Standort automatisch mit.
- *Wer* ruft an? Dein Name und deine Nummer, falls die Verbindung abbricht.
- *Was* ist passiert? Kurz: Unfall, Brand, jemand ist krank, etwas läuft aus.
- *Wie viele* sind betroffen, und wie geht es ihnen? Ansprechbar, atmet normal, starke Blutung?
- *Warten* auf Rückfragen. Leg nie von dir aus auf. Die Zentrale sagt, wann das Gespräch fertig ist.

*Bis die Rettung da ist*
Bleib bei der Person, sprich mit ihr und halte sie warm. Achte darauf, ob sie wach ist und normal atmet. Hat sie nach einem Sturz starke Rückenschmerzen, bewegst du sie nicht, ausser es besteht Lebensgefahr.
""", "unfall alarmieren notrufnummern ueberwachen transport"),
        seite("eh_bewusstlos", "Jemand reagiert nicht", """
Eine Person liegt am Boden. Geh immer gleich vor:

- *Ansprechen* und an den Schultern berühren.
- Keine Antwort? Laut *um Hilfe rufen* und *144* alarmieren. Stell das Handy auf Lautsprecher.
- *Atmung prüfen:* höchstens zehn Sekunden sehen, hören, fühlen.

*Sie atmet normal: Seitenlage*
In der Seitenlage bleiben die Atemwege frei, auch wenn die Person erbricht. Knie neben sie, winkle den nahen Arm nach oben an und leg den fernen Handrücken an die nahe Wange. Stell das ferne Knie auf und dreh sie zu dir. Neig den Kopf leicht nach hinten, der Mund zeigt nach unten. Prüf die Atmung weiter.

*Sie atmet nicht oder schnappt nur: Herzdruckmassage*
Drück mit beiden Händen in der Mitte der Brust, etwa 5 Zentimeter tief, 100 bis 120 Mal pro Minute. Wer beatmen kann, wechselt ab: 30 Mal drücken, 2 Mal beatmen. Wer es nicht kann, drückt ohne Pause weiter. Schick jemanden, um einen Defibrillator zu holen. Er spricht mit dir und sagt, was zu tun ist.

Falsch ist nur, nichts zu tun.
""", "seitenlage"),
        seite("eh_wunden", "Wunden und Blutungen", """
*Kleine Wunde:* Hände waschen oder Handschuhe anziehen, mit sauberem Wasser reinigen, desinfizieren, sauber abdecken.

*Starke Blutung:* Die Person hinlegen und die Wunde hochhalten. Drück eine saubere Kompresse fest darauf. Wickle eine Binde darum, leg etwas Festes auf die Stelle und wickle straff weiter. Das ist ein *Druckverband*. Er stoppt die Blutung. Alarmiere 144.

*Etwas steckt in der Wunde:* Stecken lassen, polstern, 144 rufen. Der Gegenstand dichtet die Wunde ab.

*Nasenbluten:* Kopf leicht nach vorne, Nasenflügel zusammendrücken, etwas Kühles in den Nacken. Nach hinten würde das Blut in den Hals laufen.

*Zum Arzt* musst du, wenn die Wunde tief ist, klafft oder nach ein paar Tagen rot und heiss wird.

*In die Taschenapotheke gehören* Handschuhe, Pflaster, Kompressen, Verband, Desinfektionsmittel, Pinzette und eine Rettungsdecke. Medikamente gibt nur die Leitung ab, und nur in Absprache mit den Eltern.
""", "wunde druckverband nasenbluten sanikasten"),
        seite("eh_unterwegs", "Fuss umgeknickt, Blasen", """
*Umgeknickt oder geprellt: PECH*
- *P*ause machen, nicht weitergehen
- *E*is oder etwas Kaltes auflegen, nie direkt auf die Haut
- *C*ompression: elastisch einbinden
- *H*ochlagern

*Vielleicht gebrochen?* Starke Schmerzen, eine Schwellung, eine krumme Stelle: Behandle es wie einen Bruch. Nicht bewegen, polstern, ruhigstellen, alarmieren.

*Blasen:* Spürst du eine heisse Stelle, halt sofort an und kleb ein Blasenpflaster darauf. Eine geschlossene Blase bleibt zu, denn die Haut schützt vor Keimen. Eine offene Blase reinigst, desinfizierst und deckst du ab. Trockene Socken und eingelaufene Schuhe beugen vor.

*Jemanden tragen:* Zu zweit geht es auf den verschränkten Händen, mit mehr Leuten auf einer Blache mit zwei Stangen. Tragt nur so weit wie nötig und macht Pausen.
"""),
        seite("eh_hitze_kaelte", "Hitze und Kälte", """
*Sonnenstich:* roter, heisser Kopf, Kopfweh, Übelkeit. In den Schatten bringen, mit erhöhtem Oberkörper hinlegen, Kopf und Nacken mit feuchten Tüchern kühlen, schluckweise trinken lassen. Wird die Person schläfrig oder verwirrt: 144.
Vorbeugen: Kopf bedecken, viel trinken, über Mittag in den Schatten.

*Verbrennungen* gibt es in drei Graden:
- 1. Grad: Die Haut ist rot und schmerzt.
- 2. Grad: Es bilden sich *Blasen*. Nie öffnen.
- 3. Grad: Die Haut ist weiss, braun oder schwarz und tief verletzt.
Kühle eine kleine Verbrennung mindestens 10 Minuten mit lauwarmem bis kühlem, fliessendem Wasser. Eis, Butter und Mehl schaden. Grosse oder tiefe Verbrennungen gehören in ärztliche Hände.

*Kleider brennen:* stehen bleiben, hinlegen, wälzen. Rennen facht die Flammen an.

*Unterkühlung:* aus dem Wind bringen, nasse Kleider weg, trocken und warm einpacken, warmen süssen Tee geben. Nicht reiben, langsam aufwärmen. Hört das Schlottern auf und wird die Person schläfrig, ist es ein Notfall.
""", "sonnenstich verbrennung verbrennungsgrade"),
        seite("eh_natur", "Zecken, Stiche, Baden", """
*Zecken* sitzen in Gräsern und Büschen. Trag lange Hosen, nimm einen Zeckenspray und such am Abend Kniekehlen, Achseln und Haaransatz ab.
Findest du eine: Mit einer Pinzette nahe an der Haut fassen und langsam gerade herausziehen. Kein Öl, kein Leim. Stelle desinfizieren, Datum notieren und beobachten. Bei einer wachsenden Rötung oder Fieber gehst du zur Ärztin.

*Stiche* kühlen. Schwillt das Gesicht an oder fällt das Atmen schwer, ist es eine allergische Reaktion: sofort 144 rufen und das Notfallmedikament geben, falls die Person eines dabei hat. Frag vor jedem Lager, wer Allergien hat.

*Jemand ertrinkt:* Um Hilfe rufen und alarmieren. Wirf etwas zu, das schwimmt, oder halt einen Ast hin. Ins Wasser gehen nur ausgebildete Personen, denn wer ertrinkt, klammert sich fest. An Land: Atmung prüfen und warm halten.
""", "zecke"),
    ]),
    ("Übermitteln", [
        seite("ue_morsen", "Morsen: die ersten Zeichen", """
Das Morsealphabet besteht nur aus *kurzen und langen Zeichen*, geschrieben als Punkt und Strich.

*Die Längen:* Ein Strich dauert dreimal so lang wie ein Punkt. Zwischen zwei Zeichen ist eine kurze Pause (1 Punkt), zwischen Buchstaben eine längere (3), zwischen Wörtern eine lange (7).

*Kurze Zeichen für häufige Buchstaben:* E ist ein einziger Punkt, T ein einziger Strich.

*Merkwörter:* Zu jedem Buchstaben gibt es ein Wort, das mit ihm beginnt. Silben mit O sind lang, alle anderen kurz. a-T*O*M ist kurz, lang: das A. N*O*-ra ist lang, kurz: das N.

*SOS* ist drei kurz, drei lang, drei kurz. Dieses Notzeichen versteht man auf der ganzen Welt. Sende es nur im Ernstfall.
""", "morsen sos", karte="morsebaum"),
        seite("ue_morsen_2", "Morsen: ganze Wörter", """
*Womit du morsen kannst:* mit Licht, Ton, Flaggen oder Klopfen. Nachts geht es lautlos mit der *Taschenlampe*. Halt die Hand davor und lass das Licht kurz oder lang durch.

*So liest du die Morsekarte:* Beginn beim Start. Bei einem Punkt folgst du der gestrichelten Linie, bei einem Strich der ausgezogenen. Wo du ankommst, steht der Buchstabe. Strich, Punkt, Strich, Punkt führt über T, N und K zum C.

*Ganze Wörter:* Schreib jeden Buchstaben sofort auf und lies erst am Schluss. Hast du dich vertippt, sendest du acht Punkte. Das heisst «Irrtum, ich wiederhole». Danach kommt das Wort nochmals.
""", "morsearten", karte="morsebaum"),
        seite("ue_morsen_empfangen", "Morsen: empfangen", """
Empfangen ist schwieriger als Senden, denn du bestimmst das Tempo nicht.

- Leg Stift und Papier bereit. Wer mitschreibt, muss sich nichts merken.
- Schreib zuerst Punkte und Striche auf. Nach jedem Buchstaben kommt eine längere Pause: Dort machst du einen Schrägstrich.
- Such die Buchstaben erst nachher auf der Morsekarte.
- Hast du etwas verpasst, lass eine Lücke. Oft errätst du den Buchstaben aus dem Rest.

Zu zweit geht es leichter: Eine Person schaut und sagt «kurz» oder «lang», die andere schreibt.
""", karte="morsebaum"),
        seite("ue_morsen_zahlen", "Morsen: Zahlen", """
Jede Zahl besteht aus genau *fünf* Zeichen.

*1 bis 5:* Zähl die Punkte am Anfang, der Rest sind Striche. Die 3 ist drei Punkte und zwei Striche.
*6 bis 9:* Zähl die Striche am Anfang und rechne fünf dazu, der Rest sind Punkte. Die 7 ist zwei Striche und drei Punkte.
*0:* fünf Striche.

Mit Zahlen übermittelst du Uhrzeiten, Koordinaten und Telefonnummern. Die Nummer der Sanität, 144, ist: ein Punkt und vier Striche, dann zweimal vier Punkte und ein Strich.
""", karte="morsebaum"),
        seite("ue_flaggen", "Morsen mit Flaggen", """
Am Tag und auf Sichtweite morst du mit zwei Flaggen.

- *Anmelden:* Kreise mit einer Flagge über dem Kopf, bis die andere Seite auch kreist.
- *Punkt:* eine Flagge hoch.
- *Strich:* beide Flaggen hoch.
- Nimm die Flaggen nach jedem Zeichen herunter und warte nach jedem Buchstaben einen Moment.
- *Antwort:* Nach jedem Buchstaben antwortet die andere Seite. Ein Punkt heisst «weiter», ein Strich heisst «nochmals».
- *Wortende:* Halt die Flaggen senkrecht übereinander.
""", bilder=[["flagge:.", "Punkt"], ["flagge:-", "Strich"]], karte="morsebaum"),
        seite("ue_semaphor", "Winken mit Semaphor", """
Beim Semaphor zeigt die Stellung beider Arme direkt einen Buchstaben. Die Figur im Buch siehst du von vorne.

Stell dir um die Figur eine Uhr mit acht Richtungen vor. Bei *A bis G* steht nur ein Arm ab, der andere bleibt unten. Der Arm wandert dabei Stufe um Stufe hoch: A ganz unten schräg, D gerade nach oben, G auf der anderen Seite wieder unten. Danach kommen beide Arme dazu. Das *R* erkennst du immer: beide Arme waagrecht.

*Gut winken:* Arme strecken, ruhig stehen, heller Hintergrund. Jeden Buchstaben klar zeigen und kurz halten. Sauber geht vor schnell.
""", bilder=[["semaphor:A", "A"], ["semaphor:D", "D"], ["semaphor:R", "R"]]),
        seite("ue_funken", "Funken und Buchstabieren", """
Am Funk kann immer nur jemand gleichzeitig reden. Darum: *denken, drücken, warten, sprechen.*

- Hör zuerst, ob der Kanal frei ist.
- Drück die Taste und warte einen Moment.
- Ruf die andere Seite und sag, wer du bist.
- Sprich kurz und deutlich.
- Sag «Antworten» und lass die Taste los, sonst hörst du die Antwort nicht.

*Verstanden* heisst: Ich habe alles gehört und begriffen. *Wiederholen* heisst: bitte nochmals.

*Buchstabieren:* Schwierige Wörter sagt man Buchstabe um Buchstabe. In der Schweiz zum Beispiel: Anna, Berta, Cäsar, Daniel, Emil, Friedrich, Gustav, Heinrich, Ida, Jakob, Kaiser, Leopold, Marie, Niklaus, Otto, Peter, Quasi, Rosa, Sophie, Theodor, Ulrich, Viktor, Wilhelm, Xaver, Yverdon, Zürich. Es zählt immer der erste Buchstabe.
""", "funken"),
        seite("ue_icao", "ICAO-Alphabet", """
Piloten, Schiffe und Rettungsdienste buchstabieren auf der ganzen Welt gleich. Die Tafel stammt von der Internationalen Zivilluftfahrt-Organisation (ICAO). So versteht man sich, auch wenn niemand die gleiche Sprache spricht.

Jeder Buchstabe hat ein englisches Wort: Alfa, Bravo, Charlie und so weiter bis Zulu. *WALD* heisst also Whiskey, Alfa, Lima, Delta. Alfa schreibt man hier mit f, damit es alle richtig aussprechen. Q ist Quebec.

Auch Zahlen spricht man besonders aus, damit man sie im Rauschen nicht verwechselt: 3 ist «tree», 9 ist «niner».
""", bilder=[["icao:", ""]]),
        seite("ue_geheimschrift", "Geheimschriften", """
Eine Geheimschrift verändert einen Text nach einer Regel. Diese Regel ist der *Schlüssel*. Sicher ist sie nur, wenn ihn niemand sonst kennt.

*Rückwärts:* LAGER wird REGAL. Schnell geschrieben, schnell durchschaut.

*Verschieben:* Jeder Buchstabe wandert im Alphabet um gleich viele Plätze. Beim Schlüssel 1 wird aus A ein B und aus WOLF XPMG. Zum Lesen schiebst du zurück. Schon Cäsar schrieb so, er schob um drei.

*Buchstabengitter:* Die Buchstaben stehen in einem Feld mit Nummern. Zuerst nennst du die Zeile, dann die Spalte: 12 ist das B.
""", "geheimschrift", bilder=[["gitter:", ""]]),
        seite("ue_wegzeichen", "Wegzeichen", """
Mit Ästen, Steinen oder Kreide hinterlässt du Zeichen für alle, die nach dir kommen. Leg sie gut sichtbar an den Wegrand.

- *Pfeil:* Hier geht es lang.
- *Kreuz:* Diesen Weg nicht gehen. Kehr um und such den Pfeil.
- *Viereck mit Zahl und Pfeil:* So viele Schritte in Pfeilrichtung liegt eine Nachricht.
- *Kreis mit Punkt:* Ende der Spur, wir sind nach Hause gegangen.

Räum die Zeichen nach dem Spiel weg, damit niemand in die Irre läuft. In Bäume ritzt man nie.
""", "wegzeichen", bilder=[["weg:pfeil", "Hier lang"], ["weg:kreuz", "Falscher Weg"], ["weg:nachricht", "Nachricht"], ["weg:ende", "Ende der Spur"]]),
        seite("berichten", "Berichten und fotografieren", """
*Eine gute Meldung* beantwortet die W-Fragen: *wer, was, wo, wann, wie und warum.* Das Wichtigste steht zuerst.

*Stimmt das?* Hörst du eine unglaubliche Nachricht, prüf sie, bevor du sie weitererzählst. Woher kommt sie? Bestätigen andere sie? Zwei Quellen, die nichts miteinander zu tun haben, sind eine gute Regel.

*Gute Bilder:* Steht die Sonne schräg hinter dir, ist das Gesicht vor dir gut beleuchtet. Gegen die Sonne wird es dunkel.

*Recht am eigenen Bild:* Frag immer, bevor du ein Bild von jemandem zeigst oder veröffentlichst.
""", "w_fragen quellen foto_licht foto_recht"),
        seite("computer", "Computer und Internet", """
*Was steckt drin?* Der *Prozessor* rechnet und führt Programme aus. Der *Arbeitsspeicher* merkt sich, was gerade läuft. Die *Festplatte* behält alles auch ohne Strom.

*Passwörter:* Am sichersten ist ein langer Satz, den nur du kennst. Nimm für jeden Dienst einen eigenen.

*Deine Daten:* Name, Adresse, Schule und Telefonnummer gehören nicht in einen Chat. Fragt jemand Unbekanntes danach, verrätst du nichts und erzählst es einer erwachsenen Person. Das gilt auch hier im Spiel.
""", "computer_teile passwort daten"),
    ]),
    ("Draussen sein", [
        seite("ds_planung", "Eine Wanderung planen", """
*Die Markierungen*
- *Gelb:* Wanderweg, ohne besondere Ausrüstung
- *Weiss-Rot-Weiss:* Bergwanderweg, trittsicher und schwindelfrei, gute Schuhe
- *Weiss-Blau-Weiss:* Alpinwanderweg, nur mit Erfahrung und Ausrüstung

*Wie lange dauert es?* Eine Gruppe geht im Flachen rund 4 Kilometer pro Stunde. 100 Meter Aufstieg zählen wie 1 Kilometer mehr. 8 km mit 400 m Aufstieg sind also 12 *Leistungskilometer* oder 3 Stunden. Dazu kommen Pausen und eine Reserve.

*Vor dem Abmarsch:* Route wählen, Zeit und Umkehrpunkt festlegen, Wetterbericht prüfen und jemandem sagen, wohin ihr geht und wann ihr zurück seid.

*Unterwegs* richtet sich das Tempo nach den Langsamsten. So bleibt die Gruppe zusammen.

*In den Rucksack* gehören immer genug zu trinken und ein Regenschutz, dazu Sonnenschutz, etwas zu essen und die Taschenapotheke.
""", "marschzeit wandern leiten", bilder=[["wandern:gelb", "Wanderweg"], ["wandern:rot", "Bergwanderweg"], ["wandern:blau", "Alpinwanderweg"]]),
        seite("ds_ausruestung", "Kleider und Rucksack", """
*Das Zwiebelprinzip:* Mehrere dünne Schichten sind besser als eine dicke. Innen eine dünne Schicht, die den Schweiss wegträgt. In der Mitte Faserpelz oder Wolle, die warm hält. Aussen eine Jacke gegen Wind und Regen. Zieh eine Schicht aus, bevor du schwitzt.

*Rucksack packen*
- Er wiegt höchstens etwa einen Viertel deines Körpergewichts.
- Schweres kommt nah an den Rücken, etwa auf Schulterhöhe.
- Der Schlafsack gehört nach unten, in einem wasserdichten Sack.
- Regenjacke, Znüni und Apotheke liegen zuoberst.

*Wetter und Ausrüstung:* Sind für den Nachmittag in den Bergen Gewitter gemeldet, gehst du früh los und bist am Mittag zurück, oder du verschiebst. Umkehren ist keine Schande.
""", "wetter_ausruestung"),
        seite("ds_feuer", "Feuer und Biwak", """
*Darfst du?* Prüf zuerst, ob ein Feuerverbot gilt. Bei Trockenheit und starkem Wind gibt es kein Feuer.

*Wo?* In einer Feuerstelle, mindestens 5 Meter weg von Bäumen und Zelten. Stell vorher Wasser bereit.

*Holz:* Gutes Brennholz ist trocken und bricht mit einem Knacken. Lebende Äste bleiben am Baum.

*Aufbauen* geht vom Kleinen zum Grossen: Zunder (Birkenrinde, trockenes Gras), dünne Zweige, fingerdicke Äste, dann Scheite. Beim *Pyramidenfeuer* stehen die Hölzer schräg zusammen wie ein Tipi. Es bekommt viel Luft und brennt schnell und hell.

*Ohne Zündholz* gibt ein *Feuerstahl* Funken. Fang sie mit feinem, trockenem Zunder auf.

*Nie allein lassen:* Wer weggeht, löscht das Feuer oder übergibt es jemandem, der dort bleibt.

*Löschen:* Glut auseinanderziehen, Wasser darauf, umrühren, nochmals Wasser. Gelöscht ist es erst, wenn Asche und Glut nass und kalt sind. Prüf es mit dem Handrücken in der Nähe.

*Biwak:* Such eine leicht erhöhte, ebene Stelle ohne tote Äste darüber, nie eine Mulde und nie ein Bachbett. Frag die Leute, denen das Land gehört. Gegen die Kälte von unten hilft eine dicke Schicht trockenes Laub oder eine Matte.
""", "feuer_arten feuer_loeschen feuer_ohne feuer_regeln brennholz biwak"),
        seite("ds_wetter", "Wolken und Gewitter", """
*Wolken lesen*
- *Haufenwolken,* klein und weiss: schönes Wetter. Wachsen sie in die Höhe, pass auf.
- *Federwolken,* die dichter werden: In ein bis zwei Tagen kommt schlechteres Wetter.
- *Gewitterwolke,* hoch, dunkel und oben wie ein Amboss (Kumulonimbus): sofort Schutz suchen.

*Wetterkarte:* H ist ein Hochdruckgebiet mit meist freundlichem Wetter, T ein Tiefdruckgebiet mit unbeständigem Wetter.

*Wetterregel:* «Abendrot, Gutwetterbot» stimmt oft, weil unser Wetter meist aus Westen kommt. Sicher ist sie nicht.

*Wie weit weg ist das Gewitter?* Zähl die Sekunden zwischen Blitz und Donner und teil sie durch 3. Das sind die Kilometer. Bei 10 oder weniger Sekunden bist du in Gefahr.

*Schutz bei Gewitter:* Am besten in einem Haus oder Auto. Sonst weg von einzelnen Bäumen, Gipfeln und Wasser, in einer Mulde mit geschlossenen Füssen kauern und Abstand halten. Warte nach dem letzten Donner 30 Minuten.
""", "gewitter wolken wetterkarte wetterregeln", bilder=[["wolke:haufen", "Haufenwolken"], ["wolke:feder", "Federwolken"], ["wolke:amboss", "Gewitterwolke"]]),
        seite("ds_wasser", "Am und im Wasser", """
*Baderegeln*
- Kühl dich zuerst ab. Spring nie überhitzt und nie direkt nach einem grossen Essen ins Wasser.
- Spring nie in trübes oder unbekanntes Wasser. Darunter können Steine und Äste liegen.
- Schwimm nie allein weit hinaus und nimm eine Schwimmhilfe mit. Luftmatratzen treiben ab.

*Mit einer Gruppe:* Badestelle anschauen, jemand mit Rettungsausbildung ist dabei, Paare bilden, am Schluss alle zählen.

*Bäche* können sehr schnell anschwellen, auch wenn es weit oben regnet. Wird das Wasser braun oder steigt es, verlässt du das Bachbett sofort. Darum schläft man auch nie dort.

*Eis* ist nicht überall gleich dick. Betritt einen gefrorenen See nur, wenn er offiziell freigegeben ist.
""", "baderegeln eis naturgefahren"),
        seite("ds_himmel", "Richtung finden", """
*Himmelsrichtungen:* Schaust du nach Norden, ist Osten rechts, Westen links und Süden hinter dir. Auf der Karte ist Norden oben.

*Mit der Sonne:* Sie geht im Osten auf, steht am Mittag im Süden und geht im Westen unter.

*Mit den Sternen:* Der *Grosse Wagen* hat sieben helle Sterne, vier im Kasten und drei in der Deichsel. Verlängere die hintere Kante des Kastens fünfmal, dann bist du beim *Polarstern.* Darunter ist Norden. Gegenüber findest du *Kassiopeia,* die wie ein W aussieht. Drei Sterne in einer Reihe sind der Gürtel des *Orion.* Ihn siehst du im Winter im Süden.

*Unser Sonnensystem* hat acht Planeten: Merkur, Venus, Erde, Mars, Jupiter, Saturn, Uranus, Neptun. Jupiter ist der grösste. Planeten leuchten ruhig, Sterne funkeln.

Ein *Lichtjahr* ist eine Entfernung: So weit kommt das Licht in einem Jahr, rund 9,5 Billionen Kilometer.

*Verlaufen?* Anhalten, ruhig und zusammen bleiben und zum letzten bekannten Punkt zurückgehen.
""", "himmelsrichtungen polarstern grosser_wagen kassiopeia sternbilder planeten lichtjahr"),
        seite("ds_natur", "Zu Gast in der Natur", """
Im Wald sind wir nur zu Besuch.

- *Abfall* nimmst du immer wieder mit. Ein Zigarettenstummel vergiftet viele Liter Wasser, eine Aludose liegt Hunderte Jahre.
- *Ein Rehkitz allein im Gras* ist nicht verlassen. Nicht anfassen und leise weggehen, die Mutter ist in der Nähe.
- *In Wildruhezonen* bleibst du auf den markierten Wegen. Im Winter kostet die Flucht die Tiere viel Kraft.
- *Pflücken* darfst du kleine Mengen von dem, was du kennst und was nicht geschützt ist. *Geschützte Blumen* schaust du an, fotografierst sie vielleicht und lässt sie stehen.

*Nach dem Lager* ist der Platz mindestens so sauber wie vorher: Material versorgen, Löcher zuschütten, in einer Reihe über den Platz gehen und alles auflesen, dem Landbesitzer danke sagen.
""", "waldknigge keine_spuren geschuetzt"),
        seite("karte_kompass", "Karte und Kompass", """
*Massstab:* 1:25'000 heisst, dass 1 cm auf der Karte 250 m in Wirklichkeit ist. 4 cm sind 1 Kilometer.

*Zeichen:* Wasser ist blau, ein Bach also eine dünne blaue Linie. Wald ist grün. *Höhenkurven* verbinden Punkte auf gleicher Höhe. Liegen sie eng beieinander, ist es dort steil.

*Koordinaten* geben einen Punkt auf der Karte genau an. Damit finden dich im Notfall auch die Rettungskräfte.

*Kompass:* Die Magnetnadel zeigt nach magnetisch Nord. Metall und Magnete in der Nähe lenken sie ab.

*Azimut* ist der Winkel zwischen Norden und deinem Ziel, gemessen im Uhrzeigersinn: Osten 90 Grad, Süden 180, Westen 270.

*Wo bin ich?* Peil zwei bekannte Gipfel an und zeichne die Linien auf die Karte. Wo sie sich kreuzen, stehst du. Das heisst Rückwärtseinschneiden.

*Kroki:* eine einfache Skizze des Weges mit Norden, Abzweigungen und auffälligen Dingen am Weg.
""", "massstab kartenzeichen hoehenkurven koordinaten kompass_teile azimut einschneiden kroki"),
        seite("lagerplatz", "Lagerplatz und Lagerküche", """
*Das Zelt* steht auf einer flachen, leicht erhöhten Stelle. In Mulden sammelt sich Wasser, und von alten Bäumen können Äste fallen.

*Der Platz:* Die *Latrine* ist weit weg von Küche und Wasser. Das Feuer braucht Abstand zu den Zelten.

*Hygiene:* Wasch dir nach dem WC und vor dem Essen die Hände. Das verhindert die meisten Lagerkrankheiten.

*Vorräte:* Milch und Käse lagerst du kühl, im Schatten und gut verschlossen, auch wegen der Tiere.

*Menüplan:* Frag zuerst nach Allergien und nach dem, was jemand nicht isst. Zu jedem Menü gehören Gemüse, etwas Sättigendes und Eiweiss. Dann rechnest du die Mengen aus.

*Saison:* Was gerade hier reif ist, braucht weniger Transport und Energie. Erdbeeren sind etwa von Mai bis Juli auf dem Feld reif.
""", "zeltplatz lagerplatz hygiene lebensmittel menuplan saison"),
        seite("berge", "In den Bergen", """
*Alpines Notsignal:* sechs Zeichen in einer Minute, dann eine Minute Pause, dann wieder sechs. Rufen, pfeifen oder blinken gilt gleich viel. Die Antwort sind drei Zeichen pro Minute.

*Lawinen:* Wie gross die Gefahr heute ist, steht im *Lawinenbulletin.* Es gibt fünf Stufen: gering, mässig, erheblich, gross, sehr gross. Schon ab Stufe 3 bleiben die meisten auf der Piste.
""", "alpines_notsignal lawinen"),
        seite("pflanzen_tiere", "Pflanzen, Tiere, Umwelt", """
*Pflanzen* brauchen Licht, Wasser, Luft und Nährstoffe.

*Bäume:* Die Lärche ist unser einziger Nadelbaum, der im Herbst die Nadeln verliert. Vorher leuchtet sie goldgelb.

*Giftig!* Die Tollkirsche ist sehr giftig. Bärlauch verwechselt man leicht mit dem giftigen Maiglöckchen. Bärlauch riecht nach Knoblauch, aber der Geruch haftet bald auch an den Fingern. Was du nicht sicher kennst, isst du nie.

*Spuren:* Ein Reh hinterlässt zwei längliche Hufhälften, ein Fuchs vier Zehen mit Krallen, ein Vogel drei lange Zehen.

*Energie:* Wasserkraft, Sonne und Wind erneuern sich von selbst. Öl und Gas gehen einmal aus.

*Recycling:* Aus altem Material entsteht neues. Darum sammelt man Glas, Alu, Papier und PET getrennt.
""", "lebewesen baeume giftpflanzen essbar spuren energie recycling"),
    ]),
    ("Handwerk", [
        seite("seile_knoten", "Seile und Knoten", """
*Seile:* Hanfseile sind aus Naturfasern. Sie verrotten, wenn sie nass bleiben. Seile aus Kunstfasern sind stärker, schmelzen aber bei Reibung.

*Welcher Knoten wofür?*
- *Samariterknoten:* verbindet zwei gleich dicke Seile und liegt flach.
- *Palstek:* macht eine feste Schlaufe, die sich nicht zuzieht.
- *Mastwurf:* befestigt ein Seil an einer Stange. Mit ihm beginnt und endet fast jeder Bund.
- *Prusik:* klemmt unter Zug an einem anderen Seil und lässt sich entlastet verschieben.
- *Kreuzbund:* verbindet zwei Hölzer, die sich kreuzen.

Alle Schritte findest du an der Knotentafel beim Pfadiheim. Dort kannst du sie auch ausdrucken.
""", "knoten_wozu seilkunde"),
        seite("werkzeug", "Messer, Säge und Beil", """
*Schnitzen:* Setz dich hin, schnitz immer weg vom Körper und halt eine Armlänge Platz um dich herum. Wer nicht schnitzt, klappt das Messer zu. Weitergeben darfst du es nur *zugeklappt.* Wer es bekommt, sagt danke.

*Säge oder Beil?* Die Säge schneidet genau auf Mass. Das Beil spaltet und fällt.

*Richtig sägen:* Eine Bügelsäge schneidet am besten mit langen, ruhigen Zügen. Drück beim Ziehen nur leicht, beim Zurückschieben gar nicht. Die Säge macht die Arbeit, nicht deine Kraft.

*Richtig hacken:* Steh breitbeinig und fest. Trifft das Beil daneben, landet es im Boden und nicht im Bein. Niemand steht näher als zwei Beillängen.

*Pflege:* Beil reinigen, trocknen, leicht einölen, Schutz darauf. Auch Seile und Blachen versorgt man nur trocken, sonst schimmeln sie.
""", "werkzeug messer_reichen saege_axt werkzeugpflege"),
        seite("velo", "Rund ums Velo", """
*Vor jeder Fahrt* prüfst du Bremsen, Licht und Reifen. Auf den Kopf gehört ein Helm.

*Schlauch flicken:* Schlauch aufpumpen und ins Wasser halten. Dort, wo Blasen aufsteigen, ist das Loch. Trocknen, aufrauen, Leim auftragen, kurz warten und den Flicken anpressen.
""", "velo_flicken velo_sicher"),
    ]),
    ("Pfadi", [
        seite("pfadi_welt", "Pfadi in aller Welt", """
*Wie es begann:* 1907 führte Robert Baden-Powell mit rund zwanzig Jungen das erste Pfadilager durch, auf der Insel Brownsea in England. Heute gibt es Pfadis in über 170 Ländern.

*Jamboree* heisst das grosse Treffen von Pfadis aus der ganzen Welt. Das erste fand 1920 in London statt.

*Die Stufen:* Biber, Wolf, Pfadi, Pio, Rover. Die Biber gibt es nicht überall.

*Der Gruss:* Drei Finger sind gestreckt, der Daumen liegt über dem kleinen Finger. Die Stärkeren schützen die Schwächeren. Die Hand gibt man sich mit *links,* der Seite des Herzens.

*Hemd und Krawatte* zeigen, dass alle dazugehören und gleich viel zählen, egal wer sich was leisten kann.
""", "geschichte weltpfadi jamboree stufen gruss_sinn linke_hand uniform"),
        seite("gesetz", "Gesetz und Versprechen", """
*Das Pfadigesetz* ist eine gemeinsame Haltung, an der wir uns orientieren. Es sagt nicht, was verboten ist, sondern was wir anstreben: zum Beispiel ehrlich sein, teilen, andere achten und Sorge tragen zur Natur und allem Leben.

*Im Rudel* schaut man zueinander. Kommt jemand Neues, zeigst du alles und nimmst das Kind mit ins Spiel.

*Das Versprechen* legst du ab, wenn du selbst bereit bist. Es gilt nur, wenn man es freiwillig gibt.

*Stille Momente* gehören dazu. Eine Kerze, ein Text oder der Sternenhimmel genügen, um nachzudenken und Erlebtes wirken zu lassen.

*Religionen und Kulturen:* Zu den grossen Religionen zählen Christentum, Islam, Hinduismus, Buddhismus und Judentum. Isst jemand etwas nicht, frag nach und nimm beim Kochen Rücksicht.
""", "pfadigesetz gesetz_sinn wolfsgesetz versprechen stille religionen andere_kultur"),
        seite("leiten", "Planen und leiten", """
*Ein Vorhaben planen:* zuerst gemeinsam das Ziel festlegen, dann die Schritte, wer zuständig ist und bis wann. Ein *Budget* ist der Plan für Einnahmen und Ausgaben, immer mit einer kleinen Reserve.

*Nachher zurückschauen:* Was war gut, was machen wir nächstes Mal anders?

*Streit:* Lass beide nacheinander erzählen und hör zu. Wer sich gehört fühlt, findet eher eine Lösung.

*Jüngeren etwas beibringen:* Probiert es zusammen langsam nochmals und lob den kleinen Fortschritt. Jede und jeder hat ein eigenes Tempo.
""", "projekt_planen budget rueckblick konflikt erziehung_ohne_druck"),
        seite("spielen", "Spielen, singen, gestalten", """
*Ein Spiel erklären:* kurz erklären, einmal vormachen, Fragen beantworten.

*Ein Spiel verkleiden:* Eine kleine Geschichte macht aus einem bekannten Spiel ein neues. Im Piratenlager sind die Fänger die Hafenwache.

*Fair spielen:* Wurdest du berührt und niemand hat es gesehen, sagst du es von selbst.

*Aufwärmen:* Ein paar Minuten lockeres Laufen schützen Muskeln und Sehnen vor Verletzungen.

*Musik:* Im Viervierteltakt ist die *Eins* der stärkste Schlag.

*Theater:* laut und deutlich sprechen, zum Publikum gedreht. Bei der Pantomime sagt der Körper alles.

*Malen:* Blau und Gelb geben Grün, Rot und Gelb Orange, Rot und Blau Violett. Was weit weg ist, malst du kleiner und blasser. So entsteht Tiefe.
""", "spiel_erklaeren spiel_anpassen fairplay aufwaermen takt theater farben perspektive"),
    ]),
]


def quote(value):
    return json.dumps(value, ensure_ascii=False)


def names(folder):
    return {name[:-5] for name in os.listdir(os.path.join(ROOT, "data", folder)) if name.endswith(".tres")}


def main():
    pages = [page for _topic, group in BOOK for page in group]
    questions = [question for page in pages for question in page["questions"]]
    assert len(set(questions)) == len(questions), "Frage doppelt: %s" % {q for q in questions if questions.count(q) > 1}
    assert set(questions) == names("knowledge"), "ohne Seite oder unbekannt: %s" % (set(questions) ^ names("knowledge"))
    assert names("lessons") <= {page["id"] for page in pages}, "Kurs ohne Theorie: %s" % (names("lessons") - {page["id"] for page in pages})
    os.makedirs(OUT, exist_ok=True)
    order = 0
    for topic, group in BOOK:
        for page in group:
            order += 1
            lines = ['[gd_resource type="Resource" script_class="HandbookPage" format=3]\n',
                     '[ext_resource type="Script" path="res://scripts/data_types/handbook_page.gd" id="1_page"]\n',
                     "[resource]", 'script = ExtResource("1_page")', "id = " + quote(page["id"]), "topic = " + quote(topic),
                     "title = " + quote(page["title"]), "order_index = %d" % order, "text = " + quote(page["text"])]
            if page["pictures"]:
                lines.append("pictures = Array[String]([%s])" % ", ".join(quote(picture) for picture, _legend in page["pictures"]))
                lines.append("captions = Array[String]([%s])" % ", ".join(quote(legend) for _picture, legend in page["pictures"]))
            if page["sheet"]:
                lines.append("sheet = " + quote(page["sheet"]))
            if page["questions"]:
                lines.append("questions = Array[String]([%s])" % ", ".join(quote(question) for question in page["questions"]))
            with open(os.path.join(OUT, page["id"] + ".tres"), "w", encoding="utf-8", newline="\n") as handle:
                handle.write("\n".join(lines) + "\n")
    print("%d Seiten, %d Fragen" % (len(pages), len(questions)))


if __name__ == "__main__":
    main()
