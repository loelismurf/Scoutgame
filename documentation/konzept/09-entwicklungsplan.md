# Kapitel 10: Entwicklungsplan bis zur ersten spielbaren PC-Alpha

## 10.1 Annahmen

Dieser Plan ist **realistisch für eine Person, die nebenher entwickelt** (ca. 10–15 Stunden pro Woche).
Der grösste Teil des Codes entsteht **im Vibe Coding mit KI**; Grafik und Ton kommen zuerst aus frei
verfügbaren Assets (CC0).

- Alle Wochenangaben unten **enthalten bereits** den Geschwindigkeitsgewinn durch Vibe Coding.
  Eine «Woche» bedeutet 10–15 Arbeitsstunden.
- Vibe Coding beschleunigt vor allem das **Programmieren**. **Nicht** wesentlich schneller werden: 3D-Modelle,
  Kunststil, Spieltests, Balancing, Entscheidungen und Fehlersuche im Zusammenspiel der Systeme.
- Damit das Projekt trotz KI-Code verständlich bleibt: jede Funktion in kleinen Schritten, mit Test,
  Commit und kurzer Erklärung (siehe `claude.md`).
- Jede Phase endet mit einem **lauffähigen, in Godot öffnbaren Projekt** und einer technischen Übergabe.

## 10.2 Reihenfolge: Erst Spielspass, dann Technik, dann Pfadi, dann Gemeinschaft, dann Lagerplanung

Die Arbeit ist in fünf **Arbeitsblöcke A–E** gegliedert. Die Blöcke sind den Projektphasen zugeordnet:

| Block | Ziel | Projektphase |
|---|---|---|
| **A – Spielspass beweisen** | Bewegen, Erkunden, Sammeln, erste Quest, erstes Gebäude | Phase 2 – Prototyp |
| **B – Technische Grundlage** | Lokaler Server, 2 Clients, Inventar/Quests server-autoritativ, Speichern | Phase 2 – Prototyp |
| **C – Pfadi-Identität** | Kunststil, Dorf/Wald/Heim, Story 1–3, Knoten, Orientierung, NPC-Abteilung, erstes kleines Lager | Phase 3 – Vertical Slice |
| **D – Gemeinschaft** | Spielerabteilungen, gemeinsames Bauen, Gruppenquests, Chat und Moderation | Phase 3 – Vertical Slice |
| **E – Erweiterte Lagerplanung** | eCamp-Integration, Lagerkalender, Ämtli, Budget, Chronik | Phase 4 – Alpha |

**Wichtig für Block A:** Auch wenn das Netzwerk erst in Block B kommt, wird die Spiellogik schon in A
nach dem Muster «Anfrage → Logik prüft → Ergebnis» geschrieben. Dann ist Block B ein Anschliessen und kein
Umbauen.

## 10.3 Gesamtübersicht

| Phase | Blöcke | Wochen | Dauer (ca.) |
|---|---|---|---|
| 1 – Konzept | – | – | abgeschlossen |
| 2 – Prototyp | A + B | 9 | 2 Monate |
| 3 – Vertical Slice | C + D | 24 | 5,5 Monate |
| 4 – Alpha (geschlossen, PC) | E + Ausbau | 22 | 5 Monate |
| **Summe bis Alpha** | | **55 Wochen** | **ca. 13 Monate, mit Puffer 13–15 Monate** |

Die erste Schätzung von 9–12 Monaten war zu optimistisch: Die Summe der einzelnen Arbeitspakete ergibt
mehr. Massgebend sind ab jetzt die Tabellen unten.

## 10.4 Phase 2 – Prototyp (9 Wochen)

Grafik darf grob sein (Blockout mit einfachen Formen).

### Block A – Spielspass beweisen (5 Wochen)

| Woche | Arbeitspaket | Fertig, wenn … |
|---|---|---|
| 1 | Godot-Projekt, Version festlegen, Ordnerstruktur, GUT, Spielerfigur, Kamera, Testgelände | Man bewegt sich flüssig durch ein kleines Gelände |
| 2 | Interaktion, `ItemData`, Inventar (Logik nach Anfrage-Muster) + einfache UI, Sammelpunkte | Holz sammeln, im Rucksack sehen |
| 3 | Quest-System (`QuestData`, 5 Zieltypen), 1 NPC mit einfachem Dialog, erste Quest | Eine Quest von Annahme bis Belohnung spielbar |
| 4 | Crafting (Werkbank, 5 Rezepte), Bauen (Sitzbank, Feuerstelle) in einer Bauzone | Gesammeltes Material wird zu einem benutzbaren Gebäude |
| 5 | **Spielspass-Test 1** (siehe 10.7), Anpassungen | Testergebnis dokumentiert, wichtigste Probleme behoben |

### Block B – Technische Grundlage (4 Wochen)

