# Kapitel 10: Entwicklungsplan bis zur ersten spielbaren PC-Alpha

## 10.1 Annahmen

Dieser Plan ist **realistisch für eine Person, die nebenher entwickelt** (ca. 10–15 Stunden pro Woche).
Der grösste Teil des Codes entsteht **im Vibe Coding mit KI**; Grafik und Ton kommen zuerst aus frei
verfügbaren Assets (CC0).

- Vibe Coding beschleunigt vor allem das **Programmieren** (geschätzt um Faktor 2–3).
- **Nicht** wesentlich schneller werden: 3D-Modelle und Animationen, Kunststil, Spieltests,
  Balancing, Entscheidungen und Fehlersuche im Zusammenspiel der Systeme. Diese bestimmen den Zeitplan.
- Damit das Projekt trotz KI-Code verständlich bleibt: jede Funktion in kleinen Schritten, mit Test,
  Commit und kurzer Erklärung, wie sie funktioniert (siehe `claude.md`).
- Die eCamp-Integration und der freie Chat mit Moderation sind im Plan enthalten.
- Jede Phase endet mit einem **lauffähigen, in Godot öffnbaren Projekt** und einer technischen Übergabe.

## 10.2 Gesamtübersicht

| Phase | Dauer (ca.) | Ergebnis |
|---|---|---|
| 1 – Konzept | 1–2 Wochen | Dieses Konzept geprüft, offene Entscheidungen getroffen |
| 2 – Prototyp | 6–8 Wochen | Kleine Testwelt, spielbar solo, Multiplayer-Machbarkeit bewiesen, eCamp-Fork lokal erkundet |
| 3 – Vertical Slice | 3–4 Monate | Dorf, Wald, Heim, Story-Kapitel 1–3, erste Koop-Mission, Chat, Abteilungen (einfach), erstes Lager aus eCamp |
| 4 – Alpha (geschlossen, PC) | 4–5 Monate | Stabiler Multiplayer, Persistenz, Abteilungen, Lagerplanung mit eCamp, Moderation, mehr Inhalte |
| **Summe bis Alpha** | **ca. 9–12 Monate** | Ohne Vibe Coding wären es eher 13–16 Monate |

Die Wochenpläne unten stammen aus der ursprünglichen Schätzung ohne Vibe Coding. Reihenfolge und
Inhalte bleiben gleich; die Dauer pro Paket wird kürzer.

## 10.3 Phase 2 – Prototyp (10–12 Wochen)

**Ziel:** Beweisen, dass die Kernschleife Spass macht und die Technik trägt. Grafik darf grob sein.

| Woche | Arbeitspaket | Fertig, wenn … |
|---|---|---|
| 1 | Projekt anlegen, Ordnerstruktur, Godot-Version festlegen, GUT einrichten, Grafikprofile-Grundgerüst | Projekt startet, leere Testszene, erster Test läuft |
| 2 | Spielerfigur (Gehen, Rennen, Springen), Third-Person-Kamera, Testgelände (Blockout) | Man kann sich flüssig bewegen |
| 3 | Interaktionssystem, Gegenstandsdaten (`ItemData`), Inventar-Logik + einfache UI | Holz aufheben, im Rucksack sehen |
| 4 | **Netzwerk-Spike:** lokaler Server + 2 Clients, Spieler sehen sich, Server-autoritatives Aufheben | Zwei Instanzen sehen sich gegenseitig Holz sammeln |
| 5 | Spiellogik auf «Anfrage → Server prüft» umbauen, Solo = lokaler Server | Solo und Multiplayer nutzen denselben Code |
| 6 | NPC-Vorlage, Dialogsystem (einfach), Spielzeit (`WorldClock`) | NPC spricht, Tag/Nacht wechselt |
| 7–8 | Quest-System: `QuestData`, 5 Zieltypen (talk, go_to, collect, deliver, interact), Tagebuch-UI | 3 Testquests inkl. «Einkaufshilfe» spielbar |
| 9 | Crafting (Werkbank, 5 Rezepte), Knoten-Minispiel (1 Knoten) | Brett herstellen, Knoten knüpfen |
| 10 | Einfaches Bauen (Sitzbank, Feuerstelle) in einer Bauzone | Bank platzieren, bauen, benutzen |
| 11 | Speichern/Laden (JSON, Versionierung) | Spiel beenden, weiterspielen, nichts verloren |
| 12 | Testen auf schwachem PC, Fehler beheben, eCamp-Fork lokal starten und API erkunden, Übergabe schreiben | Prototyp-Übergabe in `documentation/uebergaben/` |

**Abbruch-/Kurskorrektur-Kriterium:** Wenn der Netzwerk-Spike in Woche 4–5 grosse Probleme zeigt, wird die
Architektur angepasst, **bevor** weitere Systeme gebaut werden.

## 10.4 Phase 3 – Vertical Slice (5–6 Monate)

**Ziel:** Ein kleines Stück Spiel, das sich wie das fertige Spiel anfühlt – inklusive endgültigem Kunststil.

