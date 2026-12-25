# Kapitel 6: Quest-System

## 6.1 Grundaufbau

Jede Quest ist eine **Datendatei** (Godot-Ressource `.tres` in `data/quests/`). Die Logik, wie Ziele geprüft
werden, steht im Code (`scripts/quests/`). Eine neue Quest braucht also **keine Programmierung**, solange
sie vorhandene Zieltypen verwendet.

### Aufbau einer Quest (Datenmodell)

| Feld | Bedeutung | Beispiel |
|---|---|---|
| `id` | Eindeutiger Schlüssel, nie ändern | `side_einkauf_imhof` |
| `title`, `description` | Anzeige im Tagebuch | «Einkaufshilfe» |
| `category` | `main`, `side`, `scout`, `daily`, `community`, `job`, `leader` | `side` |
| `giver_npc` | Wer die Quest vergibt | `npc_imhof` |
| `requirements` | Vorbedingungen (siehe unten) | Story-Kapitel 1 abgeschlossen |
| `steps` | Liste von Schritten, jeder Schritt hat 1–n Ziele | siehe unten |
| `reward_profile` | Verweis auf Belohnungsprofil (`short`, `medium`, `long`) | `short` |
| `reward_extra` | Zusätzliche Belohnungen (Gegenstand, Bauplan, Ansehen) | Rezept «Zopf» |
| `skills` | Welche Fähigkeiten XP erhalten (Anteile) | Organisation 60 %, Teamfähigkeit 40 % |
| `repeatable` | Einmalig, wiederholbar, täglich | `false` |
| `group` | Solo / Gruppe möglich / Gruppe nötig (mit Solo-Variante) | `group_optional` |
| `estimated_minutes` | Geschätzte Dauer (für Balancing-Kontrolle) | 7 |

### Vorbedingungen (`requirements`)
Kombinierbar: abgeschlossene Quest, Fähigkeitsstufe, Tageszeit (von–bis), Wochentag, Wetter,
Jahreszeit, Ansehen bei einem Ort, Abteilungsmitgliedschaft, gebautes Gebäude.

### Zieltypen (`objective types`)

| Zieltyp | Bedeutung | Beispiel |
|---|---|---|
| `talk` | Mit NPC sprechen (ggf. bestimmter Dialogzweig) | «Sprich mit Bäcker Gisler» |
| `go_to` | Ort erreichen | «Finde den alten Hochsitz» |
| `collect` | Gegenstände im Inventar haben | «5 Tannzapfen» |
| `deliver` | Gegenstände an NPC/Ort abgeben | «Bringe die Milch zu Frau Imhof» |
| `buy` | Etwas in einem Laden kaufen | «Kaufe Mehl im Dorfladen» |
| `interact` | Objekt benutzen | «Repariere die Zaunlatte» |
| `craft` | Etwas herstellen | «Koche eine Gemüsesuppe» |
| `build` | Bau oder Bauetappe abschliessen / beitragen | «Baue eine Sitzbank» |
| `minigame` | Minispiel mit Mindestergebnis | «Knüpfe einen Mastwurf» |
| `observe` | Etwas fotografieren oder beobachten | «Fotografiere ein Reh in der Dämmerung» |
| `follow` | NPC/Tier folgen oder begleiten | «Begleite die Ziege zurück zum Stall» |
| `choice` | Entscheidung im Dialog (beeinflusst Verlauf) | «Wie überzeugst du Herrn Gubler?» |
| `wait_until` | Bedingung abwarten (Zeit/Wetter) – immer mit Hinweis und Abkürzung | «Warte auf die Dämmerung (oder raste am Feuer)» |

Neue Zieltypen werden als eigene kleine Skriptdatei hinzugefügt, ohne bestehende zu verändern
(Details im Technik-Kapitel).

### Abwechslung statt «Sammle 10 X»
Jede Quest-Vorlage soll **mindestens zwei verschiedene Zieltypen** enthalten, Sammelziele sind auf
max. 1 pro Quest begrenzt. Ein Prüfskript in `tests/` meldet Quests, die gegen diese Regel verstossen.

