# Abzeichen der vier Stufen

Im Pfadi-Pass (Taste **P**) gibt es neben den allgemeinen Erfolgen ein Album pro Stufe. Entscheid: E-075, echte Bilder für Wolf und Pfadi: E-091.

| Stufe | Etappen | Spezabzeichen | Herkunft |
|---|---|---|---|
| Wolfstufe | «Die Spur»: Jungwolf, Sternwolf, Zweisternwolf | 24 | Büchlein der Pfadi |
| Pfadistufe | «Entwicklungspfad»: 1. bis 3. Etappe | 25 | Büchlein der Pfadi |
| Piostufe | «Unternehmungspfad»: Aufbruch, Unternehmen, Horizont | 25 | neu für das Spiel |
| Roverstufe | «Wegstrecke»: Unterwegs, Engagement, Weitergeben | 25 | neu für das Spiel |

## Wie es funktioniert

- Jedes Abzeichen hat eine Liste von Aufgaben. Sind alle erfüllt, gibt es das Abzeichen. Ein Klick darauf zeigt die Liste.
- Eine Aufgabe gehört zu einem **Zähler** auf dem Server, z. B. `crafted_at:feuerstelle` ≥ 5. Dieselbe Tat zählt für alle Stufen.
- **Wissensaufgaben** sind Fragen mit drei Antworten. Beantwortet werden sie nicht im Pass, sondern bei der Figur, die etwas davon versteht
  (E-157): Förster Rüegg fragt nach Wald und Feuer, Tante Vreni nach Erster Hilfe, der Bahnhofvorstand nach Karte und Morsen. Im Pass steht
  «Zu wem?»: Name, Ort und ein blauer Zeiger dorthin. Im Gespräch: «Unterschrift für den Pfadi-Pass holen». Falsch antworten kostet nichts.
