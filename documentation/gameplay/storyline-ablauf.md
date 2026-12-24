# Storyline – Ablauf Schritt für Schritt

Stand: 2026-12-24 (mit offenem Land, Bauernhof, Tauchen und Minikarte). Hier steht, **was** man in der Hauptgeschichte **wo** und **in welcher
Reihenfolge** erledigt, und wie fertig die Geschichte ist.

Technik und Bausteine: [Hauptgeschichte](hauptgeschichte.md). Gesamte Geschichte (Kapitel 1–7):
[Konzept 3.4](../konzept/02-welt-und-geschichte.md#34-die-geschichte).

---

## 1. Ist die Storyline fertig?

**Kurz: Kapitel 1–3 sind fertig und spielbar. Die Geschichte als Ganzes ist es nicht – Kapitel 4–7 fehlen.**

| Kapitel | Titel | Stand | Geplant für |
|---|---|---|---|
| 1 | Das Lagerbuch | ✅ fertig, getestet | Vertical Slice |
| 2 | Ein Dach über dem Kopf | ✅ fertig, getestet (nur Aufbau, siehe 5.) | Vertical Slice |
| 3 | Die Karte spricht | ✅ fertig, getestet (nur Aufbau, siehe 5.) | Vertical Slice |
| 4 | Wölfe am Samstag | ❌ nicht begonnen | Alpha (`entwicklung.md`: «Story-Kapitel 4–5») |
| 5 | Über die Schlucht | ❌ nicht begonnen; Schlucht und Brückenruine stehen, Kapitel 3 führt hin | Alpha |
| 6 | Der vergessene Pfad | ❌ nicht begonnen, Gebiet «Nebeltal» fehlt | Ausbau |
| 7 | Das Sternenlager | ❌ nicht begonnen | Ausbau |

Nach Kapitel 3 endet die Geschichte aus Dateien mit «Fortsetzung folgt …». Danach geht es aber weiter: Der
Geschichtenweber erzählt endlos neue Geschichten in je 3 Episoden, und ab Kapitel 1 liegen immer 3 neue
Entdeckungsorte in der Welt ([Endlose Geschichte](endlose-geschichte.md), E-039). Kommen Kapitel 4–7 dazu,
beginnt die endlose Geschichte automatisch erst nach dem letzten davon.

**Geprüft wurde:**

- Alle 13 Hauptaufgaben sind sauber verkettet (`required_quests` zeigt immer auf die vorige Aufgabe,
  alle mit `auto_start`), die drei Kapitel-Dateien listen sie vollständig.
- Jeder Ort, jede Figur, jeder Gegenstand und jede Baute, die eine Aufgabe braucht, existiert in der Welt
  bzw. in `data/` (Vreni, Eule, Imhof, Gisler, Rüegg, Bauer Zbinden; Estrichkiste, Heimtür, Leiter, Feuerschale,
  Werkbank, Bauzone, Wegzeichen 1–3 mit Ortsbereich, Alp, Schweinetrog, Inschrift an der Brücke; Story-Instanz mit Brombeeren, Truhe, Ausgang).
- Die Kompass-Rätsel stimmen mit der Welt überein: Wegzeichen 1 → 2 liegt bei **222°** (122 m),
  Wegzeichen 2 → 3 bei **47°** (309 m). Auch die Minikarte verrät das Ziel nicht.
- Material reicht: Holz und Steine gibt es überall in der Landschaft ([Ressourcen abbauen](ressourcen-abbauen.md)),
  dazu 8 Totholz-Stellen (je 2 Holz), 5 Steinhaufen (je 2 Steine), 3 Beerensträucher
  (je 3 Beeren), alle wachsen nach 5 Minuten nach.
- Tests: alle 416 GUT-Tests grün, darunter die 7 Story-Tests (`tests/integration/test_story.gd`).

**Abgleich mit den Neuerungen (2026-12-24):**

| Neuerung | In der Geschichte |
|---|---|
| Minikarte | 1.1 weist auf sie hin |
| Baumenü mit Bildern | 2.3 erklärt, wie man die Kosten sieht |
| Bauernhof | 3.4 führt auf die Alp zu Bauer Zbinden; er löst auch endlose Geschichten aus, neues Thema «Die Glocke der Leitkuh» |
| Schlucht mit Brückenruine | 3.5 führt hin; vorher endete Kapitel 3 mit einem Hinweis auf die Schlucht, obwohl man sie schon besuchen konnte |
| Offenes Land mit Dörfern, Wegweiser (N) | Aufgabe «Über den Talrand» der Eule nach 3.3 |
| Tauchen | Nebenaufgabe «Die versunkene Glocke» beim Bootsverleiher |

---

## 2. Übersicht der Reihenfolge

```
Kapitel 1 «Das Lagerbuch»
  1.1 Ankunft in Lindwil ─► 1.2 Die Eule ─► 1.3 Ein verwildertes Heim ─► 1.4 Die Taufe ─► 1.5 Feuer im Kamin
                                                                            │
Kapitel 2 «Ein Dach über dem Kopf»                                          ▼
  2.1 Das Dach flicken ─► 2.2 Das Dorf hilft mit ─► 2.3 Eine Feuerstelle fürs Heim
                                                                            │
Kapitel 3 «Die Karte spricht»                                               ▼
  3.1 Die Karte spricht ─► 3.2 Dem Kompass nach ─► 3.3 Das dritte Zeichen
                                                                            │
                                                                            ▼
  3.4 Was der Bauer noch weiss ─► 3.5 Die alte Brücke ─► «Fortsetzung folgt …»
```

Jede Hauptaufgabe beginnt **von selbst**, sobald die vorige erledigt ist (Fenster mit dem Auftrag).
Man muss niemanden ansprechen, um sie anzunehmen.

---

## 3. Die Hauptaufgaben im Detail

Orte: **Lindwil** = Dorf im Süden, **Pfadiheim / Falkennest** = am Waldrand nördlich vom Dorf,
**Fuchsenwald** = Westen. Auf der Karte (M) sind Ziele vom Typ «Geh zu …» markiert.

### Kapitel 1 – Das Lagerbuch

#### 1.1 Ankunft in Lindwil (`main_1_1`)

| # | Was tun | Wo |
|---|---|---|
| 1 | Ins Dorf Lindwil gehen | Dorfplatz Lindwil |
| 2 | Tante Vreni begrüssen | Haus nordöstlich vom Dorfplatz |
| 3 | Die alte Kiste im Estrich ausräumen → **Altes Lagerbuch** | Estrichkiste bei Vreni |
| 4 | Vreni das Lagerbuch zeigen | Tante Vreni |

Belohnung: 60 XP, Orientierung, 10 Batzen. Abzeichen «Ankunft» (erste erledigte Aufgabe).

#### 1.2 Die Eule (`main_1_2`)

| # | Was tun | Wo |
|---|---|---|
| 1 | Das Lagerbuch der Eule bringen | Eule, beim Pfadiheim |
| 2 | Die klemmende Tür des Heims aufdrücken → man betritt die **Story-Instanz** (eigene Kopie des verwilderten Heims) | Heimtür |

Belohnung: 60 XP, Team.

#### 1.3 Ein verwildertes Heim (`main_1_3`)

| # | Was tun | Wo |
|---|---|---|
| 1 | Brombeerranken zurückschneiden | im verwilderten Heim (Instanz) |
| 2 | Die alte Truhe öffnen → **Eules Halstuch** (erst nach den Brombeeren) | Truhe, Instanz |
| 3 | Durch den Ausgang hinaus und das Halstuch der Eule bringen | Eule, vor dem Heim |

Belohnung: 80 XP, Natur, Handwerk.

#### 1.4 Die Taufe (`main_1_4`)

| # | Was tun | Wo |
|---|---|---|
| 1 | Mit der Eule sprechen | Eule |
| 2 | Den eigenen Pfadinamen aus der Liste wählen (z. B. Luchs, Funke, Kompass …; nur einmal möglich) | Eule |

Belohnung: 60 XP, Team, **Pfadi-Krawatte**. Abzeichen «Pfadiname».
Ab hier ist die Nebenaufgabe **Knotenkunde** (Eule) freigeschaltet.

#### 1.5 Feuer im Kamin (`main_1_5`)

| # | Was tun | Wo |
|---|---|---|
| 1 | 4 Holz schlagen | Bäume und Totholz rund ums Heim |
| 2 | Das Feuer in der Feuerschale anzünden | Feuerschale vor dem Heim |
| 3 | Sich zur Eule ans Feuer setzen (mit ihr sprechen) | Eule |

Belohnung: 80 XP, Überleben, 15 Batzen.
**Kapitel 1 abgeschlossen:** «Das Falkennest ist wieder offen. Und du hast jetzt einen Pfadinamen.»

### Kapitel 2 – Ein Dach über dem Kopf

#### 2.1 Das Dach flicken (`main_2_1`)

| # | Was tun | Wo |
|---|---|---|
| 1 | 4 Bretter an der Werkbank herstellen (je Brett 2 Holz → 8 Holz sammeln) | Werkbank beim Heim |
| 2 | Das Dach flicken | Leiter am Heim |
| 3 | Es der Eule erzählen | Eule |

Belohnung: 90 XP, Baukunst, Handwerk, 20 Batzen.

#### 2.2 Das Dorf hilft mit (`main_2_2`)

| # | Was tun | Wo |
|---|---|---|
| 1 | Frau Imhof vom Heim erzählen | Lindwil (Dorfladen) |
| 2 | Bäcker Gisler 3 Beeren bringen (1 Beerenstrauch reicht) | Lindwil (Bäckerei) |
| 3 | Förster Rüegg um Hilfe fragen | beim Pfadiheim |
| 4 | Der Eule erzählen, wer alles hilft | Eule |

Belohnung: 90 XP, Team, Organisation, 20 Batzen.

#### 2.3 Eine Feuerstelle fürs Heim (`main_2_3`)

| # | Was tun | Wo |
|---|---|---|
| 1 | Eine Feuerstelle bauen (Baumenü mit B; kostet 10 Steine + 4 Holz) | Bauzone beim Heim |
| 2 | Sie der Eule zeigen | Eule |

Belohnung: 90 XP, Baukunst, 25 Batzen, **Kompass** (ab jetzt erscheint der Kompass-Streifen
oben auf dem Bildschirm).
**Kapitel 2 abgeschlossen:** «Das Heim hat ein Dach, eine Feuerstelle und Freunde im Dorf.»
Ab hier darf man eine **eigene Abteilung gründen** (`data/balancing/guilds.tres`: `found_after_chapter = 2`).

### Kapitel 3 – Die Karte spricht

#### 3.1 Die Karte spricht (`main_3_1`)

| # | Was tun | Wo |
|---|---|---|
| 1 | Sich von der Eule die Karte erklären lassen | Eule |
| 2 | Das erste Wegzeichen am Waldweg finden (Karte M: Zeichen 1) | Fuchsenwald, beim Hochsitz |
| 3 | Das Wegzeichen genau anschauen | Wegzeichen 1 |

Belohnung: 100 XP, Orientierung, Natur, 20 Batzen.

#### 3.2 Dem Kompass nach (`main_3_2`)

| # | Was tun | Wo |
|---|---|---|
| 1 | Mit dem Kompass Richtung **222°** bis zum Fuchsbau gehen – **ohne Zielmarkierung**, der Kompass zeigt die Peilung | Fuchsenwald, Fuchsbau |
| 2 | Das zweite Wegzeichen anschauen | Wegzeichen 2 |

Belohnung: 100 XP, Orientierung, 20 Batzen.

**Kompass-Rätsel (3.2 und 3.3):** Das Ziel hat weder «▼» noch einen Kreis auf der Karte. Stattdessen zeigt das
Kompassband oben eine orange Marke bei der Peilung (bzw. einen Pfeil am Rand, in welche Richtung man sich drehen
muss). Wer nach **180 Sekunden** noch unterwegs ist, bekommt die Markierung doch – mit dem Tipp «Das Ziel ist jetzt
markiert». Werte in der Quest-Datei: `marker_delay_seconds` (Wartezeit) und `compass_bearing` (Peilung) beim
ersten Ziel.

#### 3.3 Das dritte Zeichen (`main_3_3`)

| # | Was tun | Wo |
|---|---|---|
| 1 | Richtung **47°** (Nordosten) zum Wanderweg in die Berge – ohne Zielmarkierung, Kompass-Peilung | Wanderweg Nord |
| 2 | Das dritte Wegzeichen anschauen | Wegzeichen 3 |
| 3 | Der Eule von den drei Zeichen erzählen | Eule |

Belohnung: 120 XP, Orientierung, Natur, 30 Batzen.

#### 3.4 Was der Bauer noch weiss (`main_3_4`)

| # | Was tun | Wo |
|---|---|---|
| 1 | Zur Alp Sonnenegg wandern | Wanderweg nach Norden, dann Weg zur Alp |
| 2 | Die Schweine füttern | Trog am Schweinegehege |
| 3 | Bauer Zbinden nach der Brücke fragen | Alp Sonnenegg |

Belohnung: 100 XP, Natur, Orientierung, 20 Batzen, 2 Milch.

#### 3.5 Die alte Brücke (`main_3_5`)

| # | Was tun | Wo |
|---|---|---|
| 1 | Die alte Brücke suchen | Tannbachschlucht, Pfad östlich vom Weg zur Alp |
| 2 | Die Inschrift am Brückentor lesen | Westufer der Schlucht |
| 3 | Der Eule von der Inschrift erzählen | Eule |

Belohnung: 130 XP, Orientierung, Team, 30 Batzen.
**Kapitel 3 abgeschlossen:** «Drei Wegzeichen, eine alte Brücke, und dahinter der vergessene Weg ins Nebeltal.
Fortsetzung folgt …» Abzeichen «Kapitel 3».

### Summe der Hauptgeschichte

| Kapitel | Aufgaben | XP | Batzen | Gegenstände |
|---|---|---|---|---|
| 1 | 5 | 340 | 25 | Lagerbuch, Halstuch (abgegeben), Pfadi-Krawatte |
| 2 | 3 | 270 | 65 | Kompass |
| 3 | 5 | 550 | 120 | 2 Milch |
| **Total** | **13** | **1160** | **210** | |

---

## 4. Nebenaufgaben, die an der Geschichte hängen

Diese sind keine Hauptaufgaben, werden aber durch sie oder voneinander freigeschaltet:

| Nebenaufgabe | Bei wem | Freigeschaltet nach |
|---|---|---|
| Feuerholz fürs Falkennest | Förster Rüegg | sofort |
| Den Überblick behalten (Aussichtspunkt) | Eule | Feuerholz fürs Falkennest |
| Eine Bank fürs Falkennest | Eule | Den Überblick behalten |
| Knotenkunde | Eule | 1.4 Die Taufe |
| Seilbrücke am Tannbach (Koop, Solo-Variante) | Luca | Knotenkunde |
| Nachtwanderung zum Birkensee – **nur von 22 bis 6 Uhr** | Eule | Den Überblick behalten |
| Nebel-Orientierungslauf zum Fuchsenhubel (Kompass 328°) – **nur bei Nebel** | Eule | 3.2 Dem Kompass nach |
| Über den Talrand (ein Dorf im offenen Land besuchen) | Eule | 3.3 Das dritte Zeichen |
| Die versunkene Glocke (tauchen) | Bootsverleiher | sofort |
| Aufgaben auf der Alp ([Bauernhof](bauernhof.md)) | Familie Zbinden | sofort |
| Markttag in Lindwil (wiederholbar) – **nur am Mittwoch** | Frau Imhof | sofort |
| Abteilung gründen | Abteilungsfenster | Kapitel 2 |

---

## 5. Abweichungen vom Konzept und offene Punkte

Nichts davon blockiert das Durchspielen. Es sind Unterschiede zum Konzept
([Quest-Konzept 6.2](../konzept/05-quest-system.md#62-a--hauptmissionen)), die man bewusst entscheiden sollte.

| # | Thema | Konzept | Umgesetzt | Vorschlag |
|---|---|---|---|---|
| 1 | Kapitel 4–7 | 7 Kapitel | nur 1–3 | Kapitel 4–5 ist in `entwicklung.md` (Ausbau zur Alpha) eingeplant; die Schlucht für Kapitel 5 steht, das Ostufer und die neue Brücke fehlen. |
| 2 | Wohnort der Eule | Altersheim in Lindwil | sitzt beim Pfadiheim | Konzept anpassen oder bewusst so lassen (einfacher zu spielen). |
| 3 | Kapitel 1 hat 6 Aufgaben | eigene Aufgabe «Der Weg zum Falkennest» (Karte lesen, Landmarke, Aussichtspunkt, Schnellreise) | fehlt; Karte lesen kommt erst in Kapitel 3, Aussichtspunkt ist Nebenaufgabe | Entweder Konzept nachführen oder Aufgabe ergänzen. |
| 4 | Klemmende Tür | Hebel aus einem Ast herstellen (erstes Werkzeug) | Tür einfach aufdrücken | Das erste selbst hergestellte Werkzeug fehlt im Ablauf von Kapitel 1. |
| 5 | Feuer anzünden | Minispiel (Steine legen, Wasser bereitstellen) | einfache Interaktion | Feuer-Sicherheit ist nur im Auftragstext erwähnt. |
| 6 | Abzeichen pro Kapitel | Abzeichen «Das Lagerbuch» nach Kapitel 1 | nur «Kapitel 3» vorhanden | Abzeichen `kapitel_1` (`stat = story_chapter`, Schwelle 1) in `data/badges/` ergänzen. |
| 7 | Erste eigene Baute | Sitzbank als erste Aufgabe von Kapitel 2 | Sitzbank ist Nebenaufgabe, erste Baute ist die Feuerstelle (2.3) | Passt so; Konzept-Zeitplan nachführen. |
| 8 | Kompass-Rätsel | Richtung mit dem Kompass finden | ✅ erledigt (Block «Welt füllen»): keine Zielmarkierung bei Wegzeichen 2 und 3, Peilungsmarke auf dem Kompass, Markierung erst nach 180 s als Hilfe | – |
| 9 | Story-Instanz mit Freunden | Freunde ins verwilderte Heim einladen | jede Person hat ihre eigene Instanz | Im Code als «später» vermerkt (`story_instances.gd`). |
| 10 | Tests Kapitel 2–3 | – | 3.4 und 3.5 werden durchgespielt, 2.1 bis 3.3 nur auf Verkettung und Orte geprüft | Durchspiel-Test wie für Kapitel 1 ergänzen. |