---

## 6.2 A – Hauptmissionen

Die Geschichte ist in [Kapitel 3](02-welt-und-geschichte.md) beschrieben. Hier der Aufbau von **Kapitel 1** als
Beispiel für alle Hauptmissionen (gesamt ca. 60–75 Minuten):

| Quest | Schritte | Dauer | Lernmoment |
|---|---|---|---|
| **1.1 Ankunft in Lindwil** | Aus dem Zug steigen → Grosstante finden (Wegweiser lesen) → Estrich aufräumen (Interaktion) → Lagerbuch finden | 10 Min. | Steuerung, Interaktion |
| **1.2 Eule** | Mit dem Lagerbuch ins Altersheim → Dialog mit Eule → Eule bittet um ihr altes Halstuch aus dem Heim | 8 Min. | Dialog, Tagebuch |
| **1.3 Der Weg zum Falkennest** | Karte aus dem Lagerbuch lesen (Kartenansicht) → Wanderweg folgen → Abzweigung anhand einer Landmarke finden | 12 Min. | **Karte lesen**, Landmarken |
| **1.4 Ein verwildertes Heim** | Tür ist verklemmt: Hebel aus Ast craften → Brombeeren freischneiden → Innen erkunden, Halstuch finden | 12 Min. | Crafting, Werkzeug |
| **1.5 Die Taufe** | Halstuch zu Eule → Pfadinamen-Zeremonie am Feuer (Name wählen) → erste Krawatte erhalten | 10 Min. | Pfadiname, Belohnung, Charakter |
| **1.6 Feuer im Kamin** | Holz schlagen (Baum oder Totholz) → Feuer sicher entfachen (Minispiel: Feuerstelle vorbereiten, Steine, Wasser bereit) | 10 Min. | **Sicherer Umgang mit Feuer** |

**Erfolgserlebnisse im zeitlichen Ablauf** (Spielzeit ab Start; Werte sind Schätzungen und werden im
Spielspass-Test gemessen):

| Zeitpunkt | Erfolgserlebnis | Auslöser |
|---|---|---|
| ca. 5 Min. | Lagerbuch gefunden, Tagebuch öffnet sich | Quest 1.1 |
| ca. 10 Min. | Erstes Abzeichen «Ankunft» | Abschluss 1.1 |
| ca. 25 Min. | Aussichtspunkt über dem Tal entdeckt (Entdeckungs-Eintrag, kleine XP) | Unterwegs in 1.3 |
| ca. 30 Min. | Pfadi-Rang 2 und Orientierung Stufe 2 | XP aus 1.1–1.3 inkl. Entdeckerbonus (ca. 180 XP) |
| ca. 30 Min. | Falkennest gefunden, Schnellreise zum Heim freigeschaltet | Abschluss 1.3 |
| ca. 40 Min. | Erstes selbst hergestelltes Werkzeug | Quest 1.4 |
| ca. 50 Min. | Pfadiname und erste Krawatte | Quest 1.5 |
| ca. 60 Min. | Eigenes Feuer, Abzeichen «Das Lagerbuch» (Kapitel 1 abgeschlossen) | Quest 1.6 |
| ca. 75 Min. | Erste eigene Baute (Sitzbank vor dem Heim) | Kapitel 2, erste Quest |

Wenn der Test zeigt, dass ein Abschnitt länger dauert, wird die Quest gekürzt oder ein Erfolgserlebnis
vorgezogen – nicht die Liste geschönt.

---

## 6.3 B – Nebenmissionen