- Der Server prüft Antwort, Ort und Stufe (`Server.request_answer`, Regeln in `scripts/progression/pass_exam.gd`).
- Eine verdiente Etappe erscheint von selbst [am Ärmel der Uniform](aussehen.md#abzeichen-am-ärmel-e-137) dieser Stufe.
- **Stufen (E-157):** Alle beginnen in der **Wolfstufe** und verdienen nur Abzeichen ihrer Stufe. Sind alle verdient, erscheint im Pass der
  Knopf «Aufsteigen». Zähler laufen immer mit: Was man für die nächste Stufe schon getan hat, zählt nach dem Aufstieg sofort. Nichts verfällt,
  bereits verdiente Abzeichen höherer Stufen bleiben. Mit der neuen Stufe trägt man auch ihre Uniform (E-175).
- Etappen verlangen die Etappe davor und einige Spezabzeichen der Stufe.
- Zähler, die es vorher nicht gab, beginnen in alten Spielständen bei null (z. B. Strecke, Mahlzeiten, geknüpfte Knoten).

Die Aufgaben folgen den Themen der Büchlein, sind aber in eigenen Worten geschrieben und auf das Spiel übertragen. Was es im Tal
nicht gibt, hat einen Ersatz: Velo → Strecke zu Fuss und Wissen, Computer → Lager planen, Fotografie → Motive entdecken und Tiere im [Fotomodus](fotografieren.md) aufnehmen.
Zwei alte Namen sind ersetzt: «Eskimo» heisst «Schnee», «Troubadour/Freund:in Gottes» heisst «Troubadour».

## Quests zu den Etappen (E-167)

Zu jeder Etappe der Wolf- und Pfadistufe gibt es vier Quests. Sie hängen nicht an der Hauptgeschichte: Es braucht nur die fertige Ausbildung
(«Bereit fürs Abenteuer») und die Etappe davor. Im Pass stehen sie unter den Aufgaben der Etappe, im Tagebuch unter «Für deine Etappe».

| Etappe | Bei | Quests |
|---|---|---|
| Jungwolf | Ayla | Zwei Knoten fürs Rudel · Pflaster und Notruf · Zettel ohne Worte · Znüni am Feuer |
| Sternwolf | Ayla | Ein Stock für lange Wege · Welches Holz, welches Feuer · Was wächst denn da? · Kurz, lang, kurz |
| Zweisternwolf | Ayla | Karte lesen wie die Grossen · Aus Wald und Wiese · Du erklärst, alle spielen · Kleine Freuden |
| 1. Etappe | Luca | Tee über dem eigenen Feuer · Der Mastwurf sitzt · Wenn etwas passiert · Zwei Kilometer und ein Steg |
| 2. Etappe | Luca | Höhenkurven lügen nicht · Kochen für die Gruppe · Sanität im Einsatz · Knoten, an denen man hängt |
| 3. Etappe | Luca | Nur der Nadel nach · Drei Posten, keine Karte · Ein Nachmittag fürs Rudel · Auf dich kann man zählen |

- Die Quests sind freiwillig. Was man dabei tut, zählt für die Aufgaben der Etappe.
- Vier Aufgaben gehen auf zwei Wegen, mit der Hauptgeschichte oder mit einer dieser Quests: Karte, Kompass, Orientierungslauf und Nachmittag mit dem Rudel
  (`BadgeTask.also`, in `stage_badges_content.py` das dritte Feld in `STATS`).
- Neue oder geänderte Quests: `tools/data/make_step_quests.py`. Unterschriften («sign») gehen nur für Fragen aus derselben Etappe, sonst stellt sie niemand.

## Werte und Texte ändern

| Was | Wo |
|---|---|
| Aufgaben, Mengen, Fragen, Namen aller Stufen-Abzeichen | `tools/data/stage_badges_content.py`, danach die Skripte unten |
| Wer welche Frage abnimmt | `EXAMINERS` in `tools/data/stage_badges_content.py` (landet als `examiner` in `data/knowledge/*.tres`) |
| Wo man die Figur findet (Text im Pass) | `place_text` in `data/npcs/*.tres` |
| Wie viele Abzeichen es für den Aufstieg braucht | `stage_up_share` in `data/balancing/progression.tres` (1.0 = alle) |
| Eine einzelne Menge ausprobieren | `data/badges/stufen/<stufe>/*.tres` im Inspektor (das Skript überschreibt es wieder) |
| Wann Schwimmen, Tauchen, Sterne oder Wetter zählen | `data/balancing/activity.tres` |
| Farben, Formen, Motive der Bilder | `tools/textures/build_stage_badges.py` |

```
python tools/data/make_stage_badges.py            # Abzeichen und Fragen schreiben
python tools/data/make_step_quests.py             # Quests zu den Etappen schreiben
python tools/textures/build_stage_badges.py       # Bilder zeichnen (braucht Pillow)
python tools/i18n/extract_texts.py                # Übersetzungstabelle nachführen
```

Danach das Projekt einmal in Godot öffnen, damit neue Bilder importiert werden.

## Zähler

| Zähler | Zählt |
|---|---|
| `gathered`, `gathered:<ding>` | Gesammeltes |
| `crafted`, `crafted:<ding>`, `crafted_at:<station>`, `recipes_made` | Hergestelltes, verschiedene Rezepte |
| `built`, `built:<bau>`, `projects_built`, `community_contributions` | Bauten, Projekte, Mithilfe |
| `knots_learned`, `knots_tied`, `knot:<knoten>` | Knoten |
| `songs_learned`, `songs_played`, `fish_caught`, `fish_species`, `archery_rounds`, `archery_best` | Freizeit |
| `quests_completed`, `quest:<id>`, `good_deeds`, `jobs_done`, `job:<id>`, `story_chapter`, `stories_completed` | Aufgaben und Geschichte |
| `camps_planned`, `camps_done`, `coop_missions` | Lager, Seilbrücke |
| `people_met`, `people_gifted`, `emotes_sent`, `emotes_used`, `emote:<id>` | Leute, Beschenkte und Gesten |
| `discoveries`, `villages`, `location:<ort>`, `discovery:<id>` | Orte |
| `rests`, `meals`, `sold` | Rast, Essen, Verkauf |
| `walked_m`, `swum_m`, `snow_m`, `dived_s`, `stars_min`, `rain_min`, `fire_night_min`, `weathers_seen`, `animals_seen` | Unterwegs (`scripts/progression/activity_tracker.gd`) |
| `wissen:<frage>` | Richtig beantwortete Frage |
| `spez:<stufe>`, `badge:<id>` | Verdiente Abzeichen |

`activity_tracker.gd` schaut jede Sekunde auf die Position jeder Figur. Sprünge an einen anderen Ort und Innenräume zählen nicht.
Geschrieben wird alle 15 Sekunden; wer dazwischen das Spiel verlässt, verliert höchstens diese Sekunden.

## Tests

`tests/unit/test_stage_badges.gd` prüft auch, dass es zu jeder Aufgabe im Spiel etwas gibt und die Menge erreichbar ist.
`tests/integration/test_step_quests.gd` spielt alle Quests zu den Etappen durch und prüft, dass keine Etappe auf die Geschichte wartet.
`tests/integration/test_activity_tracker.gd` prüft die Zähler von unterwegs in der echten Welt.