| Block | Inhalt |
|---|---|
| **Kunststil & Welt** (4–6 Wochen) | Stil festlegen (Farbpalette, Low-Poly-Regeln), Dorf Lindwil, Fuchsenwald, Pfadiheim, Lagerwiese als Zonen; Zonen-Streaming; Himmel/Licht |
| **Story** (4 Wochen) | Story-Kapitel 1–3 inkl. Story-Instanz, Eule, Pfadiname |
| **Systeme** (6–8 Wochen) | Fähigkeiten, Pfadi-Rang, Abzeichen (20), Batzen, 2 Jobs, Läden, Gute-Tat-Brett, Energie, Wetter (Sonne/Regen) |
| **Inhalte** (4 Wochen) | 8 Nebenquests, 4 Pfadi-Missionen, 10 gute Taten, Minispiele: Knoten, Angeln, Kochen, OL |
| **Multiplayer** (4 Wochen) | Gruppen, erste Koop-Mission (Seilbrücke am Bach), Lasttest 8–12 Spieler |
| **Chat & Sicherheit** (3 Wochen) | Freier Chat (Kanäle Umgebung/Gruppe/Abteilung), Wort- und Datenfilter, Spam-Schutz, Schnellchat, Emotes, Melden/Blockieren/Stummschalten, Altersgruppe |
| **Abteilungen (einfach)** (3 Wochen) | Gründen, Beitreten, Rollen (Leitung/Mitglied), gemeinsamer Lagerplatz mit Bauzone, Materiallager |
| **eCamp, erster Durchstich** (3 Wochen) | eCamp-Adapter im Spielserver, ein in eCamp geplantes Wochenendlager wird im Spiel als Lagermissionen gespielt |
| **Bauen** (2 Wochen) | Waldhütte mit Etappen und Mithelfen |
| **Polishing & Test** (3 Wochen) | Spieltests mit 5–10 Personen (auch Nicht-Pfadis!), Auswertung, Balancing |

## 10.5 Phase 4 – Alpha (5–6 Monate)

| Block | Inhalt |
|---|---|
| **Server-Betrieb** | Dedizierter Headless-Server + eCamp-Fork auf demselben Server, stabile Persistenz, Sicherungen, Server-Admin-Befehle, Protokolle |
| **Moderation** | Moderationsliste für Meldungen, Chat-Sperren, Konto-Sperren, automatisches Löschen der Chatprotokolle nach 30 Tagen, Privatnachrichten |
| **Abteilungen komplett** | Alle Rollen und Rechte, Kleingruppen, Kalender, Abstimmungen, Chronik, Abteilungs-Instanz |
| **Lager** | Lagerplaner-Oberfläche im Spiel + «In eCamp öffnen», Spielerkonten im Fork, Kategorie- und Materialzuordnung, Budget im Spielserver, Lagervorlagen für Solo, Wochenend- und Zeltlager, Lagerbauten, Lagerchronik |
| **Neue Gebiete** | Spiegelsee, Alp Sonnenegg, Schlucht mit Gemeinschaftsprojekt Hängebrücke |
| **Story** | Kapitel 4–5 (Wölfe am Samstag, Über die Schlucht), NPC-Leitungsmission |
| **Freizeit** | Bogenschiessen, Schwimmen/Kanu, Fotomodus, Lagerfeuer-Musik, Volleyball |
| **Charakter** | Erweiterter Editor, 40+ Kleidungsstücke, Krawatte in Abteilungsfarben, Abzeichen am Hemd |
| **Qualität** | Performance-Runde auf Referenz-PC, Barrierefreiheits-Optionen, Absturzberichte (lokal) |
| **Geschlossener Alpha-Test** | 20–40 eingeladene Testpersonen, Feedback-Formular im Spiel |

## 10.6 Meilensteine und Prüfpunkte

| Meilenstein | Prüffrage |
|---|---|
| M1 – Konzept abgenommen | Sind alle offenen Entscheidungen getroffen? |
| M2 – Netzwerk-Spike | Funktioniert server-autoritatives Spiel mit 2+ Clients? |
| M3 – Prototyp | Macht die Kernschleife (Sammeln → Quest → Bauen) auch ohne schöne Grafik Spass? |
| M4 – Stil-Test | Läuft die Dorf-Zone im finalen Stil auf dem Referenz-PC mit 30 FPS? |
| M5 – Vertical Slice | Verstehen Testpersonen ohne Erklärung, was zu tun ist? Wollen sie weiterspielen? |
| M6 – Lasttest | Laufen 12 Spieler auf einem Server stabil? |
| M7 – Alpha | Spielen Tester freiwillig über mehrere Wochen? Gibt es Datenverlust? |

## 10.7 Arbeitsweise

- **Git:** Pro Funktion ein eigener Branch, kleine Commits mit klarer Nachricht, Zusammenführen erst nach Test.
  Am Ende jeder Phase ein Versions-Tag (`v0.1-prototyp`, `v0.2-slice`, `v0.3-alpha`).
- **Jede grössere Funktion:** Beschreiben → technischen Aufbau erklären → betroffene Dateien nennen →
  umsetzen → erklären, wie man sie bearbeitet → editierbare Werte nennen → testen → dokumentieren.
- **Übergabe nach jeder Phase:** Projektstand, Funktionen, geänderte Dateien, bekannte Fehler, Fehlendes,
  Startanleitung, nächste Schritte.
