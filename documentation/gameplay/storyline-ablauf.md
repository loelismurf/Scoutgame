# Storyline – Ablauf Schritt für Schritt

Stand: 2026-12-25 (alle sieben Kapitel). Hier steht, **was** man in der Hauptgeschichte **wo** und **in welcher
Reihenfolge** erledigt, und wie fertig die Geschichte ist.

Technik und Bausteine: [Hauptgeschichte](hauptgeschichte.md). Gesamte Geschichte (Kapitel 1–7):
[Konzept 3.4](../konzept/02-welt-und-geschichte.md#34-die-geschichte).

---

## 1. Ist die Storyline fertig?

**Ja: Alle sieben Kapitel sind spielbar.** Noch niemand ausser den Tests hat sie von Anfang bis Ende gespielt, Spieltests mit Personen fehlen.

| Kapitel | Titel | Stand | Geplant für |
|---|---|---|---|
| 1 | Das Lagerbuch | ✅ fertig, getestet | Vertical Slice |
| 2 | Ein Dach über dem Kopf | ✅ fertig, getestet (nur Aufbau, siehe 5.) | Vertical Slice |
| 3 | Die Karte spricht | ✅ fertig, getestet (nur Aufbau, siehe 5.) | Vertical Slice |
| 4 | Wölfe am Samstag | ✅ fertig, durchgespielt im Test | Alpha |
| 5 | Über die Schlucht | ✅ fertig, durchgespielt im Test | Alpha |
| 6 | Der vergessene Pfad | ✅ fertig, durchgespielt im Test | Ausbau |
| 7 | Das Sternenlager | ✅ fertig, durchgespielt im Test | Ausbau |

Nach Kapitel 7 erzählt der Geschichtenweber endlos neue Geschichten in je 3 Episoden. Schon ab Kapitel 1 liegen immer 3 neue
Entdeckungsorte in der Welt ([Endlose Geschichte](endlose-geschichte.md), E-039). Wer Kapitel 3 schon beendet hatte, bekommt Kapitel 4 beim nächsten Laden.

**Geprüft wurde:**

- Alle 31 Hauptaufgaben sind sauber verkettet (`required_quests` zeigt immer auf die vorige Aufgabe,
  alle mit `auto_start`), die sieben Kapitel-Dateien listen sie vollständig.
- Jeder Ort, jede Figur, jeder Gegenstand und jede Baute, die eine Aufgabe braucht, existiert in der Welt
  bzw. in `data/` (Vreni, Eule, Imhof, Gisler, Rüegg, Bauer Zbinden; Estrich von Tante Vreni, Heimtür, Leiter, Feuerschale,
  Werkbank, Wegzeichen 1–3 mit Ortsbereich, Alp, Schweinetrog, Inschrift an der Brücke; Story-Instanz mit Brombeeren, Truhe, Ausgang).
- Die Kompass-Rätsel stimmen mit der Welt überein: Wegzeichen 1 → 2 liegt bei **222°** (122 m),
  Wegzeichen 2 → 3 bei **47°** (309 m). Auch die Minikarte verrät das Ziel nicht.
- Material reicht: Holz und Steine gibt es überall in der Landschaft ([Ressourcen abbauen](ressourcen-abbauen.md)),
  dazu 8 Totholz-Stellen (je 2 Holz), 5 Steinhaufen (je 2 Steine), 3 Beerensträucher
  (je 3 Beeren), alle wachsen nach 5 Minuten nach.
- Tests: Kapitel 1 bis 3 in `tests/integration/test_story.gd`, Kapitel 4 bis 7 in `test_story_late.gd`.

**Abgleich mit den Neuerungen (2026-12-24):**

| Neuerung | In der Geschichte |
|---|---|
| Minikarte | 1.1 weist auf sie hin |
| Baumenü mit Bildern | «Eine eigene Feuerstelle» erklärt, wie man die Kosten sieht (sobald man ein Grundstück hat) |
| Bauernhof | 3.4 führt auf die Alp zu Bauer Zbinden; er löst auch endlose Geschichten aus, neues Thema «Die Glocke der Leitkuh» |
| Schlucht mit Brückenruine | 3.5 führt hin; vorher endete Kapitel 3 mit einem Hinweis auf die Schlucht, obwohl man sie schon besuchen konnte |
| Offenes Land mit Dörfern, Wegweiser (N) | Aufgabe «Über den Talrand» der Eule nach 3.3 |
| Tauchen | Nebenaufgabe «Die versunkene Glocke» beim Bootsverleiher |

---

## 2. Übersicht der Reihenfolge

```
Kapitel 1 «Das Lagerbuch»
  1.1 Ankunft in Lindwil ─► 1.1b Der Weg zum Falkennest ─► 1.2 Die Eule ─► 1.3 Ein verwildertes Heim ─► 1.4 Feuer im Kamin ─► 25 Start-Quests ─► 1.5 Bereit fürs Abenteuer
                                                                            │
Kapitel 2 «Ein Dach über dem Kopf»                                          ▼
  2.1 Das Dach flicken ─► 2.2 Das Dorf hilft mit
                                                                            │
Kapitel 3 «Die Karte spricht»                                               ▼
  3.1 Die Karte spricht ─► 3.2 Dem Kompass nach ─► 3.3 Das dritte Zeichen
                                                                            │
                                                                            ▼
  3.4 Was der Bauer noch weiss ─► 3.5 Die alte Brücke
                                                                            │
Kapitel 4 «Wölfe am Samstag»: Rudel gründen, Noa finden                     ▼
Kapitel 5 «Über die Schlucht»: Hängebrücke bauen                            ▼
Kapitel 6 «Der vergessene Pfad»: Nebeltal und Ruine                         ▼
Kapitel 7 «Das Sternenlager»: Fest des ganzen Tals ─► endlose Geschichte
```

Jede Hauptaufgabe beginnt **von selbst**, sobald die vorige erledigt ist (Fenster mit dem Auftrag).
Man muss niemanden ansprechen, um sie anzunehmen.

---

## 3. Die Hauptaufgaben im Detail

Orte: **Lindwil** = Dorf im Süden, **Pfadiheim / Falkennest** = am Waldrand nördlich vom Dorf,
**Fuchsenwald** = Westen. Auf der Karte (M) sind Ziele vom Typ «Geh zu …» markiert.

### Kapitel 1 – Das Lagerbuch

#### 1.1 Ankunft in Lindwil (`main_1_1`)

Man startet am Bahnhof mit Blick aufs Dorf, nach einer kurzen Einleitung ([Einstieg](einstieg.md)).

| # | Was tun | Wo |
|---|---|---|
| 1 | Ins Dorf Lindwil gehen | Dorfplatz Lindwil |
| 2 | Tante Vreni begrüssen | Haus nordöstlich vom Dorfplatz |
| 3 | In den Estrich steigen und das **alte Lagerbuch** aufheben. Es liegt neben der Kiste am Boden | Haustür von Vreni («Hinauf in den Estrich») |
| 4 | Vreni das Lagerbuch zeigen | Tante Vreni |

Belohnung: 60 XP, Orientierung, 10 Batzen. Abzeichen «Ankunft» (erste erledigte Aufgabe).

#### 1.1b Der Weg zum Falkennest (`main_1_weg`)

| # | Was tun | Wo |
|---|---|---|
| 1 | Karte (M) öffnen und das Wegkreuz anklicken: wo sich D4, E4, D5 und E5 berühren. Daneben geklickt: «Such weiter im Norden» | Karte |
| 2 | Auf der Strasse nach Norden zum Wegkreuz gehen | Wegkreuz |
| 3 | Dem Wegweiser zum Falkenhügel folgen (Markierung erst nach 60 s) | Aussichtspunkt Falkenhügel |

Belohnung: 60 XP, Orientierung. Alte Spielstände, die schon bei der Eule sind, überspringen diese Aufgabe.

#### 1.2 Die Eule (`main_1_2`)

| # | Was tun | Wo |
|---|---|---|
| 1 | Das Lagerbuch der Eule bringen | Eule, beim Pfadiheim |
| 2 | An der Werkbank einen **Hebel** herstellen (2 Holz), das erste eigene Werkzeug | Werkbank beim Heim |
| 3 | Die klemmende Tür des Heims aufhebeln (ohne Hebel im Rucksack klemmt sie) → man betritt die **Story-Instanz** (eigene Kopie des verwilderten Heims) | Heimtür |

Belohnung: 60 XP, Team.

#### 1.3 Ein verwildertes Heim (`main_1_3`)

| # | Was tun | Wo |
|---|---|---|
| 1 | Brombeerranken zurückschneiden | im verwilderten Heim (Instanz) |
| 2 | Die alte Truhe öffnen → **Eules Halstuch** (erst nach den Brombeeren) | Truhe, Instanz |
| 3 | Durch den Ausgang hinaus und das Halstuch der Eule bringen | Eule, vor dem Heim |

Belohnung: 80 XP, Natur, Handwerk.

#### 1.4 Feuer im Kamin (`main_1_5`)

| # | Was tun | Wo |
|---|---|---|
| 1 | 4 Holz schlagen | Bäume und Totholz rund ums Heim |
| 2 | **Feuer-Minispiel:** Platz räumen, Steine, Wasser, Zunder, Ästchen, Holz, anzünden, Glut anblasen ([Minispiele](minispiele.md)) | Feuerschale vor dem Heim |
| 3 | Sich zur Eule ans Feuer setzen (mit ihr sprechen) | Eule, sitzt auf dem Baumstamm am Feuer |

Belohnung: 80 XP, Überleben, 15 Batzen, **Pfadi-Krawatte**.

Bis hierhin ist die Feuerschale **verwittert** (Laub, Moos, Äste) und lässt sich nicht anzünden (`Campfire.ruined_until_quest`). Hat sie
vorher gebrannt, geht sie für die Aufgabe aus. Sobald das Feuer brennt, sitzt die Eule daneben (`EuleAmFeuer` in `tannental.tscn`, eine
`StoryPresence`); wer sie anspricht, setzt sich auf den freien Platz (`Npc.guest_seat`). «Feuerholz fürs Falkennest» von Förster Rüegg gibt
es erst nach dieser Aufgabe.

#### Das Tal braucht dich (25 Start-Quests, `data/quests/start/`)

Bevor die Welt aufgeht, hilft man den Leuten im Tal. Es sind fünf Runden mit je fünf Aufgaben. Innerhalb einer Runde ist die Reihenfolge frei, die nächste
Runde beginnt, wenn alle fünf erledigt sind (`required_quests`). Zu Beginn steht alles in einer einzigen Meldung.

| Runde | Wo | Aufgaben |
|---|---|---|
| 1 | Rund ums Falkennest | Freie Bahn im Fuchsenwald · Holz für den Kochkurs · Zapfen zum Anfeuern · Ein Seil aus Brennnesseln · Ein sauberer Tannbach |
| 2 | Im Dorf Lindwil | Früh in der Backstube · Kuchen für das ganze Dorf · Laub im Dorfbrunnen · Ein Korb für Herrn Huber · Ein Dach für die Meisen |
| 3 | Rund ums Dorf | Tee gegen das Halsweh · Ein Paket vom Bahnhof · Steine für die Gartenmauer · Warme Stube in der Linde · Znüni für den Bootssteg |
| 4 | Auf der Alp Sonnenegg | Milch für die Linde · Wolle für warme Socken · Eier für den Sonntagszopf · Hände aus dem Sack im Stall · Heublumen fürs Kissen |
| 5 | See, Wald und Aussicht | Der umgefallene Wegweiser · Schilf fürs Bootshaus · Was steht auf dem Fuchsenhubel? · Jonas und die Aussicht · Ein Ring aus Steinen |

Je Aufgabe 25 bis 45 XP und 5 bis 12 Batzen. Jede lässt sich im Tannental erledigen, das prüft `test_tutorial.gd`.
**Eine Aufgabe dazu oder weg:** Datei in `data/quests/start/` anlegen, in `data/story/kapitel_1.tres` eintragen und in den `required_quests` der nächsten Runde
(nach der letzten Runde: `main_1_6`) nennen. Spielstände, die schon bei 1.5 oder weiter sind, überspringen diese Aufgaben.

#### 1.5 Bereit fürs Abenteuer (`main_1_6`)

| # | Was tun | Wo |
|---|---|---|
| 1 | Samariterknoten knüpfen | Knotentafel neben dem Heim |
| 2 | Einen Kurs machen ([Kurse](ausbildung-und-kurse.md)) | Übungsposten neben der Knotentafel |
| 3 | Den Abschluss holen | Eule |

Belohnung: 80 XP, Team und Handwerk, 20 Batzen. Bis hier bleibt man im Tannental, jetzt sind die Strassen offen.
**Kapitel 1 abgeschlossen:** «Du gehörst zum Falkennest und hast deine Ausbildung geschafft. Die Strassen aus dem Tal sind offen!»
Die Eule verrät, was noch fehlt: ein **Pfadiname**. Den gibt es am letzten Abend des ersten Lagers ([Taufe](lager.md#7-die-taufe-am-letzten-abend-e-144)).
Ab hier darf man eine **eigene Abteilung gründen** (`data/balancing/guilds.tres`: `found_after_chapter = 1`).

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

**Kapitel 2 abgeschlossen:** «Das Heim hat ein Dach und Freunde im Dorf.»

**Eine eigene Feuerstelle (`side_feuerstelle`, Nebenaufgabe):** Früher war das Aufgabe 2.3. Weil man nur noch auf eigenem Grund
baut, beginnt sie von selbst, sobald man ein Eigenheim-Grundstück abgesteckt hat und Kapitel 2 fertig ist. Lohn: 90 XP, Baukunst, 25 Batzen.

### Kapitel 3 – Die Karte spricht

#### 3.1 Die Karte spricht (`main_3_1`)

| # | Was tun | Wo |
|---|---|---|
| 1 | Sich von der Eule die Karte erklären lassen | Eule |
| 2 | Das erste Wegzeichen am Waldweg finden (Karte M: Zeichen 1) | Fuchsenwald, beim Hochsitz |
| 3 | Das Wegzeichen genau anschauen | Wegzeichen 1 |

Belohnung: 100 XP, Orientierung, Natur, 20 Batzen, **Kompass** (ab jetzt erscheint der Kompass-Streifen
oben auf dem Bildschirm).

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
**Kapitel 3 abgeschlossen:** «Drei Wegzeichen, eine alte Brücke, und dahinter der vergessene Weg ins Nebeltal. Aber eine Brücke baut man nicht allein.» Abzeichen «Kapitel 3».

### Kapitel 4 – Wölfe am Samstag

#### 4.1 Drei auf dem Dorfplatz (`main_4_1`)

Wo: Dorfplatz Lindwil

1. Sprich mit Mia auf dem Dorfplatz in Lindwil
2. Frag Jonas, was die drei vorhaben
3. Häng beim Anschlagbrett im Dorf einen Zettel auf
4. Erzähl der Eule von den Kindern

Belohnung: 90 XP, 20 Batzen.

#### 4.2 Gut vorbereitet (`main_4_2`)

Wo: Lindwil, Falkennest

1. Frag Tante Vreni nach einem Zvieri für die Kinder
2. Näh oder besorg einen Wimpel für das Rudel
3. Hiss den Wimpel beim Falkennest
4. Zeig ihn der Eule

Belohnung: 100 XP, 20 Batzen, Guetzli.

#### 4.3 Die erste Übung (`main_4_3`)

Wo: Falkennest

1. Begrüss das Rudel beim Falkennest
2. Zeig am Knotentisch einen Knoten vor
3. Lass Jonas den Knoten nachmachen
4. Zähl durch. Frag Mia, wo Noa ist

Belohnung: 100 XP, 20 Batzen.

#### 4.4 Wo ist Noa? (`main_4_4`)

Wo: Fuchsenwald

1. Such beim Waldweg nach einer Spur
2. Folge dem Weg und such die nächste Spur
3. Schau dich weiter vorn unter den Ästen um
4. Bring die gute Nachricht zu Mia

Belohnung: 110 XP, 20 Batzen.

#### 4.5 Samstag ist Pfaditag (`main_4_5`)

Wo: Falkennest, Lindwil

1. Back Schlangenbrot am Feuer und bring Mia drei Stück
2. Frag Noa, wie es war
3. Schau, ob es Jonas geschmeckt hat
4. Schreib im Dorf am Anschlagbrett den nächsten Termin dazu

Belohnung: 130 XP, 30 Batzen, **Geflochtenes Armband**.

**Kapitel 4 abgeschlossen:** «Mia, Jonas und Noa kommen jetzt jeden Samstag um 14 Uhr zum Falkennest. Das Wolfsrudel lebt! Und die Eule schaut wieder öfter Richtung Schlucht …»

### Kapitel 5 – Über die Schlucht

#### 5.1 Für alle, die hinüberwollen (`main_5_1`)

Wo: Falkennest, Tannbachschlucht

1. Frag Förster Rüegg nach gutem Holz für eine Brücke
2. Geh zur Tannbachschlucht
3. Miss die Schlucht aus
4. Sprich mit Herrn Gubler vom Hotel über die Brücke

Belohnung: 110 XP, 25 Batzen, Seil.

#### 5.2 Das Dorf packt an (`main_5_2`)

Wo: Alp Sonnenegg, Lindwil

1. Hol Bauer Zbinden auf der Alp dazu
2. Frag Frau Imhof nach Nägeln
3. Bring Rüegg drei Seile zum Prüfen

Belohnung: 110 XP, 25 Batzen, Material für die Brücke.

#### 5.3 Die Hängebrücke (`main_5_3`)

Wo: Tannbachschlucht

1. Bau mit dem Tal die Hängebrücke über die Schlucht
2. Geh über die Brücke ans andere Ufer

Belohnung: 160 XP, 40 Batzen.
Material und Etappen: [Gemeinsames Bauen](gemeinsames-bauen.md#bauten-des-ganzen-tals-e-074). Steht die Brücke in dieser Welt schon, geht man direkt hinüber.

#### 5.4 Die Einweihung (`main_5_4`)

Wo: Tannbachschlucht

1. Schneide am westlichen Tor das Band durch
2. Hör dir an, was Herr Gubler sagt
3. Geh zur Eule

Belohnung: 130 XP, 30 Batzen.

**Kapitel 5 abgeschlossen:** «Zum ersten Mal seit dreissig Jahren führt wieder ein Weg über die Tannbachschlucht. Auf der anderen Seite beginnt der alte Pfad ins Nebeltal.»

### Kapitel 6 – Der vergessene Pfad

#### 6.1 Geröll auf dem Weg (`main_6_1`)

Wo: Alter Weg östlich der Schlucht

1. Folge dem alten Weg hinter der Brücke nach Osten
2. Räum das Geröll weg
3. Räum den nächsten Haufen weg
4. Räum den letzten Haufen weg

Belohnung: 120 XP, 25 Batzen.

#### 6.2 Steinmännchen (`main_6_2`)

Wo: Alter Weg, Nebelgrat

1. Bau am Weg ein Steinmännchen
2. Bau vor dem Aufstieg ein zweites
3. Steig auf den Nebelgrat

Belohnung: 120 XP, 25 Batzen.

#### 6.3 Im Nebel (`main_6_3`)

Wo: Nebeltal, Ruine Hohenfels

1. Nimm eine Fackel mit (Werkbank)
2. Steig ins Nebeltal hinunter zur Ruine Hohenfels
3. Lies die Inschrift im Hof

Belohnung: 120 XP, 25 Batzen.

#### 6.4 Vier Steine (`main_6_4`)

Wo: Ruine Hohenfels

1. Drück die vier Zeichensteine in der richtigen Reihenfolge
2. Öffne die Truhe im Turm
3. Erzähl der Eule, was du gefunden hast

Belohnung: 160 XP, 40 Batzen.
**Lösung des Rätsels:** Wasser, Tanne, Adler, Sonne. Wer lange sucht, bekommt den nächsten Stein markiert.

**Kapitel 6 abgeschlossen:** «Der Weg ins Nebeltal ist offen, und der Nebel lichtet sich. In deinen Händen liegt die Laterne vom letzten Sternenlager.»

### Kapitel 7 – Das Sternenlager

#### 7.1 Parkplatz oder Wiese (`main_7_1`)

Wo: Lindwil, Falkennest

1. Frag Herrn Gubler nach seinem Parkplatz
2. Such beim Falkennest im Lagerbuch nach alten Fotos
3. Zeig Herrn Gubler, was du gefunden hast

Belohnung: 130 XP, 30 Batzen.

#### 7.2 Das ganze Tal ist eingeladen (`main_7_2`)

Wo: Alp Sonnenegg, Falkennest, Lindwil

1. Lad auf der Alp Frau Zbinden ein
2. Lad Rüegg ein
3. Lad Frau Imhof ein
4. Bring Bäcker Gisler Kräuter für das Festbrot

Belohnung: 120 XP, 30 Batzen.

#### 7.3 Die Festwiese (`main_7_3`)

Wo: Lagerwiese

1. Häng bei der Lagerwiese Wimpel auf
2. Schichte den Feuerstoss
3. Deck die Tische
4. Frag Luca, ob noch etwas fehlt

Belohnung: 130 XP, 30 Batzen.

#### 7.4 Die Laterne über den Grat (`main_7_4`)

Wo: Hohenfels → Nebelgrat → Hängebrücke → Lagerwiese

1. Zünd in der Ruine Hohenfels die Sternenlaterne an
2. Trag sie über den Nebelgrat
3. Trag sie über die Hängebrücke
4. Bring sie zur Festwiese

Belohnung: 170 XP, 40 Batzen.
Die Figur trägt die Laterne sichtbar in der Hand.

#### 7.5 Unter den Sternen (`main_7_5`)

Wo: Lagerwiese

1. Zünd mit der Laterne das Feuer an
2. Spiel auf der Gitarre das Lied vom Sternenlager
3. Setz dich zur Eule

Belohnung: 300 XP, 60 Batzen, **Lager-T-Shirt**.

**Kapitel 7 abgeschlossen:** «Das Sternenlager gehört wieder zum Tannental. Die Laterne brennt jetzt auf dem Falkenhügel. Und im Tal gibt es immer jemanden, der eine Geschichte für dich hat.»

### Summe der Hauptgeschichte

| Kapitel | Aufgaben | XP | Batzen | Gegenstände |
|---|---|---|---|---|
| 1 | 6 | 400 | 25 | Lagerbuch, Halstuch (abgegeben), Pfadi-Krawatte |
| 2 | 3 | 270 | 65 | Kompass |
| 3 | 5 | 550 | 120 | 2 Milch |
| 4 | 5 | 530 | 110 | Armband |
| 5 | 4 | 510 | 120 | Seil, Material |
| 6 | 4 | 520 | 115 | – |
| 7 | 5 | 850 | 190 | Lager-T-Shirt |
| **Total** | **32** | **3630** | **745** | |

---

## 4. Nebenaufgaben, die an der Geschichte hängen

Diese sind keine Hauptaufgaben, werden aber durch sie oder voneinander freigeschaltet:

| Nebenaufgabe | Bei wem | Freigeschaltet nach |
|---|---|---|
| Feuerholz fürs Falkennest | Förster Rüegg | sofort |
| Den Überblick behalten (Aussichtspunkt) | Eule | Feuerholz fürs Falkennest |
| Eine Bank vor dem Haus | Eule | Den Überblick behalten, eigenes Grundstück |
| Eine eigene Feuerstelle | beginnt von selbst | 2.2 Das Dorf hilft mit, eigenes Grundstück |
| Knotenkunde | Eule | 1.4 Feuer im Kamin |
| Seilbrücke am Tannbach (Koop, Solo-Variante) | Luca | Knotenkunde |
| Nachtwanderung zum Birkensee – **nur von 22 bis 6 Uhr** | Eule | Den Überblick behalten |
| Nebel-Orientierungslauf zum Fuchsenhubel (Kompass 328°) – **nur bei Nebel** | Eule | 3.2 Dem Kompass nach |
| Über den Talrand (ein Dorf im offenen Land besuchen) | Eule | 3.3 Das dritte Zeichen |
| Die versunkene Glocke (tauchen) | Bootsverleiher | sofort |
| Rund um die Bojen ([Kanu](kanu.md)) | Bootsverleiher | sofort |
| Mit der Kamera auf der Pirsch ([Fotografieren](fotografieren.md)) | Förster Rüegg | sofort |
| Ein Reh in der Dämmerung | Förster Rüegg | nach «Mit der Kamera auf der Pirsch» |
| Aufgaben auf der Alp ([Bauernhof](bauernhof.md)) | Familie Zbinden | sofort |
| Markttag in Lindwil (wiederholbar) – **nur am Mittwoch** | Frau Imhof | sofort |
| Samstag beim Rudel (wiederholbar) – **nur am Samstag von 14 bis 18 Uhr** | Mia | Kapitel 4 |
| Hinaus ins Land (anderes Dorf, Vereinstafel, Kurs) | beginnt von selbst | 1.5 Bereit fürs Abenteuer |
| Zu Gast in der Fuchsenrüti (hingehen, Zimt kennenlernen, ein ganzes Lager erleben; ein eigenes zählt auch) | beginnt von selbst | 1.5 Bereit fürs Abenteuer |
| Kurse und Höck im Dorf (wiederholbar) | Leute in den Dörfern | sofort |
| Abteilung gründen | Abteilungsfenster | Kapitel 1 |

---

## 5. Abweichungen vom Konzept und offene Punkte

Nichts davon blockiert das Durchspielen. Es sind Unterschiede zum Konzept
([Quest-Konzept 6.2](../konzept/05-quest-system.md#62-a--hauptmissionen)), die man bewusst entscheiden sollte.

| # | Thema | Konzept | Umgesetzt | Vorschlag |
|---|---|---|---|---|
| 1 | Kapitel 4–7 | 7 Kapitel | ✅ erledigt | Länge und Schwierigkeit im Spieltest messen. |
| 2 | Wohnort der Eule | Altersheim in Lindwil | sitzt beim Pfadiheim | Konzept anpassen oder bewusst so lassen (einfacher zu spielen). |
| 3 | Kapitel 1 hat 6 Aufgaben (heute 7) | eigene Aufgabe «Der Weg zum Falkennest» | ✅ erledigt (E-077); `/haus` und `/lindwil` statt Schnellreise (E-131) | – |
| 4 | Klemmende Tür | Hebel aus einem Ast herstellen | ✅ erledigt (E-077) | – |
| 5 | Feuer anzünden | Minispiel (Steine legen, Wasser bereitstellen) | ✅ erledigt (E-077) | – |
| 6 | Abzeichen pro Kapitel | Abzeichen «Das Lagerbuch» nach Kapitel 1 | ✅ erledigt, alle sieben Kapitel haben eines (`data/badges/kapitel_*.tres`) | – |
| 7 | Erste eigene Baute | Sitzbank als erste Aufgabe von Kapitel 2 | Feuerstelle und Sitzbank sind Nebenaufgaben und kommen erst mit dem eigenen Grundstück | Passt so; Konzept-Zeitplan nachführen. |
| 8 | Kompass-Rätsel | Richtung mit dem Kompass finden | ✅ erledigt (Block «Welt füllen»): keine Zielmarkierung bei Wegzeichen 2 und 3, Peilungsmarke auf dem Kompass, Markierung erst nach 180 s als Hilfe | – |
| 9 | Story-Instanz mit Freunden | Freunde ins verwilderte Heim einladen | jede Person hat ihre eigene Instanz | Im Code als «später» vermerkt (`story_instances.gd`). |
| 10 | Tests Kapitel 2–3 | – | 3.4 und 3.5 werden durchgespielt, 2.1 bis 3.3 nur auf Verkettung und Orte geprüft | Durchspiel-Test wie für Kapitel 1 ergänzen. |
