# Entscheidungslog (Architecture Decision Records)

Hier werden wichtige technische Entscheidungen festgehalten: **was** entschieden wurde, **warum**, und
**welche Alternativen** es gab. So kann später jede Person nachvollziehen, weshalb das Projekt so aufgebaut ist.

Vorlage für neue Einträge:

```
## E-XXX: Titel
- Datum: JJJJ-MM-TT
- Status: vorgeschlagen | angenommen | ersetzt durch E-YYY
- Kontext: Welches Problem?
- Entscheidung: Was wird gemacht?
- Alternativen: Was wurde verworfen und warum?
- Folgen: Was bedeutet das für die Entwicklung?
```

---

## E-001: Godot 4.x mit GDScript als Engine
- Datum: 2026-12-19
- Status: angenommen (bestätigt in E-009; Hardware-Ziel geändert durch E-013, die Engine-Wahl bleibt gültig)
- Kontext: Kostenlos, offen, schwache PCs (überholt, siehe E-013), späteres Android, Multiplayer, manuell bearbeitbar.
- Entscheidung: Godot 4.x (Standard-Version), GDScript. Konkrete Version wird zu Beginn von Phase 2 festgelegt.
- Alternativen: Unity (Lizenzrisiko, Umsatzgrenzen), Unreal (zu schwer für schwache PCs, Binärformate).
- Folgen: Open-World-Streaming wird selbst gebaut (Zonen). Siehe [Technik-Kapitel](../konzept/08-technik.md).

## E-002: Solo-Spiel läuft über einen lokalen Server
- Datum: 2026-12-19
- Status: vorgeschlagen
- Kontext: Multiplayer nachträglich einzubauen führt oft zu kompletten Umbauten.
- Entscheidung: Alle wichtigen Spielaktionen sind Anfragen an einen Server; im Solo-Spiel läuft dieser im
  selben Programm.
- Alternativen: Getrennter Solo-Code (doppelte Wartung).
- Folgen: Etwas mehr Aufwand am Anfang, dafür keine zwei Code-Wege.

## E-003: Spielinhalte als Godot-Ressourcen (.tres), Spielstände als JSON
- Datum: 2026-12-19
- Status: vorgeschlagen
- Kontext: Werte sollen ohne Programmierkenntnisse änderbar sein, Spielstände robust und lesbar.
- Entscheidung: Gegenstände, Quests, Rezepte, Gebäude, NPCs, Balancing als `.tres` (Text, im Editor-Inspektor
  bearbeitbar). Übersetzungen als CSV. Spielstände als versionierte JSON-Dateien.
- Alternativen: Alles JSON (kein Editor-Komfort, keine Typprüfung), Datenbank (zu komplex für Phase 2).
- Folgen: `GameData`-Autoload lädt alle Ressourcen beim Start.

## E-004: Kein freier Chat in der Alpha
- Datum: 2026-12-19
- Status: **ersetzt durch E-005**
- Kontext: Mögliche junge Zielgruppe, kein Moderationsteam.
- Entscheidung: Schnellchat mit vorgefertigten Sätzen + Emotes.

## E-005: Freier Chat mit Schutzmassnahmen, Zielgruppe ab 12
- Datum: 2026-12-19
- Status: angenommen (Entscheid Projektinhaber)
- Kontext: Freie Kommunikation ist für Gemeinschaft und Abteilungsleben wichtig. Zielgruppe ab 12 Jahren.
- Entscheidung: Freier Chat ab dem Vertical Slice mit Kanälen (Umgebung, Gruppe, Abteilung/Kleingruppe,
  eingeschränkte Privatnachrichten), kein Welt-Chat. Alle Nachrichten laufen über den Server: Wortfilter,
  Filter für persönliche Daten und Links, Spam-Schutz, Protokoll 30 Tage. Schnellchat und Emotes bleiben.
  Altersgruppe (12–15 / 16+) statt Geburtsdatum bestimmt die Standard-Einstellungen.