| Quest | Ablauf | Zieltypen | Dauer | Profil |
|---|---|---|---|---|
| **Einkaufshilfe** (Beispiel 1) | siehe 6.7 | talk, buy, deliver, choice | 7–10 Min. | kurz |
| **Der Zaun am Pfarrgarten** | Schaden untersuchen → Latten zuschneiden (Werkbank) → Zaun reparieren (Hämmer-Minispiel) | interact, craft, minigame | 8 Min. | kurz |
| **Wo ist Bläss?** | Hinweise bei Dorfbewohnern sammeln → Pfotenabdrücke deuten → Hund im Fuchsenwald finden → zurückbegleiten | talk, observe, follow | 12 Min. | mittel |
| **Lieferung zur Alp** | Käse-Bestellung abholen → Wanderweg nach Wahl (kurz und steil / lang und flach) → Lieferung, Bauernfamilie erzählt Sorgen → Folgequest | deliver, go_to, choice | 10 Min. | mittel |
| **Waldputzete** | Mit Förster Rüegg Abfall im Wald finden (Suchspiel mit Hinweisen statt Liste) → Abfall trennen (Sortier-Minispiel) | collect, minigame, talk | 10 Min. | mittel |
| **Die wacklige Brücke am Bach** | Schaden finden → passenden Knoten für Geländer wählen → Bretter einbauen → Tragfähigkeit prüfen | interact, minigame, build | 15 Min. | mittel |
| **Gemeindeprojekt Dorfbrunnen** | Material beitragen (wie Gemeinschaftsprojekt, aber klein und solo-schaffbar) → Brunnenfest einweihen | build, talk | 20 Min. | gross |
| **Gublers Sorgen** | Herrn Gubler zuhören → Gäste befragen → einen Kompromiss vorschlagen (Parkplatz am Bahnhof statt Lagerwiese) | talk, choice, go_to | 15 Min. | mittel |

---

## 6.4 C – Pfadi-Missionen (spielerisch lernen)

Prinzip: **Erst ausprobieren, dann anwenden, dann meistern.** Wissen wird nie abgefragt, sondern im Spiel
gebraucht.

| Mission | Spielmechanik | Anwendung im Spiel |
|---|---|---|
| **Knotenkunde** (Reihe mit 9 Knoten: Samariterknoten, Achterknoten, Mastwurf, Freundschaftsknoten, Spierenstich, Weberknoten, Zimmermannsstich, Palstek, Kreuzbund) | Knoten-Minispiel mit Seilführung; Tipp-Animation bei Bedarf | Seilbrücken, Zelte, Lagerbauten verlangen den passenden Knoten – falscher Knoten hält bei der Belastungsprobe nicht (lustiges Zusammenfallen, sofort neu versuchen) |
| **Karte & Kompass** | Kartenansicht mit Raster, Massstab, Höhenlinien; Kompass als Werkzeug mit Peilung | Schatzsuchen, OL, Story-Kapitel 3, Nebel-Missionen ohne Wegmarker |
| **Zelte aufstellen** | Zelt-Minispiel (Reihenfolge, Abspannen, Heringe im richtigen Winkel) | Lager; schlecht abgespannt = flattert nachts (Schlafbonus fehlt) |
| **Feuer & Kochen** | Feuerstelle sicher vorbereiten, richtiges Holz, Kochspiel | Lager, Energie, Kochwettbewerbe |
| **Erste Hilfe** | Szenarien mit NPCs (verstauchter Knöchel, Wespenstich, Sonnenstich): richtige Reihenfolge wählen | Sanitäts-Ämtli im Lager, Wander-Ereignisse |
| **Naturkunde** | Pflanzen, Bäume, Tiere, Spuren erkennen und im Naturbuch eintragen | Pilze nur mit Wissen sammelbar, Tierbeobachtung, Förster-Aufträge |
| **Spuren lesen** | Spuren folgen, Alter einer Spur schätzen | Tiere finden, entlaufene Ziege, Geländespiele |
| **Seilbrücke bauen** | Mehrstufiges Bauprojekt mit Knoten und Teamaufgaben | Grosse Koop-Mission, Lagerbau |
| **Nachtwanderung** | Nur nachts, Taschenlampe optional, Sternbilder zur Orientierung | Nachtaktivitäten im Lager |
| **Geländespiel** | Vorlagen (Fahnenraub ohne Körperkontakt-Mechanik, Postenlauf) | Abteilungsaktivitäten |
| **Lagerplanung** | Tutorial mit dem eCamp-Lagerplaner: ein Wochenendlager planen (Programm, Ämtli, Material) inkl. Budget | Freischaltung eigener Lager; das Gelernte funktioniert auch im echten eCamp |

