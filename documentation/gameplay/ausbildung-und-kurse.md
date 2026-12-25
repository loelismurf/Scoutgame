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
| 1.1 bis 1.5 | gehen, Karte lesen, herstellen, sammeln, Feuer machen |
| **1.6 Bereit fürs Abenteuer** | Samariterknoten an der Knotentafel, ein Kurs am Übungsposten, Abschluss bei der Eule |
| danach **Hinaus ins Land** (Nebenaufgabe) | ein anderes Dorf besuchen, Vereinstafel lesen, dort einen Kurs machen |

Die Grenze liegt 500 m von der Mitte. Sie gilt nur, solange eine Aufgabe von Kapitel 1 läuft. Alte Spielstände, die weiter sind oder
weit draussen stehen, betrifft sie nicht. Beim Mehrspieler gilt sie für jede Person einzeln, und der Server prüft sie mit.

## Pfadi-Ecke in jedem Dorf

| Dorf | Was dort steht |
|---|---|
| Weiler und Alpdorf | Feuerstelle, Übungsposten, Vereinstafel, Knotentafel |
| Dorf | dazu Sitzstamm, Lagertafel, Leihgitarre |

- **Pfadiheime:** höchstens 4 pro Dorf (`clubs_per_village`). Gründen kann man eine Abteilung nach der Ausbildung statt erst nach Kapitel 2.
- **Aufgaben der Leute im Dorf** (wiederholbar): Kurs in Erster Hilfe, Kurs im Übermitteln, Kurs zu Draussen sein, Höck am Dorffeuer.
- **Noch nicht überall:** Planen kann man ein Lager in jedem Dorf, das Lager selbst steht weiter auf der Lagerwiese im Tannental.

## Kurse am Übungsposten

19 Kurse in drei Themen, nach den Themen von [thilo.scouts.ch](https://thilo.scouts.ch) in eigenen Worten geschrieben:

| Thema | Kurse |
|---|---|
| Erste Hilfe (6) | Im Notfall · Jemand reagiert nicht · Wunden und Blutungen · Fuss umgeknickt, Blasen · Hitze und Kälte · Zecken, Stiche, Baden |
| Übermitteln (6) | Morsen: die ersten Zeichen · Morsen: ganze Wörter · Winken mit Semaphor · Funken und Buchstabieren · Geheimschriften · Wegzeichen |
| Draussen sein (7) | Eine Wanderung planen · Kleider und Rucksack · Feuer und Biwak · Wolken und Gewitter · Am und im Wasser · Richtung finden · Zu Gast in der Natur |

Ein Kurs hat fünf oder sechs Schritte: Antwort wählen, in die richtige Reihenfolge bringen, ein Wort oder eine Zahl eintippen, mit der Taste
morsen (kurz drücken = Punkt, halten = Strich). Falsch kostet nichts. Jeder Posten kann alle Themen. Alle Kurse eines Themas geben ein Abzeichen
und zählen für das Spezabzeichen Samariterei, Übermittlung oder Überleben in der Natur.

**Vor einer Veröffentlichung:** Die Texte zur Ersten Hilfe sollte jemand mit Ausbildung gegenlesen.

## Werte und Texte ändern

| Ich möchte … | Wo |
|---|---|
| Grenze, Tafel und Hinweis der Ausbildung ändern | `data/balancing/tutorial.tres` |
| Karten der Anleitung ändern | `data/intro/anleitung.tres` |
| Kurse ändern oder ergänzen | `tools/data/make_lessons.py`, danach laufen lassen und `python tools/i18n/extract_texts.py` |
| Abschluss, erste Reise, Aufgaben im Dorf ändern | `tools/data/make_training_quests.py` |
| Was in der Pfadi-Ecke steht | `SCOUT_CORNER` und `SCOUT_CORNER_VILLAGE` in `scripts/world/wildland/settlement.gd` |
| Pfadiheime pro Dorf | `data/balancing/homes.tres`: `clubs_per_village` |

## Technik

| Teil | Datei |
|---|---|
| Grenze (wirkt auf Server und eigene Figur) | `GameWorld._hold_in_tutorial`, Werte `TutorialConfig` |
| Absperrungen (nur Anzeige) | `scripts/world/tutorial_border.gd` |
| Anleitung | `scripts/ui/guide_panel.gd` |
| Kurs, Schritt | `scripts/data_types/lesson_data.gd`, `lesson_step.gd` |
| Fenster, Zeichnungen, Morsetaste | `scripts/ui/lesson_panel.gd`, `scripts/lessons/lesson_picture.gd`, `morse_key.gd` |
| Prüfung | `Client.finish_lesson` → `Server.request_lesson`: Posten in der Nähe, alle Antworten richtig |
| Quest-Ziel | `minigame` mit `lesson:<id>`, `lesson:eh_*` oder `lesson:*` |
| Tests | `tests/integration/test_tutorial.gd`, Bilder mit `--nur=ausbildung` |