| Woche | Arbeitspaket | Fertig, wenn … |
|---|---|---|
| 6 | Lokaler Server (Solo) + 2 Clients über ENet | Zwei Instanzen sehen sich gegenseitig |
| 7 | Inventar, Sammeln, Quests und Bauen server-autoritativ | Ein manipulierter Client kann sich kein Material geben |
| 8 | Speichern/Laden nach [Persistenzmodell](../architecture/persistenz.md) (IDs, Journal, Versionierung) | Server abschiessen, neu starten → kein Verlust ausser max. 60 s Bewegung |
| 9 | Test auf dem Referenz-PC (Mittelklasse), Fehler beheben, eCamp-Fork lokal starten und API erkunden, Übergabe | Prototyp-Übergabe in `documentation/uebergaben/` |

**Kurskorrektur-Punkt:** Zeigt Block B grosse Probleme mit der Architektur, wird sie angepasst, bevor
Block C beginnt.

## 10.5 Phase 3 – Vertical Slice (24 Wochen)

### Block C – Pfadi-Identität (15 Wochen)

| Paket | Wochen | Inhalt |
|---|---|---|
| Kunststil & [Produktionsstandards](../architecture/produktionsstandards.md) | 2 | Farbleitfaden, erster Texturatlas, Bausatz-Teile, Polygon-Budgets, Lichtstimmung; Stil-Test als kleiner Ausschnitt in Zielqualität auf dem Referenz-PC (Meilenstein M4). Danach Dauer der Inhaltspakete neu schätzen (E-034) |
| Welt | 4 | Zonen Lindwil, Fuchsenwald, Pfadiheim, Lagerwiese (ca. 1 × 1 km), Zonen-Streaming, Himmel/Licht |
| Alltagssysteme | 4 | Fähigkeiten, Pfadi-Rang, Abzeichen (20), Batzen, 2 Jobs, Läden, Gute-Tat-Brett, Energie, Spielzeit & Wetter |
| Story | 2 | Story-Kapitel 1–3 inkl. Story-Instanz, Eule, Pfadiname |
| Pfadi-Minispiele | 1 | Knoten (alle 8), Karte & Kompass |
| NPC-Abteilung & erstes Lager | 2 | NPC-Abteilung Falkennest; **Lager-Durchstich** (siehe 10.8) mit einer lokalen Lagervorlage, noch ohne eCamp |

### Block D – Gemeinschaft (9 Wochen)

| Paket | Wochen | Inhalt |
|---|---|---|
| Spielerabteilungen (einfach) | 2 | Gründen, Beitreten, Rollen Leitung/Mitglied, Lagerplatz mit Bauzone, Materiallager, Inaktivitätsregeln |
| Gemeinsames Bauen | 2 | Waldhütte mit Etappen, Mithelfen, Beitragsliste |
| Gruppenquests | 2 | Spielgruppen, Koop-Mission Seilbrücke am Bach, NPC-Begleiter für Solo |
| Chat & Moderation | 2 | Kanäle, Wort-/Datenfilter, Spam-Schutz, Schnellchat, Emotes, Melden/Blockieren/Stummschalten, Moderationsliste (zurückgestellt, E-081) |
| Lasttest & Spielspass-Test 2 | 1 | 8–12 Spieler auf einem Server; Test mit neuen Personen |

## 10.6 Phase 4 – Alpha (22 Wochen)

### Block E – Erweiterte Lagerplanung (8 Wochen)

| Paket | Wochen | Inhalt |
|---|---|---|
| eCamp-Adapter | 2 | Fork aufsetzen, `ecamp_client.gd`, `camp_mapper.gd`, API-Vertragstests; ein eCamp-Lager im Spiel spielen |
| Planer & Lagerkalender | 3 | Planer-Oberfläche im Spiel, «In eCamp öffnen», pseudonyme Konten, Kategorie- und Materialzuordnung |
| Rollen, Ämtli, Budget | 2 | Tages-/Blockverantwortliche → Ämtli, Lagerbudget im Spielserver, Lagervorlagen-Export für Solo |
| Abteilungschronik | 1 | Automatische Einträge für Lager, Bauten, Meilensteine |

### Ausbau zur Alpha (14 Wochen)

| Paket | Wochen | Inhalt |
|---|---|---|
| Server-Betrieb & Moderation komplett | 2 | Headless-Server + eCamp auf einem Server, Backups, Admin-Befehle, Chat-Sperren, Löschen nach 30 Tagen, Privatnachrichten |
| Abteilungen komplett | 2 | Alle Rollen, Kleingruppen, Kalender, Abstimmungen, Vereinsheime in Dörfern (E-046) |
| Neue Gebiete | 4 | Spiegelsee, Alp Sonnenegg, Schlucht mit Gemeinschaftsprojekt Hängebrücke (Welt ca. 2 × 2 km) |
| Story | 2 | Kapitel 4–5, NPC-Leitungsmission |
| Freizeit & Charakter | 2 | Angeln, Bogenschiessen, Fotomodus, Schwimmen/Kanu; erweiterter Charakter-Editor |
| Qualität & Alpha-Start | 2 | Performance-Runde, Barrierefreiheit, Feedback-Formular, Einladung von 20–40 Testpersonen |