**Sicherheitshinweis-Regel:** Wo eine Aktivität im echten Leben gefährlich sein kann (Feuer, Messer,
Klettern, Gewässer), zeigt das Spiel beim ersten Mal einen kurzen, freundlichen Hinweis
(«Im echten Leben nur mit erfahrenen Leitenden!»). Das Spiel fordert nie zum Nachmachen auf.

---

## 6.5 D – «Jeden Tag eine gute Tat» (Tagesaufgaben)

### Regeln (verbindlich)
1. Das **Gute-Tat-Brett** (im Heim und auf dem Dorfplatz) zeigt **3 Aufgaben**.
2. Neue Aufgaben kommen **einmal pro Echttag** (04:00 Uhr Serverzeit) dazu.
3. **Nicht erledigte Aufgaben bleiben hängen**, bis maximal **6 Aufgaben** am Brett sind.
   Wer drei Tage weg war, findet also mehr Auswahl vor – nicht weniger.
4. **Keine Serien, keine Streaks, kein «Tag verpasst».** Es gibt nur ein **Wochenziel** mit lockerem Zähler
   («Diese Woche: 5 gute Taten») – und auch dieses wird nicht zurückgesetzt, wenn man es nicht erreicht,
   sondern zählt ins Abzeichen «Gute Taten» (10/50/100/250/500).
5. Belohnung: Profil «kurz» + Ansehen beim jeweiligen Ort. Gute Taten bringen **wenig Batzen**
   (Helfen ist kein Job), aber Dankeschön-Gegenstände (selbstgebackene Kekse = Energie, Dekoration, Postkarten).
6. Alle Aufgaben solo machbar; viele haben eine Gruppenvariante.

### Aufgabenpool (Beispiele, wird per Zufall mit Gewichtung nach Ort/Wetter/Wochentag gezogen)

| Aufgabe | Ort | Bedingung |
|---|---|---|
| Frau Imhof die Einkäufe tragen | Dorf | Werktag |
| Abfall am Seeufer einsammeln | See | – |
| Die Ziegen der Familie Zbinden füttern | Alp | morgens/abends |
| Einem Spieler mit Anfänger-Abzeichen bei einer Quest helfen | überall | anderer Spieler online (sonst ersetzt durch NPC-Variante) |
| Wegweiser nach dem Gewitter wieder aufrichten | Wanderwege | nach Gewitter |
| Dem Kiosk am See beim Aufstellen der Sonnenschirme helfen | See | sonnig |
| Einem verirrten Wanderer den Weg zeigen (Karte!) | Wald | – |
| Vogelhäuschen reparieren | Dorf | – |
| Gemeinsam mit anderen eine Bank am Wanderweg bauen | Wanderweg | Gruppenvariante |
| Laub vom Pausenplatz rechen | Dorf | Herbst |

---

## 6.6 E – Gemeinschaftsmissionen

Grosse Projekte, an denen **alle Spieler eines Servers** zusammenarbeiten.

### Aufbau
- **Etappen** mit sichtbarem Fortschritt in der Welt (Baugerüst wächst, Seile werden gespannt).
- **Beitragsarten:** Material spenden, Arbeitsschichten auf der Baustelle (Minispiele), Verpflegung kochen
  für die Helfenden, Transportaufträge. So kann jeder Spielertyp beitragen.
- **Sichtbarkeit der Beiträge:** Ehrentafel an der fertigen Baute mit allen Namen (Pfadinamen), persönliche
  Beitragsanzeige («Du hast 4 % beigetragen»), Erinnerungseintrag im Tagebuch.
