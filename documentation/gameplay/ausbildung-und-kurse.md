# Ausbildung, Vereinsleben in den Dörfern und Kurse

Stand: 2026-12-25. Entscheide: [E-092](../architecture/entscheidungen.md) bis E-094. Anlass: [Spieltest 1](../spieltests/01_ToDo_Test.md).

## Das Konzept in drei Sätzen

1. **Lindwil und das Tannental sind das Übungsgelände** und der Treffpunkt für alle. Hier lernt man, was man braucht.
2. **Nach der Ausbildung geht die Welt auf.** Vorher halten Absperrungen an den vier Strassen die Neuen im Tal.
3. **Vereinsleben gibt es in jedem Dorf:** Feuerstelle, Knotentafel, Übungsposten und Vereinstafel, dazu Platz für mehrere Pfadiheime
   von Spielergruppen. Das Falkennest ist nur noch das Übungsheim.

## Ausbildung (Kapitel 1)

| Schritt | Was man lernt |
|---|---|
| Anleitung in fünf Karten (nach der Einleitung, später im Pausenmenü) | Ziele, Tasten, was die Pfadi macht |
| 1.1 bis 1.4 | gehen, Karte lesen, herstellen, sammeln, Feuer machen |
| **25 Start-Quests** in fünf Runden ([Ablauf](storyline-ablauf.md)) | das Tal und seine Leute kennen, sammeln, herstellen, melken, scheren |
| **1.5 Bereit fürs Abenteuer** | Samariterknoten an der Knotentafel, ein Kurs am Übungsposten, Abschluss bei der Eule |
| danach **Hinaus ins Land** (Nebenaufgabe) | ein anderes Dorf besuchen, Vereinstafel lesen, dort einen Kurs machen |
| danach **Zu Gast in der Fuchsenrüti** (Nebenaufgabe) | ein ganzes Lager erleben, auch ohne Abteilung; am letzten Abend gibt es den Pfadinamen ([Lager](lager.md#8-offene-lager-die-fuchsenrüti-e-145-e-146)) |

Die Grenze liegt 500 m von der Mitte. Sie gilt nur, solange eine Aufgabe von Kapitel 1 läuft. Alte Spielstände, die weiter sind oder
weit draussen stehen, betrifft sie nicht. Beim Mehrspieler gilt sie für jede Person einzeln, und der Server prüft sie mit.

## Pfadi-Ecke in jedem Dorf

| Dorf | Was dort steht |
|---|---|
| Weiler und Alpdorf | Feuerstelle, Übungsposten, Vereinstafel, Knotentafel |
| Dorf | dazu Sitzstamm, Lagertafel, Leihgitarre |

- **Pfadiheime:** so viele, wie Platz haben, im Dorf oder irgendwo im Land ([Heime](heime.md)). Gründen kann man eine Abteilung nach der Ausbildung statt erst nach Kapitel 2.
- **Aufgaben der Leute im Dorf** (wiederholbar): Kurs in Erster Hilfe, Kurs im Übermitteln, Kurs zu Draussen sein, Höck am Dorffeuer.
- **Lager:** planen in jedem Dorf mit Lagertafel, aufstellen, wo man will ([Bauen 1.4](bauen.md#14-das-lager-und-das-bauen)).

## Kurse am Übungsposten

23 Kurse in drei Themen, nach den Themen von [thilo.scouts.ch](https://thilo.scouts.ch) in eigenen Worten geschrieben:

| Thema | Kurse |
|---|---|
| Erste Hilfe (6) | Im Notfall · Jemand reagiert nicht · Wunden und Blutungen · Fuss umgeknickt, Blasen · Hitze und Kälte · Zecken, Stiche, Baden |
| Übermitteln (10) | Morsen: die ersten Zeichen · Morsen: ganze Wörter · Morsen: empfangen · Morsen: Zahlen · Morsen mit Flaggen · Winken mit Semaphor · Funken und Buchstabieren · ICAO-Alphabet · Geheimschriften · Wegzeichen |
| Draussen sein (7) | Eine Wanderung planen · Kleider und Rucksack · Feuer und Biwak · Wolken und Gewitter · Am und im Wasser · Richtung finden · Zu Gast in der Natur |

Ein Kurs hat fünf bis sieben Schritte: Antwort wählen, in die richtige Reihenfolge bringen, ein Wort oder eine Zahl eintippen, mit der Taste
morsen (kurz drücken = Punkt, halten = Strich). Falsch kostet nichts. Jeder Posten kann alle Themen. Alle Kurse eines Themas geben ein Abzeichen
und zählen für das Spezabzeichen Samariterei, Übermittlung oder Überleben in der Natur.

**Merkhilfe beim Morsen:** Zu jedem Buchstaben gibt es ein Merkwort, das mit ihm beginnt. Jede Silbe ist ein Zeichen: Silbe mit O = lang, Silbe
ohne O = kurz. a-T**O**M ist also kurz, lang (A), N**O**-ra lang, kurz (N). Das O steht immer fett. In `make_lessons.py` macht das `merkwort("a-TOM")`;
in anderen Erklärungen geht Fettdruck mit `[b]…[/b]`.

**Üben und Prüfung:** Die fünf Morsekurse haben zwei Modi, umschalten beginnt den Kurs neu.

| | Üben | Prüfung |
|---|---|---|
| Morsekarte | bei jeder Aufgabe daneben einblendbar | keine: auswendig wissen oder ausgedruckt haben |
| Aufgabentext | mit Hinweis, z. B. «Sende ein A: kurz, lang.» | ohne Hinweis, «Sende A.» |
| Leuchtender Weg | ja, siehe unten | nein; beim Empfangen nur Lampe und Ton |
| Falsche Antwort | nochmals probieren | nochmals probieren, am Schluss steht die Zahl der Fehlversuche |
| Ergebnis | Kurs geschafft (✓) | Kurs geschafft und Prüfung bestanden (★) |

Die Prüfung ist freiwillig, Abzeichen und Aufgaben brauchen sie nicht. Welche Kurse beide Modi haben, bestimmt `SHEETS` in `make_lessons.py`, den Text der
Aufgabe in der Prüfung `pruefung="…"` beim Schritt.

**Der leuchtende Weg (nur beim Üben):** Die Karte zeigt den Weg vom Start bis zum Zeichen. Gelb ist das laufende Signal, orange der bisherige Weg, grün mit
Doppelring das fertige Zeichen. Nach der richtigen Antwort bleibt er stehen.

| Aufgabe | So leuchtet der Weg |
|---|---|
| Selber morsen | von allein, schon während man die Taste drückt: zuerst die Linie für Punkt, nach 0,24 s die für Strich. Die Karte geht dazu auf |
| Übersetzen (Zeichen stehen da) | man klickt Punkte und Striche selbst an, bei Flaggen die Figuren |
| Empfangen (Zeichen sieht man nicht) | «Abspielen» mit Lampe und Ton. Die Karte bleibt zu, sonst verriete sie die Lösung; wer sie selbst öffnet, sieht den Weg leuchten. Nach der richtigen Antwort geht sie auf und spielt das Zeichen nochmals ab. Beim Selbermorsen macht der Knopf es vor |

Wer die Karte selbst ausblendet, bei dem bleibt sie zu. Die Morsetaste piepst beim Drücken.

**Morsekarte:** Sie zeigt den Morsebaum: vom Start aus bei Punkt der gestrichelten, bei Strich der ausgezogenen Linie
folgen. «Drucken (A6)» speichert die Karte als SVG und als Druckseite in `user://druck/` und öffnet die Druckseite im Browser. Mit 100 % Skalierung
wird sie genau A6 quer (148 × 105 mm) und passt in die Tasche der Pfadiuniform. Selbst gezeichnet nach dem Aufbau der Morsegrafik der
[Pfadi Lachen](https://www.pfadilachen.ch/wiki/pfaditechnik/morsen/); von dort stammen auch die Regeln für das Morsen mit Flaggen.

**Vor einer Veröffentlichung:** Die Texte zur Ersten Hilfe sollte jemand mit Ausbildung gegenlesen.

## Theorie nachlesen: das Pfadibüchlein

36 Seiten in fünf Kapiteln (Erste Hilfe, Übermitteln, Draussen sein, Handwerk, Pfadi). Man kommt auf drei Wegen hin: im Pausenmenü
(«Pfadibüchlein»), am Übungsposten und im Pfadipass bei jeder Wissensfrage («Im Pfadibüchlein nachlesen»).

- Jeder Kurs beginnt mit seiner Seite. Beim Üben führt «Theorie nachlesen» jederzeit zurück, bei der Prüfung nicht.
- Jede der 112 Wissensfragen steht auf genau einer Seite. Fehlt eine, bricht `make_handbook.py` mit einer Meldung ab.
- Aufgabenart **Zuordnen** (`LessonStep.Kind.ASSIGN`, `AssignBoard`): Die Felder stehen fest, zum Beispiel Rot 1, Gelb 2, Grün 3. Die
  Texte zieht man mit der Maus darauf oder klickt zuerst die Karte und dann das Feld an.

## Werte und Texte ändern

| Ich möchte … | Wo |
|---|---|
| Grenze, Tafel und Hinweis der Ausbildung ändern | `data/balancing/tutorial.tres` |
| Karten der Anleitung ändern | `data/intro/anleitung.tres` |
| Theorie ändern oder ergänzen | `tools/data/make_handbook.py`, danach laufen lassen und `python tools/i18n/extract_texts.py` |
| Kurse ändern oder ergänzen | `tools/data/make_lessons.py`, danach laufen lassen und `python tools/i18n/extract_texts.py` |
| Morsebaum ändern | `PLACES` in `scripts/lessons/morse_tree.gd`, danach `tools/icons/build_morse_tree.gd` laufen lassen |
| Tempo, Pausen, Tonhöhe und Lautstärke beim Abspielen | `data/balancing/morse.tres` |
| Aufgabe zum Empfangen oder Übersetzen | `empfangen(…)` oder `text(…, lesen="WORT")` in `make_lessons.py` |
| Abschluss, erste Reise, Aufgaben im Dorf ändern | `tools/data/make_training_quests.py` |
| Was in der Pfadi-Ecke steht | `SCOUT_CORNER` und `SCOUT_CORNER_VILLAGE` in `scripts/world/wildland/settlement.gd` |

## Technik

| Teil | Datei |
|---|---|
| Grenze (wirkt auf Server und eigene Figur) | `GameWorld._hold_in_tutorial`, Werte `TutorialConfig` |
| Absperrungen (nur Anzeige) | `scripts/world/tutorial_border.gd` |
| Anleitung | `scripts/ui/guide_panel.gd` |
| Kurs, Schritt | `scripts/data_types/lesson_data.gd`, `lesson_step.gd` |
| Fenster, Zeichnungen, Morsetaste | `scripts/ui/lesson_panel.gd`, `scripts/lessons/lesson_picture.gd`, `morse_key.gd` |
| Karten zum Drucken | `scripts/lessons/print_sheet.gd` (`SHEETS`), Dateien in `assets/print/`; welche Kurse sie zeigen: `SHEETS` in `make_lessons.py` |
| Abspielen, leuchtender Weg, Ton | `scripts/lessons/morse_playback.gd`, `morse_card.gd`, `morse_signs.gd`, `morse_tone.gd`, `morse_tree.gd` |
| Üben und Prüfung | `LessonPanel.exam`, `LessonStep.exam_prompt`, Zähler `exam:<id>` (`LessonData.EXAM_PREFIX`) |
| Kontrolle | `Client.finish_lesson` → `Server.request_lesson`: Posten in der Nähe, alle Antworten richtig |
| Quest-Ziel | `minigame` mit `lesson:<id>`, `lesson:eh_*` oder `lesson:*` |
| Tests | `tests/integration/test_tutorial.gd`, Bilder mit `--nur=ausbildung` |