## 10.7 Spielspass-Tests

Ein Konzept kann nicht beantworten, ob Sammeln, Bauen und Erkunden auch nach der zehnten Wiederholung
Spass machen. Das wird **gemessen**.

**Ablauf (Test 1 am Ende von Block A, Test 2 am Ende von Block D, danach vor jedem Meilenstein):**

1. **5 Personen**, die das Spiel nicht kennen; mindestens 2 davon ohne Pfadi-Hintergrund.
2. **20 Minuten** spielen, ohne Erklärung. Der Entwickler schaut zu und schweigt.
3. Notieren: Wo bleiben sie hängen? Was machen sie freiwillig mehrmals? Wann schauen sie weg?
4. **Wiederholungstest:** Dieselbe Tätigkeit (z. B. Holz sammeln und eine Bank bauen) 10-mal hintereinander
   – ab welcher Wiederholung wird es langweilig?
5. Danach drei Fragen: Was hat am meisten Spass gemacht? Was war mühsam? Würdest du morgen weiterspielen?
6. Ergebnis in `documentation/spieltests/JJJJ-MM-TT.md` festhalten, Massnahmen ableiten.

**Erfolgskriterium Test 1:** Mindestens 3 von 5 Personen wollen weiterspielen, und niemand bleibt länger als
2 Minuten ratlos stecken. Wird es nicht erreicht, wird Block A überarbeitet, bevor Block B beginnt.

## 10.8 Lager-Durchstich vor der eCamp-Integration

Bevor das volle Vereinssystem und die eCamp-Oberfläche entstehen, muss **ein einzelnes Lager** von Anfang
bis Ende funktionieren (Block C, mit einer lokalen Lagervorlage als JSON):

| Schritt | Prüfung |
|---|---|
| 1. Lager auswählen | Vorlage «Wochenendlager Falkennest» wird geladen |
| 2. Programm festlegen | Mindestens 3 Blöcke auf 2 Lagertage verteilen |
| 3. Material vorbereiten | Materialliste wird aus dem Programm berechnet; fehlendes Material wird angezeigt |
| 4. Lager starten | Startet nur, wenn das Material vorhanden ist; Lagerzeit beginnt |
| 5. Eine Aktivität durchführen | Ein Programmblock wird zur Mission und kann abgeschlossen werden |
| 6. Lager abschliessen | Abbau, Belohnung, Lagerabzeichen |
| 7. Fortschritt speichern | Spiel neu starten → Lagerchronik und Abzeichen sind vorhanden; Abbruch mitten im Lager → Lager läuft beim nächsten Login an derselben Stelle weiter |

Das Datenformat der Vorlage entspricht bereits der späteren eCamp-Zuordnung, damit in Block E nur die
Datenquelle wechselt.

## 10.9 Meilensteine und Prüfpunkte

| Meilenstein | Zeitpunkt | Prüffrage |
|---|---|---|
| M1 – Konzept abgenommen | abgeschlossen | Sind alle blockierenden Entscheidungen getroffen? |
| M2 – Spielspass-Test 1 | Woche 5 | Wollen 3 von 5 Testpersonen weiterspielen? |
| M3 – Technische Grundlage | Woche 9 | Laufen 2 Clients server-autoritativ, ohne Datenverlust nach Absturz? |
| M4 – Stil-Test | Woche 11 | Sieht der Ausschnitt im Zielstil (Richtung Valheim / Breath of the Wild) überzeugend aus und läuft er auf dem Referenz-PC mit «Hoch» bei 60 FPS? |
| M5 – Lager-Durchstich | Woche 24 | Funktionieren alle 7 Schritte aus 10.8? |
| M6 – Vertical Slice | Woche 33 | Lasttest mit 12 Spielern stabil? Spielspass-Test 2 bestanden? |
| M7 – Alpha | Woche 55 | Spielen Tester freiwillig über mehrere Wochen? Gibt es Datenverlust? |

## 10.10 Arbeitsweise

- **Git:** Pro Funktion ein eigener Branch, kleine Commits mit klarer Nachricht, Zusammenführen erst nach Test.
  Am Ende jeder Phase ein Versions-Tag (`v0.1-prototyp`, `v0.2-slice`, `v0.3-alpha`).
- **Jede grössere Funktion:** Beschreiben → technischen Aufbau erklären → betroffene Dateien nennen →
  umsetzen → erklären, wie man sie bearbeitet → editierbare Werte nennen → testen → dokumentieren.
- **Übergabe nach jeder Phase:** Projektstand, Funktionen, geänderte Dateien, bekannte Fehler, Fehlendes,
  Startanleitung, nächste Schritte.