- Alternativen: Nur Schnellchat (E-004) – sicherer, aber zu einschränkend für das Gemeinschaftsziel.
- Folgen: Moderationswerkzeuge und eine Person, die Meldungen liest, sind Pflicht. Datenschutzerklärung
  muss Chatprotokolle erwähnen. Vor öffentlichem Start: Einwilligung der Eltern rechtlich klären.

## E-006: Lagerplanung über einen Fork von eCamp v3
- Datum: 2026-12-19
- Status: angenommen (Entscheid Projektinhaber)
- Kontext: Lagerplanung ist ein Kernfeature; eCamp v3 ist Open Source (AGPL-3.0), ausgereift und
  vielen Pfadis bekannt. Kontakt zu den Entwicklern besteht.
- Entscheidung: Eigener Fork als Spiel-Instanz; nur der Godot-Spielserver spricht über die REST-API mit ihm.
  Planer-Oberfläche im Spiel + Option «im Browser öffnen». Budget im Spielserver. Offline: Lagervorlagen.
- Alternativen: Eigener vereinfachter Lagerplaner im Spiel (weniger Betrieb, aber viel eigene Entwicklung
  und kein Bezug zum echten Werkzeug).
- Folgen: Zusätzlicher Server-Stack (PHP, PostgreSQL, Docker), AGPL-Pflichten für den Fork,
  API-Vertragstests. Details: [eCamp-Integration](ecamp-integration.md).

## E-007: Stufen auf zwei Ebenen (Spielerstufen + NPC-Stufen)
- Datum: 2026-12-19
- Status: angenommen (Entscheid Projektinhaber)
- Entscheidung: Spieler wählen frei Pfadi-, Pio- oder Roverstufe. Biber, Wölfe und inklusive Gruppe sind
  NPC-Gruppen, die Spieler leiten. Siehe [Vereinssystem](../konzept/04-vereinssystem.md).

## E-008: Bedürfnis-System statt fester Energie-Logik
- Datum: 2026-12-19
- Status: angenommen
- Kontext: Zuerst nur Energie; später sollen Bedürfnisse wie in Lebenssimulationen dazukommen können.
- Entscheidung: Allgemeines Bedürfnis-System mit `NeedData`-Ressourcen in `data/needs/`. Start nur mit `energy`.
- Folgen: Neue Bedürfnisse ohne Umbau möglich. Feste Regeln: kein Tod, kein Verfall offline,
  «Entspannt»-Schalter.

## E-009: Godot bleibt trotz möglicher Unity-Nutzung
- Datum: 2026-12-19
- Status: angenommen (Entscheid Projektinhaber)
- Kontext: Unity-Lizenzkosten wären wegen geringem Umsatz kein Hindernis.
- Entscheidung: Weiterhin Godot, weil Szenen/Ressourcen als Text vorliegen (ideal für Vibe Coding und Git),
  Tests und Server ohne Editor laufen und das Projekt leicht bleibt. Begründung im
  [Technik-Kapitel](../konzept/08-technik.md).

## E-010: Entwicklungsreihenfolge A–E und neu berechneter Zeitplan
- Datum: 2026-12-19
- Status: angenommen (nach externem Review)
- Kontext: Das Review fand Widersprüche zwischen Phasendauern und Detailplänen.
- Entscheidung: Arbeitsblöcke A Spielspass → B Technik → C Pfadi-Identität → D Gemeinschaft →
  E eCamp-Lagerplanung. Zeitplan aus der Summe der Arbeitspakete: 55 Wochen ≈ 13 Monate bis zur Alpha.
  Spielspass-Tests nach A und D, Lager-Durchstich vor E.
- Folgen: Spiellogik schon in Block A nach dem Anfrage-Muster schreiben, damit Block B kein Umbau wird.