- **Solo-Spieler:** Jeder Beitrag zählt gleich. Persönliche Belohnung richtet sich nach **eigenem Beitrag**,
  nicht nach Gruppengrösse.
- **Kleine Server:** NPC-Dorfbewohner leisten einen täglichen Grundbeitrag, damit Projekte auch auf
  wenig bevölkerten Servern fertig werden (in Konfiguration einstellbar).

### Beispiel-Gemeinschaftsprojekte

| Projekt | Etappen | Wirkung in der Welt | Version |
|---|---|---|---|
| **Hängebrücke über die Schlucht** | Fundamente, Tragseile, Laufbretter, Geländer, Einweihungsfest | Ostufer + neue Quests | Alpha |
| **Waldstück renaturieren** | Neophyten entfernen, Setzlinge pflanzen, Weiher anlegen | Neue Tierarten, Naturkunde-Einträge | Alpha |
| **Grosser Lagerplatz** | Planieren, Wasserleitung, Feuerstellen, Sanitärhütte | Gemeinschaftslager möglich | Ausbau |
| **Dorffest** | Bühne, Marktstände, Programm, Essen | Jährliches Event | Ausbau |
| **Pfadiheim-Anbau** | Fundament, Holzbau, Einrichtung | Neue Räume im öffentlichen Heim | Ausbau |

---

## 6.7 Die fünf Beispiele aus dem Briefing – ausgearbeitet

### Beispiel 1: Einkaufshilfe
**Auftraggeberin:** Frau Imhof. **Geschätzte Dauer:** 7–10 Min. **Profil:** kurz (30 XP).

**Damit die Dauer stimmt (Designregeln):**
- Die Einkaufsliste wird beim Annehmen so erstellt, dass **alle Artikel lösbar** sind: Sie enthält nur Läden,
  die noch mindestens 4 Spielstunden (≈ 8 Echtminuten) geöffnet sind. Ist es zu spät oder Sonntag, verschiebt
  Frau Imhof den Einkauf auf den Hofladen-Automaten oder bietet die Quest gar nicht an.
- Höchstens 3 Läden, alle im Dorfkern (max. ca. 1 Minute Laufweg zwischen zwei Läden).
- **Messpunkt:** Liegt die mittlere Dauer im Spielspass-Test über 10 Minuten, wird die Liste gekürzt.
  Über 12 Minuten wird die Quest auf das Profil «mittel» umgestellt.

1. Frau Imhof gibt eine **handgeschriebene Einkaufsliste** (wird zufällig aus 3–4 Artikeln zusammengestellt:
   Brot, Milch, Äpfel, Kaffee, Blumen …).
2. Die Artikel gibt es in **verschiedenen Geschäften** (Bäckerei, Dorfladen, Hofladen). Öffnungszeiten
   sind auf der Liste vermerkt; die Reihenfolge der Läden kann der Spieler selbst wählen.
3. **Kleine Entscheidung:** «Kaffee ist ausverkauft» → Alternative wählen (Tee oder morgen wiederkommen).
   Frau Imhof reagiert unterschiedlich und erzählt dabei eine Geschichte aus ihrem Leben.
4. Abgabe. Das **Geld** bekommt der Spieler vorher von ihr – es gibt keinen Gewinn, aber Ansehen.

**Erweiterungen:**
- *Herausforderung:* «Die Bäckerei schliesst in 2 Spielstunden!» (≈ 4 Echtminuten; 1 Spielstunde = 2 Echtminuten)
  – optional, wer es schafft, bekommt
  einen warmen Zopf.
- *Gemeinsam:* In einer Gruppe wird die Liste aufgeteilt; jeder sieht, wer was besorgt.
- *Kleine Geschichte:* Nach 5 Einkäufen erfährt man, dass Frau Imhof früher selbst Pfadi war. Es folgt die
  Quest «Frau Imhofs alter Wimpel», die zur Dekoration im Heim führt.

