# Fangtest

Zwei kurze Runden in der [Testwelt](../tutorials/testwelt.md), die eine einzige Frage beantworten sollen: **Macht Nachrennen und Gejagtwerden Spass?**
Das ist Schritt 0 aus [Kapitel 13](../konzept/12-action-und-events.md#139-reihenfolge) (E-173). Erst wenn ja, geht es mit Ostern und dem Schmugglerspiel weiter.

Im fertigen Spiel kommt der Fangtest nicht vor.

## Starten

Startmenü → «Testwelt», im Testfenster (F10) «Fangtest: Kiwi» oder «Fangtest: Zöllner». Oder direkt:

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64.exe" --path . -- --testwelt=hase
```

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64.exe" --path . -- --testwelt=zoellner
```

## Die zwei Runden

| | Kiwi fangen (`hase`) | Zöllner (`zoellner`) |
|---|---|---|
| Ziel | Kiwi dreimal einholen | das Bündel vom Waldrand zum Licht bringen |
| Zeit | 3 Minuten | 4 Minuten |
| Der Kniff | Frisch ist Kiwi schneller als du, müde langsamer. Anschleichen, Kurven schneiden, Puste sparen | Nicht rennen, wenn er es hört. Von Versteck zu Versteck, loslaufen, wenn er wegschaut |
| Verloren | Zeit um | alle drei Bändeli weg oder Zeit um |

**Puste:** In beiden Runden kann man nur 8 Sekunden am Stück rennen. Ist die Puste leer, muss sie sich bis zur Markierung im Balken erholen. Ausserhalb der Runden
rennt man wie bisher ohne Grenze.

**Der Zöllner** hat zwei Laternen. Bei einer schaut er nach. Bei zweien pfeift er zuerst und rennt dir dann nach: Traben reicht nicht, Sprinten schon.
Rennen hört er weit herum, Gehen nicht. Im Gebüsch und hinter Heuballen sieht er dich nicht. Erwischt er dich, ist ein Bändeli weg und das Bündel bleibt
liegen: Lock ihn weg und hol es zurück.

**Tempogefühl:** Beim Sprinten wird der Blick etwas weiter und der Wind rauscht. Die Trommeln schlagen schneller, je ernster es wird. Im Versteck hört man das Herz,
wenn er nahe ist. Mit «Entspannte Minispiele» sind Kiwi und der Zöllner langsamer ([Bedienungshilfen](bedienungshilfen.md)).

Nach der Runde steht «Nochmals» da. Ein Klick, und es geht von vorne los. Belohnungen gibt es keine.

## Werte ändern

| Ich möchte … | Wo |
|---|---|
| Kiwi schneller, langsamer oder schreckhafter | `data/balancing/chase.tres`, Gruppe «Kiwi» |
| den Zöllner schärfer oder milder | dort, Gruppe «Zöllner»: am stärksten wirken `notice_seconds` (so lange braucht er, bis er sicher ist), `sight_distance`, `hears_running` und `whistle_seconds` (Vorsprung nach dem Pfiff) |
| länger rennen können | dort, Gruppe «Puste» |
| andere Trommeln oder keinen weiteren Blick beim Rennen | dort, Gruppe «Tempogefühl»: `drum_tempos`, `sprint_fov` (0 = aus) |
| andere Orte, Verstecke, Runde des Zöllners, Zeit | `data/testing/rounds/fangtest_hase.tres` und `fangtest_zoellner.tres` |
| Lautstärken | `data/sounds/drum_low.tres`, `drum_high.tres`, `heartbeat.tres`, `rush.tres`, `whistle.tres`, `band_rip.tres` |

Ob eine Änderung zu leicht oder zu schwer macht, zeigt eine Messung mit einfachen Bots in rund einer Minute:

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --fixed-fps 60 --path . res://tests/chase_probe.tscn -- --runden=3 --nur=zoellner --bot=schleicht
```

Mit `--werte=notice_seconds:0.6,sight_distance:30` probiert man Werte aus, ohne die Datei zu ändern.

**Stand 1. Januar 2027:**

| Bot | Gewonnen |
|---|---|
| Kiwi, rennt stur hinterher | 0 von 2 |
| Kiwi, schleicht an und schneidet Kurven | 8 von 8 |
| Zöllner, rennt geradeaus zum Ziel | 1 von 9 |
| Zöllner, geht geradeaus zum Ziel | 0 von 4 |
| Zöllner, von Gebüsch zu Gebüsch | 8 von 16 |

Ein Bot ist kein Mensch. Die Zahlen zeigen nur, dass Überlegen mehr bringt als Rennen. Der überlegte Bot hat Kiwi schon nach 20 bis 60 Sekunden dreimal eingeholt.
Ist es auch für Menschen zu leicht, hilft ein höheres `hare_faster_per_catch`.

## Mit Testpersonen

Die Runden ohne Erklärung starten lassen und nach der ersten nichts sagen. **Gut ist es, wenn mindestens 3 von 5 Personen von sich aus eine zweite Runde beginnen.**
Mit `-- --testwelt=hase --spieltest` schreibt das Spiel jede begonnene, gewonnene und verlorene Runde ins [Protokoll](../spieltests/README.md).

## So funktioniert es

| Teil | Datei |
|---|---|
| Ablauf einer Runde: Countdown, Zeit, Ende, «Nochmals», Aufräumen | `scripts/debug/chase_test/chase_round.gd` |
| Was Kiwi tut | `scripts/debug/chase_test/hare_round.gd` |
| Was der Zöllner sieht, hört und tut | `scripts/debug/chase_test/smuggler_round.gd` |
| Anzeige und Fenster am Schluss | `round_display.gd`, `round_panel.gd` im selben Ordner |
| Puste | `scripts/rounds/stamina.gd` |
| Rennende Figur und ihr Weg um Hindernisse | `scripts/rounds/chase_figure.gd`, `chase_steering.gd` |
| Blickweite, Wind, Trommeln, Herz | `scripts/rounds/chase_feel.gd` |

Die Figuren folgen keinem festen Weg. Zehnmal pro Sekunde prüfen sie rundum, wo Platz ist, und nehmen die Richtung, die am besten zu ihrem Wunsch passt.

`scripts/rounds/` ist so gebaut, dass Ostern und das Schmugglerspiel es weiterverwenden können. Der Ordner `scripts/debug/chase_test/` ist nur für den Test da.

Tests: `tests/unit/test_chase_rules.gd`, `tests/integration/test_chase_rounds.gd`. Bilder: `tests/visual_tour.tscn -- --nur=fangtest`.

## Was noch fehlt

- **Zu mehreren spielen.** Die Testwelt läuft immer allein. Im echten Spiel muss der Server entscheiden, wer wen erwischt; das kommt mit dem ersten richtigen Geländespiel.
- Mehrere Zöllner, der Hund, Jacke wenden, eine Schmugglerroute zum Auswählen.
- XP, Bestenlisten, Übersetzungen. Die Texte stehen fest im Code, weil nur der Test sie braucht.
- Die Klänge sind berechnet und gemessen, aber noch nicht mit den Ohren geprüft.