## E-011: Obergrenze für Sozialboni
- Datum: 2026-12-19
- Status: angenommen
- Entscheidung: Teamwork- und Mentoring-Bonus werden addiert und auf +25 % begrenzt; Mentoring +10 %
  statt +25 %. Entdeckerbonus gilt für alle gleich und zählt nicht dazu.

## E-012: Journal-basierte Persistenz
- Datum: 2026-12-19
- Status: vorgeschlagen
- Entscheidung: Wertvolle Änderungen sofort als Journal-Buchung mit Transaktions-ID, regelmässiges Speichern
  alle 60 s, Versionsnummern gegen Konflikte. Details: [persistenz.md](persistenz.md).

## E-013: Ziel-Hardware Mittelklasse-PC statt «schwache PCs zuerst»
- Datum: 2026-12-19
- Status: angenommen (Entscheid Projektinhaber)
- Kontext: Das Spiel soll optisch in Richtung Valheim / Breath of the Wild gehen (siehe E-014). Die bisherige
  Regel «schwache PCs zuerst» hätte Licht, Nebel, Vegetation und Texturen so stark begrenzt, dass dieser Look
  nicht erreichbar ist.
- Entscheidung: Ziel ist ein **Gaming-PC der Mittelklasse**. **Forward+ (Vulkan)** ist der einzige Renderer,
  der Compatibility-Renderer (OpenGL) entfällt. Die Grafikprofile Niedrig–Ultra skalieren innerhalb von
  Forward+. Effekte wie globale Beleuchtung (SDFGI) und volumetrischer Nebel dürfen zum Look gehören;
  «Niedrig» muss gut spielbar und stimmig sein, aber nicht gleich schön wie «Ultra».
- Alternativen: Weiterhin schwache PCs zuerst (Look stark begrenzt); zwei Renderer parallel pflegen
  (doppelter Aufwand bei Shadern und Tests).
- Folgen: Neue vorläufige Mindestanforderungen und Budgets im [Technik-Kapitel](../konzept/08-technik.md).
  Der Referenz-PC ist ein Mittelklasse-PC. Performance-Budgets gelten weiterhin von Anfang an.
  Ein Android-Port wird deutlich schwieriger und wäre nur als eigene, stark vereinfachte Fassung möglich;
  er bleibt in Phase 5+ und wird dann neu bewertet.

## E-014: Kunststil detailliert-stilisiert statt Low-Poly mit Farbpalette
- Datum: 2026-12-19
- Status: angenommen (Entscheid Projektinhaber)
- Kontext: Gewünscht ist ein Look in Richtung Valheim / Breath of the Wild, auch wenn das Spiel deutlich weniger
  Details hat. Ein realistischer Look (GTA, Cyberpunk) ist für ein kleines Team nicht erreichbar.
- Entscheidung: Stilisierte Formen mit echten, gemalt wirkenden Texturen; Figuren mit Skelett und
  Animationen (AnimationTree). Die Wirkung entsteht vor allem durch Licht, Atmosphäre (Nebel, Himmel,
  Tageszeit), Vegetation im Wind und Farbkorrektur, nicht durch Detailmenge. Statt einer Farbpaletten-Textur
  gibt es pro Bausatz einen gemeinsamen Texturatlas. Bevor die Welt gebaut wird, zeigt ein kleiner
  Ausschnitt in Zielqualität (Stil-Test M4), ob der Look stimmt.
- Alternativen: Low-Poly mit Farbpalette (schneller herzustellen, erreicht das Zielbild nicht);
  realistischer Look (zu viel Inhaltsaufwand).
- Folgen: Inhalte werden aufwendiger (Risiko 2 steigt). [Produktionsstandards](produktionsstandards.md)
  Abschnitte 4–5 angepasst. Bausatz-Teile behalten Namen und Pivot, damit Platzhalter jederzeit durch
  bessere Modelle ersetzt werden können. Die Dauer der Inhaltspakete wird nach dem Stil-Test neu geschätzt.
