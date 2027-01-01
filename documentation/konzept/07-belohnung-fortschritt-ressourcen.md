# Kapitel 8: Belohnungs-, Fortschritts- und Ressourcensystem

## 8.1 Übersicht: Was man bekommt und wofür

Bewusst **wenige Währungen und Werte**, damit das System verständlich bleibt:

| Wert | Wofür | Woher | Verfällt? |
|---|---|---|---|
| **Erfahrung (XP)** | Pfadi-Rang + Fähigkeiten | Alle Aktivitäten | nie |
| **Batzen** (Spielgeld) | Kleidung, Deko, Baupläne, Lebensmittel, Lagerkosten | Hauptsächlich Arbeit, etwas aus Quests, Verkauf von Handwerk | nie |
| **Ansehen** (je Ort: Dorf, Alp, Wald, später Stadt) | Schaltet Ortsquests, Händlerwaren, Ehrungen frei | Gute Taten und Ortsquests | nie |
| **Abzeichen** | Langzeitziele, Anzeige am Hemd | Meilensteine in allen Bereichen | nie |
| **Materialien** | Bauen, Crafting | Sammeln, Kaufen, Geschenke | nie (auch Lebensmittel verderben nicht) |

**Keine** Premium-Währung, keine Energie-Wartezeiten, keine Lootboxen.

## 8.2 Fortschritt des Charakters

### Pfadi-Rang (Gesamterfahrung)
Jede verdiente XP zählt zum Pfadi-Rang. Ränge sind **unbegrenzt**, geben aber **nur Kosmetik und Titel**,
keine spielerische Stärke.

- XP bis zum nächsten Rang: `100 + 75 × (Rang − 1)`, **maximal 2'000 XP**.
- Rang 2 nach ca. 25 Min., Rang 10 nach ca. 15 Std., Rang 20 nach ca. 60 Std., danach ca. 8 Std. pro Rang.
- Jeder Rang: kleine kosmetische Belohnung. Alle 5 Ränge: Titel (z. B. «Wegfinder/in», «Hüttenwart/in»,
  «Lagerlegende»).

### Fähigkeiten

Jede Quest verteilt ihre XP anteilig auf 1–3 Fähigkeiten (in der Questdatei festgelegt).
**Dieselbe XP** zählt also zum Rang *und* zur Fähigkeit – es gibt keine zweite Erfahrungsart.

- 10 Fähigkeiten, je **Stufe 1–10**.
- XP bis zur nächsten Stufe: `60 + 40 × Stufe` → Stufe 10 braucht insgesamt 2'340 XP in dieser Fähigkeit.
- Alle Fähigkeiten auf 10: ca. 100 Spielstunden. Das ist ein Langzeitziel, aber keine Pflicht.
- **Kein Inhalt der Hauptgeschichte verlangt mehr als Stufe 4**, und die Geschichte selbst bringt die
  nötigen Stufen mit.

| Fähigkeit | Wird verbessert durch | Freischaltungen (Beispiele) |
|---|---|---|
| **Naturkenntnisse** | Naturbuch, Förster-Aufträge, Tierbeobachtung | 3: Pilze sammeln · 5: Spuren-Alter erkennen · 7: Seltene Tiere sichtbar · 10: Meisterprüfung «Naturführer/in» |
| **Orientierung** | Karte, Kompass, OL, Schatzsuchen | 3: Karten ohne Wegmarker · 5: Nacht-OL · 7: Nebel-Missionen · 10: Eigene OL-Strecken anlegen |
| **Handwerk** | Werkbank, Reparaturen, Werkzeuge | 2: Werkzeugrezepte · 4: Möbel · 6: Feine Holzarbeiten (Deko) · 9: Meisterstücke |
| **Kreativität** | Gestalten, Dekorieren, Fotografie, Musik | 2: Farbmischer für Kleidung · 5: Eigene Wimpel-Designs · 8: Bühnenbau für Feste |
| **Teamfähigkeit** | Gruppen, Koop mit NPCs, Mithelfen, Mentoring | 3: Gruppenmarkierungen · 5: Spezielle Gruppenspiele · 8: Gemeinschaftsprojekte koordinieren |
| **Kochen** | Kochen am Feuer, Menüplanung | 2: Rezepte am Lagerfeuer · 4: Backofen-Rezepte · 7: Lagerküche für grosse Gruppen |
| **Erste Hilfe** | Erste-Hilfe-Szenarien, Sanitäts-Ämtli | 3: Sanitätstasche · 5: Sanitätsposten im Lager · 8: Ausbildungs-Szenarien für andere |
| **Überleben in der Natur** | Wandern, Wetter, Biwak, Feuer | 3: Biwak-Schlafplatz · 5: Wanderlager · 8: Gratwanderung |
| **Organisation** | Lagerplanung, Leitungsmissionen, Kalender | 2: Wochenendlager planen · 5: Zeltlager · 8: Gemeinschaftslager |
| **Baukunst** | Bauen, Pionierbauten, Gemeinschaftsprojekte | 2: Unterstand · 4: Waldhütte · 6: Baumhaus · 8: Aussichtsturm · 10: Hängebrücke (privat) |