### Beispiel 2: Waldhütte bauen
**Dauer gesamt:** ca. 60 Min. solo, ca. 30–35 Min. zu dritt. **Profil:** gross + Bauplan-Belohnung.

1. **Bauplatz entdecken:** Förster Rüegg zeigt drei mögliche Parzellen am Waldrand (Bauzone). Er erklärt,
   warum nicht mitten im Wald gebaut wird.
2. **Bauplan:** Erhält man durch die Quest «Rüeggs Prüfung» (Bäume bestimmen: welches Holz ist geeignet?).
3. **Material:** 60 Holz (Bäume fällen), 20 Bretter (an der Sägerei aus Holz), 10 Seile, 6 Steine. Die Materialliste
   zeigt Fundorte.
4. **Bauen in 4 Etappen:** Fundament (Steine setzen) → Rahmen (Hämmern) → Wände (Bretter) →
   Dach (Schindeln, Seilverbindungen mit Kreuzbund).
5. **Mithelfen:** Andere Spieler können jede Etappe unterstützen, wenn der Besitzer es erlaubt.
   Jeder Helfer bekommt Baukunst-XP nach eigenem Beitrag.
6. **Nutzung:** Schlafplatz (Energie voll), Schnellreisepunkt, persönliche Truhe, Einrichtung (Möbel bauen),
   Gäste einladen.

### Beispiel 3: Das grosse Abteilungslager
Verwendet das komplette [Lager-System](04-vereinssystem.md#58-das-lager-system):
Lagerplanung in eCamp (Programm, Ämtli, Menü, Material) plus Budget im Spiel → Vorbereitung (Material sammeln, Lebensmittel einkaufen) →
Aufbau (Zelte, Küche, Lagertor) → 3–5 Lagertage mit Lagergeschichte, Gruppenspielen, Nachtaktivität →
Abbau → Lagerchronik und Lagerabzeichen. Besondere Lagermissionen: «Lagerolympiade», «Nacht-Postenlauf»,
«Die verschollene Expedition» (mottogebundene Rätselreihe).

### Beispiel 4: Jeden Tag eine gute Tat
Siehe 6.5. Das Brett ist ein physisches Objekt in der Welt (kein reines Menü), damit Spieler sich dort
treffen.

### Beispiel 5: Das vergessene Waldgebiet
**Story-Kapitel 3 «Die Karte spricht» + Kapitel 6.** Ablauf von Kapitel 3:
1. Im Lagerbuch sind drei Symbole markiert. Eule erinnert sich nur bruchstückhaft.
2. **Hinweise finden:** Ein Steinmann am Wanderweg, eine Kerbe in einer alten Buche, ein Fuchsbau.
3. **Karte lesen:** Die alten Koordinaten müssen auf die heutige Karte übertragen werden (Kompass-Peilung von
   zwei Landmarken = Standortbestimmung; einfach erklärt, wiederholbar).
4. **Rätsel:** Die Wegzeichen ergeben zusammen einen Satz aus dem Lagerbuch, der zum nächsten Ort führt.
5. **Gemeinsam freilegen:** Der alte Pfad ist verschüttet – solo mit NPC Luca und Ayla, in der Gruppe mit
   verteilten Rollen (einer sichert, einer räumt, einer kartiert).
6. **Ergebnis:** Der Pfad wird in der Welt freigelegt, ein neues Gebiet öffnet sich (später das Nebeltal).

---

## 6.8 Weitere Quest-Kategorien

- **Job-Quests:** Arbeitsschichten (siehe Spielsysteme). Wiederholbar, an Zeit/Wochentag gebunden.
- **Leitungs-Quests:** Samstagsübungen für NPC-Stufen (siehe Vereinssystem).
- **Entdeckungs-Quests:** Starten automatisch beim Betreten eines geheimen Orts (Höhleneingang, Aussichtspunkt).
- **Spieler-Quests (Ausbau):** Spieler können mit einem einfachen Editor eigene Schatzsuchen und Postenläufe
  anlegen – nur mit vordefinierten Bausteinen, kein Freitext-Upload.