Die Tabelle ist das Zielbild. Was heute wirklich freigeschaltet wird, steht in
[Alltagssysteme](../gameplay/alltagssysteme.md#freischaltungen-e-076).

**Fairness-Regel:** Freischaltungen erweitern, *was* man tun kann – nicht, *wie gut* man es im Vergleich zu
anderen tut. Es gibt keine Prozentboni auf Geschwindigkeit, Ertrag oder Lohn durch Fähigkeiten
(Ausnahme: Job-Stufen geben leicht mehr Lohn, siehe unten).

## 8.3 Abzeichen

Das **Abzeichen-Album** ist das zentrale Langzeitziel für Sammler (Start: ca. 60, später 150+ Abzeichen).

| Kategorie | Beispiele |
|---|---|
| Geschichte | «Ankunft», «Pfadiname», «Über die Schlucht» |
| Fähigkeiten | Je Fähigkeit Bronze (Stufe 4), Silber (7), Gold (10) |
| Gute Taten | 10 / 50 / 100 / 250 / 500 gute Taten |
| Entdeckung | Alle Aussichtspunkte, alle Höhlen, Naturbuch 50 %/100 % |
| Lager | Je Lagerart, je Lagermotto, «10 Lager» |
| Gemeinschaft | Gemeinschaftsprojekte, Mentoring («Gotte/Götti»), Partnerabteilung |
| Freizeit | Fischerkönig/in, OL-Bestzeit, Bogenschiessen 100 Punkte |
| Geheim | Versteckte, lustige Abzeichen («Im Regen getanzt») |
| Stufen | Etappen und Spezabzeichen für Wolf, Pfadi, Pio und Rover, mit Aufgabenlisten ([umgesetzt](../gameplay/abzeichen.md)) |

Abzeichen können am Hemd/Pulli angeordnet werden (max. 12 sichtbar).

## 8.4 Langfristiger Fortschritt ohne Login-Zwang

| Zeitraum | Element | Wie es funktioniert |
|---|---|---|
| **Sitzung** | Wanderziele | Immer 3 offene, frei gewählte Kurzziele («Spiele 2 Minispiele»). Erfüllt → Belohnung → neues Ziel erscheint. **Kein Ablaufdatum.** |
| **Woche** | Gute-Tat-Zähler | Zählt, aber setzt nichts zurück, was man verliert |
| **Jahreszeit (echter Kalender, rund 3 Monate)** | Jahreszeitenheft | Kostenlos, 30 Stufen mit Kosmetik, Fortschritt durch *jede* Aktivität. Unfertiges bleibt erhalten und läuft in der gleichen Jahreszeit im nächsten Jahr weiter. Vergangene Kosmetik später im Archiv gegen Batzen |
| **Monate** | Abzeichen-Album, Fähigkeits-Meisterprüfungen, Sammlungen (Naturbuch ~120 Einträge, 25 Fischarten, Rezeptbuch), Heim- und Hüttengestaltung | |
| **Langfristig** | Abteilungsphasen, Gemeinschaftsprojekte, Story-Kapitel, neue Gebiete | |

## 8.5 Ressourcen

### Materialien (MVP-Umfang: 12 Grundmaterialien)

| Material | Quelle | Sammelrate (ca.) | Verwendung |
|---|---|---|---|
| Holz | Bäume fällen, Totholz, Sägerei-Abfälle | 6 / Min. (heute rund 10 von Hand, 17 mit Beil, E-047) | Feuer, Bau, Bretter |
| Bretter | Sägerei oder Werkbank (2 Holz → 1 Brett) | – | Bau, Möbel |
| Stein | Steine ausgraben, Bachbett, Geröllhalde | 5 / Min. (heute rund 8–11, E-047) | Fundamente, Feuerstellen |
| Fasern | Brennnesseln, Bast | 4 / Min. | Seil |
| Seil | Werkbank (3 Fasern) oder Laden | – | Knoten, Bau, Zelte |
| Stoff | Laden, Schafwolle (Alp) | – | Zelte, Kleidung, Wimpel |
| Nägel/Beschläge | Laden | – | Bau |
| Farbe | Laden, Pflanzenfarben (Kreativität 3) | – | Deko, Wimpel |
| Lebensmittel (Mehl, Milch, Gemüse …) | Läden, Hofladen, Alp, Garten | – | Kochen |
| Beeren/Kräuter | Wald, Wiese | jahreszeitlich | Kochen, Tee |
| Pilze | Wald nach Regen (Natur 3) | – | Kochen |
| Fisch | Angeln | – | Kochen, Sammlung |

### Sammelregeln
- **Persönliche Sammelpunkte:** Jeder Spieler sieht Sammelpunkte in eigenem Zustand. Niemand «klaut»
  einem anderen das Holz weg – kooperativer Grundgedanke und keine Konflikte bei vollen Servern.
- Ein abgesammelter Punkt ist nach **5 Echtminuten** wieder verfügbar.
- **Abbauen statt finden (E-047):** Holz und Stein gewinnt man mit Schlägen, von Hand oder schneller mit Werkzeug.
  Bäume fallen um, der Stamm lässt sich zerlegen, danach wächst in vier Grössen ein neuer Baum.
- **Naturschutz-Regel:** Der Wald wächst immer nach, nur erlaubte Pflanzen pflücken. Wer «zu viel» an einem Ort sammelt, bekommt
  einen freundlichen Hinweis von Förster Rüegg und eine Erklärung – keine Strafe.

### Lagerkapazitäten (konfigurierbar)

| Lager | Plätze | Stapel pro Platz |
|---|---|---|
| Rucksack | 30 (Rucksack-Varianten bis 45) | 99 |
| Persönliche Truhe | 200 | 999 |
| Abteilungs-Materiallager | 400 (Ausbau bis 1'000) | 9'999 |

**Werkzeuge gehen nicht kaputt.** Haltbarkeitssysteme erzeugen Frust und Grind ohne Spielspass.

### Baukosten (Startwerte) und Aufwand

| Bau | Benötigt | Material | Aufwand solo* |
|---|---|---|---|
| Sitzbank | – | 6 Holz, 2 Bretter | 3 Min. |
| Feuerstelle | – | 10 Stein, 4 Holz | 4 Min. |
| Werkbank | Story 1 | 12 Holz, 6 Bretter, 4 Nägel | 8 Min. |
| Zelt (2 Personen) | Organisation 1 | 4 Stoff, 4 Seil, 6 Holz | 8 Min. |
| Unterstand | Baukunst 2 | 20 Holz, 8 Bretter, 4 Seil | 15 Min. |
| **Waldhütte** | Baukunst 4 + Bauplan | 60 Holz, 20 Bretter, 10 Seil, 6 Stein | 45–60 Min. |
| Baumhaus | Baukunst 6 + Bauplan | 80 Holz, 40 Bretter, 20 Seil, 10 Nägel | 75–90 Min. |
| Aussichtsturm | Baukunst 8 + Bauplan | 120 Holz, 60 Bretter, 30 Seil, 20 Stein | 2–2,5 Std. |
| Hängebrücke (Gemeinschaft) | Story 5 | ca. 1'200 Einheiten gesamt | ca. 25 Spielerstunden gesamt |

\* inkl. Sammeln, ohne Laufwege zu weit entfernten Orten. Grösste persönliche Baute ≤ 2,5 Std. – das ist die
Obergrenze gegen Material-Grind. Kosten für Eigenheim und Vereinsheim: [Heime](../gameplay/heime.md#kosten).

## 8.6 Wirtschaft (Batzen)

### Einnahmen

| Quelle | Betrag | ca. pro Stunde |
|---|---|---|
| Job-Schicht 8 Min. (Stufe 1 / 3 / 5) | 40 / 50 / 60 | 300–450 |
| Nebenquest (kurz / mittel / gross) | 10 / 20 / 35 | 100–150 |
| Gute Tat | 5 + Dankeschön-Gegenstand | gering |
| Verkauf von Handwerk an Läden (Holzlöffel 8, Konfitüre 15, Vogelhaus 40) | fixe Preise | 100–200 |

### Ausgaben (Beispiele)

| Kategorie | Preisbereich |
|---|---|
| Lebensmittel | 3–15 |
| Werkzeuge (einmalig, unzerstörbar) | 50–200 |
| Kleidung, Hüte | 60–400 |
| Kosmetik-Rucksäcke | 250–800 |
| Möbel und Deko | 20–300 |
| Baupläne beim Händler | 150–1'500 |
| Lager: Platzmiete / Lebensmittel (Abteilungskasse) | 100–300 / je nach Menü |
| Kanu-Miete, Bergbahn | 5–20 |

### Wirtschaftsregeln
- **Kein Spielermarkt in der Alpha.** Direkter Tausch und Schenken ja, Handel mit Batzen zwischen Spielern
  nein. Das verhindert Inflation, Echtgeldhandel und Betrug an Kindern.
- Alle Preise stehen in Datendateien (`data/items/`, `data/balancing/economy.tres`).
- Batzen verfallen nicht, es gibt keine Steuern oder Gebühren auf Besitz.

## 8.7 Echtgeld

**Empfehlung für Alpha und Beta: keine Monetarisierung.** Ein Spiel, das von Kindern genutzt werden könnte,
sollte zuerst Vertrauen aufbauen.

Falls später Einnahmen nötig sind (Serverkosten), in dieser Reihenfolge prüfen:
1. Einmaliger Kaufpreis oder «Zahl was du willst».
2. Freiwillige Unterstützung (Spende) mit symbolischem Dankeschön-Abzeichen.
3. Rein kosmetische Pakete zu fixen Preisen.

**Ausgeschlossen:** Lootboxen/Zufallskäufe (in einigen Ländern gesetzlich problematisch), Spielvorteile,
Zeitverkürzungen, Premium-Abteilungen, Kaufdruck auf Kinder.
