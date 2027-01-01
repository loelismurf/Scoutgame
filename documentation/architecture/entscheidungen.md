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
- Status: angenommen (bestätigt in E-009; Hardware-Ziel geändert durch E-033, die Engine-Wahl bleibt gültig)
- Kontext: Kostenlos, offen, schwache PCs (überholt, siehe E-033), späteres Android, Multiplayer, manuell bearbeitbar.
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
- Status: angenommen (umgesetzt, siehe E-017)
- Entscheidung: Wertvolle Änderungen sofort als Journal-Buchung mit Transaktions-ID, regelmässiges Speichern
  alle 60 s, Versionsnummern gegen Konflikte. Details: [persistenz.md](persistenz.md).

## E-013: Godot 4.8, Renderer Forward+, Physik-Interpolation
- Datum: 2026-12-19
- Status: angenommen
- Kontext: E-001 verlangt, die Godot-Version zu Beginn von Phase 2 festzulegen.
- Entscheidung: Godot **4.8 stable** (Standard-Version). Renderer **Forward+** als Projektstandard; das
  Grafikprofil «Sehr niedrig/Niedrig» mit Compatibility-Renderer folgt mit den Grafikoptionen.
  **Physik-Interpolation** ist eingeschaltet, damit die Kamera auch bei hohen Bildraten nicht ruckelt.
- Alternativen: Compatibility als Standard (sicherer für alte PCs, aber schlechtere Optik beim Entwickeln);
  ohne Interpolation (einfacher, aber sichtbares Ruckeln auf 144-Hz-Bildschirmen).
- Folgen: Spielfiguren in `_physics_process` bewegen; wer etwas sofort versetzt (Teleport), ruft
  `reset_physics_interpolation()` auf. Test auf dem Referenz-PC entscheidet über den Standard-Renderer.

## E-014: Spielwerte als Ressourcen mit neutralen Standardwerten
- Datum: 2026-12-19
- Status: angenommen
- Kontext: Godot speichert in `.tres`-Dateien nur Werte, die vom Skript-Standardwert abweichen. Stünden die
  echten Werte als Standard im Skript, wären die `.tres`-Dateien fast leer und die Werte doch «im Code».
- Entscheidung: Konfigurationsklassen (`PlayerConfig`, `CameraConfig` in `scripts/data_types/`) haben
  neutrale Standardwerte (0). Alle echten Werte stehen in `data/balancing/*.tres`.
- Folgen: Ein vergessener Eintrag fällt sofort auf (Figur bewegt sich nicht) statt still einen alten Wert
  zu benutzen. Skripte prüfen mit `assert`, ob eine Konfiguration zugewiesen ist.

## E-015: Blockout mit CSG, Rauchtest und GUT
- Datum: 2026-12-19
- Status: angenommen (GUT 9.7.1 nach Rückfrage eingebunden)
- Kontext: Block A braucht schnell ein begehbares Gelände und einen automatischen Test.
- Entscheidung: Testgelände aus **CSG-Formen** (eingebaut, automatische Kollision), keine Modelle.
  Automatischer **Rauchtest** als normale Godot-Szene (`tests/smoke_test.tscn`), die die echte Hauptszene lädt
  und Tastendrücke simuliert. GUT (siehe Technik-Kapitel 9.9) wird ergänzt, sobald es Spiellogik-Klassen
  gibt (Inventar, Woche 2) – nach Rückfrage, weil es ein externes Addon ist.
- Alternativen: Gelände in Blender (langsamer für Blockout); sofort GUT (für reine Bewegungstests unnötig).
- Folgen: CSG ist nur für Platzhalter gedacht; im Vertical Slice werden Zonen aus Modellen gebaut.

## E-016: `Server`-Autoload als Anfrage-Schicht schon im Solo-Prototyp
- Datum: 2026-12-19
- Status: angenommen
- Kontext: Das Spiel soll server-autoritativ werden (E-002), das Netzwerk kommt aber erst in Block B.
  Würden Sammelpunkte, Werkbank usw. jetzt direkt den Rucksack ändern, müsste in Woche 7 alles umgebaut werden.
- Entscheidung: Ein Autoload `Server` (`scripts/multiplayer/server.gd`) hält pro Spieler-ID den Zustand
  (`PlayerState`: Rucksack, Quest-Tagebuch). Welt-Objekte und Fenster ändern den Spielstand nur über
  `Server.request_*()`-Funktionen; diese prüfen alles (Abstand, Material, Platz) und geben ein
  `RequestResult` zurück. Bauregeln liegen in `BuildRules`, damit Vorschau und Server dasselbe prüfen.
  Quest-Ziele sind zustandslose Ressourcen; der Fortschritt steht im `QuestLog` des Spielers.
- Alternativen: Direkte Änderungen und späterer Umbau (doppelte Arbeit); sofort Netzwerk (zu früh für Block A).
- Folgen: In Block B werden die `request_*`-Funktionen zu RPCs; die Prüfungen bleiben. Die Spieler-ID 1 steht
  im Solo-Spiel für den lokalen Spieler. Gebäude bekommen schon jetzt eine UUID (Persistenz, E-012).

## E-017: Speichern vor dem Spielspass-Test; Journal speichert ganze Spielerzustände
- Datum: 2026-12-19
- Status: angenommen
- Kontext: Block B soll erst nach bestandenem Spielspass-Test beginnen. Speichern/Laden (Woche 8) hängt aber
  kaum davon ab, wie sich Sammeln oder Bauen nach dem Test verändern, und wird in jedem Fall gebraucht.
- Entscheidung: Speichern/Laden wird vorgezogen (Entscheid des Entwicklers). Eine Journal-Buchung enthält
  nicht einzelne Rechenschritte («+2 Holz»), sondern den **ganzen neuen Zustand** der betroffenen Spieler
  (Rucksack + Quests, wenige hundert Bytes) und neu gebaute Gebäude. Mehrere Änderungen im selben Bild
  ergeben eine Buchung. Beim Laden gilt pro Spieler die letzte Buchung nach dem gespeicherten Stand;
  Gebäude werden über ihre Objekt-ID ohne Doppelte ergänzt.
- Alternativen: Buchungen als Einzelschritte (kleiner, aber beim erneuten Anwenden fehleranfällig –
  jeder Schritt bräuchte eigene Wiederhol-Logik); Speichern erst nach dem Test.
- Folgen: Das erneute Anwenden ist automatisch «genau einmal» (ein Zustand doppelt angewendet bleibt derselbe).
  Ein Tausch zwischen zwei Spielern steht in EINER Buchung mit beiden Zuständen (E-166). Bauprojekte mit
  Beiträgen (Block D) brauchen zusätzlich Beitrags-Buchungen, damit sich Projekte neu berechnen lassen
  (Persistenzmodell 5).

## E-018: Netzwerk vor dem Spielspass-Test; eigene RPCs statt MultiplayerSpawner/-Synchronizer
- Datum: 2026-12-19
- Status: angenommen
- Kontext: Der Entwickler will das Netzwerk schon vor dem Spielspass-Test beginnen. Technik 9.6 nennt
  `MultiplayerSpawner`/`MultiplayerSynchronizer` für Spielerpositionen; gleichzeitig soll der Server jede
  Position prüfen (Woche 7) und die eigene Figur in `main.tscn` (samt Tests, HUD, Speichern) unverändert bleiben.
- Entscheidung: Ein `PlayerSync`-Node tauscht Kommen/Gehen und Positionen mit wenigen, gut lesbaren RPCs aus.
  Jedes Programm behält seine eigene Figur (`Player`); andere Spieler sind einfache `RemotePlayer`-Figuren.
  Der Client meldet seine Position dem Server, der Server prüft sie (`MovementCheck`) und verteilt sie.
  Ein Startmenü wird zur ersten Szene; die Verbindung startet dort. Ein Client hat keinen eigenen Spielstand.
- Alternativen: `MultiplayerSpawner` + `MultiplayerSynchronizer` mit Client-Autorität (weniger eigener Code,
  aber der Server sieht Positionen erst nachträglich, und die Spielerfigur müsste dynamisch gespawnt werden –
  grosser Umbau von HUD, Tests und Speichern).
- Folgen: Interest Management (nur Spieler in der Nähe) ist eine Filterzeile in `_broadcast_transforms`.
  Bis Woche 7 spielt ein Client Sammeln/Quests/Bauen in einer lokalen Probewelt.

## E-019: eCamp-Adapter spricht per Bearer-Token; lokale Instanz aus dem Quellcode
- Datum: 2026-12-19
- Status: angenommen
- Kontext: Erkundung der eCamp-API (Block B, Woche 9). eCamp liefert das JWT in zwei Cookies; die
  Docker-Hub-Images sind veraltet; der volle Stack (Frontend, Druck, Mail, Proxy) ist für den Spielserver unnötig.
- Entscheidung: Der Spielserver setzt die zwei Cookie-Hälften zu einem Token zusammen und sendet es als
  `Authorization: Bearer`. Für Entwicklung und API-Vertragstests läuft eine minimale lokale Instanz (Datenbank,
  API, Varnish) aus dem geklonten Quellcode, mit eigenen Container-Namen
  (`tests/ecamp/docker-compose.scoutgame.yml`).
- Alternativen: Cookies in Godot verwalten (mehr Code, kein Vorteil); vollen eCamp-Stack starten (mehr Speicher,
  Portkonflikte mit anderen lokalen Diensten); Docker-Hub-Images (Stand 2023/2025, passen nicht zum Quellcode).
- Folgen: Kein eCamp-Code im Spiel; die Compose-Datei ist eigene Konfiguration. Details:
  [eCamp-Integration, Abschnitt 10](ecamp-integration.md#10-erkundung-der-api-dezember-2026).

## E-020: Palette über einen Shader mit Feldnummer; Bausatz-Teile vorerst als Godot-Szenen
- Datum: 2026-12-19
- Status: angenommen
- Kontext: Block C verlangt Farbpalette, Bausätze und Polygon-Budgets (Produktionsstandards 3–5). Auf dem
  Entwicklungs-PC ist kein Blender installiert; die Standards verlangen ein gemeinsames Material und
  Farben aus einer Palettentextur.
- Entscheidung: Die Palette ist Datei `data/art/palette.tres`; daraus entsteht das Palettenbild. Ein Shader
  (`palette.gdshader`) liest die Farbe entweder aus der Feldnummer des Objekts (`instance uniform`, gesetzt von
  `PaletteMesh`) oder aus den UVs eines Blender-Modells. Bausatz-Teile sind vorerst Godot-Szenen aus einfachen
  Formen; Blender-Modelle ersetzen sie später unter gleichem Namen und Pivot. Budgets stehen in
  `data/art/polygon_budgets.tres`, ein GUT-Test prüft sie.
- Alternativen: Ein `StandardMaterial3D` pro Farbe (einfacher, aber viele Materialien statt einem);
  Palettentextur mit UVs auch für Godot-Formen (Godot-Grundformen haben feste UVs über die ganze Textur);
  auf Blender warten (blockiert Welt und Stil-Test).
- Folgen: Alle bisherigen Objekte (Gebäude, Bäume, Sammelstellen, Figuren) sind umgestellt; 12 Blockout-
  Materialien sind entfernt. Feldnamen dürfen nicht verschoben werden (nur anhängen). Funktioniert in
  Forward+ und im Compatibility-Renderer (geprüft).

## E-021: Gute Grafik ist Hauptziel, schwache PCs sind Zweitziel; Grafik bleibt austauschbar
- Datum: 2026-12-19
- Status: angenommen (ersetzt den Grundsatz «Schwache PCs zuerst» aus README und Technik 9.5)
- Kontext: Nach dem ersten eigenen Test gefällt dem Entwickler die Platzhalter-Grafik nicht. Er wünscht sich
  eine Grafik in Richtung aktueller Open-World-Spiele und bessere Animationen («geil aussehen primär, schwache
  PCs sekundär»). Bessere Grafik darf auch erst am Schluss eingebaut werden, muss aber einbaubar bleiben.
- Entscheidung: Das Standard-Grafikprofil nutzt Forward+ mit vollen Effekten; «Niedrig»/«Sehr niedrig»
  (Compatibility) bleiben als spielbare, schlichtere Rückfallebene. Alles Sichtbare wird austauschbar gebaut:
  Bausatz-Teile (gleicher Name und Pivot), Streu-Objekte der Welt (beliebige Szene oder Modell),
  Bodenmaterial (WorldData.terrain_material), Paletten-Shader (nimmt UVs echter Modelle). Später nötig:
  detaillierte Modelle (Blender oder Asset-Pakete), texturierte Materialien, Figuren mit Skelett und
  Animationen (AnimationTree), stärkere Beleuchtung.
- Alternativen: weiterhin «schwache PCs zuerst» (hält die Grafik bewusst einfach); sofort auf detaillierte
  Grafik umstellen (blockiert Spielsysteme, Modelle fehlen noch).
- Folgen: Performance-Budgets gelten pro Profil; das Ultra-Profil darf teure Effekte nutzen. Externe
  Asset-Pakete oder Dienste (z. B. Mixamo) brauchen weiterhin eine Rückfrage und einen Lizenzeintrag.

## E-022: Welt aus Daten mit Zonen-Streaming; Spielobjekte immer geladen
- Datum: 2026-12-19
- Status: angenommen
- Kontext: Block C verlangt eine Welt von ca. 1 × 1 km (Lindwil, Fuchsenwald, Pfadiheim, Lagerwiese) mit
  Zonen-Streaming (Technik 9.4). Es gibt noch keine Blender-Modelle; die Welt soll trotzdem gross, dicht und
  später grafisch aufwertbar sein (E-021). Netzwerk, Speichern und Quests verlassen sich auf feste Node-Pfade.
- Entscheidung: Gelände, Wege, Bäche, Seen und Bewuchs werden aus `data/world/tannental.tres` berechnet
  (Höhenfunktion aus Anstiegen, Hügeln, Rauschen und ebenen Flächen; Streu-Schichten als MultiMesh). Zonen à
  256 m lädt ein WorldStreamer um alle Spieler herum, Nachbarzonen in Hintergrund-Threads; eine grobe
  Fernlandschaft ist immer da. Gebäude liegen als Szenen je Zone. Spielobjekte bleiben immer geladen und
  werden beim Start auf den Boden gesetzt. Hauptknoten heisst jetzt `World` (statt `TestArea`).
- Alternativen: Heightmap-Plugin (Terrain3D – externe Abhängigkeit, Rückfrage nötig); von Hand modelliertes
  Gelände in Blender (kein Modellierer im Team, schwer änderbar); alles immer geladen (zu viele Objekte).
- Folgen: Gleiche Daten ergeben auf Server und Client exakt dieselbe Welt, ohne Übertragung. Werte sind im
  Inspector änderbar. Kein Überhang-Gelände. Alte Spielstände verlieren nur die Wartezeiten der Sammelstellen.

## E-023: Grafikprofile als Daten; Renderer-Wechsel über eine Override-Datei; Standard «Hoch»
- Datum: 2026-12-19
- Status: angenommen
- Kontext: Technik 9.5 sieht fünf Profile von «Sehr niedrig» bis «Ultra» vor. Nach E-021 soll das Spiel
  standardmässig gut aussehen. Godot wählt den Renderer nur beim Programmstart.
- Entscheidung: Profile sind Ressourcen in `data/graphics/`; der Autoload `Graphics` speichert die Wahl in
  `user://settings.cfg` und wendet sie auf Bild und Welt an. Braucht ein Profil einen anderen Renderer als
  `project.godot` (Forward+), schreibt er `user://graphics_override.cfg`, die Godot beim nächsten Start liest
  (`application/config/project_settings_override`). Erster Start: «Hoch», auf dem Compatibility-Renderer
  «Niedrig».
- Alternativen: Renderer nur über die Kommandozeile (für Spieler unpraktisch); zwei Exporte (doppelter
  Aufwand); Standard «Mittel» (widerspricht E-021).
- Folgen: Ein Renderer-Wechsel braucht einen Neustart (wird angezeigt). Startet ein alter PC Forward+ nicht,
  fällt Godot selbst auf Compatibility zurück, oder man startet mit `--rendering-method gl_compatibility`.

## E-024: Jobs und gute Taten als wiederholbare Quests
- Datum: 2026-12-20
- Status: angenommen (vorläufig für den Vertical Slice)
- Kontext: Konzept 4 sieht Jobs mit eigenem Minispiel und ein Gute-Tat-Brett mit täglich neuen Aufgaben vor.
  Ein eigenes Minispiel pro Job ist für den Slice zu viel; das Quest-System kann Abläufe, Markierungen und
  Tagebuch schon.
- Entscheidung: Eine Job-Schicht ist eine Quest der Kategorie `job` mit `repeatable = true` und
  Arbeitsschritten an Arbeitsstellen (`TaskSpot`, Ziel «interact»). Den Lohn bestimmt `JobData` nach Job-Stufe,
  die Öffnungszeiten die Spieluhr. Gute Taten sind Quests der Kategorie `daily`; jeder Spieler hat sein eigenes
  Brett (`GoodDeedBoard` im Spielerzustand), das sich pro Echttag (04:00) auffüllt, höchstens 6 Zettel, nichts
  verfällt. Wiederholungen bringen nach Konzept 7.2 weniger XP in derselben Woche, Batzen bleiben gleich.
- Alternativen: Minispiel pro Job sofort (zu teuer für den Slice); gemeinsames Brett für alle (Konflikte,
  wer welchen Zettel nimmt).
- Folgen: Neue Jobs und gute Taten brauchen nur Datendateien und Arbeitsstellen in der Welt. Echte
  Job-Minispiele können später ein Ziel «minigame» ergänzen, ohne das Lohn- und Stufensystem zu ändern.

## E-025: Story-Instanzen über der Welt, Hauptaufgaben starten von selbst
- Datum: 2026-12-20
- Status: angenommen
- Kontext: Konzept 3.4 verlangt, dass Story-Momente, die einen Ort stark verändern (verwildertes Heim),
  die öffentliche Welt nicht verändern. Im Mehrspielerbetrieb sind alle in derselben Szene.
- Entscheidung: Eine Story-Instanz ist eine eigene kleine Szene, die der Server 600 m über dem Tal
  aufbaut (ein Platz pro Spieler) und beim betroffenen Mitspieler unter gleichem Knotennamen ebenfalls.
  Der Server versetzt die Figur hinein und hinaus; gespeichert wird der Platz vor der Tür.
  Hauptaufgaben (`auto_start`) beginnen ohne Auftraggeberin, sobald die vorige erledigt ist.
- Alternativen: eigene Szene pro Instanz mit Szenenwechsel (bricht Netzwerk und Streaming);
  Welt pro Spieler umbauen (alle anderen sähen das verwilderte Heim).
- Folgen: Instanzen nutzen dieselbe Anfrage-Technik wie die Welt (Knotenpfade). Andere Spieler sind in
  der Instanz unsichtbar weit weg. Für Spielgruppen (Block D) kann ein Platz von mehreren geteilt werden.

## E-026: Lager-Durchstich mit eCamp-JSON, Programmblöcke als Missionen
- Datum: 2026-12-20
- Status: angenommen
- Kontext: Konzept 10.8 verlangt ein vollständiges Lager vor der eCamp-Anbindung; das Datenformat soll schon
  der späteren eCamp-Zuordnung entsprechen.
- Entscheidung: Lagervorlagen sind JSON-Dateien mit den Feldern eines eCamp-Exports
  (`periods`, `categories`, `activities`, `scheduleEntries`, `materialItems.gameItemId`). Beim Laden wird
  jede Aktivität über ihren Aktivitätstyp zu einer Quest der Kategorie «camp». Der Lagerzustand (Planung,
  laufender Block, Chronik) gehört zum Spielerzustand und ist server-autoritativ. Das Lager zählt in
  Blöcken, nicht in Echtzeit. Der Lagerplatz ist pro Spieler sichtbar (wie die Story-Instanz).
- Alternativen: eigenes Missionssystem neben den Quests (doppelte Logik für Tagebuch, Ziele, Markierungen);
  Lager in Echtzeit (bestraft Abwesenheit, widerspricht den Designregeln).
- Folgen: In Block E liefert der eCamp-Adapter dieselbe Struktur. Lager von Spielerabteilungen (Block D)
  brauchen einen gemeinsamen Lagerzustand pro Abteilung statt pro Spieler.

## E-027: Übersetzungen mit deutschem Text als Schlüssel (CSV)
- Datum: 2026-12-20
- Status: angenommen
- Kontext: Texte sollen in Übersetzungsdateien ausgelagert werden; der Entwickler will den Code lesen
  und selbst weiterschreiben können.
- Entscheidung: Godot-CSV-Übersetzung `localization/texte.csv`, Schlüssel = deutscher Text. Labels und
  Knöpfe übersetzen sich automatisch, zusammengesetzte Texte über `tr("Muster %s") % wert`. Ein
  Python-Werkzeug sammelt die Texte aus Code, Szenen, Daten und Lagervorlagen; ein Test prüft die
  Vollständigkeit.
- Alternativen: Schlüssel wie `UI_CLOSE` (Code schwerer lesbar, jede Textänderung an zwei Orten);
  gettext-PO-Dateien (mächtiger, aber zusätzliche Werkzeuge für Übersetzende).
- Folgen: Ändert sich ein deutscher Text, ist die alte Übersetzung weg (neuer Schlüssel) – das Werkzeug
  zeigt neue und entfernte Texte an. Servermeldungen sind vorerst in der Sprache des Servers.

## E-028: Spielerabteilungen – feste Plätze, Wahl statt Vergabe, Text-/Datenfilter auf dem Server
- Datum: 2026-12-20
- Status: angenommen
- Kontext: Block D braucht Abteilungen mit Rollen, Materiallager, Lagerplatz und Regeln für Inaktivität
  (Konzept 5.2–5.5), ohne Machtmissbrauch und ohne dass etwas verloren geht.
- Entscheidung:
  - Eine Abteilung ist ein Server-Objekt (`DepartmentRegistry`), gespeichert als eigene Datei mit Journal.
  - Die Abteilungsleitung wird nie vergeben, nur gewählt (oder automatisch, wenn nur noch eine Person aktiv
    ist). Die Gründung gibt keine Sonderrechte.
  - Inaktivität löscht nichts: Eine Abteilung ruht nur und wacht beim nächsten Login auf. (Ohne ein einziges Mitglied: E-172.)
  - Lagerplätze sind vorerst vier feste Plätze auf der Abteilungswiese (je einer Abteilung). Eine eigene
    Abteilungs-Instanz mit vielen Plätzen folgt, wenn mehr Abteilungen auf einem Server sind.
  - Logo nur aus Bausteinen; Farben sind Feldnamen der Palette, damit Wimpel und Krawatten zum Grafikstil
    passen.
  - Ein gemeinsamer `TextFilter` (Wortliste mit Ausnahmen + Muster für E-Mail, Telefon, Links, Dienste)
    prüft Namen und Texte auf dem Server; der Chat nutzt ihn ebenfalls.
- Alternativen: frei platzierbare Grundstücke in der offenen Welt (Streit um Plätze, schwer zu moderieren);
  Leitung durch Gründer auf Lebenszeit (blockiert Abteilungen, wenn jemand aufhört).
- Folgen: Bei mehr als vier Abteilungen braucht es die Instanz (neu: Vereinsheime in Dörfern, E-046). Der Wortfilter ist eine einfache Liste und
  muss gepflegt werden (`data/moderation/blocked_words.tres`).

## E-029: Bauprojekte als Gebäude mit Etappen-Stand; Belohnung nach Beitrag, auch für Abwesende
- Datum: 2026-12-20
- Status: angenommen
- Kontext: Gemeinsames Bauen (Waldhütte) braucht Etappen, Mithelfen mit Freigabe und eine Beitragsliste –
  ohne ein zweites Speichersystem neben den Gebäuden.
- Entscheidung:
  - Ein Bauprojekt ist ein normales Gebäude, dessen Bauplan `stages` hat. Der Stand hängt als Meta
    `project` am Gebäude und wird mit ihm gespeichert, ins Journal geschrieben und synchronisiert.
  - Pro Etappe zuerst Material, dann Arbeitsschritte. Punkte für beides; XP nach eigenem Beitrag plus
    gleicher Bonus ab 5 % Anteil (Balancing 6). Offene Belohnungen warten bis zum nächsten Login.
  - Mithelfen nach Freigabe (nur ich / Abteilung / alle); auf einem Abteilungsplatz gehört der Bau der
    Abteilung. Abreissen nur, wenn niemand sonst mitgebaut hat.
  - Die Waldhütte verlangt Baukunst Stufe 4 (wie im Konzept und in der Freischaltung der Fähigkeit);
    Helfende brauchen keine Stufe.
- Alternativen: Projekt als eigene Datei je Baustelle (doppelte Wege beim Laden); Belohnung nur für die
  Anwesenden beim Fertigstellen (bestraft Abwesenheit, widerspricht den Designregeln).
- Folgen: Für den Spielspass-Test kann die Stufe in `data/buildings/waldhuette.tres` gesenkt werden.

## E-030: Spielgruppen nur für die Sitzung; Gruppenquests per Feld group_mode; Begleiter ohne Wegfinden
- Datum: 2026-12-20
- Status: angenommen
- Kontext: Gruppenquests, eine Koop-Mission und NPC-Begleiter für Solo-Spielende (Balancing 6), ohne
  dass Gruppen doppelt profitieren oder Solo-Spielende etwas verpassen.
- Entscheidung:
  - Eine Spielgruppe lebt nur auf dem Server und nur für die Sitzung (nicht gespeichert, max. 6). Dauerhaftes
    Zusammenspielen ist Sache der Abteilungen.
  - Quests bekommen `group_mode` (solo / group_optional / group_needed). Nur bei Gruppenquests zählen
    Einzelaktionen für nahe Gruppenmitglieder (`QuestEvent.group_only`), und nur dort gibt es den
    Teamwork-Bonus (10/15/20 % nach Anwesenden). Sammelmengen bleiben pro Kopf gleich.
  - Koop-Missionen haben immer eine Solo-Variante mit Luca oder Ayla; die Begleiter sind langsamer
    (Gehzeit) und geben keinen Teamwork-Bonus.
  - Begleiter gehen gerade auf ihr Ziel zu und holen bei grossem Abstand auf (Erscheinen hinter der
    Spielfigur) – kein Navigationsnetz im Vertical Slice.
  - Die Übungs-Seilbrücke wird nach einer Standzeit wieder abgebaut («Leave no trace») und nicht gespeichert.
- Alternativen: Gespeicherte Gruppen (Doppelung zu Abteilungen); Teamwork-Bonus für alle Quests
  (Gruppen profitieren doppelt); NavMesh für Begleiter (Aufwand, später möglich).
- Folgen: Neue Koop-Missionen brauchen eine Solo-Variante; Begleiter-Wegfinden ist ein späterer Schritt.

## E-031: Chat nur über ChatService; Wörter ausblenden, persönliche Daten blockieren; Melden mit Zusammenhang
- Datum: 2026-12-20
- Status: angenommen
- Kontext: Freier Chat für eine Zielgruppe ab 12 Jahren, ohne Welt-Chat, mit Filter, Spam-Schutz,
  Melden und Blockieren (Konzept 3).
- Entscheidung:
  - Jede Nachricht geht als Anfrage an den Server (`ChatService`); Clients filtern nichts selbst.
  - Gesperrte Wörter werden durch Sternchen ersetzt (die Nachricht kommt an); persönliche Daten
    blockieren die ganze Nachricht mit Hinweis an den Absender.
  - Kanäle: Umgebung, Gruppe, Abteilung. Privatnachrichten erst mit Freundesliste und Altersgruppe.
  - Freier Chat erst nach der Einstiegs-Quest (`free_chat_after_quest`); Schnellchat und Emotes gehen
    immer, auch bei einer Chatsperre.
  - Stummschalten und Blockieren stehen im Spielerstand (Konto-IDs), Blockieren wirkt in beide Richtungen
    und verhindert Einladungen. Meldungen enthalten die letzten 50 Nachrichten, die der Meldende gesehen hat.
  - Chatprotokoll pro Tag (`chat/*.jsonl`), nach `log_days` gelöscht; Meldungen und Sperren als eigene
    Dateien – nicht im Journal (keine Spielstands-Buchungen).
- Alternativen: Ganze Nachricht bei Schimpfwort blockieren (frustriert bei Fehltreffern); Filter im Client
  (umgehbar); Welt-Chat (Konzept: schwer zu moderieren).
- Folgen: Vor einem öffentlichen Start: Altersgruppe, Datenschutzerklärung (Protokoll 30 Tage),
  Moderationsfenster.

## E-032: Lasttest mit Bots auf einem Rechner; reiner Server mit einem Platz mehr
- Datum: 2026-12-20
- Status: angenommen
- Kontext: Meilenstein M6 verlangt einen stabilen Lasttest mit 12 Spielern, bevor echte Personen testen.
- Entscheidung:
  - Lasttest automatisch: ein reiner Server ohne Fenster mit `--stats` und 8–12 Bots (headless Clients, die
    laufen, sammeln, chatten und Gruppen bilden), gesteuert von `tests/network/load_test.ps1`.
  - Bewertet wird die durchschnittliche Rechenzeit pro Bild, sobald alle da sind (Grenze 16 ms = 60 Bilder/s);
    das Beitreten wird getrennt ausgewiesen.
  - Ein reiner Server nimmt `max_clients + 1` Verbindungen an – so hat eine Instanz mit oder ohne Host-Figur
    gleich viele Spieler (12).
- Alternativen: Lasttest nur mit echten Personen (aufwendig, nicht wiederholbar); Bots im Serverprogramm
  simulieren (prüft das Netzwerk nicht).
- Folgen: Der Test lässt sich vor jedem Spieltest wiederholen. Netzwerk-Verzögerung wird nicht nachgestellt.

## E-033: Ziel-Hardware Mittelklasse-PC statt «schwache PCs zuerst»
- Datum: 2026-12-19 (auf main als E-013/E-014 eingetragen, beim Zusammenführen am 2026-12-20 neu nummeriert)
- Status: angenommen (Entscheid Projektinhaber)
- Kontext: Das Spiel soll optisch in Richtung Valheim / Breath of the Wild gehen (siehe E-034). Die bisherige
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

## E-034: Kunststil detailliert-stilisiert statt Low-Poly mit Farbpalette

> **Ersetzt durch E-117** (Ziel ist überall realistisch). Vorher schon geändert durch E-100 (Natur in Ultra) und E-115 (Menschen, Oberflächen der Häuser).
- Datum: 2026-12-19 (auf main als E-013/E-014 eingetragen, beim Zusammenführen am 2026-12-20 neu nummeriert)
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
- Zusammenführung (2026-12-20): E-033 deckt sich mit E-021 (Aussehen zuerst). Widerspruch: E-033 streicht den
  Compatibility-Renderer, E-021 und der Code behalten ihn als Rückfall für «Sehr niedrig»/«Niedrig» –
  entschieden in E-035 (Rückfall bleibt).
  E-034 ist das Zielbild; umgesetzt sind heute Platzhalter mit Farbpalette (E-020), austauschbar nach E-021.

## E-035: Compatibility-Renderer bleibt als Rückfall für schwache PCs
- Datum: 2026-12-20
- Status: angenommen (Entscheid Projektinhaber) – ändert E-033 in diesem Punkt
- Kontext: E-033 wollte nur noch Forward+ verwenden; E-021 und der Code haben den Compatibility-Renderer
  als Rückfall für schwache PCs. Beim Zusammenführen von main war das offen.
- Entscheidung: Forward+ bleibt Hauptrenderer und Ziel für den Look (Mittelklasse-PC, E-033). Die Profile
  «Sehr niedrig» und «Niedrig» laufen weiterhin mit dem Compatibility-Renderer, damit das Spiel auf schwachen
  PCs spielbar bleibt – schlichter, aber vollständig.
- Alternativen: Nur Forward+ (ein Renderer weniger zu pflegen, schwache PCs fallen weg).
- Folgen: Neue Shader und Effekte brauchen einen einfachen Weg im Compatibility-Renderer (oder werden dort
  abgeschaltet); der Rauchtest und der Test auf schwachem PC prüfen beide Renderer.


## E-036: Lagerplaner spielerisch; Spielserver startet eCamp selbst; Zugang nur über eine Spiel-Brücke
- Datum: 2026-12-20
- Status: angenommen (Vorgabe Projektinhaber zu Block E)
- Kontext: Block E sollte ursprünglich einen eCamp-Fork mit möglichst allen Funktionen anbinden (Planung im
  Browser, Einmal-Anmeldelink, Fork-Erweiterungen). Vorgabe: eCamp muss nur **spielerisch** im Spiel umgesetzt
  sein, nicht jede Funktion und Schnittstelle. Der Spielserver soll alle nötigen Docker-Dienste selbst starten,
  und eCamp darf nur über den Spielserver erreichbar sein – nie direkt vom Spiel (Client).
- Entscheidung:
  - **Docker-Stack** `server/docker-compose.yml` (Projekt `scoutgame`): eCamp-Datenbank, Einrichtungsschritt
    (Migrationen, Anmelde-Schlüssel), eCamp-API und die **Spiel-Brücke** `camp-bridge`. eCamp hat keinen Port
    nach aussen; nur die Brücke ist offen, und zwar nur auf `127.0.0.1` und nur mit Schlüssel (`server/.env`).
  - Der **Spielserver startet den Stack** beim Start (`EcampLink.autostart`, `data/balancing/ecamp.tres`):
    Host und reiner Server ja, Solo nein (Spieler-PCs haben meist kein Docker), Kommandozeile `--ecamp` /
    `--no-ecamp`. Fehlt `server/.env`, legt er sie mit Zufallsschlüsseln an.
  - **Schneller Zugang:** Die Brücke (eigener PHP-Code, läuft im eCamp-Image, kein eCamp-Code) liest ein
    ganzes Lager in einem Aufruf direkt aus der Datenbank (`/camps/<id>/snapshot`) und legt **pseudonyme,
    sofort aktive Konten** an (`spieler-…@scoutgame.invalid`) – ohne E-Mail, reCAPTCHA oder Fork-Änderung.
    Geschrieben wird über die eCamp-API (durchgereicht), damit eCamp Regeln und Rechte selbst prüft.
  - **eCamp bleibt unverändert** (Upstream-Stand aus dem Klon): Was sonst im Fork nötig gewesen wäre
    (Konten, schnelles Lesen), macht die Brücke. Kein Varnish nötig (`API_CACHE_ENABLED=false`).
  - **«In eCamp öffnen»** im Browser entfällt; stattdessen zeigt das Spiel die Planung im Lagerkalender
    im eCamp-Stil. Budget und Ämtli bleiben im Spielserver (eCamp hat kein Finanzmodul).
  - Ohne eCamp (Solo, kein Docker, Ausfall) läuft alles mit den Lagervorlagen weiter. Ein Lager aus eCamp
    wird als Kopie im Spielstand mitgespeichert und läuft auch ohne eCamp zu Ende.
- Alternativen: eCamp-Fork mit eigenen Endpunkten (mehr Merge-Aufwand bei Upstream-Updates, PHP/Symfony-Wissen
  nötig); Spielserver direkt an PostgreSQL (Godot hat keinen PostgreSQL-Treiber); eCamp-Frontend über einen
  Proxy freigeben (widerspricht «nur über den Spielserver»).
- Folgen: Die Brücke liest eCamp-Tabellen direkt – ändert eCamp sein Datenbankschema, muss die Brücke angepasst
  werden (die API-Vertragstests `tests/ecamp/` zeigen das). Der Spielserver-Rechner braucht Docker und rund
  300 MB Arbeitsspeicher mehr. Ein GitHub-Fork ist für das Spiel vorerst nicht nötig; das Gespräch mit den
  eCamp-Entwicklern (Lizenz, Name) bleibt offen.

## E-037: Ämtli und Lagerbudget im Spielserver, einfach gehalten
- Datum: 2026-12-20
- Status: angenommen
- Kontext: Konzept 5 verlangt Ämtli («Jede Rolle hat eigene kleine Aufgaben im Lager») und ein Lagerbudget,
  das aufgehen muss (eCamp hat kein Finanzmodul). Lager gehören bisher einem Spieler; mitplanende Spieler
  kommen erst mit «Abteilungen komplett».
- Entscheidung:
  - **Ämtli** sind Daten (`data/camps/duties/`): Küche, Feuer, Material, Sanität. Verteilt wird an sich selbst
    oder an die NPC-Abteilung Falkennest (höchstens 2 pro Person, selbst mindestens 1 – Werte in
    `camp_rules.tres`). Eigene Ämtli werden im Lager zu Aufgaben (Quests `aemtli_*`, Posten auf dem Lagerplatz);
    NPC-Ämtli erscheinen als Meldung. Unerledigte Ämtli fallen am Lagerende weg (keine Strafe).
  - **Lagerbudget** (`CampBudget`, reine Rechnung): Einnahmen = Lagerbeitrag × Teilnehmende + Zustupf vom Dorf;
    Ausgaben = Platzmiete × Lagertage + Lebensmittel (Einkaufspreis) + Programm-Material × Blöcke. Das Lager
    startet nur, wenn es aufgeht. Man zahlt den eigenen Beitrag und bekommt die mitgebrachten Lebensmittel aus
    der Lagerkasse zurück (wie Spesen). Der Überschuss geht in die **Abteilungskasse** (neu: `Department.cash`,
    nur Einzahlungen); ein kleiner Überschuss gilt als **faires Budget** und gibt Bonus-XP.
  - **Lagervorlagen-Export:** Die aktuelle Planung wird als JSON im eCamp-Format im Benutzerordner gespeichert
    (`user://camp_templates/`, `CampExport`) – lokal wie ein Spielstand, nicht auf dem Spielserver.
- Alternativen: Ämtli als eCamp-Verantwortliche speichern (eCamp-Konten für NPCs wären nötig, kein Spielgewinn);
  Budget mit echten Ausgaben aus der Abteilungskasse (braucht Vier-Augen-Prinzip, kommt mit «Abteilungen komplett»).
- Folgen: Ämtli an andere Spieler und Ausgaben aus der Abteilungskasse folgen in «Abteilungen komplett».
  Neue Ämtli: Datei in `data/camps/duties/` + Quest + Posten in `scenes/camp/camp_site.tscn`.

## E-038: Boden mit Texturen aus 8 Schichten, eigener Shader statt Plugin
- Datum: 2026-12-20
- Status: angenommen
- Kontext: Der Boden war ein Low-Poly-Raster mit einer Palettenfarbe pro Dreieck. Das widerspricht dem
  Ziel «detailliert-stilisiert» (E-021, Kurzfassung Punkt 15). Der Entwickler wünscht ein schöner modelliertes
  Gelände mit echter Oberfläche und hat CC0-Texturen von ambientCG freigegeben.
- Entscheidung: Das Gelände bleibt die eigene Höhenrechnung (E-022). Neu bekommt jeder Rasterpunkt eine weiche
  Normale und die Anteile von bis zu 8 Bodenschichten (`TerrainSampler.ground_weights`, Vertex-Farbe +
  CUSTOM0). Ein eigener Shader (`assets/materials/terrain.gdshader`) mischt zwei Texture2DArrays (Farbe+Höhe,
  Normale+Rauheit) mit Höhen-Mischung, Fels triplanar, Flecken gegen Kachel-Wiederholung. Wege aus einer
  Bodenschicht nutzen denselben Shader mit weichem Rand und werden zur Kamera hin versetzt gezeichnet.
  Texturen: ambientCG 1K (CC0), mit `tools/world/build_terrain_textures.gd` gepackt; Quellpakete nicht im Repo.
- Alternativen: Terrain3D-Plugin (externe Abhängigkeit, Server-Höhen müssten aus seiner Heightmap kommen);
  Splatmap-Textur pro Zone (feiner, aber mehr Speicher und Rechenzeit beim Laden); 2K-Texturen (schärfer,
  ca. 4-mal grösser).
- Folgen: ca. 18 MB Texturen im Repo. Läuft auch im Compatibility-Renderer (geprüft mit «Sehr niedrig»).
  Bodenschichten haben 4 m Auflösung; schmale Pfade brauchen ein Weg-Band. Austausch und Feinabstimmung
  ohne Code: Material im Inspector, Texturen über das Werkzeug.

## E-039: Endlose Geschichte aus Bausteinen, Quests aus der ID berechnet
- Datum: 2026-12-20
- Status: angenommen
- Kontext: Der Entwickler wünscht, dass die Geschichte nie endet und man in der offenen Welt immer wieder auf
  neue Orte mit neuen Aufgaben trifft – «nicht alles voll zufällig, aber es soll sich so anfühlen». Die
  geschriebenen Kapitel (1–3, später bis 7) sind endlich; jede weitere Quest von Hand zu schreiben, reicht nie.
- Entscheidung: Ein *Geschichtenweber* (`scripts/story/endless/story_weaver.gd`) setzt Quests aus handgeschriebenen
  Bausteinen zusammen (`data/story/endless/`: Themen, Handlungen, Ortsarten, Namen). Nach dem letzten Kapitel
  folgen endlos Geschichten zu je 3 Episoden; ab Kapitel 1 liegen immer 3 Entdeckungsorte in der Welt, die man
  durch Hingehen entdeckt. Eine erfundene Quest ist durch ihre ID (`gen_ep_<startwert>_<nr>`,
  `gen_ds_<startwert>_<nr>`) vollständig bestimmt: fester Zufall, Bausteine in fester Reihenfolge. Gespeichert
  werden nur Zahlen (`StoryThread`). Orte werden aus den Geländedaten platziert (flach, baumfrei, nicht im Wasser,
  nicht bei Häusern). Themen, Figuren und Handlungen werden wie aus einem gemischten Kartenstapel gezogen.
- Alternativen: Texte mit einem Sprachmodell erzeugen (externer Dienst, Kosten, Inhalte für 12-Jährige schwer
  prüfbar, Server müsste Texte speichern und verteilen); erfundene Quests als Ganzes im Spielstand speichern
  (Spielstand wächst endlos, Mitspieler bräuchten eigene Übertragung); feste Ankerpunkte für Orte von Hand
  setzen (weniger Überraschung, viel Handarbeit).
- Folgen: Mehrspieler ohne neue RPCs (Mitspieler rechnen selbst), Spielstand bleibt klein. Erfundene Quests
  stehen nicht in `completed` und zählen keine `quest:<id>`-Statistik. Grammatik: Fundstücke und Ortsnamen
  beginnen mit «die»/«das», Dativformen kommen vom Weber; ein Test prüft die Texte. Ändern sich Bausteine,
  kann eine laufende Episode nach einem Update anders aussehen (Fortschritt bleibt). Tests, die einzelne
  Quests prüfen, schalten die endlose Geschichte mit `Server.endless.enabled = false` aus.

## E-040: Blender-Modelle per Python-Skript, Export als .glb mit gemeinsamem Palettenmaterial
- Datum: 2026-12-20
- Status: angenommen
- Kontext: Die Copilot-Konzeptbilder (Copilot-Auftrag, Abschnitt 9) liegen grösstenteils vor; Blender 5.3.1 ist
  jetzt auf dem Entwicklungs-PC installiert (`D:\Programme\Blender`). Auftrag 0 verlangt Ordner, ein gemeinsames
  Export-Skript, Budgets nach E-034, einen Schaukasten und eine Anleitung. Der Entwickler modelliert nicht
  selbst; Claude Code baut die Modelle.
- Entscheidung: Jedes Modell entsteht aus einem Python-Skript `tools/blender/<bereich>/make_<name>.py`, das
  Blender ohne Fenster ausführt (`tools/blender/build_models.py`). Gemeinsame Hilfen in
  `tools/blender/lib/model_export.py`: metrische Szene, Farbfelder aus `data/art/palette.tres` als UVs, einfache
  Formen, Kollision über die Godot-Endungen `-colonly`/`-convcolonly`, Export nach
  `assets/models/<bereich>/<name>.glb` plus Quelle `assets/models/source/<name>.blend` (mit `.gdignore`). Das
  Material heisst `palette`; beim ersten Export entsteht die `.glb.import` mit dem Nachbearbeitungsskript
  `tools/import/model_import.gd`, das es durch `assets/materials/palette.tres` ersetzt. Vorderseite in
  Blender +Y (wird in Godot −Z). Bereiche englisch (`vegetation`, `kits`, `buildings`, `places`, `props`,
  `vehicles`, `items`, `characters`, `animals`, `gathering`, `reference`), Budgets nach E-034 pro Bereich in
  `data/art/polygon_budgets.tres`. Referenzfigur 1,70 m prüft die Kette im Test; Schaukasten
  `tests/art/model_showcase.tscn`.
- Alternativen: Godots eingebauter `.blend`-Import (braucht Blender auf jedem PC, der das Projekt öffnet, und
  versteckt den Export); von Hand in Blender modellieren (nicht wiederholbar, Masse nicht nachvollziehbar);
  eigenes Editor-Plugin für den Import (wirkt auf alle Dateien, muss aktiviert sein); Material in Godot pro Datei
  von Hand zuweisen (vergisst man leicht).
- Folgen: Modelle sind wiederholbar und über Konstanten im Skript änderbar. Neue `.glb` muss Godot importieren,
  bevor Tests sie sehen (`build_models.py --import`). Wird die Importdatei gelöscht, legt der nächste Export sie
  neu an; ein Test meldet ein nicht ersetztes Palettenmaterial. Texturierte Modelle (Zielbild E-034) nutzen ein
  anderen Materialnamen und werden beim Stil-Test geregelt. Anleitung:
  [Modelle mit Blender erstellen](../grafik/modelle-erstellen.md).

## E-041: Welt füllen vor neuen Gebieten – Entdeckungsorte und verteilte Sammelstellen
- Datum: 2026-12-20
- Status: angenommen
- Kontext: Die Prüfung der Open World ergab, dass alle Spielinhalte in 4 von 16 Zonen lagen, fast alles
  höchstens 130 m vom Pfadiheim. Sammeln führte nie in die Welt hinaus, Hochsitz, Fuchsbau, Birkensee und die
  Berge waren reine Kulisse. Das Konzept verspricht «Entdeckerfreude» (Kapitel 2) und Entdeckungs-Einträge
  mit kleiner XP (Kapitel 6.2).
- Entscheidung: Bevor neue Gebiete (Spiegelsee, Alp, Schlucht) entstehen, wird die bestehende Welt bespielt
  (Block «Welt füllen» in `entwicklung.md`). Erster Schritt:
  - **Entdeckungsorte** (feste Orte mit Landmarke – nicht zu verwechseln mit den Wimpel-Orten der endlosen
    Geschichte, E-039) als Daten (`data/discoveries/`, `DiscoveryData`) mit einem Bereich in der Welt
    (`DiscoverySpot`) und einer Landmarke aus Bausatz-Teilen (`scenes/world/landmarks/`). Erster Besuch: Erfahrung,
    Banner «Entdeckt!», Zähler `discovery:<id>` und `discoveries` – gespeichert im Fortschritt, also ohne neue
    Spielstand-Version. Abzeichen «Entdecker» (3) und «Tannental-Kenner» (alle).
  - **18 zusätzliche Sammelstellen** in Wald, Bachufer, Seeufer, Hängen und Ried. Die Stellen beim Heim bleiben
    unverändert, weil die Geschichte (Kapitel 1–2) sie braucht.
  - Ein Test verlangt, dass Entdeckungsorte und Sammelstellen in mindestens 8 Zonen liegen.
- Alternativen: Entdeckungen als `go_to`-Quests (wäre Tagebuch-Ballast, Spieler sollen frei stöbern);
  Entdeckungen in einer eigenen Liste im `PlayerState` (bräuchte eine Migration, die Zähler reichen).
- Folgen: Zwei Orte liegen ausserhalb der Karte (Grauhorn-Gipfel bei z = −440). Die Karte zeigt
  Entdeckungen noch nicht an. Neue Orte: Datei in `data/discoveries/` + Knoten unter `World/Discoveries`;
  Abzeichen «Tannental-Kenner» auf die neue Anzahl setzen (der Test erinnert daran).

## E-042: Quests nur zu bestimmten Zeiten – Bedingung fürs Annehmen
- Datum: 2026-12-20
- Status: angenommen
- Kontext: Wochentage, Tageszeit und Wetter hatten ausser Job-Öffnungszeiten keine Spielwirkung. Das Konzept
  verspricht «Wochentage mit Bedeutung» (Markttag am Mittwoch) und Quests nur bei bestimmtem Wetter (Kapitel 2,
  Vorbedingungen in Kapitel 5).
- Entscheidung: `QuestData` bekommt `only_weekdays`, `only_from_hour`/`only_to_hour` und `only_weathers`. Sie
  gelten **nur fürs Annehmen**: Figur und Gute-Tat-Brett bieten die Quest nur an, wenn es passt, der Server
  prüft beim Annehmen, die Figur sagt sonst, wann es die Quest gibt. Eine angenommene Quest läuft weiter.
  Stunden-Fenster rechnen Jobs und Quests gemeinsam (`HourRange`). Erste Quests: Markttag (Mittwoch),
  Nachtwanderung (22–6 Uhr), Nebel-Orientierungslauf (Nebel, Kompass-Rätsel).
- Alternativen: Bedingungen auch während der Quest (Quest pausiert, wenn der Nebel weg ist) – verworfen, das
  wäre ein Verfall durch Abwesenheit; Wetter-Quests nur über das Gute-Tat-Brett ziehen – zu wenig sichtbar.
- Folgen: Hauptquests bleiben ohne Bedingungen (Test). Seltene Bedingungen (Nebel ≈ 1 von 12 Tagen) machen
  Quests selten – gewollt für Besonderes, nicht für Pflichtinhalte. Zettel mit Bedingung können am Brett einen
  Platz belegen, bis die Bedingung eintritt.

## E-043: Tagespläne der Figuren aus der Spieluhr berechnet
- Datum: 2026-12-20
- Status: angenommen
- Kontext: Alle Figuren standen immer am selben Fleck. Das Konzept sieht Tagespläne vor (Kapitel 2
  «NPC-Tagesabläufe»: Uhrzeit → Ort → Tätigkeit) und Wochentage mit Bedeutung (Markttag, Pfadi-Nachmittag).
- Entscheidung: Tagespläne als Daten (`NpcSchedule` mit `NpcScheduleEntry`, `data/npc_schedules/`), Treffpunkte
  als `NpcSpot`-Knoten in der Welt. Wo eine Figur steht oder geht, wird **aus Spieluhr und Wetter berechnet**
  (deterministisch wie das Wetter): keine Netzwerk-Nachrichten, kein Speichern, ferne Figuren sind automatisch
  am richtigen Ort. Wege sind gerade Strecken über Zwischenpunkte, die Figur folgt dem Boden. Erste Pläne für
  sieben Figuren mit Wochentags- und Regenvarianten; Marktstand am Mittwoch (`TimedPresence`); Figuren auf der Karte.
- Alternativen: Navigation mit NavMesh und Server-Synchronisation der Positionen – mehr Aufwand, mehr
  Netzverkehr, für gerade Dorfwege unnötig; Figuren nur «springen» lassen – wirkt nicht lebendig.
- Folgen: Figuren laufen durch Dinge, die Spieler auf ihren Weg bauen (bekannte Grenze). Tests, die Figuren
  ansprechen, müssen nach dem Verstellen der Uhr neu zur Figur gehen. Ein Test fährt eine Woche ab und meldet
  Sprünge, damit neue Einträge sauber anschliessen. Die Figur bleibt ein `StaticBody3D` (wie bisher, die
  Begleiter bewegen sie genauso).

## E-044: Stil-Test – Modelle aus den Konzeptbildern, eine Textur pro Oberfläche
- Datum: 2026-12-21
- Status: angenommen (Look vom Entwickler abgenommen am 2026-12-21)
- Kontext: Auftrag 1 verlangt zehn Objekte im Zielstil (E-034), bevor die übrigen Aufträge starten. Vorgesehen war
  ein Texturatlas (Trim-Sheet) pro Bausatz und für die Figur ein Rohmodell aus Tripo oder Meshy.
- Entscheidung:
  - **Eine kachelbare Textur pro Oberfläche** (Bretter, Stein, Rinden) und ein Laub-Atlas, aus den Konzeptbildern
    gerechnet. Bausätze und Einzelobjekte teilen sie; Farbunterschiede kommen aus Vertex-Farben.
  - Der **Materialname** im Blender-Skript wählt die Godot-Datei `assets/materials/models/<name>.tres`.
  - **Bäume** haben ab 100 m ein Fernbild aus zwei gekreuzten Flächen, erzeugt im selben Skript.
  - Die **Figur** ist im Blender-Skript modelliert: Umrisse als Pixelmasse aus dem Konzeptblatt, das gemalte Bild als
    Textur. Skelett mit Humanoid-Knochennamen, vier Animationen; das Halstuch bleibt färbbar (Abteilungsfarben).
  - `documentation/.gdignore`: Godot importiert die Konzeptbilder nicht mehr (Import 14 statt 34 s).
- Alternativen: Trim-Sheet pro Bausatz (Wände in jeder Breite brauchen dann eigene Streifen, mehr Handarbeit);
  Rohmodell aus Tripo/Meshy (kostenpflichtig, liegt nicht vor; kann die Figur später unter gleichem Namen ersetzen).
- Folgen: Tanne (14 m) und Birke (10 m) sind doppelt so hoch wie die Platzhalter daneben; das gleicht sich mit Auftrag 3
  aus. Von der Seite ist die Figurentextur gestreckt, weil es nur ein Bild von vorn gibt. NPCs bleiben bis
  Auftrag 10 Platzhalter. Rechte an den Copilot-Bildern: siehe `THIRD_PARTY_LICENSES.md`.

## E-045: Vegetation – gemalte Karten für kleine Pflanzen, gebaute Kronen für Bäume
- Datum: 2026-12-21
- Status: angenommen
- Kontext: Auftrag 3 umfasst 24 Pflanzen, Hölzer und Steine. Alle wachsen in grosser Zahl, müssen also billig sein.
- Entscheidung:
  - **Büsche, Blumen, Schilf** sind 3–5 gekreuzte Karten mit den gemalten Ansichten aus den Konzeptblättern
    (12–20 Dreiecke). Eine Tabelle in `make_card_plants.py` beschreibt alle. Der Shader blendet Karten aus, auf deren
    Kante man schaut.
  - **Bäume** werden gebaut: Nadelbäume aus Aststockwerken, Laubbäume aus Laubballen mit vielen kleinen Karten.
  - Ein **zweiter Atlas** (`plants_atlas.png`) statt einer Textur pro Pflanze.
  - **Laub nahe an der Kamera** löst sich auf, weil die Spielkamera im Wald sonst in den Ästen steckt.
  - **Fernbilder ab 85 m** statt 100 m. Bei 65 m fallen sie auf, weil ganze Blöcke umschalten.
  - Streu-Schichten kennen **Wassertiefe** und **Schneegrenze** (`lake_depth`, `floats`, `grows_in_snow`).
- Alternativen: Büsche als Laubballen wie die Baumkronen (rund zwanzigmal so viele Dreiecke, weniger nah am Bild).
- Folgen: Der dichte Wald ist die teuerste Stelle (113–121 FPS auf dem Entwickler-PC, Profil «Hoch»); auf dem
  schwachen Test-PC prüfen. Noch nicht in der Welt eingesetzt sind Setzling, Springkraut, zurückgeschnittene Brombeeren,
  Trittsteine und der Felswand-Baukasten: Sie gehören zu Aufgaben und Orten, die später kommen.

## E-046: Bauen an drei Orten – Eigenheim und Vereinsheim in wachsenden Dörfern, Lagerbauten auf Zeit
- Datum: 2026-12-21
- Status: angenommen; Startwerte vorgeschlagen, noch nicht programmiert
- Kontext: Heute teilen sich alle Spieler zwei kleine öffentliche Bauzonen, dazu kommen vier Abteilungsplätze.
  Eine persönliche Fläche fehlt, und Lagerbauten bleiben nach dem Lager stehen. Beschreibung des heutigen
  Zustands: [Bauen, Teil 1](../gameplay/bauen.md).
- Entscheidung:
  - **Dörfer** haben eine maximale Grösse. Sind alle voll, gründet der Server automatisch ein neues Dorf in der
    offenen Welt und verbindet es mit dem Wegnetz.
  - **Eigenheim** (eines pro Spieler) und **Vereinsheim** (eines pro Abteilung) stehen an frei gewählter Stelle in
    einem Dorf. Das Grundstück hat immer die Grösse der letzten Stufe. Bäume darauf werden gefällt, ein Weg zum Dorf
    entsteht automatisch.
  - **Drei Stufen** für beide: Zelt, kleines Haus, grosses Haus mit mehreren Etagen. Stufe 3 erst, wenn Stufe 2 voll
    ausgebaut ist. Kosten aus dem Balancing hergeleitet (rund 100 Teile Material pro Stunde).
  - Beim Vereinsheim **dürfen alle Mitglieder alles**. Das Heim selbst lässt sich nur umziehen, nicht abreissen.
  - **Lager:** Lagerbauten stehen nur während des Lagers. Es lässt sich erst abschliessen, wenn alles abgebaut ist.
  - Das bestehende Bausystem wird erweitert, nicht ersetzt.
- Alternativen: persönliche Parzellen nur am Waldrand (bisheriges Konzept – abseits, das Dorf bliebe leer); frei
  bauen in der ganzen Welt (Natur würde zugebaut); feste Parzellen im Dorf (einfacher, aber keine freie Wahl); eigene
  Abteilungs-Instanz (E-028 – trennt die Abteilungen von der offenen Welt); Vier-Augen-Prinzip beim Abreissen.
- Folgen: Ersetzt aus E-028 die festen Plätze und die geplante Abteilungs-Instanz; der dortige Einwand «Streit um
  Plätze» entfällt, weil immer ein Dorf mit freiem Platz da ist. Das Gelände ändert sich neu im laufenden Spiel (ebene
  Flächen, Wege, gefällte Bäume) und muss gespeichert und synchronisiert werden – das grösste technische Risiko.
  Gemessener Platz in der heutigen Welt: Lindwil 20 Häuser und 2 Heime, dazu 8 neue Dörfer mit je 12 Häusern und 2
  Heimen. Die Holzmengen deckt seit E-047 das Bäumefällen. Schritte:
  [Bauen, Teil 3](../gameplay/bauen.md).
- Hinweis: E-044 und E-045 sind auf dem Grafik-Zweig vergeben, deshalb hier E-046.

## E-047: Ressourcen werden abgebaut, nicht gefunden
- Datum: 2026-12-21
- Status: angenommen
- Kontext: Holz und Stein lagen an wenigen festen Stellen und waren mit einem Tastendruck eingesammelt. Der Entwickler
  wünscht Abbauen wie im frühen Minecraft: Bäume schlagen, Stamm verarbeiten, nachwachsen lassen, Steine abklopfen.
- Entscheidung:
  - Alle Bäume und Feldsteine der Landschaft sind abbaubar. Abbauen braucht mehrere Schläge (Taste halten), von Hand
    immer möglich, mit Beil, Säge oder Pickel doppelt so schnell. Werkzeug nützt sich nicht ab.
  - Ein Baum fällt um und gibt Holz, der Stamm gibt beim Zerlegen den grösseren Teil. Danach wächst er in vier Grössen
    nach. Steine erscheinen nach einer festen Zeit wieder.
  - Gespeichert und übertragen werden nur Abweichungen vom berechneten Normalzustand (`HarvestField`), mit einer
    Kennung aus Pflanzenschicht und Rasterzelle. Schläge zählt der Server.
  - Totholz und Steinhaufen bleiben als Sammelstellen (die Geschichte braucht sie), brauchen aber auch Schläge.
    Beeren und Brennnesseln bleiben Pflücken.
- Alternativen: jeder Baum ein eigener Knoten – bei Tausenden Bäumen zu langsam; Fällen nur mit Werkzeug – der Anfang
  wäre blockiert; Haltbarkeit von Werkzeug – Verschleiss ohne Spielgewinn; Fällen nur auf dem eigenen Grundstück
  (ursprünglich in E-046) – widerspricht dem Wunsch.
- Folgen: Holz ist unbegrenzt vorhanden. Bretter und Zeltpflöcke haben deshalb keinen Verkaufspreis mehr. Die Raten
  liegen über dem Konzept, die Baukosten aus E-046 werden vor dem Eigenheim neu festgelegt. Wer den `seed` einer
  Baumschicht ändert, macht gespeicherte gefällte Bäume ungültig. Details:
  [Ressourcen abbauen](../gameplay/ressourcen-abbauen.md).

## E-048: Grosse Bauten – ein Modell pro Gebäude, feste Bauplätze, Klettern ohne Physik
- Datum: 2026-12-21
- Status: angenommen
- Kontext: Baumhaus und Aussichtsturm standen im Konzept, aber nicht im Spiel. Sie sollen nach den Konzeptbildern
  aussehen, in Etappen wachsen und begehbar sein.
- Entscheidung:
  - **Ein Blender-Modell pro Gebäude** mit einem Objekt pro Etappe (`Stage1_…`), jedes mit eigener Kollision darunter.
    `BuildStageData.part_node` nennt den Pfad. Auch die Waldhütte besteht nicht mehr aus Bausatz-Teilen; Zahl und
    Reihenfolge der Etappen blieben gleich, darum passen alte Spielstände.
  - **Fester Bauplatz** (`BuildAnchor`): Das Baumhaus darf nur an einem Baumhaus-Baum stehen, dort auch ohne Bauzone.
    Server und Vorschau prüfen dieselbe Regel; Position und Drehung gibt der Baum vor.
  - **Kosten** genau nach Konzept 07, auf die Etappen verteilt. Statt eines Bauplans genügt vorerst die Baukunst-Stufe.
  - **Leitern** führen die Figur entlang fester Punkte, ohne Schwerkraft und Kollision. Das Tempo liegt unter der
    Grenze der Bewegungsprüfung, der Server brauchte keine Änderung. Der Turm hat Treppen und braucht das nicht.
- Alternativen: Baumhaus auf Pfosten in der Bauzone (kein Baum nötig, aber nicht das Bild); Leiter als steile Rampe
  (Figur rutscht ab); jeden Waldbaum als Bauplatz erlauben (Bäume sind MultiMesh, passen nicht zum Modell).
- Folgen: Vier Baumhaus-Bäume in der Welt heisst höchstens vier Baumhäuser pro Server; mehr Bäume sind schnell gesetzt.

## E-049: Orte – fertige Hausmodelle statt Bausatz, gepflasterter Dorfplatz
- Datum: 2026-12-24
- Status: angenommen
- Kontext: Lindwil bestand aus gleichförmigen Bausatz-Häusern. Die Konzeptbilder zeigen lauter verschiedene Gebäude.
- Entscheidung:
  - **Ein Modell pro Haus**, gebaut mit einem Häuser-Baukasten in Blender (`house_model.py`). Der Bausatz bleibt für
    Bauten der Spieler.
  - **Dorfhäuser sind geschlossen.** Alle Aufgaben im Dorf liegen vor den Häusern. Nur das Pfadiheim ist begehbar.
  - Die **Türseite bleibt, wo sie war**; tiefere Häuser wachsen nach hinten. So bleiben alle Aufgaben-Orte gültig.
  - **Hotel Gubler und Altersheim** stehen neu an der Dorfstrasse Richtung Bahnhof (Konzept 02 und 05).
  - Der **Dorfplatz** ist ein Modell ohne Kollision, knapp über dem Boden wie die Wege (`TerrainPad.paved_radius`).
- Alternativen: Häuser aus mehr Bausatz-Teilen (viele Einzelteile, trotzdem gleichförmig); begehbare Häuser
  (Innenräume ohne Aufgabe darin; kommt bei Bedarf Haus für Haus).
- Folgen: Neue Häuser sind schnell gebaut. Ein Haus im Spiel zu betreten braucht ein eigenes Modell mit Innenraum.

## E-050: Pfadiheim – ein Raum, zwei Aussenseiten
- Datum: 2026-12-24
- Status: angenommen
- Kontext: Das Konzeptbild zeigt das Falkennest verfallen und renoviert. In Kapitel 2 flicken die Spielenden das Dach.
  Im Mehrspieler sind nicht alle gleich weit in der Geschichte.
- Entscheidung:
  - Die **Aussenseite** wechselt nach der Quest `main_2_1`, und zwar **pro Figur** (`QuestVariant`, reine Anzeige).
  - **Raum und Kollision** sind ein gemeinsames Modell. Darum passt die Bewegung für alle, der Server muss nichts wissen.
  - Das verwilderte Heim der Geschichte benutzt **denselben Raum** mit anderer Einrichtung.
- Alternativen: Zustand für den ganzen Server (wer neu beginnt, sähe das verfallene Heim nie); zwei ganze Häuser mit
  eigener Kollision (Mitspieler stünden an verschiedenen Wänden an).
- Folgen: Wer weiter ist, sieht ein anderes Haus als seine Mitspieler; das ist bei der Geschichte schon überall so.

## E-051: Alp, See, Schlucht und Bahn schon in der heutigen Welt, Berge als Bild
- Datum: 2026-12-24
- Status: angenommen
- Kontext: Das Konzept sieht diese Gebiete für die Alpha mit einer grösseren Welt vor. Die Modelle sind aber jetzt fertig, und
  die runden Hügel am Horizont passten nicht zu den Konzeptbildern.
- Entscheidung:
  - **Alp Sonnenegg, Tannbachschlucht, Bootsverleih, Badeplatz und Volleyballfeld** liegen in der bestehenden Welt
    (1 × 1 km), an Wegen, aber noch ohne eigene Aufgaben. Wird die Welt grösser, lassen sie sich verschieben.
  - Die **Schlucht** ist eine eigene Geländeform (`TerrainGorge`); die Felsen sind ein Modell, das aus denselben Zahlen entsteht.
  - Die **hohen Gipfel am Horizont** sind ein bemalter Ring um die Kamera. Davor bleiben nur flache Vorberge aus Gelände.
  - Der **Zug** steht fest auf einem Nebengleis; Fahrten gehören zu einer späteren Funktion.
- Alternativen: Modelle bis zur Alpha liegen lassen (niemand sieht oder testet sie); Berge als grosses Gelände (viele
  Dreiecke, trotzdem gröber als das Bild).
- Folgen: Der Birkensee hat neu einen Damm im Süden, weil das Wasser vorher über die Wiese reichte.

## E-052: Leute aus Konzeptblättern, alle mit demselben Skelett
- Datum: 2026-12-24
- Status: angenommen
- Kontext: Die Leute im Dorf waren farbige Kapseln. Zu 20 Figuren gibt es gemalte Blätter mit Ansicht von vorn, Seite und hinten.
- Entscheidung:
  - Ein Werkzeug (`tools/blender/lib/person.py`) baut jede Figur aus ihrem Blatt: Umriss gibt die Form, die Bilder die Textur.
  - Alle Figuren haben **dieselben Knochen** wie die Spielfigur. Neue Bewegungen gelten darum für alle.
  - Bewegung und Aussehen bleiben reine Darstellung; der Server kennt nur Ort und Richtung.
  - Sieben weitere Leute aus dem Konzept stehen schon in der Welt (Familie Zbinden, Herr Gubler, Wirt, Bahnhofvorstand,
    Bootsverleiher), vorerst nur mit einem Gruss. Aufgaben und Tagesplan folgen mit den Quests.
- Alternativen: Figuren von Hand modellieren (viel Zeit pro Person); gekaufte Figuren (anderer Stil, Lizenz).
- Folgen: Gesichter sind gemalt und bewegen sich nicht. Etwa 8000–9500 Dreiecke und eine Textur (1024²) pro Person.

## E-053: Tiere sind Landschaft, jedes Programm bewegt seine eigenen
- Datum: 2026-12-24
- Status: angenommen
- Kontext: Die Tiere aus Auftrag 12 sollen die Welt beleben. Aufgaben mit Tieren gibt es noch nicht.
- Entscheidung:
  - Tiere werden **weder gespeichert noch übers Netz geschickt**. Jedes Programm lässt sie nur in der Nähe der eigenen Figur
    entstehen (`AnimalHerd`). Der Server weiss nichts von ihnen.
  - Sie flüchten nur vor der **eigenen** Figur.
  - Tiere, von denen später etwas abhängt (entlaufene Ziege, Fotos fürs Album), werden eigene Quest-Objekte auf dem Server.
  - Damit Kühe und Schafe nicht im Wald stehen, gibt es neu **Lichtungen** (`TerrainMeadow`): Alpweide und Rehlichtung beim Hochsitz.
- Alternativen: Alle Tiere auf dem Server (viel Netzverkehr für reine Stimmung); feste Tiere ohne Bewegung (leblos).
- Folgen: Zwei Spielende sehen dieselbe Herde, aber nicht dasselbe Tier am selben Fleck. Unterwegs auf der Alp gibt es
  weniger Bäume zum Fällen als vorher.

## E-054: Effekte sind Darstellung und laufen über eine zentrale Stelle
- Datum: 2026-12-24
- Status: angenommen
- Kontext: Feuer war ein leuchtender Klotz, Regen ein Strich, und bei der Arbeit staubte nichts.
- Entscheidung:
  - Alle Effekte entstehen **auf jedem Rechner für sich**. Der Server kennt sie nicht, nichts wird gespeichert.
  - `EffectLayer` ist die einzige Stelle für kurze Effekte und Spuren. Andere Skripte rufen nur `burst_at` auf.
  - Spuren sind **ein** MultiMesh mit festem Vorrat statt eines Decals pro Abdruck.
  - Die Menge hängt am Grafikprofil (`effects_amount`); weit entfernte Effekte machen Pause.
- Alternativen: Decals (auf schwachen Computern teuer, im Kompatibilitätsmodus nicht vorhanden); fertiges Effekt-Plugin (Regel: keine Plugins).
- Folgen: Mitspieler sehen die eigenen Fussspuren, weil ihre Figuren auf jedem Rechner selbst Schritte machen, aber nicht
  zwingend genau dieselben.

## E-055: Aussehen der Spielfigur als Baukasten, gespeichert im Profil
- Nachtrag: Auf einem Server gehört das Aussehen seit E-175 zum Konto. Im Profil des Rechners steht nur noch die Figur fürs Sologame.
- Datum: 2026-12-24
- Status: angenommen
- Kontext: Alle Spieler sahen gleich aus. Laut Konzept sind Körper, Gesicht, Frisur und Kleidung wählbar und rein kosmetisch.
- Entscheidung:
  - **Ein** Modell (`player.glb`) enthält alle Teile am selben Skelett; sichtbar ist nur, was die Figur trägt.
  - Das Aussehen steht im Profil des Rechners (`ClientProfile`), nicht im Spielstand. So gilt es in jeder Welt.
  - Der Server prüft das Aussehen gegen `data/looks/` und verteilt es. Unbekannte Werte werden zum Standard.
  - Vorerst sind alle Kleider frei wählbar.
- Alternativen: ein Modell pro Kleidungsstück (kleinere Dateien, aber mehr Szenen und Ladezeiten); Aussehen im Spielstand des
  Servers (in jeder Welt neu einstellen).
- Folgen: Werden Kleider später gekauft, muss der Server zusätzlich prüfen, ob sie dem Spieler gehören. Das Dreiecks-Budget gilt für
  die angezogene Figur: 15'000 im Standard-Aussehen, 24'000 mit den aufwendigsten Teilen auf allen Plätzen zugleich.

## E-056: Nässe, Farbstimmung und Umriss ohne Nachbearbeitungs-Effekte
- Datum: 2026-12-24
- Status: angenommen
- Kontext: Auftrag 2 verlangt lebendiges Wasser, nassen Boden, Farbstimmung und einen Umriss um benutzbare Dinge. Alles muss auch
  im Compatibility-Renderer für schwache Computer laufen.
- Entscheidung:
  - **Nässe** ist ein globaler Shader-Wert (`wetness`), den nur der `SkyController` setzt. Boden und Wasser lesen ihn.
  - **Farbstimmung** läuft über Sättigung und Kontrast der Umgebung, nicht über eine Farbtabelle (LUT).
  - **Umriss** ist eine umgestülpte Hülle als zweites Material (`material_overlay`), kein Bildfilter.
  - **Gemalte Farben** der Modelle speichert der Import als sRGB. So zeigen beide Renderer dieselben Farben.
- Alternativen: Umriss als Bildfilter (kostet auf dem ganzen Bild Leistung); Farbtabelle (in Zahlen kaum von Hand änderbar);
  eigene Materialien für den Compatibility-Renderer (alles doppelt pflegen).
- Folgen: Bäume und Steine der Landschaft (MultiMesh) sowie Blattpflanzen haben keinen Umriss. Eigene Shader mit festen Farbwerten
  müssen den Renderer selbst unterscheiden. Nach diesem Schritt importiert Godot alle Modelle einmal neu.

## E-057: Offenes Land mit Dörfern, aus einem Startwert gerechnet
- Datum: 2026-12-24
- Status: angenommen
- Kontext: Die Welt war 1 × 1 km gross, mit einem einzigen Dorf; hinter dem Rand lag nur Kulisse. Gewünscht ist eine Open World,
  in der überall immer wieder Dörfer entstehen.
- Entscheidung:
  - Rund um das Tannental kommen auf jeder Seite 8 Zonen offenes Land dazu (5,1 × 5,1 km). Das Tannental bleibt wie geplant.
  - Gelände, Wälder, Seen, Strassen und Dörfer folgen allein aus `data/world/wildland.tres`. Nichts wird gespeichert oder übertragen.
  - Dörfer werden nach Spieltag gegründet und wachsen Haus um Haus. Auch das folgt aus Startwert und Spieltag.
  - Beim Laden rechnen höchstens 4 Zonen gleichzeitig. Mehr war langsamer, weil sich die Threads gegenseitig bremsen.
- Alternativen: alles von Hand bauen (zu viel Arbeit); endlose Welt (Karte, Koordinaten und Ziele würden schwierig);
  Dörfer speichern (nötig, sobald Spieler dort bauen).
- Folgen: Wer `seed` oder `cell_size` ändert, verschiebt alle Dörfer. Bekommen Spieler Grundstücke in diesen Dörfern (E-046), muss der
  Server deren Lage speichern.

## E-058: Gangarten mit stehenden Füssen, Schrittlänge im Modell
- Datum: 2026-12-24
- Status: angenommen
- Kontext: Die Laufanimation wirkte steif, und die Füsse rutschten über den Boden.
- Entscheidung:
  - Gehen, Traben und Rennen entstehen in `tools/blender/lib/figure_gaits.py`: Der Fuss am Boden steht fest, das Bein folgt
    (inverse Kinematik), mit Aufsetzen der Ferse und Abstossen der Zehen. Ältere Figuren haben einen eigenen Gang.
  - Die Schrittlänge steht im Modell. Der `FigureAnimator` passt das Tempo der Animation daran an; `walk_stride` in `NpcData` entfällt.
  - Beim Wechsel der Gangart bleibt die Schrittphase gleich. Die Figur neigt sich beim Beschleunigen und in Kurven.
- Alternativen: gekaufte oder aufgenommene Bewegungen (Lizenz, anderes Skelett); Füsse erst im Spiel festhalten (kostet pro Figur Rechenzeit).
- Folgen: Wer die Bewegungen ändert, muss alle Figuren neu bauen. An steilen Hängen passen sich die Füsse der Neigung nicht an.

## E-059: Dichter Kleinkram am Boden, von der Grafikkarte aufgestellt
- Datum: 2026-12-24
- Status: angenommen
- Kontext: Die Landschaft soll etwa zwanzigmal detaillierter sein. Eine Wiese hatte 0,16 Pflanzen pro Quadratmeter.
- Entscheidung:
  - Gras, Klee, Blümchen, Kiesel, Zweige und Laub (`CoverLayer`) liegen nur rund um die Kamera, dort mit rund 22 Stück pro
    Quadratmeter Wiese. Die Grafikkarte setzt sie anhand zweier Karten pro Zone auf den Boden.
  - Dazu ein feineres Bodenraster (2 m statt 4 m) und mehr Büsche, Farn und Blumen aus den Streu-Schichten.
  - Die Werte pro Ecke stehen in den UV-Koordinaten: Eckfarben gehen im Compatibility-Renderer verloren.
- Alternativen: Streu-Schichten einfach dichter (Laden und Speicher wachsen mit); Bilder von Gras auf Flächen (von oben platt).
- Folgen: Die Sichtweite hängt am Grafikprofil. Der Kleinkram ist reines Aussehen, ohne Kollision und ohne Sammeln.

## E-060: Baumenü mit Bildern, Kosten erst beim Darüberfahren
- Datum: 2026-12-24
- Status: angenommen
- Kontext: Das Baumenü war eine lange Liste mit Text. Gewünscht sind kleine Bilder; was eine Baute braucht, soll beim
  Darüberfahren erscheinen, auf dem Touchscreen über ein kleines «i».
- Entscheidung: Kacheln mit einem Bild pro Baute (`BuildingData.icon`). Ein festes Infofeld zeigt Material und Vorrat der gewählten Kachel.
  Die Bilder fotografiert `tools/icons/render_building_icons.gd` aus den Modellen.
- Alternativen: Schwebender Hinweistext am Mauszeiger (verdeckt Kacheln, geht mit Gamepad und Touch nicht).
- Folgen: Jede neue Baute braucht ein Bild; ein Test prüft das.

## E-061: Wasser fliesst nach Laufzeit, die Farbe kommt aus der Tiefe
- Datum: 2026-12-24
- Status: angenommen
- Kontext: Das Wasser wirkte wie eine bewegte Fläche ohne Strömung und ohne Tiefe.
- Entscheidung:
  - Beim Bauen der Bäche wird ausgerechnet, wie viele Sekunden das Wasser bis zu jeder Stelle braucht. Der Shader zieht davon die Zeit ab.
  - Das Wasser schluckt Licht pro Meter (zuerst Rot), der Grund ist verzogen zu sehen. Der Birkensee ist jetzt rund 12 m tief.
- Alternativen: Strömungskarte als Bild (muss gemalt werden, ruckelt sichtbar beim Wiederholen); echte Wassersimulation (zu teuer).
- Folgen: Im Compatibility-Renderer fehlt die Verzerrung des Grundes. Ein neuer Bachlauf bekommt die Strömung von selbst.

## E-062: Tauchen mit Atemvorrat, ohne Strafe
- Datum: 2026-12-24
- Status: angenommen
- Kontext: Man soll tauchen können, und der Atem soll dabei abnehmen.
- Entscheidung: 30 Sekunden Atem. Ist er leer, steigt die Figur von selbst auf und muss kurz Luft holen. Es gibt keinen Schaden und keinen Verlust.
  Der Atem wird nur im eigenen Programm gerechnet, weil weder Rucksack noch Aufgaben davon abhängen.
- Alternativen: Ohnmacht oder Energieverlust (passt nicht zu Zielgruppe und Ton); Atem auf dem Server (Netzverkehr ohne Nutzen).
- Folgen: Wer schummelt, kann länger tauchen, gewinnt aber nichts, was der Server nicht ohnehin prüft. Bekommt Tauchen einmal einen
  Wettbewerb, muss der Atem auf den Server.

## E-063: Bauernhof: Arbeitsstellen auf dem Server, Tiere bleiben Landschaft
- Datum: 2026-12-24
- Status: angenommen (ergänzt E-053)
- Kontext: Auf dem Hof soll es mehr Tiere, Produkte und Aufgaben geben. Tiere kennt der Server nach E-053 nicht.
- Entscheidung:
  - Herden bleiben reine Darstellung, auch das Streicheln. Melken, Scheren und Eier holen geschieht an festen Sammelstellen, wo ein Tier
    stehen bleibt (`AnimalStand`). So prüft der Server Abstand und Ertrag wie bei jeder Sammelstelle.
  - Das Ferkel einer Aufgabe ist eine Arbeitsstelle, die nur sieht, wer sie gerade braucht (`only_when_needed`).
  - Kein Füttern-Zwang: Tiere hungern nicht, und nichts verfällt.
- Alternativen: Eigene Tiere besitzen und pflegen (Wunsch für später, braucht Speichern und Regeln gegen Verfall).
- Folgen: Gemolken wird immer dieselbe Kuh, nicht eine beliebige aus der Herde.

## E-064: Minikarte und Wegweiser zum nächsten Dorf
- Datum: 2026-12-24
- Status: angenommen
- Kontext: Im 5 × 5 km grossen Land verliert man die Orientierung.
- Entscheidung: Runde Minikarte mit fünf Zoomstufen, Norden oben. Taste N zeigt das nächste Dorf. Beides ist reine Anzeige und
  wird aus denselben Daten gerechnet wie die grosse Karte. Unbekannte Dörfer verraten ihren Namen nicht.
- Alternativen: Schnellreise (nimmt der Welt die Grösse); Karte, die sich mitdreht (erschwert das Lernen mit Kompass und Norden).
- Folgen: Kompass-Rätsel bleiben Rätsel, weil verborgene Ziele auch auf der Minikarte fehlen.

## E-065: Kapitel 3 endet an der alten Brücke
- Datum: 2026-12-24
- Status: angenommen
- Kontext: Kapitel 3 endete mit «alle zeigen zur Schlucht. Fortsetzung folgt», obwohl Schlucht und Alp längst begehbar sind.
- Entscheidung: Zwei neue Hauptaufgaben (3.4 auf der Alp, 3.5 an der Brückenruine). Der Neubau der Brücke bleibt Kapitel 5. Ein neuer Zieltyp
  «Dorf besuchen» bringt die Eule-Aufgabe «Über den Talrand» ins offene Land.
- Alternativen: Kapitel 4 und 5 vorziehen (eigener, grosser Schritt).
- Folgen: Wer Kapitel 3 schon beendet hatte, bekommt die zwei Aufgaben nachträglich.

## E-066: Pfadiheime und Eigenheime – freie Wahl der Stelle, freies Bauen aus Elementen
- Datum: 2026-12-24
- Status: angenommen; ersetzt aus E-046 die drei festen Stufen
- Kontext: Jede Abteilung soll ein eigenes Pfadiheim haben und es viel freier gestalten, mit Keller, Erdgeschoss, Obergeschoss und Estrich,
  500 Elementen und Räumen mit Nutzen.
- Entscheidung:
  - **Kein fester Standort, nur fester Platzbedarf:** 28 × 28 m und 16 × 16 m, in jedem erzeugten Dorf, mehrere pro Dorf.
  - Gebaut wird im 2-m-Raster (Böden, Wände, Dächer, Treppen), Möbel stehen frei. Vier Ausbaustufen schalten Geschosse frei.
  - Jedes Bauteil ist ein normales Gebäude im Spielstand. So gelten Speichern, Journal und Koop ohne zweites System.
  - Räume erkennt das Spiel an Wänden und Einrichtung, man legt sie nicht fest.
  - Die 558 Elemente entstehen aus einer Liste und Blender-Skripten. Fertige Baupläne helfen, wer nicht selbst entwerfen will.
- Alternativen: fertige Häuser in drei Stufen (E-046, zu wenig frei); festes Heimquartier (verworfen, widerspricht der freien Wahl);
  eigene Innenraum-Instanz (Haus aussen und innen wären nicht dasselbe).
- Folgen: Das Gelände ändert sich im laufenden Spiel (`TerrainLot`). Ein grosses Heim hat rund 570 Bauteile (etwa 135 KB beim Beitritt),
  die Obergrenzen stehen in `data/balancing/homes.tres`. Baukosten müssen im Spieltest gemessen werden.

## E-067: Rezepte an drei Kochstellen und Sammeln in der Landschaft
- Datum: 2026-12-24
- Entscheid: Feuerstelle, Backofen und Nähtisch sind Werkstationen mit eigenen Rezepten (`data/recipes/`). Pilze und Kräuter wachsen
  als Streuschicht auch im offenen Land und werden über `HarvestField` geerntet. Vor dem ersten Mal erscheint ein Sicherheitshinweis.
- Folgen: Milch, Eier und Wolle vom Hof haben eine Verwendung. Ein Test verhindert, dass Herstellen eine Geldmaschine wird.

## E-068: Handel und Aufgaben in jedem Dorf im offenen Land
- Datum: 2026-12-24
- Entscheid: Jedes Dorf, jeder Weiler und jede Alp hat einen Stand (Marktfahrer, Hofbäuerin, Senn) mit Laden und wiederholbaren Aufgaben.
  Jedes Dorf sucht einen Gegenstand und zahlt dafür mehr (`wildland.tres`: `traders`, `wanted_items`, `wanted_price_factor`).
- Folgen: Reisen lohnt sich ohne Zeitdruck. Gesuchtes kann man nirgends kaufen, nur herstellen oder sammeln.

## E-069: Lagerbauten gehören zum Lager, nicht zur Welt
- Datum: 2026-12-24
- Entscheid: Vier Lagerfelder bei der Lagerwiese. Der Server teilt jedem laufenden Lager eines zu (`CampFields`). Was darauf steht,
  merkt sich der Lagerzustand (`CampState.builds`), gemessen ab der Feldmitte. Geht die Person, wird eingepackt; kommt sie wieder, steht
  alles auf einem freien Feld. Das Lager endet erst, wenn nichts mehr steht. Was nicht in den Rucksack passt, wartet bei Luca.
- Folgen: Der Spielstand der Welt enthält keine Lagerbauten. Öffentliche Bauzonen haben eine Obergrenze pro Person
  (`rules.tres`: `max_public_buildings`), und die Freigabe «alle» gilt nur noch fürs Mithelfen, nicht fürs Abbauen.

## E-070: Profil Ultra mit Schattenkarte 4096
- Datum: 2026-12-24
- Entscheid: Schattenkarte 4096 statt 8192, 200 statt 260 m, Weichheit 3 statt 4. Im Bildvergleich bei der Alp kein sichtbarer Unterschied.
- Folgen: Alp Sonnenegg 64 statt 43 Bilder pro Sekunde (1920 × 1080, RTX 3060). Godot rundet die Kartengrösse auf Zweierpotenzen.

## E-071: Eigene, berechnete Geräusche statt fremder Aufnahmen
- Datum: 2026-12-25
- Entscheid: Alle Klänge entstehen aus `tools/audio/make_sounds.py`. Ein Schlag wirkt erst, wenn das Werkzeug trifft.
- Alternativen: freie Klangsammlungen (CC0); jede Datei bräuchte Auswahl und Lizenzprüfung.
- Folgen: Keine Lizenzfragen, dafür klingen Tiere und Stimmen weniger echt. Jede Datei lässt sich später einzeln durch eine Aufnahme ersetzen.

## E-072: Szenen der Geschichte in der gemeinsamen Welt, sichtbar je nach eigenem Stand
- Datum: 2026-12-25
- Kontext: Kapitel 4 bis 7 verändern viele Orte ein wenig. Eine eigene Kopie der Welt (E-025) wäre dafür zu schwer.
- Entscheid: `StoryPresence` blendet Figuren und Dinge nur im eigenen Programm ein und aus. Der Server prüft weiter jede Handlung.
- Folgen: Freunde an verschiedenen Stellen der Geschichte sehen Verschiedenes und können trotzdem zusammen unterwegs sein.

## E-073: Kleider kaufen, der Server führt den Kleiderschrank
- Datum: 2026-12-25; ergänzt E-055
- Entscheid: Besitz steht im Spielstand, das gewählte Aussehen bleibt im Profil. 14 Stücke hat man von Anfang an, auch die ganze Pfadikleidung.
- Folgen: Kleider sind ein Ziel für Batzen ohne jeden Vorteil im Spiel. Echtgeld gibt es nicht.

## E-074: Bauten des ganzen Tals
- Datum: 2026-12-25
- Entscheid: Die Hängebrücke steht einmal pro Welt, gehört der Welt und wird vom Server angelegt. Ist sie fertig, gilt das Ziel für alle.
- Alternativen: eine Brücke pro Person (dann liefe man durch die Luft der anderen).
- Folgen: Wer später in eine Welt kommt, baut sie nicht mehr selbst. Das Material reicht für eine Person allein.

## E-075: Abzeichen der vier Stufen mit Aufgabenlisten
- Datum: 2026-12-25
- Entscheid: 111 Abzeichen (Etappen und Spezabzeichen für Wolf, Pfadi, Pio, Rover) mit Aufgaben aus Zählern und Wissensfragen. Texte in eigenen Worten,
  Bilder selbst gezeichnet: Form und Farbe lehnen sich an die echten Abzeichen an, Vorlagen der PBS sind nicht im Spiel.
- Alternativen: nur ein Zähler pro Abzeichen (zu wenig nah an den Büchlein); die Originalbilder verwenden (Rechte nicht geklärt).
- Folgen: Inhalte stehen in einer Python-Tabelle und werden als `.tres` erzeugt. Pio- und Roverstufe sind erfunden und sollten mit Leitenden geprüft werden.

## E-076: Freischaltungen stehen beim Inhalt, nicht bei der Fähigkeit
- Datum: 2026-12-25
- Entscheid: Rezepte, Abbauschritte und Quests bekommen wie Baupläne `required_skill` und `required_level`. Meldung und Pfadi-Pass
  sammeln die Freischaltungen daraus; die von Hand gepflegten Texte in `data/skills/` sind weg.
- Alternativen: Texte behalten und zusätzlich prüfen (dann verspricht das Spiel wieder Dinge, die es nicht gibt).
- Folgen: Fähigkeiten ohne vorhandene Inhalte zeigen vorerst keine Freischaltung. Hauptgeschichte, gute Taten, Jobs und Lager bleiben
  ohne Stufe spielbar. Der Nebellauf braucht Orientierung 4 statt 7 wie im Konzept, sonst käme er erst nach der Geschichte.

## E-077: Kapitel 1 lehrt Karte, Werkzeug und Feuer durch Tun
- Datum: 2026-12-25
- Entscheid: Neue Aufgabe `main_1_weg` (Stelle über Rasterfelder auf der Karte finden), selbst gemachter Hebel für die Heimtür, Feuer-Minispiel
  mit begründeter Reihenfolge. Der Server prüft Kartenklick, Hebel und Reihenfolge; das Anblasen der Glut ist reine Darstellung.
- Alternativen: alle Aufgaben neu nummerieren (hätte Spielstände, Abzeichen und Chat-Freigabe verschoben).
- Folgen: Alte Spielstände überspringen die eingefügte Aufgabe (`Server._is_story_past`). Das gilt auch für künftig eingefügte Hauptaufgaben.

## E-078: Neue Spielerinnen und Spieler kommen am Bahnhof an, die Welt erscheint erst fertig
- Datum: 2026-12-25
- Entscheid: Ladebild bis die nahe Landschaft steht, kurze Einleitung, Start am Bahnhof mit Blick aufs Dorf, Tastenhinweise einzeln statt
  einer langen Zeile. Die Szene wird im Hauptthread in kleinen Schritten gelesen.
- Alternativen: `ResourceLoader.load_threaded_request` (beim Testen blieb der Start in 1 von 12 Läufen hängen, Ursache nicht gefunden);
  den Startplatz in `main.tscn` verschieben (fast alle Tests und die Rücksetzung nach einem Sturz hängen daran).
- Folgen: Der Start dauert bis zur fertigen Welt etwa 8 Sekunden (Entwickler-PC). Der alte Platz vor dem Pfadiheim bleibt für Stürze und Tests.

## E-079: Schärfe für 2K und 4K: mehr Struktur in der Nähe, FSR 2 statt aller Bildpunkte
- Datum: 2026-12-25
- Entscheid: Flache Zeichen (Karte, Logos) sind Vektorgrafik, gemalte Icons werden aus den Quellen grösser gerechnet. Nahe Flächen bekommen
  eine feine zweite Lage im Shader, Wege und Wiesen wiederholen sich nicht mehr sichtbar. Auf grossen Bildschirmen füllt FSR 2 auf.
- Alternativen: alle gemalten Bilder als Vektoren (Malerei wird dabei flach und verliert Details); überall zehnmal so viele Dreiecke und
  Bildpunkte (4K lief schon vorher nur mit 43 Bildern pro Sekunde).
- Folgen: 4K läuft schneller als vorher, Full HD etwas langsamer. Beim Laufen ist das aufgefüllte Bild etwas weicher als im Stehen.
  Bodentexturen, runde Abzeichen und Figuren sind durch ihre Quellen begrenzt.

## E-080: Beschädigte Spielstände werden aus Kopie und Journal gerettet, nie überschrieben
- Datum: 2026-12-25
- Entscheid: Jede Datei behält ihre Vorversion (`.bak`). Beim Lesen gilt die neuste heile Kopie, die Buchungen seither kommen aus dem
  Journal-Archiv dazu. Die tägliche Sicherung umfasst alle Dateien und lässt sich per Startbefehl zurückspielen. Ohne heile Kopie
  speichert das Spiel nichts, ein reiner Server beendet sich.
- Kontext: Eine beschädigte Datei galt als leer und wurde überschrieben. Konten und Abteilungen fehlten in den Sicherungen. Nach einem
  Absturz verloren Mitspieler, was seit dem letzten Speichern (bis 60 s) dazugekommen war.
- Alternativen: SQLite (sicherer beim Schreiben, aber neue Abhängigkeit und nicht mehr von Hand lesbar; bleibt für später im Konzept);
  häufiger ganz speichern (mehr Last, löst beschädigte Dateien nicht).
- Folgen: Doppelter Platz pro Datei. Wer eine einzelne Datei absichtlich löscht, bekommt sie aus der Kopie zurück; zum Neuanfangen den
  ganzen Ordner löschen.

## E-081: Keine Altersgruppen, Moderation zurückgestellt
- Datum: 2026-12-25
- Entscheid (Entwickler): Das Spiel fragt kein Alter und keine Altersgruppe ab, alle haben dieselben Einstellungen. Moderationswerkzeuge
  werden vorerst nicht gebaut. Ersetzt den Punkt Altersgruppe in der Entscheidung zum freien Chat und in E-031.
- Folgen: Filter, Stummschalten, Blockieren und Melden gelten für alle gleich. Privatnachrichten bleiben weg, bis Moderation wieder ansteht.

## E-082: Das Konto hängt am Ausweis des Servers, nicht an seiner Adresse
- Datum: 2026-12-25
- Entscheid: Jeder Server hat ein Schlüsselpaar in `server.json`. Beim Beitreten unterschreibt er eine zufällige Frage des Clients, der
  daraus die feste Kennung kennt und den passenden Zugangsschlüssel sendet. Einträge alter Profile (nach Adresse) gelten weiter, bis
  sie beim ersten Beitreten übernommen sind.
- Kontext: Mit einer neuen IP-Adresse bekamen alle ein neues Konto, der alte Stand war nicht mehr erreichbar.
- Alternativen: eine blosse Nummer als Kennung (jeder könnte sie nachmachen und Zugangsschlüssel einsammeln); Konten mit Passwort
  (Konzept: kein Login-Zwang).
- Folgen: `server.json` ist geheim. Host, Server und Mitspieler brauchen dieselbe Spielversion. Die Verbindung selbst ist weiterhin
  unverschlüsselt.

## E-083: Was nicht in den Rucksack passt, kommt in die persönliche Truhe
- Datum: 2026-12-25
- Entscheid: Jede Person hat eine Truhe (200 Plätze), erreichbar an jeder Truhe im Tal. Belohnungen, Geschichts-Gegenstände und Fische, die
  nicht in den Rucksack passen, landen dort. Für sie wächst die Truhe notfalls über 200 Plätze hinaus.
- Kontext: Bei vollem Rucksack gingen Belohnungen verloren, auch Lagerbuch und Halstuch; damit konnte die Geschichte stehen bleiben.
- Alternativen: Briefkasten mit Abholfrist (ein Ort mehr, Verfall widerspricht den Designregeln); Aufgabe erst mit Platz abschliessen
  (unterbricht mitten im Gespräch).
- Folgen: Aufgaben und Rezepte zählen nur den Rucksack. Alte Spielstände bekommen eine leere Truhe.

## E-084: Steuerung einstellbar, Tasten tauschen statt doppelt belegen
- Datum: 2026-12-25
- Entscheid: Mausempfindlichkeit, Drehtempo, Hoch/Runter umkehren und alle Tasten sind einstellbar, gespeichert pro Computer. Eine
  vergebene Taste tauscht die beiden Aktionen. Texte nennen Tasten über `{key:aktion}`.
- Alternativen: doppelte Belegung mit Warnung erlauben (Aktionen stören sich); Gamepad-Knöpfe auch umbelegen (später, falls gewünscht).
- Folgen: Esc, Mausklicks, Mausrad und Gamepad-Knöpfe bleiben fest.

## E-085: Beim Beitreten müssen Spielversion und Stand passen
- Datum: 2026-12-25
- Entscheid: Der Server meldet Version und Prüfsumme des Stands als einfaches Datenpaket. Passt es nicht, trennt der Client mit einer Meldung.
- Kontext: Verschiedene Fassungen warteten beim Beitreten vergeblich. Die Versionsnummer allein genügt nicht, solange alle den Stand aus
  Git holen und sie selten erhöht wird.
- Alternativen: Meldung als RPC (versteht sich gerade bei verschiedenen Fassungen nicht); nur die Versionsnummer vergleichen.
- Folgen: Host und Mitspieler brauchen denselben Stand (gelockert in E-176). Reine Zahlen in `data/` dürfen abweichen, dort gilt der Server.

## E-086: Uniformfarben pro Stufe und ein Dialog für die eigene Figur
- Datum: 2026-12-25
- Entscheid (Entwickler): Das Pfadihemd hat pro Stufe eine Farbe: Wolfstufe türkisblau, Pfadi- und Piostufe beige, Piostufe zusätzlich rot
  mit eigenem Muster, Roverstufe grün. Beim ersten Start gestaltet jede Person ihre Figur in einem Dialog.
- Umsetzung: Ein Shader färbt das vorhandene Hemd, Farben stehen in `data/looks/uniforms/`. Die Wahl ist frei und nur Aussehen. Damit kann
  man auch die Wolfstufe tragen; als Spielinhalt bleiben Wölfe eine NPC-Gruppe (E-007).
- Alternativen: ein Hemd pro Stufe als eigenes Kleidungsstück (zehn Netze und Texturen statt zwei, neue Farben nur mit Blender);
  Uniform an verdiente Abzeichen binden (niemand könnte frei wählen).
- Folgen: Die Kleider-Textur ist doppelt so breit (4096 × 2048) und hat neu Normalen; das kostet rund 16 MB mehr Grafikspeicher, einmal für alle Figuren.
  Budget der angezogenen Figur: 15'500 statt 15'000 Dreiecke. Host und Mitspieler brauchen dieselbe Fassung (E-085).

## E-087: Spielfigur mit modellierten Körperteilen und feinen Oberflächen
- Datum: 2026-12-25
- Entscheid (Entwickler): Die Spielfigur soll menschlicher und viel feiner aussehen; nicht jedes Detail muss einstellbar sein.
- Umsetzung: Gesicht, Ohren, Hals, Arme, Hände, Beine und Füsse sind als Formen modelliert (`tools/blender/lib/player_sculpt.py`), Haare
  bestehen aus einzelnen Strähnen. Poren, Webmuster und Maschen kommen aus kleinen Kacheln, die sich im Shader wiederholen. Der
  Gesichts-Atlas hat viermal so viele Bildpunkte (4096 × 2048).
- Alternativen: noch grössere Texturen statt Kacheln (vielfacher Grafikspeicher für dieselbe Feinheit); fertige Figuren kaufen
  (anderer Stil, Lizenzen, eigene Kleider passen nicht).
- Folgen: Die Figur im Standard-Aussehen hat rund 81'000 statt 15'500 Dreiecke, `player.glb` rund 34 statt 8 MB. Budget: 90'000, mit den
  aufwendigsten Teilen 135'000. Fernstufen macht der Import. Zwölf Figuren kosteten auf dem Entwicklungs-PC rund 0,65 ms pro
  Bild; auf einem schwachen PC ist es nicht gemessen. Die Leute im Dorf behalten die einfacheren Figuren, Hände und Ohren siehe E-088.

## E-088: Leute im Dorf mit modellierten Händen und Ohren
- Datum: 2026-12-25
- Entscheid (Entwickler): Die Leute im Dorf bekommen feinere Hände und Ohren, die Spielfigur bleibt unverändert.
- Umsetzung: `person.py` nimmt Hand und Ohr aus `player_sculpt.py`, mit weniger Dreiecken (Hand 2'400, Ohr 1'000 je Seite), und
  streckt sie auf die Masse jeder Figur. Die Hautfarbe kommt vom Handrücken und vom Ohr im Konzeptblatt.
- Alternativen: die Leute auf den Körper der Spielfigur umstellen (alle Gesichter und Kleider neu, verliert den Stil der Blätter).
- Folgen: Eine Figur hat 14'000 bis 15'900 Dreiecke, das Budget steigt von 10'000 auf 16'000. Gesichter und Kleider bleiben gemalt.

![Hände und Ohren der Leute](../grafik/figuren_ergebnis/leute_nah.jpg)

## E-089: Knoten werden mit echten Seilwegen gezeichnet, nicht mit Bildern
- Datum: 2026-12-25
- Entscheid: Jedes Seil eines Knotens hat einen Weg mit Höhe. Das Brett zeichnet daraus drüber, drunter und hinter der Stange. Ein Test
  vergleicht jede Kreuzung mit dem echten Knoten.
- Kontext: Das alte Brett verband frei gesetzte Punkte mit einer Linie. Daraus entstand kein richtiger Knoten, die Anleitung war falsch.
- Alternativen: Fotos oder Zeichnungen aus dem Netz (Rechte, kein Mitmachen); eigene Fotos pro Schritt (viel Aufwand, nicht prüfbar).
- Folgen: Ein neuer Knoten braucht einen Weg in `tools/data/make_knot_data.py` und seine Kreuzungsfolge im Test.

## E-090: Die Pfadikrawatte trägt einen Freundschaftsknoten
- Datum: 2026-12-25
- Entscheid (Entwickler): Das Halstuch ist mit dem Freundschaftsknoten gebunden statt mit einem Lederring, und man lernt ihn an der
  Knotentafel.
- Umsetzung: `scarf_knot.py` modelliert den Knoten nach einem Foto des echten Knotens (vorne verflochtenes Viereck, hinten ein Kreuz), für
  die Spielfigur und alle sechs Leute mit Halstuch. Auf dem Brett ist er der vierte Knoten, nach dem Mastwurf: So bleibt die Aufgabe «Knotenkunde»
  gleich lang. Wer spätere Knoten schon kann, behält sie offen.
- Folgen: Neun Knoten; «Knotenkönig/in» und «Alle Knoten der Knotentafel können» verlangen neun statt acht, schon erhaltene Abzeichen
  bleiben. Budget NPC 16'500 statt 16'000 Dreiecke (Eule 16'374).

![Freundschaftsknoten am Halstuch](../grafik/figuren_ergebnis/freundschaftsknoten.jpg)

![Freundschaftsknoten an der Knotentafel](../grafik/figuren_ergebnis/freundschaftsknoten_brett.jpg)

## E-091: Die echten Abzeichen der PBS sind im Spiel
- Datum: 2026-12-25
- Entscheid (Entwickler): Wolf- und Pfadistufe zeigen die echten Abzeichen, die Erlaubnis dafür ist vorhanden. Das ersetzt den Bildteil von E-075.
- Umsetzung: `tools/textures/build_stage_badges.py` schneidet 24 und 25 Spezabzeichen aus den Vorlagen in `documentation/grafik/abzeichen/`. Die
  sechs Etappen sind nach den echten nachgezeichnet. Liegt dort ein Foto wie `wolf_etappe_3.jpg`, nimmt das Skript dieses.
- Folgen: Die Ausnahme gilt nur für Abzeichen, nicht für Logos. Vor einer Veröffentlichung die Erlaubnis schriftlich ablegen. Pio und Rover behalten
  eigene Zeichnungen.

## E-092: Lindwil ist das Übungsgelände, danach geht die Welt auf
- Datum: 2026-12-25
- Entscheid (Entwickler): Das Tannental verlässt man erst nach der Ausbildung (Kapitel 1 mit der neuen Aufgabe 1.6).
- Umsetzung: `GameWorld` hält Figuren in der Ausbildung 500 m um die Mitte, der Server rechnet mit. Eine Anleitung in fünf Karten erklärt den Anfang.
- Alternativen: eigene kleine Tutorial-Karte (doppelte Arbeit, Lindwil wäre kein Treffpunkt mehr); nur ein Hinweis ohne Grenze (Neue verlaufen sich).
- Folgen: Neue können Freunden erst nach der Ausbildung in andere Dörfer folgen. Alte Spielstände betrifft es nicht.

## E-093: Vereinsleben in jedem Dorf statt nur in Lindwil
- Datum: 2026-12-25
- Entscheid: Jedes Dorf hat Feuerstelle, Übungsposten, Vereinstafel und Knotentafel sowie Platz für bis zu 4 Pfadiheime. Eine Abteilung gründet man schon
  nach Kapitel 1. Das Falkennest bleibt Übungsheim und Treffpunkt.
- Folgen: Lager plant man überall, aufgebaut werden sie weiter auf der Lagerwiese. Lagerfelder in den Dörfern wären ein eigener Schritt.

## E-094: Kurse am Übungsposten statt nur Wissensfragen
- Datum: 2026-12-25
- Entscheid: Erste Hilfe, Übermitteln und Draussen sein sind 19 Kurse mit Schritten zum Mitmachen. Inhalte nach den Themen von thilo.scouts.ch, Texte und
  Zeichnungen selbst gemacht.
- Folgen: Neuer Datentyp `LessonData`, Quest-Ziel `lesson:<id>`. Die Texte zur Ersten Hilfe vor einer Veröffentlichung fachlich prüfen lassen.

## E-095: Knotentafel mit 15 Knoten und 5 Bünden, frei nach Vorwissen
- Datum: 2026-12-25
- Entscheid (Entwickler): Namen und Auswahl nach dem Spieltest, der Kreuzbund richtig übers Kreuz.
- Umsetzung: Ein Knoten verlangt nur, worauf er aufbaut (`needs`), nicht mehr alle davor. Stangen können gekreuzt, parallel oder als Dreibein liegen.
- Folgen: «Knotenkönig/in» verlangt 20 statt 9, schon erhaltene Abzeichen bleiben.
- Nachtrag 2026-12-26 (Entwickler): Bei der Brezel ist der zweite halbe Schlag gegengleich zum ersten: zuerst hinter dem langen Seil durch, dann vorne
  darüber. Das gilt überall, wo abgebrezelt wird (auch bei den Bünden und beim Spanner).

## E-096: Frei bauen und lagern statt fester Flächen
- Datum: 2026-12-25
- Entscheid (Entwickler): Keine fest definierten Bauflächen. Ersetzt die öffentlichen Bauzonen (E-046) und die vier Lagerfelder (E-069) und
  den Schluss von E-093.
- Umsetzung: `BuildRules` prüft Gelände, Wege, Wasser, Dorfplan, Spielobjekte und Nachbarn, gleich für Vorschau und Server. Der Lagerplatz ist
  ein Bau (`lagerplatz`), den man selbst setzt; `CampGround` stellt ihn auf und packt ihn ein, `CampState.place` merkt sich den Ort. Abteilungen
  bauen mit einem Haken im Baumenü überall.
- Alternativen: Lagerfelder in jedem Dorf (wieder feste Flächen); gar keine Regeln (Wege und Aufgaben würden zugebaut).
- Folgen: 30 Bauten pro Person als Obergrenze statt 8 in Zonen. Heime blieben hier noch an Dörfer gebunden, seit E-097 nicht mehr.

## E-097: Eigenheim und Pfadiheim überall im Land
- Datum: 2026-12-25
- Entscheid (Entwickler): Heime stehen frei, wo das Gelände passt, auch im Tannental. Dorf, Strassenanschluss und Obergrenze pro Dorf (E-066, E-093)
  sind keine Bedingung mehr. Der Lagerplatz darf 5 m statt 3 m Höhenunterschied haben.
- Umsetzung: `HomeRules` prüft neu auch Figuren, Laufwege, Schlucht, Pflaster, Häuser und Bauten samt der Böschung von 6 m. Der Weg zur Strasse
  entsteht, wenn eine in 70 m Umkreis liegt. Orte der endlosen Geschichte weichen Grundstücken aus (`StorySites.place_of`).
- Alternativen: Heime nur in Dörfern lassen (feste Flächen durch die Hintertür); im Tannental sperren (gerade dort beginnt das Spiel).
- Folgen: Weiterhin ein Heim pro Person und Abteilung. Auf einem Server mit vielen Leuten kann es im Tannental eng werden; dann `plot_gap`
  erhöhen.

## E-098: Objekte nur auf öffentlichem Land, im eigenen Verein und beim Eigenheim
- Datum: 2026-12-25
- Entscheid (Entwickler): Bauten stehen nur auf öffentlichen Flächen, bei der Abteilung, der man beigetreten ist, und beim eigenen Eigenheim.
- Umsetzung: `BuildRules` prüft den Besitzer der Fläche, gleich für Vorschau und Server. Auf einem Grundstück gehört der Bau zum Heim. Neu gehen
  dort auch Sitzbank, Feuerstelle und die übrigen Bauten; vorher war es nur mit Heim-Teilen möglich. Lagerbauten bleiben draussen.
- Folgen: Umziehen und Aufgeben verlangen, dass diese Bauten vorher abgebaut sind.

## E-099: Reiten mit eigenen Pferden, Miete und Reitbeteiligung
- Datum: 2026-12-26
- Entscheid (Entwickler): Richtiger Reitmodus, Pferde kaufen, mieten, pflegen und zur Reitbeteiligung ausschreiben, ein Stall in jedem Dorf, mindestens
  40 Stücke Zubehör, Pferde realistischer und viel feiner.
- Umsetzung: `HorseService` auf dem Server entscheidet alles; das Angebot der Ställe folgt aus ihrer Kennung und wird nicht gespeichert. Pflege nimmt nur
  durch gerittene Meter ab, nie durch Zeit (kein Verfall bei Abwesenheit). Beiträge fallen nur an Tagen an, an denen man reitet. Auf ein Inserat
  meldet sich nach einer Weile jemand aus dem Dorf, damit es auch allein funktioniert. Das Pferd ist aus Körperformen neu gebaut (Budget 30'000
  Dreiecke), Fell und Zeichnung rechnet ein Shader.
- Alternativen: Pferd als blosses Fahrzeug ohne Pflege (verfehlt den Wunsch); Pflege nach Uhrzeit (Zwang, täglich zu spielen).
- Folgen: Der `WildPlanner` hält pro Dorf eine ebene Fläche für den Stall frei; Bauten und Heime halten Abstand. Ein Heim aus einem alten Spielstand
  kann im Weg stehen. `horses` ist neu im Spielstand der Welt, `tack` beim Konto; alte Spielstände laden weiter.

## E-100: Profil Ultra mit gescannter Natur, ab RTX 3060 und nur auf dem PC
- Datum: 2026-12-26
- Entscheid (Entwickler): Ultra soll bei der Umgebung in Richtung ARK gehen, mit viel mehr Details und Shadern. Dafür darf es eine RTX 3060 verlangen und
  fehlt auf Android.
- Umsetzung: Bäume, Büsche, Farn, Gras und Steine aus Scans von Poly Haven (CC0), dazu Unterholz, räumliche Wolken, Spiegelungen, Pfützen, Bodenrelief und
  neues Licht. Alles hängt an Werten im Grafikprofil; die übrigen Profile behalten den gemalten Stil (E-034).
- Alternativen: Nur die Regler von Ultra hochdrehen (kaum sichtbar); den Stil überall wechseln (zu schwer für Android und schwache PCs).
- Folgen: Rund 115 MB mehr im Projekt. Ultra und die übrigen Profile sehen deutlich verschieden aus. Standorte und Kollision bleiben gleich, darum
  können alle zusammen spielen. Im Wald sind es auf der RTX 3060 seit E-101 rund 70 Bilder pro Sekunde
  ([Umgebung im Profil Ultra](../grafik/ultra-umgebung.md)).

## E-101: 60 Bilder pro Sekunde, alles einstellbar, Shader vorbereitet – und weiterhin Godot
- Datum: 2026-12-26
- Entscheid (Entwickler): 60 Bilder pro Sekunde genügen, wichtig ist ein ruhiger Lauf. Jede Grafik-Einstellung ist einzeln wählbar, Profile sind nur Vorgaben.
  Shader dürfen nicht erst im Spiel übersetzt werden. Der Entwickler will gewarnt werden, wenn ein Wechsel der Engine sinnvoll wird.
- Umsetzung: Bildratengrenze 60, an den Bildschirm angepasst; Einstellungen aus `data/balancing/graphics_options.tres`; `ShaderWarmup` hinter dem Ladebild;
  neue Zonen kommen über viele Bilder verteilt in die Welt ([Grafikprofile](grafikprofile.md)).
- Engine: Es bleibt bei Godot. Unreal liefe nicht von selbst flüssiger: Gebremst haben Menge und Aufbau unserer Szenen, und das liess sich beheben. Ein
  Wechsel hiesse, Spiellogik, Netzwerk, Oberfläche und Tests neu zu schreiben.
- **Warnzeichen für einen Wechsel.** Trifft eines zu, wird es dem Entwickler von sich aus gemeldet:
  1. Ultra oder «Hoch» fällt auf der Zielkarte unter 60 Bilder pro Sekunde, und Sparen bei Dreiecken, Schatten und Dichte hilft nicht mehr.
  2. Das Ziel wird Fotorealismus bis zum Horizont (Film-Modelle ohne eigene Detailstufen, wie mit Nanite und Lumen in Unreal), und Android sowie schwache
     PCs fallen weg.
  3. Die Welt wird so gross oder voll, dass Godots Grenzen greifen (65'536 Zeichenblöcke gleichzeitig, Positionen über etwa 8 km vom Ursprung).
  4. Viel mehr Personen in einer Welt, als ein Godot-Server trägt (geplant sind kleine Gruppen).
  5. Eine nötige Plattform oder Funktion fehlt in Godot, und kein vertretbarer Umweg ist in Sicht (z. B. Konsolen ohne Partnerfirma).
  6. Ein Fehler der Engine blockiert uns, und mehrere Godot-Versionen beheben ihn nicht.
- Folgen: Vor einem Wechsel immer zuerst einen kleinen Versuch (eine Waldszene, eine Mechanik) in der anderen Engine bauen und messen.

## E-102: Einladungscode und verschlüsselte Verbindung
- Nachtrag: Seit E-175 hat jede Person ein Passwort, und nach dem Code fragt das Spiel erst, wenn der Server einen verlangt.
- Datum: 2026-12-26
- Entscheid: Neue Leute brauchen einen Einladungscode, wer schon ein Konto hat, nie. Die Verbindung läuft über DTLS.
- Umsetzung: `ServerAccess` (ein Code pro Server, 8 gut lesbare Zeichen, `access.json`), Prüfung vor dem Anlegen des Kontos, ein Versuch pro
  Verbindung. DTLS mit selbst erstelltem Zertifikat, neu bei jedem Start.
- Alternativen: Kontosperren und Einladungen pro Person (gehört zur zurückgestellten Moderation); Passwort pro Person (Login-Zwang).
- Folgen: Der Code ist von Anfang an eingeschaltet, der Host kann ihn ausschalten. Ältere Fassungen können nicht mehr beitreten.

## E-103: Dauerbetrieb mit Skript statt Windows-Dienst
- Datum: 2026-12-26
- Entscheid: `server/run_server.ps1` überwacht den Server: Neustart nach Absturz oder Stillstand, Aufgeben nach mehreren Abbrüchen kurz nach dem Start.
- Umsetzung: Zweite Kopie mit `BackupMirror` (Thread, erst vollständig, dann tauschen). Sauberes Beenden über `stop.txt` (`ServerWatch`), weil
  ein Programm ohne Fenster unter Windows kein Signal bekommt. eCamp-Datenbank täglich mit `pg_dump`.
- Alternativen: Windows-Dienst (braucht ein Zusatzprogramm); Docker (Server-Export wartet auf Ansage).
- Folgen: Das Skript läuft nur unter Windows. Für Linux kommt es mit dem Server-Export.

## E-104: Kleingruppen, Kalender, Abstimmungen und zweite Zustimmung

- Datum: 2026-12-26
- Entscheid: Das Vereinsleben kommt in eine eigene Klasse (`DepartmentLife`) neben dem Register. Alles liegt in der Datei der Abteilung.
- Ziele der Kleingruppen zählen die vorhandenen Fortschrittszähler (`count_stats`), ohne Zeitlimit und ohne Rangliste.
- Termine laufen in echter Zeit (man verabredet sich zum Spielen), der Gruppentag in Spielzeit.
- Ein Ja zu einem Bau ist eine einmalige Bauerlaubnis für alle Mitglieder. Damit können auch Mitglieder ohne Rolle etwas anstossen.
- Geld ausgeben braucht zwei Personen, ausser im Wochenbudget der Materialverantwortung. Kleine Abteilungen blockiert das nicht:
  Nach 24 Stunden bestätigt man selbst, wenn sonst niemand Aktives zustimmen kann.
- Auflösen löscht nichts: Bauten gehen an alle, Heim und Lager müssen vorher leer sein.
- Alternativen: Batzen frei auszahlen (lädt zum Missbrauch ein); Abstimmung mit Mindestbeteiligung (blockiert bei Ferien).
- Folgen: Abteilungsabzeichen, Partnerschaften und Phasen bleiben für später.

## E-105: Spiegelsee im Tannental, Kanu nach dem Vorbild des Reitens

- Datum: 2026-12-26
- Entscheid: Der Spiegelsee liegt im Nordwesten des bestehenden Tannentals, am Fuss des Grauhorns, und benutzt die Modelle vom Birkensee.
- Entscheid: Wer steuert, bewegt die eigene Figur; das Kanu hängt daran. Die zweite Person folgt dem Kanu. Der Server prüft Tempo, Plätze und Bojen.
- Mieten werden nicht gespeichert: Ein Kanu ist geliehen, 10 Batzen sind kein Verlust, und nach einem Neustart liegt nichts herum.
- Alternativen: Kanu als eigener Körper auf dem Server (ruckelt bei Verzögerung); Spiegelsee im offenen Land (zu weit weg für neue Spielende).
- Folgen: Wer genau dort frei gebaut hat, findet seinen Bau am Ufer oder im See. Vor der Alpha ist das vertretbar.

## E-106: Sammelgüter, die es nur in ihrem Gebiet gibt; keine nachgegründeten Dörfer

- Datum: 2026-12-26
- Entscheid: Fünf neue Streuschichten mit `HarvestData`: Schilf (alle Seen), Tannzapfen (Wälder), Heublumen (Alp Sonnenegg), Bergkristall
  (Tannbachschlucht), Harz (Nebeltal). Jedes hat ein Rezept: Schilfmatte, Zapfenkranz, Heublumentee, Kristallanhänger, Harzfackeln.
- Entscheid: Keine geschützten Pflanzen beim Namen. Beim Schilf sagt der Text, dass man nur wenig nimmt.
- Entscheid: «Neue Dörfer, wenn alle voll sind» entfällt. Seit E-097 stehen Heime frei im Gelände, ein Dorf kann also nicht mehr voll werden.
- Folgen: Ein Grund, die Gebiete wieder zu besuchen. Alles wächst nach, nichts läuft ab.
- Nachtrag 2026-12-27: Im dichten Unterholz fand man die Tannzapfen nicht. Rund um kleine Sammelstellen wächst darum keine Zier mehr
  (`keeps_free` in der Streu-Schicht); die Zapfen sind grösser und heller. Gilt in allen Profilen.

## E-107: Fotos bleiben auf dem eigenen Computer

- Datum: 2026-12-26
- Entscheid: Der Fotomodus speichert Bilder in `user://photos/`. Sie gehen nie an den Server und lassen sich im Spiel nicht verschicken.
- Entscheid: Das Programm meldet dem Server nur die Tierarten im Bild. Der Server prüft, ob sie dort leben und ob es ihre Tageszeit ist.
- Begründung: Bilder zu teilen brauchte Moderation und Speicherplatz; Tiere bewegt ohnehin jedes Programm selbst (E-053).
- Folgen: Fotowettbewerb und Lagerbuch-Fotos aus dem Konzept (3, 4) gibt es nicht im Spiel. Höchstens 100 Bilder, gelöscht wird nur von Hand.

## E-108: Bedienungshilfen und Rückmeldungen ohne fremden Dienst

- Datum: 2026-12-26
- Entscheid: Ein Autoload `Accessibility` hält Schriftgrösse, «Entspannte Minispiele» und umgeschaltete Haltetasten. Die Schrift wächst über
  `content_scale_factor` des Fensters, darum wachsen Knöpfe und Abstände mit.
- Entscheid: «Entspannt» ändert nur Tempo und Zeitfenster. Belohnung und Ziele bleiben gleich.
- Entscheid: Farben sind nie das einzige Zeichen: Mitspieler sind auf der Minikarte Rauten, der gute Bereich beim Angeln hat Randstriche.
- Entscheid: Rückmeldungen schreibt der Server in `feedback.jsonl` im Speicherordner, ohne Name und Konto. Der Datenfilter prüft den Text.
- Alternativen: Formular im Web (fremder Dienst, Datenschutz).
- Folgen: Wer den Server betreibt, liest die Datei selbst. Beim Solo-Spiel liegt sie auf dem eigenen Computer und muss von Hand geschickt werden.

## E-109: Sparen beim Zeichnen nur einmal lösen (Fassung aus E-100/E-101)

- Datum: 2026-12-26
- Anlass: Zwei Arbeiten haben gleichzeitig Gras und Baumschatten sparsamer gemacht: eine für alle Profile, die andere zusammen mit der gescannten
  Natur in Ultra. Beide Lösungen greifen an denselben Stellen ein.
- Entscheid: Es gilt die Fassung aus E-100/E-101 (Dichtestufen in `GroundCover`, `simple_tree_shadows`, `PlantBlocks`). Eigene Flecken von 8 m und
  `detailed_shadow_distance` entfallen.
- Behalten: die Messung `--nur=leistung` in der Bildertour.
- Alternativen: beide Lösungen verbinden (doppelte Stufen, schwer zu verstehen).

## E-110: Flüssig rennen – Unbewegliches wird nicht interpoliert, Teures entsteht im Hintergrund oder gar nicht

- Datum: 2026-12-27
- Anlass: Beim Rennen ruckelte das Spiel stark, die Grafikkarte hatte dabei noch Luft. Gemessen mit `tests/run_probe.tscn` (Ultra, RTX 3060, Tempo eines
  Pferdes): 153 von 1553 Bildern dauerten länger als 25 ms.
- Ursache: Die Physik-Interpolation des Projekts galt auch für Bäume und Boden. Jeder neue Node kostete dadurch rund 0,4 ms; das allein belegte ein
  Drittel des Hauptthreads. Dazu kam das Bauen der Nodes einer Zone im Hauptthread (rund 20 ms am Stück).
- Entscheid: Alles, was sich nie bewegt, bekommt `PHYSICS_INTERPOLATION_MODE_OFF` (`WorldStreamer.STILL`). Neue unbewegliche Dinge in der Welt auch.
- Entscheid: Die Nodes einer Landschaft baut der Hintergrund-Thread, der Hauptthread hängt sie nur ein.
- Entscheid: Kollision von Boden und Stämmen nur bis `COLLISION_DISTANCE` (200 m), nahe Baumstufen nur bis `NEAR_TREES_DISTANCE` (160 m).
- Entscheid: Während man spielt, rechnen höchstens 2 Threads an Zonen (hinter dem Ladebild 4).
- Entscheid: In Ultra sind nahe Bäume in Stücke von 32 m geteilt, ihr Fernbild bleibt bei 64 m. Vorher stand ein Baum direkt vor der Kamera oft in der
  vereinfachten Form da. Das Fernbild bleibt sichtbar, bis die nahen Bäume da sind; sonst wäre beim Nachladen ein Loch im Wald.
- Alternativen: alle Zonen vorab berechnen und mitliefern (rund 1 GB, bei jeder Änderung der Welt neu); C++-Erweiterung für das Gelände (erst nötig, wenn
  das hier nicht reicht, siehe E-101); alle Bäume in 32-m-Blöcken (5300 statt 3300 Zeichenaufrufe, ruckelte wieder).
- Folgen: 2 von 1441 Bildern über 25 ms auf derselben Strecke, das längste 30 statt 67 ms. Wer auf Kollision weit weg vom Spieler angewiesen ist, muss `height_at()` benutzen.

## E-111: Server nur über die Kommandozeile, dafür «Spiel verlassen»

- Datum: 2026-12-27
- Anlass: Wer im Startmenü «Spiel für andere öffnen» wählte, kam nicht mehr ins Startmenü zurück und konnte weder die Figur dort ändern noch den
  Server wechseln, ohne das Programm zu beenden.
- Entscheid (Entwickler): Der Knopf fällt weg. Server starten mit `--server` oder `--host` (oder `server/run_server.ps1`).
- Entscheid: Das Pausenmenü hat «Spiel verlassen». Es wechselt ins Startmenü; SaveSession speichert dabei wie beim Beenden. Das Startmenü trennt danach
  die Verbindung und leert `Server` und `Client` (`reset()`), damit kein alter Stand ins nächste Spiel gerät.
- Entscheid: Die Kommandozeile gilt nur beim Programmstart. Sonst ginge es mit `--solo` oder `--join` sofort wieder los.
- Folgen: Neue Zustände in `Server`, `Client` oder ihren Diensten müssen in `reset()` geleert werden. Test mit echten Szenenwechseln:
  `tests/leave_probe.tscn`, läuft in `run_all.ps1` mit.

## E-113: Schöne Grafik in Hoch, Ultra und Max, vereinfachte nur in Mittel und tiefer

> Die Masse der Spielfigur sind ersetzt durch E-115.

- Datum: 2026-12-27 (E-111 und E-112 sind in anderen Arbeitszweigen vergeben)
- Anlass: Der Entwickler fand die Grafik «wieder stark verschlechtert». Verloren war nichts: Die gescannten Bäume gab es nur im Profil Ultra, eingestellt war
  «Hoch» mit den gemalten Pflanzen.
- Entscheid: Gescannte Natur, räumliche Wolken, Spiegelungen, Pfützen und Bodenrelief gehören zu «Hoch», «Ultra» und neu «Max». «Mittel» und tiefer bleiben
  gemalt und einfach. Die drei oberen Profile gibt es nur auf dem PC (`desktop_only`); auf Android ist der erste Start darum «Mittel».
- Entscheid: Natürliche Farben (`natural_colors`). Die gemalten Texturen sind bunter als echte Wiesen und Ziegel; der Shader dämpft sie in den oberen Profilen,
  statt dass jede Textur doppelt vorliegt.
- Entscheid: Ferne Bäume sind eine Fläche mit acht Ansichten und Relief statt zweier gekreuzter Platten (`far_tree.gdshader`).
- Entscheid: Die Spielfigur verlässt die Zeichentrick-Masse des Konzeptbilds: Kopf 8 % und Augen rund 20 % kleiner, Hals breiter, Haare mit feinen Spitzen.
- Alternativen: «Hoch» gemalt lassen und nur den Standard auf «Ultra» stellen (dann hätten schwächere Karten gar keine schöne Stufe); neue Texturen für alles
  (viel Handarbeit, doppelter Speicher).
- Folgen: «Hoch» bleibt auf der RTX 3060 überall über 85 Bildern pro Sekunde, weil es wie «Ultra» 810 Zeilen rechnet und FSR 2 auffüllt
  ([Messwerte](../grafik/ultra-umgebung.md#bildrate)). Diese Stufe war vorher in voller Auflösung etwas schärfer. Die Leute im Dorf sind weiterhin nach den gemalten Bildern gebaut und
  wirken neben der Umgebung noch wie Trickfiguren.

## E-114: Karten zum Drucken sind SVG-Dateien, gedruckt wird über den Browser

- Datum: 2026-12-27 (E-112 ist in einem anderen Arbeitszweig vergeben)
- Anlass: Der Morsebaum soll im Kurs zu sehen sein und als A6-Karte in die Tasche der Pfadiuniform passen.
- Entscheid: Eine SVG-Datei in `assets/print/` ist Vorlage für beides. Godot wandelt sie nicht um (`importer="keep"`), sonst fehlt das Original im
  fertigen Spiel. `PrintSheet` zeichnet daraus das Bild im Fenster und schreibt SVG und Druckseite nach `user://druck/`.
- Entscheid: Drucken öffnet die Druckseite im Browser, denn Godot kann nicht drucken. Die Seite enthält alles selbst und braucht kein Internet.
- Entscheid: Die Texte in der SVG sind Umrisse. Godot zeigt keinen SVG-Text an, und die Karte sieht so auf jedem Computer gleich aus.
- Alternativen: Grafik der Pfadi Lachen übernehmen (Rechte unklar, kein SVG); PNG (unscharf beim Drucken); PDF (im Spiel nicht anzeigbar).
- Folgen: Texte auf der Karte lassen sich nicht über `texte.csv` übersetzen; für andere Sprachen braucht es eine eigene Datei.

## E-115: Realistische Menschen und Häuser mit Foto-Oberflächen, für alle Profile dieselben Figuren

- Datum: 2026-12-27
- Entscheid (Entwickler): Häuser und Figuren sollen näher an ARK kommen. Alle Menschen (Spielfigur und Dorfleute) sind realistisch; Hoch und Ultra
  zeigen sie voll, schwächere Profile dieselben Figuren mit weniger Details. Freie Vorlagen dürfen dafür geladen werden.
- Ersetzt: den gemalten Stil der Figuren aus E-034, die Körper und Gesichter aus E-087 und die Figuren aus E-088. Kleider, Frisuren, Bewegungen
  und das Baukasten-Prinzip bleiben. Tiere, Gegenstände und Bausätze behalten ihren Stil (seit E-117 nicht mehr).
- Umsetzung Figuren: Körper und Gesichter rechnet MakeHuman (über die Blender-Erweiterung MPFB) einmal aus; das Projekt enthält nur das Ergebnis
  (`tools/blender/humans/bodies/`). `tools/blender/lib/human.py` überträgt Kleider und Haare aus dem Baukasten auf jeden Körper.
- Umsetzung Häuser: Putz, Bretter, Ziegel, Schiefer und Pflaster kommen aus Fotos (Poly Haven), mit gleichen Namen und gleicher Einteilung.
  Kein Haus-Modell wurde geändert. Der Shader legt Flecken, Regenspuren und Schmutz am Sockel darüber (`weathering`).
- Umsetzung schwache Profile: neuer Wert `figure_detail` im Grafikprofil, auch einzeln einstellbar.
- Haut unter den Kleidern entsteht nie: Weder Netz noch Bild davon kommen ins Spiel.
- Zusammen mit E-113: Dessen Kopfmasse entfallen, weil die Köpfe jetzt aus MakeHuman kommen; der Haar-Shader gilt für die Spielfigur weiter. Die
  gedämpften Farben (`natural_colors`) gelten nur für gemalte Texturen, Foto-Oberflächen haben `painted = 0`.
- Alternativen: fertige Figuren kaufen (eigene Kleider und Uniformen passen nicht); zwei Sätze Figuren, realistisch und gemalt (doppelte Arbeit bei
  jeder Änderung).
- Folgen: Eine Person im Dorf hat rund 43'000 bis 53'000 statt 16'000 Dreiecke, das Budget steigt auf 55'000. Die Bildrate blieb in Hoch und Ultra praktisch gleich
  ([Messung](../grafik/ultra-umgebung.md#bildrate)). Die Konzeptblätter der Dorfleute dienen nur noch als Vorlage für Kleidung und Farben.

![Leute im Dorf](../grafik/figuren_ergebnis/leute_realistisch.jpg)

## E-116: Haare, Kleider und Schuhe der Menschen aus Fotovorlagen

- Datum: 2026-12-27
- Entscheid (Entwickler): Die Menschen aus E-115 und ein zweiter Entwurf waren noch zu wenig realistisch; das Beste herausholen.
- Umsetzung: Körper und Haut aus E-115 bleiben. Die 20 Dorfleute tragen neu Haare, Kleider und Schuhe aus demselben freien MakeHuman-Paket (CC0) statt
  der Stücke aus dem Baukasten, dazu Bärte aus dünnen Schichten und Schürzen, die über die Kleider fallen. Die Farben bleiben frei wählbar.
- Spielfigur: 7 von 11 Frisuren kommen aus den Fotovorlagen, Locken, Zöpfe und Dutt bleiben aus Strähnen. Uniform und Kleider bleiben aus dem Baukasten, weil es dafür
  keine Vorlage gibt und die Farben der Stufen stimmen müssen.
- Haut: Das durchscheinende Licht ist schwächer; vorher hatte die Wange einen roten Fleck mit harter Kante.
- Verworfen: der zweite Entwurf (gemalte Kleider mit den Köpfen der Spielfigur, Commit `28e09ef`).
- Alternativen: Kleider von Hand modellieren (viel Arbeit pro Person, trotzdem weniger echt); fertige Figuren kaufen (siehe E-115).
- Folgen: Eine Person hat rund 27'000 bis 53'000 Dreiecke, das Budget von 55'000 bleibt.

![Alle Dorfleute](../grafik/figuren_ergebnis/leute_fotovorlagen.jpg)

## E-117: Ziel ist überall realistisch, alle Comic-Vorgaben gestrichen

- Datum: 2026-12-27
- Entscheid (Entwickler): Alle Anforderungen an einen Comic- oder stilisierten Look fallen weg.
- Ersetzt: E-034 (Zielbild Valheim / Breath of the Wild, vereinfachte Formen, gemalt wirkende Texturen) und in E-115 den Satz, dass Tiere, Gegenstände und Bausätze
  ihren Stil behalten.
- Neu gilt: Echte Proportionen, Oberflächen aus Fotos oder Scans, natürliche Farben. Schwächere Profile zeigen dasselbe Ziel mit weniger Details, keinen eigenen Stil.
- Unverändert: Bildrate (E-101), Budgets, Namen und Pivots der Teile, nur freie Vorlagen, kindgerechte Inhalte. Karte, Symbole und Abzeichen sind Grafik, keine Welt, und bleiben.
- Der Rest im alten Stil ist mit E-118 zum grössten Teil ersetzt; was noch fehlt, steht dort.
- Menschen: MetaHuman ist geprüft und möglich ([Prüfung](../grafik/metahuman-pruefung.md)). Entschieden in E-118: alle Menschen aus MakeHuman.
- Folgen: Der Aufwand für Inhalte steigt (Risiko 2). Warnzeichen 2 aus E-101 (Wechsel der Engine) trifft nicht zu, solange Android und schwache PCs Ziel bleiben und Modelle eigene
  Detailstufen haben.

## E-118: Alle Menschen aus demselben Generator (MakeHuman), alles übrige realistisch

- Datum: 2026-12-27
- Entscheid (Entwickler): Alle Menschen sollen vom gleichen Generator kommen. Zuerst werden Tiere, Gegenstände, Requisiten und Bauten verbessert, dann die Menschen so nah wie möglich an
  die Qualität von MetaHuman gebracht.
- Generator: MakeHuman, weil MetaHuman keine Kinder kennt und Spielfigur und Wölfe Kinder sind. Unreal und Zusatzprogramme braucht es damit nicht.
- Menschen: Haare und Bärte bestehen aus einzelnen Strähnen, die den Haaren auf der Fotovorlage folgen (`lib/human_strands.py`). Gesichtshaut in vierfacher Auflösung mit Poren,
  Lippenrillen und Falten je nach Alter. Augen mit gewölbter Hornhaut und eigener Augenfarbe je Person. Weiche Schatten an Kragen, Kinn und Falten stecken in den Eckenfarben.
- Tiere: Fell und Federn sind gerechnet statt gemalt (`lib/animal_coat.py`), in Hoch, Ultra und Max mit abstehendem Fell (`fur_layers`).
- Oberflächen: Holz, Rinde, Stein, Stoff, Seil, Metall und Leder sind gerechnet oder stammen aus Fotos, die schon im Projekt sind (`build_natural_surfaces.py`). Sie gelten für
  alle Gegenstände, Requisiten, Fahrzeuge, Bausätze und Gebäude. Runde Teile haben mehr Flächen (`finer` in `lib/prop_shapes.py`).
- Neue Downloads, Plugins oder Dienste: keine.
- Alternativen: MetaHuman für Erwachsene und MakeHuman für Kinder (zwei Stile nebeneinander); alle Menschen als MetaHuman (keine Kinder möglich).
- Grenze: Die Gesichter stammen weiter aus einem Hautbild mit wenig Auflösung, und es gibt keine Mimik mit Falten wie bei MetaHuman. Ganz gleich gut wird es damit nicht.
- Folgen: Die Budgets steigen, zum Beispiel Personen auf 72'000 und Gegenstände auf 6'000 Dreiecke (`data/art/polygon_budgets.tres`).
- Büsche, Blumen, Schilf, Zug und Heim-Möbel sind mit E-119 ersetzt; was noch fehlt, steht dort.
- Bildrate (RTX 3060, Full HD): Ultra 66 bis 103, Hoch 86 bis 146 FPS. Max liegt vor Personen bei 38 bis 62 ([Messung](../grafik/ultra-umgebung.md#bildrate)).

![Leute mit Strähnen](../grafik/figuren_ergebnis/leute_straehnen.jpg)
![Gegenstände](../grafik/gegenstaende_ergebnis/gegenstaende_realistisch.jpg)

## E-119: Pflanzen wachsen aus einzelnen Blättern, Weiches ist weich geformt

- Datum: 2026-12-27
- Entscheid: Der Rest aus E-118 wird ersetzt. Brombeeren, Wiesen- und Alpenblumen, Schilf, Springkraut und Seerosen bestehen in Hoch, Ultra und Max aus Stängeln, einzelnen Blättern,
  Blüten und Früchten statt aus gemalten Karten. Das gilt in allen Profilen auch für Sammelstellen, Blumenkisten, Beete und Topfpflanzen.
- Pflanzen: Blätter und Blüten sind gerechnet (`tools/textures/build_plant_parts.py`), Baupläne in `tools/blender/lib/grown_plants.py`. Streupflanzen haben drei Stufen für die Entfernung.
- Heim-Möbel: Polster, Kissen, Decken, Vorhänge, Fahnen, Kleider und Hängematte haben runde Kanten, Nähte und Falten (`lib/soft_shapes.py`) statt harter Quader.
- Zug: runde Front mit drei Scheiben, Dach mit Nähten und Lüftern, Drehgestelle mit Federn, Räder mit Spurkranz, gewölbte Puffer.
- Neue Downloads, Plugins oder Dienste: keine.
- Alternativen: Scans oder Fotos echter Pflanzen (Download nötig, meist zu viele Dreiecke); gemalte Karten behalten (von der Seite und von oben als Karten erkennbar).
- Folgen: Die Budgets steigen, zum Beispiel Orte auf 42'000, Heim-Dateien auf 120'000 und der Zug auf 28'000 Dreiecke (`data/art/polygon_budgets.tres`).
- Bildrate (RTX 3060, Full HD): Hoch 80 bis 117, Ultra 64 bis 91 FPS ([Messung](../grafik/ultra-umgebung.md#bildrate)).
- Farn an Bauten, Masken, Wandbilder und die Bilder auf Gegenständen sind mit E-120 ersetzt. Streupflanzen und Bäume in «Mittel» und tiefer bleiben gewollt einfacher.

![Gewachsene Pflanzen](../grafik/vegetation_ergebnis/gewachsene_pflanzen.jpg)
![Weiche Möbel](../grafik/bauten_ergebnis/heim_moebel_weich.jpg)

## E-120: Letzte gemalte Vorlagen ersetzt (Fische, Gitarre, Karte, Masken, Wandbilder)

- Datum: 2026-12-27
- Entscheid: Der Rest aus E-119 wird ersetzt. Diese Modelle tragen kein gemaltes Konzeptbild mehr.
- Fische: runder Körper, einzelne Flossen, plastische Augen; Schuppen und Muster sind gerechnet. Gitarre, Kompass und Kamera sind ganz geformt, mit Saiten, Bünden, Nadel und Objektiv.
- Karte: Die Wanderkarte zeigt das echte Tannental mit Höhenkurven, Wald, Wegen und Gewässern aus den Geländedaten.
- Heim: Masken aus Pappmaché als geformte Gesichter. In den Rahmen hängen Fotos aus dem Spiel selbst, die Eule ist einzeln gerechnet, die Talkarte gezeichnet. Fell am Boden mit Zotteln.
- Esswaren und Stoffe: Apfel, Brot, Zopf, Guetzli, Stoffrolle und die gebundenen Halstücher sind neu geformt, mit Farbe pro Punkt (`lib/food_shapes.py`).
- Farn an Bauten, Sammelstellen, Wegmarken und in Töpfen hat einzelne Wedel.
- Icons von Gegenständen ohne gemaltes Bild zeigen die heutigen Modelle.
- Der Datengenerator der Heime (`tools/data/make_heim_elements.py`) stimmt wieder mit den Daten überein. Vorher hätte ein Lauf 14 von Hand nachgeführte Einträge überschrieben.
- Neue Downloads, Plugins oder Dienste: keine.
- Alternativen: Fotos aus dem Internet (Rechte klären, passt nicht zum Tal); gemalte Bilder behalten (von nahem als Karton erkennbar).
- Folgen: Die Gitarre darf 8'000 Dreiecke haben (`data/art/polygon_budgets.tres`). Ändert sich das Gelände stark, muss die Karte neu gebaut werden.
- Bildrate (RTX 3060, Full HD): Hoch 85 bis 124, Max 31 bis 56 FPS ([Messung](../grafik/ultra-umgebung.md#bildrate)).
- Gewollt einfacher bleiben Streupflanzen und Bäume in «Mittel» und tiefer.
- Die übrigen schlichten Gegenstände sind mit E-121 ersetzt.

![Fische, Gitarre, Karte, Kompass und Kamera](../grafik/gegenstaende_ergebnis/fische_gitarre_karte.jpg)
![Masken und Wandbilder](../grafik/bauten_ergebnis/masken_und_wandbilder.jpg)

## E-121: Kleine Gegenstände rund geformt, weiche Schattierung neben Pflanzen

- Datum: 2026-12-27
- Entscheid: Taschenlampe, Taschenmesser, Gartenschere, Schlafsack und Farbkübel mit Pinsel sind neu geformt (`lib/gear_shapes.py`): runde Kanten, Riffelung, Klingen, Steppnähte, Rost und Farbläufe.
  Gemüsekorb, Beeren, Heublumen und Harz ebenso (`lib/food_shapes.py`): wirklich gewobener Korb, Himbeeren aus einzelnen Kügelchen, Wiesenblumen aus den gewachsenen Pflanzen (E-119).
- Schattierung: Trug ein Modell gewachsene Blätter, waren alle anderen Flächen darin kantig schattiert (Blumentöpfe, Steine, Rundholz). `Part.build` in `lib/model_shapes.py`
  rechnet dort nun weiche Normalen. Die betroffenen Häuser, Orte, Sammelstellen und Requisiten sind neu gebaut; Form und Dreieckzahl sind gleich geblieben.
- Das Taschenmesser trägt kein Kreuz und kein Markenzeichen.
- Neue Downloads, Plugins oder Dienste: keine.
- Alternativen: Scans fertiger Gegenstände (Download und Lizenz nötig, meist zu viele Dreiecke).
- Folgen: Der Gemüsekorb darf 9'000 Dreiecke haben (`data/art/polygon_budgets.tres`).

![Kleine Gegenstände](../grafik/gegenstaende_ergebnis/kleine_gegenstaende.jpg)

## E-122: Direct3D 12 als wählbarer Grafiktreiber, geschlossene Fenster arbeiten nicht

- Datum: 2026-12-27
- Entscheid (Entwickler): Unter Windows ist im Fenster «Grafik» neben Vulkan auch Direct3D 12 wählbar. Es gilt nach einem Neustart.
- Vulkan bleibt voreingestellt: Direct3D 12 ist erst auf einem PC gemessen (RTX 3060), und der erste Start dauert damit länger. Bestätigen andere PCs den
  Gewinn, genügt zum Umstellen `rendering_device/driver.windows` in `project.godot` und `PROJECT_DRIVER` in `graphics.gd`.
- Gemessen in «Hoch», Full HD, Zeit pro Bild: Dorf 9,5 → 8,4 ms, Wald 12,2 → 11,2 ms. Beide Treiber zeigten im Vergleich im Wald dasselbe Bild.
- Ladebild: Shader dürfen bis zu 60 statt 30 Sekunden vorbereitet werden (`max_warm_seconds` in `data/balancing/loading.tres`), damit ein langsamer PC beim
  ersten Start mit Direct3D 12 fertig wird und nicht im Spiel stockt. Ist alles bereit, geht es wie bisher sofort weiter.
- Ruckler: Die Fenster «Knoten» und «Kurse» bauten ihre Listen bei jedem Fortschritt neu auf, auch geschlossen. Bei einer Entdeckung stand das Bild
  darum 45 ms still, jetzt höchstens 19 ms. Regel: **Ein geschlossenes Fenster baut nichts neu auf**, `refresh()` holt beim Öffnen den neusten Stand.
  `test_hud_feedback.gd` prüft das für alle Fenster.
- Neue Downloads, Plugins oder Dienste: keine. Godot bringt Direct3D 12 mit.
- Alternativen: Direct3D 12 sofort als Standard (zu wenig PCs geprüft), nur die Kommandozeile (findet niemand).
- Folgen: Neue Shader und Effekte mit beiden Treibern prüfen ([Grafikprofile](grafikprofile.md#grafiktreiber-e-122)). Der Shader Baker beim Export
  bereitet nur den Treiber aus `project.godot` vor.

## E-123: Vollbild, Speichern im Hintergrund, weniger Rechenarbeit für Prozessor und Grafikkarte

- Datum: 2026-12-27
- Entscheid (Entwickler): Das Spiel bekommt einen Vollbildmodus (F11, Alt+Enter oder Fenster «Grafik»). Voreingestellt bleibt das Fenster.
- Speichern: Der ganze Stand alle 60 s wird in einem eigenen Thread geschrieben ([Persistenz](persistenz.md#speichern-im-hintergrund-e-123)). Das Bild
  steht dabei 0,3 statt 10 bis 26 ms still (kleiner Spielstand). Buchungen, die in dieser Zeit entstehen, kommen direkt danach ins Journal.
- Leute: Der Tagesplan wird einmal pro Spielminute ausgerechnet statt in jedem Physikschritt. Wer still steht, rechnet nicht weiter, und ausserhalb
  des Bildes hält die Animation an. Dasselbe gilt für Tiere, solange sie an Ort bleiben.
- Bodenhöhe: `WorldStreamer.height_at()` liest in geladenen Zonen die fertigen Dreiecke. Das Ergebnis ist dasselbe, ein Test vergleicht beide Wege.
- Minikarte: Sie wird neu gezeichnet, wenn sich die Figur darauf sichtbar bewegt hat, sonst fünfmal pro Sekunde statt in jedem Bild.
- Laub: Ab «Hoch» sind Blätter fest ausgeschnitten statt durchsichtig ([Grafikprofile](grafikprofile.md#fest-ausgeschnittenes-laub-e-123)). «Mittel» bleibt,
  wie es war: Die gemalten Pflanzen bekämen in der Ferne dunklere Ränder.
- Fertige Zonen: Im Arbeitsspeicher bleiben alle geladenen und 24 weitere (`CACHE_RESERVE`, je rund 5 MB). Vorher war in «Ultra» schon für die geladenen
  zu wenig Platz, und beim Umkehren wurde neu gerechnet.
- Gemessen (RTX 3060, Full HD, «Hoch», Vulkan): Zeit pro Bild im Wald 12,3 → 11,2 ms, im Dorf 9,7 → 9,3 ms, am See 8,6 → 8,1 ms.
  Skripte pro Physikschritt 0,8 bis 0,9 → 0,3 ms, pro Bild rund 0,2 ms weniger.
- **Weggelassen:** fertige Zonen auf der Festplatte. Das Laden wäre im Versuch rund 3 s kürzer. Eine Zone hängt aber von Gelände, Gebäuden, Pflanzendaten
  und Code ab. Ein übersehener Unterschied ergäbe Bäume in Häusern oder bei Server und Mitspielern verschiedene Abbaustellen.
- Neue Downloads, Plugins oder Dienste: keine.

## E-124: Landschaft in C++ gerechnet, Bodenbewuchs mit fertigen Listen, kürzeres Laden

- Datum: 2026-12-28
- Entscheid (Entwickler): Die Rechnung der Landschaft bekommt einen Kern in C++ ([Anleitung](../../native/README.md)). E-110 hatte das zurückgestellt, bis es
  nötig wäre. Nötig ist es für 60 Bilder pro Sekunde nicht, aber es verkürzt das Laden und entlastet schwächere Prozessoren.
- **Kern als Zusatz:** Fehlt er oder passt er nicht, rechnet GDScript dasselbe. Darum läuft das Spiel weiter auf jedem System; gebaut ist er für Windows.
  Beide Fassungen müssen auf das letzte Bit gleich sein, sonst stünden Bäume bei Mitspielern an verschiedenen Orten. `test_native_core.gd` vergleicht sie.
- Der Kern rechnet Höhen, Bodenschichten, Standorte und Kleinkram am Boden. Wege, Bewuchskarten und alles andere bleiben GDScript.
- **Ohne godot-cpp:** Der Kern spricht direkt mit der Schnittstelle, die Godot selbst ausgibt. Es kommt kein fremdes Projekt dazu, nur die Datei
  `gdextension_interface.h` (MIT).
- **GDScript sparsamer:** Der Zonenaufbau holt die Umgebung eines Punkts einmal statt sechs- bis achtmal und legt keine kleinen Listen mehr an.
- **Bodenbewuchs:** Pro Fleck liegt eine sortierte Liste der Stücke im Arbeitsspeicher, die dort wachsen. Vorher rechnete die Grafikkarte alle Stellen und
  liess die meisten wieder verschwinden. Dichte Sorten mit kurzer Reichweite haben Flecken von 8 m; das ändert E-109 in diesem Punkt.
- **Laden:** Der Bewuchs wartet nicht mehr Bild für Bild auf 80 einzelne Listen.
- Gemessen (RTX 3060, i7-14700KF, Full HD, Vulkan, aus Godot gestartet):

  | | vorher | nachher |
  |---|---|---|
  | Eine Zone rechnen, Mittel aus 22 | 493 ms | 69 ms (nur GDScript: rund 300 ms) |
  | Ladezeit «Hoch» | 8,4 bis 8,9 s | 4,3 bis 4,5 s (als Exe 3,8 s, ohne den Kern 4,9 s) |
  | Bodenstücke, die die Grafikkarte rechnet (Dorf, «Hoch») | 322 000 | 124 000 |
  | Grafikkarte pro Bild: Dorf, «Hoch» | 9,2 ms | 7,6 ms |
  | Wald, «Hoch» | 11,0 ms | 9,8 ms |
  | Dorf, «Mittel» | 7,0 ms | 6,0 ms |
  | Wald, «Ultra» | 15,0 ms | 13,2 ms |

- Aussehen: in «Mittel» gleich. In «Hoch» und «Ultra» stehen in der Ferne gleich viele, aber teils andere Halme (unter 1 % der Bildpunkte).
- Alternativen: godot-cpp (viel Fremdcode für vier Funktionen); den Kern zur Pflicht machen (dann läuft ohne passenden Bau gar nichts); mehr Threads
  (gemessen langsamer); eigener Thread fürs Zeichnen (gemessen kein Gewinn).
- Folgen: Wer eine Formel der Landschaft ändert, ändert sie zweimal und baut den Kern neu. Beim Wechsel der Godot-Version den Test laufen lassen.

## E-125: Pfadiheim aus der Vereinskasse, Vereinsräume nur im Verein, Baumenü nach Ort

- Datum: 2026-12-28
- Entscheid (Entwickler, nach Spieltest): Ein Pfadiheim ist ein gemeinsames Vorhaben. Es braucht eine Abteilung, kostet Batzen aus der **Vereinskasse** und
  viel mehr Material. Alle zahlen ein und legen Material in die **Vereinskiste**.
- **Gleiches Lager, zwei Zugänge:** Die Vereinskiste ist kein eigener Vorrat, sondern ein weiterer Zugang zum Materiallager der Abteilung. So bleiben
  Tageslimit und Protokoll an einem Ort. «Abteilungskasse» heisst jetzt überall «Vereinskasse».
- **Einzahlen ja, herausnehmen nein:** Batzen in der Kasse gehören der Abteilung. Ausgeben geht nur fürs Heim und über den Einkauf mit zweiter Zustimmung.
- **Höckzimmer, Verkleidungsraum und Bilderbuch-Ecke** samt Möbeln nur im Pfadiheim. Alte Stücke im Eigenheim bleiben stehen (kein Verlust).
- **Grundstücke 8 m breiter.** Alte behalten ihr Mass, denn daneben kann schon etwas stehen; beim Umziehen wachsen sie. Die Grösse steht darum im Spielstand
  (`project.cells`). Damit jedes Dorf Platz behält, sind 6 statt 4 m Höhenunterschied erlaubt.
- **Baumenü nach Ort:** Es zeigt nur, was dort geht. Der Nähtisch gehört neu aufs Grundstück oder den Abteilungsplatz.
- Alternativen: eigene Kiste mit eigenem Inhalt (zwei Vorräte, die man verwechselt); alte Grundstücke sofort vergrössern (könnte Nachbarn überdecken).
- Folgen: Wer allein spielt, gründet für ein Pfadiheim eine eigene Abteilung und spart länger. Die Preise sind geschätzt und im Spieltest zu prüfen.

## E-126: Endloses Land mit eigener Zahl pro Abenteuer, Dörfer unregelmässig, Strassen immer verbunden

- Datum: 2026-12-28
- Entscheid (Entwickler, nach Spieltest): Die Welt soll nicht an einem festen Rand enden, sondern wie in Minecraft aus einer Zahl («seed») immer weiter
  entstehen. Dörfer liegen eher zufällig, haben aber immer eine Strasse.
- **Eigene Zahl pro Abenteuer** ([Welt und Zonen](welt-und-zonen.md)): gewürfelt beim ersten Start, gespeichert in `world.json`, vom Server an alle geschickt.
  Das Tannental bleibt für alle gleich, denn dort spielt die Geschichte.
- **62 km in jede Richtung** statt 2 km (seit E-133 ohne Rand). Damals der Grund: Weiter draussen reichte die Rechengenauigkeit der Engine nicht mehr für ruhige Figuren.
- **Strassennetz:** relative Nachbarschaft statt «nach Osten und Süden». Das Netz enthält immer den kürzesten Baum über alle Dörfer, darum kann keines
  abgeschnitten sein. Geprüft wird das für mehrere Länder.
- **Lücken im Belag** waren der häufigste Grund, warum Strassen unterbrochen aussahen (rund 700 Stellen allein beim Tannental): Der Boden ragte durch die
  Wegfläche. Das Band wird jetzt dort angehoben, und in der Ferne sind Strassen Teil des groben Bodens.
- **Alte Spielstände** behalten ihre Dörfer an denselben Stellen. Dort kann schon ein Haus stehen.
- **Dorfkern:** Jedes gegründete Dorf hat eine Werkbank, die alle benutzen dürfen.
- Alternativen: Dörfer speichern statt rechnen (Spielstand wächst, muss übertragen werden); Ursprung der Welt mit der Figur verschieben (wirklich endlos,
  aber jede Position in Spielstand, Netzwerk und Quests müsste umgerechnet werden).
- Folgen: Bilder und Ortsangaben von Dörfern gelten nur für ein bestimmtes Land. Tests rechnen immer mit der Zahl 4711.

## E-127: Nebel auf der Karte, gemeinsame Entdeckungen im Verein, Gehen mit offener Karte

- Datum: 2026-12-28
- Entscheid (Entwickler, nach Spieltest): Die Karte zeigt nur, was man selbst oder der Verein gefunden hat. Mit offener Karte kann man weitergehen.
- **Ein Bit pro Feld von 32 m**, in Blöcken von 1 km (128 Bytes). Auch nach langem Spielen sind das wenige Kilobyte.
- **Der Server deckt auf**, einmal pro Sekunde rund um jede Figur (110 m). Mitspieler bekommen nur die neuen Stellen. Gespeichert wird alle 60 s und nicht
  im Journal, denn sonst schriebe jede Buchung die ganze Karte mit. Nach einem Absturz fehlt höchstens die letzte Minute.
- **Eigene Karte und Vereinskarte getrennt:** Beim Beitritt kommt die eigene zur gemeinsamen dazu. Nach dem Austritt sieht man nur noch die eigene.
- **Ausnahmen:** Ziele von Aufgaben stehen auch im Nebel, damit niemand stecken bleibt. Sucht eine Aufgabe eine Stelle auf der Karte, liegt das Tannental
  offen da.
- **Alte Spielstände** kennen das Tannental und die besuchten Dörfer schon.
- **Kartenbild in Stücken** statt eines Bildes fürs ganze Land: Gezeichnet wird nur, was zu sehen und entdeckt ist. Sonst ginge das bei 62 km nicht (E-126).
- Alternativen: Nebel nur als Anzeige beim Client (jeder könnte ihn abschalten, und der Verein sähe nichts); feinere Felder (kaum sichtbar, viel mehr Daten).
- Folgen: Neue Dinge auf der Karte müssen `MapPanel.is_known` fragen.

## E-128: Fällen mit Beil und Säge als Geschicklichkeitsspiel, Werkzeugstufen, Holz nach Grösse

- Datum: 2026-12-28
- Entscheid (Entwickler, nach Spieltest): Grosse Bäume fällt man nur mit Beil oder Säge, und zwar mit einem kleinen Spiel. Kleine bricht man von Hand ab.
  Ändert E-047 («von Hand geht alles»).
- **Beil: im richtigen Moment zuschlagen.** Säge: beim Ziehen leicht drücken, beim Stossen entlasten. So lernt man nebenbei, wie man richtig sägt.
- **Der Client spielt, der Server zählt.** Gemeldet wird die Güte des Schlags (0 bis 1). Der Server prüft Werkzeug, Nähe und Tempo und nimmt höchstens 1 an.
  Wer schummelt, trifft einfach immer.
- **Grösse zählt im Quadrat**, bei Dauer und Ertrag gleich. Grosse Bäume lohnen sich also nicht mehr pro Schlag, aber weniger Weg.
- **Drei Stufen** für Beil, Säge und Pickel, hergestellt aus der vorherigen Stufe. Keine Abnützung.
- **Junge Bäumchen** als eigene Pflanzenschicht, damit man ohne Werkzeug zum ersten Beil kommt (neben dem Totholz).
- Bedienungshilfen: langsamerer Balken und breiteres Feld.
- Alternativen: Treffspiel auf dem Server (jeder Schlag hinge von der Verbindung ab); Taste halten wie bisher (vom Entwickler abgelehnt).
- Folgen: Wer noch kein Werkzeug hat, holt Holz bei Totholz und Bäumchen. Quests mit Holz bleiben so lösbar.

## E-129: Springen vom Absprung bis zur Landung, natürlicheres Laufen, Taschenlampe

- Datum: 2026-12-28
- Entscheid (Entwickler, nach Spieltest): Laufen und Springen sollen natürlicher aussehen, und eine Taschenlampe soll den Weg beleuchten.
- **Laufen:** Der Fuss setzt näher unter dem Körper auf, das Bein streckt sich beim Abstossen, die Hüfte steht höher. Die Handflächen zeigen nach innen.
- **Springen:** Früher galt die Sprunghaltung nur über 3 m/s. Im höchsten Punkt lief die Figur darum in der Luft weiter. Jetzt gilt sie bis zur Landung,
  und es gibt eigene Bewegungen für Standsprung, Schrittsprung und Landung.
- **Landung aus der Bewegung erkannt**, nicht vom Körper gemeldet. So gilt es ohne neue Nachrichten auch für Mitspieler.
- **Lampe als Eigenschaft eines Gegenstands** (`beam`), Licht am Körper statt an der Hand, Schatten nur bei der eigenen Lampe (Rechenzeit).
- Alternativen: fertige Bewegungen aus Bewegungsaufnahmen (anderes Skelett, Lizenzen, und jede Figur müsste nachgebessert werden).
- Folgen: Nach Änderungen an den Bewegungen alle Figuren neu bauen (`make_player`, `make_npcs`, `make_char_scout_teen`).

## E-130: Feuer nicht allein lassen: Feuerwache und Fragen von Person zu Person

- Datum: 2026-12-28
- Entscheid (Entwickler, nach Spieltest): Wer von seinem Feuer weggeht, wird gewarnt. Man löscht es oder übergibt die Feuerwache einer Figur oder Kollegen,
  und die bleiben dann wirklich dort.
- **Der Server führt die Feuerwache** (`Server.fires`): wem das Feuer gehört und wer aufpasst. Er warnt ab 14 m und räumt nach 60 m oder 60 s auf: Jemand aus
  dem Dorf löscht das Feuer. Eine Strafe gibt es nicht.
- **Figuren bleiben stehen**, solange sie aufpassen, mit derselben Sperre wie beim Gespräch (`TalkService.keep`). Nach zehn Minuten löschen sie das Feuer.
- **Mitspieler müssen zustimmen.** Dafür gibt es eine Frage mit Ja und Nein (`Server.asks`, Tasten T und U). Sie ist allgemein und gilt auch für Besuche (E-131).
- Alternativen: Feuer brennt einfach weiter (falsches Vorbild); Feuer geht beim Weggehen von selbst aus (lehrt nichts); Feuer kann Schaden anrichten (passt
  nicht zu «kein Verfall bei Abwesenheit»).
- Folgen: Neue Fragen von Person zu Person benutzen `AskService.open`.

## E-131: Reisebefehle im Chat

- Datum: 2026-12-28
- Entscheid (Entwickler, nach Spieltest): `/haus`, `/lindwil` und `/besuch Name` bringen einen an einen anderen Ort. Das hebt die Zurückstellung der Schnellreise für
  diese drei Ziele auf. Eine Schnellreise zu beliebigen Punkten der Karte gibt es weiterhin nicht, sonst verliert die Welt ihre Grösse.
- **Der Besuch braucht ein Ja** der besuchten Person, sonst könnte man jemanden verfolgen. Blockierte Personen kann man nicht fragen.
- **Grenzen:** erst nach der ersten Aufgabe, 60 Sekunden Pause, nicht aus einer Szene der Geschichte, nicht mit einem brennenden Feuer ohne Wache.
- **Befehle gehen nie als Nachricht hinaus** und gehen auch, bevor der freie Chat offen ist.
- Wer noch kein Haus hat, landet mit `/haus` bei Tante Vreni.
- Alternativen: Punkte auf der Karte anklicken (vom Entwickler nicht verlangt, macht Pferd und Kanu überflüssig); Kosten in Batzen (bestraft Kinder, die sich
  verlaufen haben).
- Folgen: Neue Befehle kommen in `ChatCommands`, die Prüfung immer in einen Dienst des Servers.

## E-132: Die Taufe ist eine Nachtszene im Lager

- Datum: 2026-12-28
- Entscheid (Entwickler, nach Spieltest): Den Pfadinamen gibt es nicht mehr im Gespräch mit der Eule, sondern in einer eigenen Szene im Lager.
- **Ablauf:** Einladung, Weg ins Lager im Fuchsenwald, Suppe rühren, am Feuer sitzen, Nacht, drei Fackeln (Mut, Achtsamkeit, Freundschaft), Taufbecher, Name, Jubel,
  Krawatte. Alles ist freundlich und freiwillig. «Wer etwas nicht will, sagt Stopp» sagt die Eule gleich zu Beginn.
- **In der offenen Welt statt in einer Story-Instanz:** Der Wald ist schon da, und in einer Spielgruppe kann man zusammen hingehen.
- **Nacht nur im Bild** (`WorldClock.scene_offset`): Wer in der Szene ist, sieht einen Sonnenuntergang im Zeitraffer. Die Uhr des Servers läuft normal, sonst
  wäre es für alle Nacht, oder man müsste auf den Abend warten.
- **Filmszenen als Daten** (`StorySceneData`): dieselbe Technik wie die Einleitung am Bahnhof, neu als `Cutscene` für alle Kapitel.
- **Umgebaut wird im Schwarzbild:** Solange ein Gespräch offen ist, wartet die Szene, und die Figuren bleiben.
- Alternativen: Szene als fertiges Video (gross, eigene Figur fehlt); Instanz hoch über dem Tal (Wald und Himmel müssten nachgebaut werden).
- Folgen: Die Aufgabe `main_1_4` hat zehn statt zwei Ziele. Alte Spielstände stehen beim Ziel «Geh zum Lager» und spielen die Szene nach.

## E-133: Die Welt hat keinen Rand mehr, die Szene wandert mit der Figur

- Datum: 2026-12-28
- Entscheid (Entwickler): Wer will, soll 40 Stunden in eine Richtung gehen können, und dort muss alles gleich gut aussehen wie zu Hause. Das ersetzt die 62 km
  aus E-126.
- **Warum es einen Rand gab:** Godot speichert Orte mit 32 Bit. Nach 1650 km (40 Stunden im Galopp) sind die kleinsten Schritte 12 cm, die Figur zittert.
- **Zwei Arten von Stellen** ([Welt und Zonen](welt-und-zonen.md#genaue-stellen-in-der-endlosen-welt)): in der Szene mit 32 Bit nahe bei der Figur, in der Welt mit
  64 Bit (`WorldPosition`). Ist die Figur weit gegangen, rückt die ganze Szene um ein Vielfaches von 4096 m zurück.
- **Jeder Rechner hat seinen eigenen Nullpunkt.** Übers Netz und in den Spielstand gehen nur Stellen der Welt. So kann jemand 1600 km weit weg sein, während
  andere im Tannental spielen. Eine Bewegung prüft der Server weiterhin, auch über einen Sprung des Nullpunkts hinweg.
- **Man soll das Nachrücken nicht sehen.** Muster im Boden, Pfützen und Wellen sind darum so gerundet, dass sie in 4096 m ganzzahlig hineinpassen.
- **Die Landschaft rechnet ab der Ecke jeder Zone.** Das Rauschen von Godot nimmt nur 32 Bit. Weiter als 8 km von der Mitte rechnet darum ein eigener Nachbau.
- **Bestehende Abenteuer** behalten ihr Land. Rund ums Tannental weicht es um höchstens einen halben Millimeter ab, 50 km weit draussen können einzelne
  Häuser und Strassen anders liegen (dort war die alte Rechnung selbst schon ungenau).
- **Fernes Land wird vergessen** (`WildPlanner.forget_far`, `MapTiles`, `FogLayer`). Kommt jemand zurück, entsteht es genau gleich noch einmal. Gespeichert
  bleibt nur, was man selbst entdeckt oder verändert hat.
- Alternativen: Godot mit 64 Bit selbst bauen (eigene Engine pflegen, langsamer, Grafikkarten rechnen trotzdem mit 32 Bit); alle Positionen im Spiel mit 64 Bit
  (Physik, Zeichnen und Animation von Godot nehmen sie nicht an); die Welt hinter dem Rand wiederholen (man fände dieselben Dörfer wieder).
- Folgen: Wer eine Position speichert, verschickt oder aus `data/` liest, muss umrechnen.

## E-134: Gegenden, mehr Dorfnamen und ein Weg zurück ans Ende der Reise

- Datum: 2026-12-29
- Entscheid (Entwickler, zusammen mit E-133): Eine endlose Welt lohnt sich nur, wenn unterwegs Neues kommt. Rund alle 10 km beginnt eine andere Gegend
  ([Welt und Zonen](welt-und-zonen.md#gegenden)).
- **Sieben Arten statt reiner Zufall:** Jede Gegend hat einen klaren Charakter und einen Namen. Bei zufällig gemischten Werten sähe am Ende alles ähnlich aus.
- **Alte Abenteuer** behalten ihr Land bis zum früheren Rand bei 62 km.
- **Dorfnamen:** Ausserhalb der Heimat gibt es 80 Anfänge und 31 Endungen statt 26 und 10. Auf 1300 km geradeaus sind über 85 % der Namen einmalig, vorher waren
  es 779 verschiedene auf 1650 km.
- **«/zurück»** bringt einen dorthin, wo man zuletzt mit einem Befehl von weit her abgereist ist. Wer nach zehn Stunden Wanderung kurz heim will, verliert nichts.
  Abstecher von zu Hause nach Lindwil überschreiben die Stelle nicht.
- Alternativen: Schnellreise zu jedem entdeckten Dorf (nimmt der Reise den Sinn); grosse Klimazonen wie Wüste oder Dschungel (passt nicht zum Pfadi-Thema).
- Folgen: Werte für Hügel, Wald, Seen und Dörfer nie direkt aus `WildlandData` lesen, sondern über `LandRegions` für die Stelle fragen.

## E-135: Entdecktes Land bleibt für immer gleich (Landbuch)

- Datum: 2026-12-29
- Entscheid (Entwickler): Alle sehen an derselben Stelle dasselbe Land, und das bleibt so. Kommen später Gegenden dazu, entstehen sie nur dort, wo noch niemand war.
- **Vorher:** Welche Gegend wo liegt, hing von ihrer Anzahl ab. Eine achte hätte in allen bestehenden Abenteuern alles neu verteilt; ein Haus stünde plötzlich
  im See. Auch geänderte Werte hätten Besuchtes verschoben.
- **Der Server führt ein [Landbuch](welt-und-zonen.md#das-landbuch):** Es hält pro Quadrat von 10 km fest, welche Gegend dort liegt, dazu alle Werte, mit
  denen gerechnet wird.
- Alternativen: das fertige Gelände speichern wie Minecraft (dort verändern die Spielenden jeden Block, hier nicht; es wäre ein Vielfaches an Daten, und der
  Server müsste sie beim Laufen dauernd schicken); die Verteilung so ändern, dass eine neue Gegend weniger verschiebt (irgendwo verschiebt sie trotzdem).
- Folgen: Ändert jemand, WIE gerechnet wird (`WildPlanner`, `LandRegions`, `land.cpp`), hilft das Buch nicht. Dafür braucht es weiterhin eine neue Art in
  `LandKey.layout`, damit alte Abenteuer nach den alten Regeln rechnen. Neue Felder in `LandRegion` brauchen einen Standardwert, der am Land nichts ändert.

## E-136: Pausenmenü aufgeräumt – «Einstellungen» und «Steuerung» sind je ein Punkt

- Datum: 2026-12-29
- Anlass (Entwickler): Das Menü mit Esc war überladen: vier Knöpfe für Einstellungen und eine Liste mit 29 Zeilen Tasten.
- Entscheid: «Einstellungen» öffnet ein Fenster mit Grafik, Ton und Bedienungshilfen, wie im Startmenü. «Steuerung» ist ein eigener Punkt, weil man dort
  mitten im Spiel auch nur eine Taste nachschaut. Das Fenster zeigt alle Tasten und lässt sie ändern; die Liste im Pausenmenü fällt weg.
- Entscheid: Diese Fenster haben «Zurück» (eine Stufe hoch). Esc und «Schliessen» führen wie überall direkt ins Spiel.
- Alternativen: Steuerung unter «Einstellungen» (ein Klick mehr, um eine Taste nachzuschauen); ein Fenster mit Reitern (Umbau von vier Fenstern, die auch das
  Startmenü benutzt).
- Folgen: Neue Einstellungsfenster kommen in `SettingsPanel`, neue Tasten in `Controls.ACTIONS` oder `ControlsPanel.FIXED`.

## E-137: Etappen-Abzeichen kommen von den Aufgaben, nicht von der Uniform

- Datum: 2026-12-29
- Entscheid (Entwickler): Die beige Uniform der Piostufe sieht genau gleich aus wie die der Pfadistufe, ohne Rot. Abzeichen wie Stern (Wolf) oder JP, P und OP
  (Pfadi) gehören nicht zur Uniform. Sie kommen automatisch dazu, wenn die Aufgaben dafür erledigt sind. Das ändert E-086.
- **Vorher** trug jede Uniform von Anfang an das Abzeichen der 1. Etappe, auch wenn niemand etwas dafür getan hatte.
- Umsetzung: JP, P und OP sind im Spiel die 1. bis 3. Etappe der Pfadistufe. Am Ärmel sitzt die höchste verdiente Etappe der Stufe, deren Uniform man trägt.
  Der Server setzt sie, darum lässt sie sich nicht vortäuschen.
- Alternativen: alle Etappen nebeneinander (am Ärmel ist Platz für eines, und jede Etappe schliesst die vorherige ein); das Abzeichen selbst wählen lassen
  (ein Schritt mehr, der nichts bringt).
- Folgen (Uniform geändert durch E-175, sie folgt jetzt der Stufe): Die Uniform bleibt frei wählbar. Wer die Stufe wechselt, sieht deren Etappe oder einen leeren Ärmel; verdiente Abzeichen bleiben im Pass.

## E-138: Texte über Figuren stehen auf dem Bildschirm, Schilder verschwinden, wenn man sie nicht mehr lesen kann

- Datum: 2026-12-29
- Anlass (Entwickler): In der Ferne standen überall unlesbare weisse Striche, das verwirrt. Lesbare Namen flimmerten. Namen sollen so weit zu sehen sein wie
  vom Startplatz am Bahnhof bis zu Herrn Gubler (20 m), nicht weiter.
- **Ursache:** Namen waren Schilder in der Welt (`Label3D`) ohne Sichtgrenze. Die Kantenglättung (TAA, FSR 2) mischt mehrere Bilder, und ohne Mipmaps trifft die
  Grafikkarte bei kleiner Schrift in jedem Bild andere Punkte.
- Entscheid: Name, Tätigkeit, «!» und Sprechblase zeichnet `FigureTextLayer` flach auf den Bildschirm, wie schon die Wegzeiger. Eine Sichtweite (22 m) gilt für
  alles über einer Figur; das «!» hatte vorher eine eigene (32 m). Ob eine Wand davor steht, prüft ein Strahl.
- Entscheid: Was jemand gerade tut, steht erst ab 8 m da. Bei gleich grosser Schrift überdecken sich die Zeilen einer Gruppe sonst.
- Entscheid: Schrift an Dingen bleibt in der Welt, aber als `WorldLabel`: mit Mipmaps und einer Sichtweite, die aus der Schriftgrösse folgt.
- Gemessen (Hoch, 2560 × 1440, Kamera steht still): Die Buchstaben von «Herr Gubler» wechselten vorher pro Bild im Mittel um 13 von 255 Stufen, jetzt um 0,7.
- Alternativen: nur eine Sichtgrenze für die alten Schilder (flimmern in der Nähe weiter); Kantenglättung ändern (träfe das ganze Bild).
- Folgen: Kein `Label3D` ohne `WorldLabel` in `scenes/` (prüft `test_figure_texts`). Neues über einer Figur kommt in `FigureText`.

## E-139: Bei der Arbeit hält die Figur das passende Werkzeug, und das geschorene Schaf hat keine Wolle mehr

- Datum: 2026-12-29
- Anlass (Entwickler): Beim Melken, Scheren und bei allen anderen Handlungen sollen wirklich Werkzeuge bewegt werden. Das Schaf soll nach dem Scheren ohne
  Wolle dastehen, und sie soll nachwachsen.
- Entscheid: Werkzeuge, die am Ort bereitliegen (Schermaschine, Sichel, Heugabel, Rechen …), sind eigene Dateien in `data/work_tools/`. Man hält sie nur in der
  Hand, sie kommen nie in den Rucksack. Der Server zeigt sie auch bei Mitspielern an, ohne dass sie jemand besitzt; einen Vorteil bringen sie nicht.
- Entscheid: Welche Arbeitsstelle, Werkstation oder Pferdepflege welche Bewegung und welches Werkzeug hat, steht an **einem** Ort: `data/handwork/`. Beim Sammeln
  steht es wie bisher im Arbeitsschritt (`hand_move`, neu `hand_tool`).
- Entscheid: Melkschemel und Platz neben dem Schaf sind feste Arbeitsplätze (Knoten `WorkPlace`). Die Figur rückt hin und danach von selbst zurück. Losgehen bricht ab.
- Entscheid: Mit Werkzeug zählt die Arbeit, wenn es trifft. Wer im Vorbeilaufen etwas pflückt, bekommt es weiterhin sofort.
- Entscheid: Die geschorene Form steckt im Schafmodell (`Shorn`): dieselben Ecken, schmaler und ohne Locken. Ein Wert zwischen 0 und 1 blendet sie ein, so wächst
  die Wolle während der Nachwachszeit sichtbar nach.
- Alternativen: die Haut nur im Shader nach innen schieben (die Locken blieben als Beulen sichtbar); ein zweites Modell (kein Nachwachsen, doppelte Daten).
- Folgen: Bei Mitspielern verschwindet die Wolle erst am Ende des Scherens, nicht Schlag für Schlag. Die Zwischenstände schickt der Server nicht.

## E-140: Bäumchen brechen wirklich, und jeder Baum lässt sich fällen oder sagt, warum nicht

- Datum: 2026-12-29
- Anlass (Entwickler): Das Abbrechen sah nicht nach Abbrechen aus, und manche Bäume liessen sich weder fällen noch abbrechen.
- **Ursache:** Dürre Bäume waren reine Kulisse. Dazu kamen drei von Hand gesetzte Bäume (Buche, Ahorn beim Baumhaus, junger Ahorn), die niemand als Ausnahme erkennt.
- Entscheid: Das Bäumchen biegt sich mit jedem Ruck weiter, knackt und bricht beim letzten auf Kniehöhe. Der obere Teil kippt weg, Splitter fliegen, ein
  gesplitterter Stummel bleibt. Werte im Arbeitsschritt (`sway`, `snap_height`, `snapped_stump`).
- Entscheid: Dürre Bäume geben 1 + 3 Holz (`data/harvest/duerrbaum.tres`). Bäume, die stehen bleiben müssen, erklären es beim Benutzen (`KeptTree`).

## E-141: Alle Herstellungsfenster sehen aus wie das Baumenü

- Datum: 2026-12-29
- Anlass (Entwickler): Werkbank und ähnliche Fenster sollen so übersichtlich sein wie das Baumenü (B).
- Entscheid: Bilder, Feld darunter, «i»-Knopf und Bedienung stehen in einer gemeinsamen Grundform (`TilePanel`). Baumenü und `CraftingPanel` (Werkbank, Nähtisch,
  Feuerstelle, Backofen) sagen nur noch, was auf den Bildern ist und was ein Klick macht.
- Entscheid: Ein Klick stellt sofort her, wie beim Bauen. Die Angaben bleiben dabei stehen, so kann man mehrmals hintereinander klicken. Fehlt etwas, zeigt der
  Klick, was fehlt und woher man es bekommt.
- Entscheid: Der Katalog fürs Eigenheim behält Liste und 3D-Vorschau. Für die Bauteile gibt es keine Bilder, und Suchen geht in der Liste schneller. Das Material
  steht dort und bei der Baustelle jetzt auch mit Bild da.

## E-142: Das Tagebuch trennt Start-Quests, Hauptgeschichte und allgemeine Quests

- Datum: 2026-12-29
- Anlass (Entwickler): Man sah nicht, was man am Anfang alles machen muss.
- Entscheid: Bis die Ausbildung fertig ist, steht zuoberst «Zuerst: Start-Quests» mit allen sieben Schritten, einem Satz dazu (`QuestData.summary`) und dem Stand.
  Danach fällt der Abschnitt weg. Welche Quests dazugehören, sagt weiterhin `data/balancing/tutorial.tres`.
- Dazu aus derselben Liste: Beim Spierenstich ist egal, mit welchem Seil man beginnt; Bünde liegen eng an; die Stangen beim Parallelbund stehen weiter auseinander.
  Beim Morseempfang geht die Karte erst mit der Lösung auf und spielt das Zeichen dann nochmals ab. Bergauf wird die Figur langsamer und bleibt am Boden.

## E-143: Der Pfadiname gehört nicht mehr zum Start

- Datum: 2026-12-29
- Entscheid (Entwickler): Den Pfadinamen gibt es erst später im Spiel, nicht mehr in den Start-Quests.
- `main_1_4` («Die Taufe») ist weg. Kapitel 1 geht von «Ein verwildertes Heim» direkt zum Feuer, dort gibt es jetzt die Krawatte. Es bleiben sechs Start-Quests.
- Am Schluss der Ausbildung sagt die Eule, was noch fehlt und wo man es bekommt. So bleibt der Name ein Ziel, auf das man sich freuen kann.
- Alte Spielstände: Wer schon einen Namen hat, behält ihn. Wer mitten in der alten Taufe steht, macht beim Feuer weiter.
- Folgen: Bis zur Taufe heisst man im Spiel wie im Profil. Keine Aufgabe setzt den Pfadinamen voraus.

## E-144: Getauft wird am letzten Abend des ersten Lagers

- Datum: 2026-12-29
- Anlass (Entwickler): prüfen, wie die Taufe gut in die Lager passt.
- **Entscheid:** Nach dem letzten Programmpunkt, vor dem Abbau. Dann kennt man die Leute, das Feuer brennt sowieso, und das Lager bekommt einen Höhepunkt. Es
  gilt für eigene und offene Lager. Wer schon einen Namen hat, merkt nichts davon.
- Die Szene bleibt, wie sie war (E-132): Nacht nur im Bild, drei Fackeln, Becher, Name aus der Liste, Jubel. Einladung, Weg und Suppe fallen weg, das macht jetzt
  das Lager selbst.
- **Der Ort kommt zum Lager:** Lager stehen überall im Land, darum stellt der Server den Taufplatz in der Nähe auf und sucht dafür eine ebene, freie Stelle.
- Alternativen: Taufe als eigener Programmpunkt zum Einplanen (dann ist die Überraschung weg, und man kann sie vergessen); Taufe am ersten Abend (man kennt noch
  niemanden); fester Taufplatz im Fuchsenwald (von einem Lager weit draussen nicht erreichbar).

## E-145: Die Fuchsenrüti – ein Dorf von Leuten, die wie Spielende wirken

- Datum: 2026-12-29
- Entscheid (Entwickler): Ein paar Figuren, die wie Spielerinnen und Spieler sind, bewohnen ein eigenes Dorf.
- **Wie Spielende:** Zimt, Moos, Pixel, Kiwi, Tinte und Lio benutzen das Modell, die Kleider und die Frisuren der Spielfigur (`NpcData.look`). Ihre Häuser bestehen aus denselben
  Bauteilen wie ein Heim, eines ist noch im Rohbau. Jede Figur hat einen Tagesplan.
- **Trotzdem erkennbar Figuren:** Sie heissen anders als alle wählbaren Pfadinamen, schreiben nicht im Chat und geben sich nirgends als echte Personen aus.
- **Ort:** im Fuchsenwald gleich hinter der Abteilungswiese, gut 130 m vom Wegkreuz. Auf Dorf-, Lager- und Taufplatz ist Bauen gesperrt (`TerrainPad.reserved`).
- Dazu: Das Dorffeuer macht Moos selbst an und aus (`Campfire.tended_by`). Sonst sässen am Abend alle um eine kalte Feuerstelle.
- Alternativen: Figuren, die frei bauen und selbst entscheiden (viel Aufwand, kaum prüfbar); ein Dorf aus dem Weltgenerator (jedes Abenteuer hätte ein anderes).

## E-146: Offene Lager für alle ohne Abteilung

- Datum: 2026-12-29
- Entscheid (Entwickler): Die Leute der Fuchsenrüti veranstalten eigene Lager für Spielende ohne Verein.
- **Mitmachen statt planen:** Drei Lager stehen zur Auswahl und beginnen sofort. Material, Budget und Ämtli fallen weg. Wer selbst planen will, macht das weiterhin an der
  Lagertafel beim Pfadiheim.
- **Keine Termine:** Alle Lager sind immer offen, man kann sie wiederholen und jederzeit ohne Verlust verlassen. Ein Kalender mit verpassbaren Terminen widerspräche der Regel
  «keine Streaks, kein Verfall».
- **Nur ohne eigene Abteilung** (`only_without_department`): Wer eine hat, soll dort zusammen ein Lager machen. Die Taufe gibt es dort genauso.
- **Dieselbe Technik wie eigene Lager** (`CampState`, Vorlagen im eCamp-Format, Taufe, Chronik). Neu ist nur der Gastgeber (`CampHostData`): Orte, Leitung, Bedingungen, Belohnung.
- **Pro Person ein eigenes Lager am selben Platz:** Jede ist an einer anderen Stelle im Programm. Ein gemeinsames Programm für mehrere wäre eine eigene Aufgabe.
- Belohnung etwas kleiner als beim selbst geplanten Lager, damit sich Planen lohnt.

## E-147: Geschlechtswahl ohne Geschlechtsmerkmale, die Figur ist immer angezogen

- Datum: 2026-12-29
- Wunsch (Entwickler): Körper von Frauen und Männern richtig modellieren, dabei jugendfrei bleiben. Dazu eine Wahl Männlich, Weiblich, Divers.
- **Entscheid:** Die Wahl gibt es, sie ändert aber nur die Schulterbreite. Brüste und Genitalien werden nicht modelliert, auch nicht unter den Kleidern.
- **Grund:** Die Spielfigur ist etwa 15 Jahre alt und das Spiel ab 12. Oberteil und Hose oder Rock sind Pflichtplätze, man sähe die Formen also nie. In den
  Spieldateien wären sie trotzdem.
- **Geändert durch E-175:** Ab der Pfadistufe haben die Kleider bei «Weiblich» einen angedeuteten Umriss. Nackte Haut und Geschlechtsmerkmale gibt es weiterhin nicht.
- Kleider, Frisuren und Gesichter hängen nicht am Geschlecht. Alte Profile stehen auf «Divers» und sehen gleich aus wie vorher.

## E-148: Hosen aus einem Stück, Röcke mit Schwung, Farben zum Wählen

- Datum: 2026-12-29
- Anlass (Entwickler): Im Schritt stand ein Stück Stoff heraus, der Rock wirkte wie Karton, es gab zu wenig Hosen.
- **Ursache Schritt:** Hüfte und Beine waren getrennte Netze, die sich überlappten. Jetzt gehen die Beine ohne Naht aus der Hüfte hervor, und der Stoff fällt vorn gerade.
- **Rock:** Er fällt von der Hüfte gerade herunter. Eine einzige gefederte Bewegung pro Figur (`ClothSway`), der Shader verformt damit den Saum.
- **Rock und Beine:** Zuerst folgte jede Stoffhälfte fest ihrem Bein. Beim Gehen gab das vorn eine Stufe, hinten eine Spitze, und Beine kamen durch. Neu hängt
  der Stoff an der Hüfte, und der Shader legt ihn in jedem Bild neu über beide Beine (`ClothDrape`, `player_clothes.gdshader`).
- **Radlerhose unter dem Rock:** Die Haut der Beine beginnt erst am halben Oberschenkel, der Rock war innen leer. Die Hose füllt das und hält die Regel «immer angezogen».
- Alternative: echte Stoffsimulation (`SoftBody3D`). Verworfen: teuer bei vielen Figuren, der Stoff geht leicht durch die Beine, das Ergebnis ist nicht prüfbar.
- **Farben:** Hosen, Röcke und Gläser sind pro Figur färbbar. Gespeichert wird die Nummer der Farbe, nicht ein freier Farbwert. So kann der Server sie prüfen.
- Neu: 7 Hosen, 3 Röcke, 5 Brillen, 2 Gürtel, alle gratis. Lilie und Kleeblatt sind eigene Zeichnungen, keine Zeichen eines Verbands.

## E-149: Foulard, Krawatte oder Schleifchen

- Datum: 2026-12-29
- Entscheid (Entwickler): Beim Gestalten der Figur trägt man immer eine Pfadikrawatte und wählt sein Wort dafür. Es gilt danach im ganzen Spiel.
- **Umsetzung als Übersetzung:** Alle Texte gehen schon durch `tr()`. Die gewählte Fassung liegt als eigene Übersetzung darüber, die Fenster müssen davon nichts wissen.
- Artikel und Endungen kommen aus Regeln (`tie_rules.json`), nicht aus blossem Ersetzen: «die Krawatte», «das Foulard».
- Alternative: ein Platzhalter in jedem Text. Verworfen: Texte wären schwer lesbar, und jeder neue Text bräuchte daran einen Gedanken.
- Nur auf dem eigenen Rechner: Mitspielende sehen ihr eigenes Wort.

## E-150: Krawatteneditor mit höchstens zwei Mustern, keine Übernahme von pfadikrawatten.ch

- Datum: 2026-12-29
- Entscheid (Entwickler): Jede Abteilung gestaltet ihre Krawatte frei. Höchstens zwei Muster: eines für alle oder je eines für Teilnehmende und Leitende.
- **Muster statt Bild:** Aufteilung, Farben, Streifen, Symbol und 512 Malfelder. Der Server prüft jeden Wert, Bilder kann man nicht hochladen (wie beim Logo).
- **pfadikrawatten.ch:** Der Entwickler wollte die echten Krawatten von dort übernehmen. Das Impressum der Seite verbietet die Verwendung ohne Genehmigung. Darum sind
  keine Muster von dort im Spiel. Ausgeliefert werden eigene Entwürfe in den Farben der 26 Kantone.
- **Wenn die Erlaubnis da ist:** Muster in `data/guilds/tie_templates.json` eintragen und die Quelle in `THIRD_PARTY_LICENSES.md` nennen.
- Folgen: Die zwei bisherigen «Krawattenfarben» gelten nur noch für die Fahne auf dem Lagerplatz.

## E-151: Einzelne Haare auf allen Frisuren, 21 neue Frisuren

- Datum: 2026-12-29
- Anlass (Entwickler): Lange Haare wirkten durchsichtig, alle Haare zu glatt, und es brauchte mehr Auswahl.
- **Ursache Durchsicht:** Der weiche Rand (wechselndes Raster) reichte über fast die ganze Strähne. Jetzt ist er schmal, das Innere ist dicht.
- **Entscheid:** Auf jeder Frisur liegen schmale Flächen mit einzelnen Haaren, die den Strähnen folgen. Unter dem Grafikprofil «Hoch» und ab 14 m fallen sie weg.
- Lange Haare liegen auf Schultern und Rücken auf und drehen dort nicht mit dem Kopf mit.
- Folgen: `player.glb` wächst von 31 auf rund 67 MB, fast alles davon Haare. Punktgewichte und Eckenfarben sind dafür schon verkleinert (`glb_pack.py`).
- Das Budget der ganzen Datei steigt von 500'000 auf 1'050'000 Dreiecke, weil sie alle Kleider und Frisuren enthält. Gezeichnet wird nur, was man trägt:
  Dort gelten weiter 90'000 und höchstens 135'000 (`dressed_figure`, `dressed_figure_most`).

## E-152: Alles, was wie ein Baum aussieht, kann man abbauen; Figuren bitten in eigenen Worten

- Datum: 2026-12-29
- Anlass (Entwickler, dritte Liste aus dem Spieltest): Im Profil Ultra standen kleine Tannen, die man nicht abbrechen konnte. Bäcker Gisler sprach über sich selbst wie über jemand anderen.
- **Junge Tannen:** Sie waren Zier aus `nature_scans.tres`, die es nur in Ultra gab. Neu sind sie eine gewöhnliche Schicht («Jungwuchs» in `tannental.tres`) mit Ertrag (`data/harvest/jungtanne.tres`), in jedem Profil am gleichen Ort. Ein Test verlangt das für jedes Baummodell. Bäume, die zum Dorf gehören, bleiben geschützt und sagen es.
- **Eigene Worte:** Wer etwas bekommen soll, fragt selbst danach und sagt, wo man es findet (`reminder` im Ziel). Fehlt der Text, bildet der Server einen Satz und nimmt die Fundorte aus `ItemSources`. Andere Beteiligte sprechen diesen Satz nicht.
- **Knotenprüfung:** Wer das Fenster schliesst, hat nichts gezeigt. Das steht neu als Hinweis da, und die Figur fragt beim nächsten Gespräch wieder. Nach einem falschen Griff sagt sie deutlich, dass sie den Knoten nochmals sehen will (`practice_text`).
- Folgen: `tools/world/make_world.py` kennt die Schicht nicht. Das Skript ist seit den Gegenden (E-134) veraltet und würde neuere Werte überschreiben, darum nur noch die `.tres` bearbeiten.

## E-153: Die Karte findet man im Estrich, Bauaufträge brauchen ein eigenes Grundstück

- Datum: 2026-12-29
- Anlass (Entwickler, dritte Liste aus dem Spieltest): Die Karte soll man erst öffnen können, wenn man sie im Estrich gefunden hat. Die Eule bot «Knotenkunde» schon vor dem gemeinsamen Feuer an. «Bau eine Feuerstelle» kam, bevor man ein Grundstück hatte. Wer für Ayla spielt, soll Gesellschaft bekommen.
- **Karte:** eigener Gegenstand neben dem Lagerbuch, eigenes Ziel in `main_1_1`. Vorher bleibt die Karte zu und das Spiel sagt, wo man suchen kann (`TutorialConfig.map_quest`, `map_step`). Die Minikarte bleibt, sie führt ja ins Dorf. Wer die Aufgabe in einem alten Spielstand schon erledigt hat, hat die Karte.
- **Knotenkunde** erst nach «Feuer im Kamin».
- **Bauaufträge:** `QuestData.needs_own_plot`. Geprüft an einer Stelle (`HomeService.can_accept`) für Server und «!» über den Köpfen. Beim Abstecken beginnt, was darauf gewartet hat.
- **Feuerstelle:** Aus `main_2_3` wird die Nebenaufgabe `side_feuerstelle`. Sonst hinge die ganze Geschichte an einem Grundstück. Kapitel 2 endet mit 2.2, den Kompass gibt es bei 3.1. `QuestLog.RENAMED` übersetzt alte Spielstände.
- **Ayla:** `StoryPresence.starts_within`: Jemand kommt erst dazu, wenn man selbst in der Nähe ist. So verschwindet Ayla nicht vor den Augen aus der Lagerküche.

## E-154: 25 Aufgaben für die Leute im Tal, bevor die Welt aufgeht

- Datum: 2026-12-29
- Anlass (Entwickler, dritte Liste aus dem Spieltest): Die Geschichte soll länger werden, bevor alles aufgeht: Milch und Wolle holen und sicher noch 20 solche Aufgaben im «Lindenwald».
- **Annahme:** Einen Lindenwald gibt es im Spiel nicht. Gemeint ist die Gegend um Lindwil und den Fuchsenwald, also das Tannental.
- **Entscheid:** fünf Runden mit je fünf Aufgaben zwischen «Feuer im Kamin» und «Bereit fürs Abenteuer». Innerhalb einer Runde ist die Reihenfolge frei. So hat man Auswahl, ohne dass 25 Aufgaben auf einmal oben links stehen.
- Eigene Dateien in `data/quests/start/`, keine Wiederverwendung der guten Taten: Die bleiben wiederholbar am Brett. Orte und Arbeitsstellen sind dieselben (`TaskSpot` zeigt sie wieder, sobald eine Aufgabe sie braucht).
- **Alte Spielstände:** Wer schon bei 1.5 oder weiter ist, bekommt die Aufgaben nicht. Der Server schaut dafür neu über mehrere Aufgaben hinweg (`_story_after`).
- Beginnen mehrere Aufgaben gleichzeitig, kommt eine Meldung mit einer Liste statt fünf Fenster.

## E-155: Gebaut wird nur auf eigenem Grund, ein zweites Eigenheim als Ziel

- Datum: 2026-12-29
- Anlass (Entwickler, dritte Liste aus dem Spieltest): Bauen soll nur auf dem eigenen Grundstück und auf dem Gelände des eigenen Vereins gehen. Wer ein Grundstück auf der höchsten Stufe hat, darf ein zweites abstecken, es kostet anfangs fünfmal so viel.
- **Entscheid:** Löst E-096 («überall, wo Platz ist») und den Teil «öffentliches Land» von E-098 ab. Die Regel steht an einer Stelle (`BuildRules._check_owners`) und gilt für Vorschau und Server.
- **Ausnahmen:** Lagerbauten im eigenen Lager, das Baumhaus (es hat feste Bäume und passt auf kein Grundstück), gemeinsame Bauten des Tals. Grundstücke und Lager steckt man weiter überall ab.
- **Zweites Grundstück:** `max_home_plots` und `next_plot_factor` in `homes.tres`. «Höchste Stufe» heisst: alle Geschosse freigeschaltet. Beim Aufgeben gibt es den Anteil von dem zurück, was bezahlt wurde (`paid` im Grundstück). Ein Umzug nennt das Grundstück, das umziehen soll.
- Der Haken «Für die Abteilung bauen» ist weg: Wem ein Bau gehört, sagt der Boden darunter.
- Folgen: Was in alten Spielständen auf freiem Land steht, bleibt stehen und lässt sich abbauen.

## E-156: Der Materiallagerplatz zieht mit dem Pfadiheim um

- Datum: 2026-12-29
- Anlass (Entwickler, dritte Liste aus dem Spieltest): Der «Lagerplatz» der Abteilung soll «Materiallagerplatz» heissen und nach dem Bau des Vereinsheim-Platzes dorthin verschoben werden.
- **Entscheid:** Vor dem Pfadiheim wählt die Leitung wie bisher einen Platz auf der Abteilungswiese. Sobald das Pfadiheim abgesteckt ist, gilt nur noch die Vereinskiste an seinem Gartentor, und der Platz auf der Wiese wird frei (`DepartmentRegistry.move_storage_to_home`). Das Material gehört zur Abteilung, nicht zum Ort, und kommt darum ohne Schritt mit.
- **Bauten auf der Wiese** reisst das Spiel nicht ab: Eine gemeinsam gebaute Waldhütte soll nicht ungefragt verschwinden. Sie bleiben stehen, bis die Abteilung sie abbaut. So lange kann niemand sonst den Platz wählen.
- Der Lagerplatz eines Lagers (Zelte, Feuerstelle) heisst weiter «Lagerplatz».
- Folgen: Ältere Spielstände ziehen im Server-Takt von selbst um.

## E-157: Unterschriften im Pfadi-Pass, alle beginnen in der Wolfstufe

- Datum: 2026-12-29
- Anlass (Entwickler, dritte Liste aus dem Spieltest): Fragen soll man nicht einfach im Pass beantworten, sondern bei einer Figur, die unterschreibt. Man löst nur die Abzeichen der eigenen Stufe und steigt auf, wenn alles gelöst ist.
- **Unterschriften:** Jede der 112 Fragen hat eine Fachperson (`KnowledgeData.examiner`), 13 Figuren, die von Anfang an im Tal sind. Der Pass zeigt «Zu wem?» mit Ort und Zeiger, das Gespräch stellt die Fragen nacheinander und zeigt nach der richtigen Antwort die Erklärung.
- **Stufen:** `Progression.stage`, am Anfang «wolf». Abzeichen höherer Stufen gibt es erst nach dem Aufstieg. Löst den Satz «Keine Stufe ist gesperrt» aus E-075 ab.
- **«Alles gelöst»** heisst: alle 27 Abzeichen der Wolfstufe (danach je 28). Der Anteil ist ein Wert (`stage_up_share`), falls das im Spieltest zu lang wird.
- **Zähler laufen immer mit.** Sonst müsste man dieselben Beeren pro Stufe neu pflücken, und nichts soll verfallen.
- Folgen: Alte Spielstände beginnen in der Wolfstufe, verdiente Abzeichen und beantwortete Fragen bleiben. Die Uniform folgt der Stufe (E-175, vorher frei wählbar).

## E-158: Rondo, Spielen mit Griffen und Lieder-Import

- Datum: 2026-12-29
- Anlass (Entwickler, dritte Liste aus dem Spieltest): Das Rondo soll man finden oder kaufen, sobald man die Lieder kann. Dann spielt man wie auf einer echten Gitarre. Lieder und Griffe kommen später als Scans.
- **Zwei Modi:** Der bisherige bleibt unverändert als «Einfach». «Mit Griffen» hat sechs Saiten, wählbare Griffe, Zupfen und Anschlagen.
- **90 % gilt als gelernt**, 60 % bleibt «gelungen» für Aufgaben. Sonst würde die Hauptgeschichte (Lied im Kapitel 7) plötzlich viel schwerer. `songs_learned` wird jetzt immer neu gezählt statt hochgezählt.
- **Freischalten über Daten:** `ItemData.needs_stat` und `QuestData.needs_item`, geprüft auf dem Server. Damit lassen sich später auch andere Gegenstände freispielen.
- **Quelle der Lieder sind Textdateien** (`tools/songs/`), angelehnt an ChordPro, das viele Liederprogramme kennen. Das Werkzeug prüft Griffe rechnerisch und schreibt nur, wenn alles stimmt. Es ersetzt `tools/data/make_song_data.py`; die fünf Melodien sind unverändert übernommen.
- **Rechte:** Ohne `source` und `rights` kein Import. Scans bleiben ausserhalb des Repositorys.
- Folgen: Vier neue Saitenklänge (gerechnet). Neue Lieder brauchen keinen Code.

## E-159: Touch-Steuerung drückt dieselben Aktionen wie Tasten

- Datum: 2026-12-29
- Entscheid (Entwickler): Handy und Tablet, Grössen nach dem Handy; rennen mit dem Stick über den Ring hinaus; «zuerst auswählen, dann herstellen» nur mit Touch;
  nach dem ersten Schritt auf einem echten Gerät die Bildrate messen. Die Minikarte liegt mit Touch oben rechts, damit unten beide Daumen Platz haben.
- **Keine eigene Steuerung für jedes System:** Stick und Knöpfe schicken `InputEventAction`. Figur, Pferd, Kanu und Angeln bleiben unverändert.
- **Godots eigener `VirtualJoystick`** statt eines Plugins.
- **Unechte Mausklicks bleiben an** (`emulate_mouse_from_touch`), damit alle Fenster mit dem Finger gehen. In der Welt hält sie die Wischfläche (`LookArea`) auf.
- **Umschalten von selbst:** Finger zeigt die Knöpfe, Taste, Mausklick oder Gamepad blendet sie aus. Am PC ändert sich sonst nichts.
- Alternativen: Plugin für den Stick (unnötig); feste Knöpfe für jede Aktion (zu viele auf einem Handy); die Minikarte unten lassen (liegt unter dem Daumen).
- Folgen: Schritte T2 bis T6 im [Plan](../gameplay/touch-steuerung.md). Android war erst für Phase 5+ vorgesehen (E-033 gilt weiter: eigene, vereinfachte Grafik).
- Gemessen am 2026-12-30 auf einem Samsung S23 («Mittel»): läuft, aber GPU 100 % und CPU 90 %, das Handy wird sehr warm. Es braucht ein eigenes, sparsameres Profil fürs Handy, bevor T2 bis T6 kommen.

## E-160: Eigenes Grafikprofil «Handy» mit 30 Bildern pro Sekunde

- Datum: 2026-12-30
- Entscheid (Entwickler): eigenes Profil, 30 Bilder pro Sekunde als Vorgabe. Grund ist die Messung auf dem Samsung S23 mit «Mittel» (E-159).
- **30 statt 60:** Halb so viele Bilder heisst rund halb so viel Arbeit, also weniger Wärme und Akku. Das Ziel von 60 (E-101) gilt weiter am PC; am Handy bleibt 60 wählbar.
- **Die Bildrate gehört neu zum Profil** (`fps_limit`), überschreibt aber nie eine selbst gewählte.
- **Nur auf Handy und Tablet** (`mobile_only`), am PC mit `-- --touch`. Auf Android ist es der erste Start, auch auf Geräten ohne Vulkan (vorher «Mittel» oder «Niedrig»).
- Alternativen: «Niedrig» nehmen (volle Auflösung, 60 Bilder); «Mittel» senken (trifft auch PCs).
- Folgen: auf dem S23 nachmessen, dann Schritt T2 der Touch-Steuerung.

## E-161: Frage nach dem gedruckten Rondo im Profil

- Datum: 2026-12-30
- Entscheid (Entwickler): Beim Erstellen des Profils muss man angeben, ob man das Liederbuch «Rondo» als gedrucktes Buch besitzt. Der Entwickler bezeichnet die Lieder, die es nur damit gibt.
- **Pflichtfrage als letzter Schritt** beim Gestalten der Figur. Ältere Profile werden beim nächsten Start einmal gefragt. Ohne Antwort (z. B. Start mit `--solo`) gilt «Nein».
- **Selbstauskunft:** Das Spiel kann den Besitz nicht prüfen. Die Antwort steht nur im Profil dieses Computers und geht mit jedem gespielten Lied an den Server, der sie prüft, aber nicht speichert.
- **`license` ist Pflicht für Lieder im Rondo** (`buch` oder `frei`), damit kein geschütztes Lied aus Versehen offen bleibt. Grundlieder sind immer frei, weil die Geschichte sie braucht.
- Offen: Die Sperre ersetzt keine Erlaubnis der Rechteinhaber, denn die Lieder stecken in jeder Kopie des Spiels. Vor einer Veröffentlichung mit Verlag und SUISA klären.
- Alternativen: Code aus dem Buch eintippen (gibt es im Rondo nicht); geschützte Lieder gar nicht mitliefern, sondern jede Person importiert sie selbst (bleibt möglich, falls die Erlaubnis fehlt).

## E-162: Mit Griffen klingt nur, was man richtig spielt

- Datum: 2026-12-30
- Entscheid (Entwickler): Musik soll nur klingen, wenn man richtig drückt. Falsch gespielt soll es falsch klingen, wie auf einer echten Gitarre.
- Die Melodie lief bisher immer mit. Neu gehört jeder Melodieton zu einem Anschlag und klingt nur, wenn dieser getroffen ist.
- **Falsch** (Griff, Saite oder Moment): Die Saiten klingen leicht verstimmt (`wrong_detune` in den Freizeit-Werten), dazu ein kurzes Schnarren (`guitar_buzz`). Nur den falschen Griff sauber klingen zu lassen reicht nicht, denn ohne Melodie klingt jeder Griff für sich schön.
- Ohne Lied, vor dem ersten und nach dem letzten Ton spielt man frei und sauber. Der Modus «Einfach» bleibt, wie er ist.

## E-163: Touch-Steuerung – Texte, Einstellungen und Bedienung der Minispiele

- Datum: 2026-12-30
- Entscheid: Schritte T2 bis T6 des [Plans](../gameplay/touch-steuerung.md) sind gebaut.
- **Ein Text für beide Steuerungen:** `{key:…}` nennt mit Touch den Knopf. Texte in `data/` sind so formuliert, dass sie für Maus und Finger stimmen. Nur im Code gibt es einzelne eigene Fassungen.
- **Antippen statt Darüberfahren** (`TouchTips`): Ein Ding mit Erklärung zeigt sie beim Tippen; Knöpfe tun weiterhin, was darauf steht.
- **Bogen mit Wischen statt Zeigen:** Der Finger verdeckt sonst die Scheibe.
- **Oberfläche rückt über die Bildschirmtastatur** (`KeyboardShift`), statt jedes Fenster einzeln umzubauen.
- **Eigene Einstellungen:** Grösse, Deckkraft, Tempo, Seiten. Auf dem Handy lässt sich Touch nicht ausschalten, sonst wäre das Spiel nicht mehr bedienbar.
- **Kein Touch-Knopf vergessen:** Ein Test verlangt für jede Aktion einen Knopf oder eine Begründung.
- Alternativen: eigene Touch-Fassung jedes Textes (doppelte Pflege); Knöpfe frei verschieben (viel Aufwand, zuerst sehen, ob es jemand braucht).
- Folgen: Bildschirmtastatur, Daumenreichweite und Wärme sind nur auf einem Gerät prüfbar (T7).

## E-164: Testwelt zum direkten Ausprobieren

- Datum: 2026-12-30
- Wunsch (Entwickler): einzelne Dinge testen, zum Beispiel die Gitarre, ohne vorher alles freizuspielen.
- **Eigenes Spiel statt Schummelbefehle im echten:** Die Testwelt speichert nichts (`SaveSession.enabled`), darum kann sie keinen Spielstand verfälschen, und jeder Test beginnt gleich.
- **Nur im Editor und in Test-Exporten** (`OS.is_debug_build()`) und nur allein. So bleibt der Server im gemeinsamen Spiel die einzige Stelle, die etwas vergibt.
- **Vorbereitungen sind Daten** (`data/testing/setups/`): Eine neue braucht keinen Code.
- Alternativen: Chat-Befehle wie `/gib gitarre` (müssten auf Servern gesperrt werden und verändern den echten Spielstand); ein fertiger Spielstand zum Laden (veraltet mit jeder Änderung).
- Folgen: Speichern und Laden kann man in der Testwelt nicht prüfen. Anleitung: [Testwelt](../tutorials/testwelt.md).

## E-165: Mit Griffen steht die Bedienung immer da

- Datum: 2026-12-30
- Anlass (Entwickler): Mit Griffen ist die Gitarre zu schwer zu bedienen, die Bedienung soll angezeigt werden. Bisher standen die Tasten nur unten im Hinweis,
  und sobald ein Lied begann, stand dort der Liedtitel.
- **Drei Orte, eine Darstellung** (`KeyCap`): Übersicht aller Tasten, der nächste Handgriff als Satz («Griff G [1] dann [Q] zupfen») und die Taste direkt auf
  Saiten, Kreisen, Balken und Griffen. Die Taste leuchtet, sobald man sie drücken soll.
- **Passt sich an:** Tastatur (Namen der eigenen Tastatur), Gamepad (nach dem ersten Knopfdruck) oder Finger. Mit Touch steht nur der nächste Handgriff da.
- **Schwierigkeit unverändert:** Takt, Treffer und Erfahrung bleiben gleich, es ist nur eine Anzeige.
- Mit grosser Schrift macht das Fenster während eines Lieds Platz wie auf dem Handy, sonst wären die Griffbilder nicht mehr zu sehen.
- Alternativen: Erklärfenster vor dem ersten Lied (vergisst man beim Spielen); Lied wartet auf den richtigen Griff (wäre ein eigener Übungsmodus).

## E-166: Schenken und Tauschen

- Datum: 2026-12-30
- Wunsch (Entwickler): Schenken und Tauschen, bisher zurückgestellt.
- **Beide sagen Ja:** Ein Geschenk kommt erst nach der Zusage an, ein Tausch erst, wenn beide dieselbe Fassung bestätigt haben. Jede Änderung löscht beide Zusagen.
- **Keine Batzen, kein Markt** (Konzept 8.6): Das verhindert Betrug und Echtgeldhandel. Dinge der Geschichte, Krawatte und Rondo sind persönlich (`ItemData.is_personal`).
- **Nichts wird zurückgelegt:** Der Rucksack bleibt bis zum Abschluss unberührt, geprüft wird am Schluss in einem Schritt. So kann bei einem Abbruch nichts verloren gehen.
- **Erfahrung nur fürs erste Geschenk an jede Person**, sonst würde man Holz im Kreis herumreichen.
- Alternativen: Dinge auf den Boden legen (jeder könnte sie nehmen, müsste gespeichert werden); Tauschkiste im Dorf (wäre ein Markt).
- Folgen: Man muss nahe beieinander stehen und beide online sein. Details: [Schenken und Tauschen](../gameplay/schenken-und-tauschen.md).

## E-167: Quests zu den Etappen, unabhängig von der Hauptgeschichte

- Datum: 2026-12-30
- Anlass (Entwickler): prüfen, ob es für Jungwolf, Sternwolf, Zweisternwolf und für die drei Etappen der Pfadistufe eigene Quests gibt. Es gab keine, nur Zähler und Fragen.
  Vier Aufgaben (Karte, Kompass, Orientierungslauf, Rudel) liessen sich nur mit der Hauptgeschichte erfüllen.
- **Je vier Quests pro Etappe** (24), Wolfstufe bei Ayla, Pfadistufe bei Luca. Sie brauchen nur die fertige Ausbildung und die Etappe davor (`QuestData.step_badge`).
- **Freiwillig:** Das Abzeichen verlangt keine Quest, aber was man dabei tut, zählt für seine Aufgaben. Wer ein Abzeichen schon hat, verliert nichts.
- **Zwei Wege für dieselbe Aufgabe** (`BadgeTask.also`): Die vier Aufgaben aus der Geschichte erfüllt auch eine Etappen-Quest.
- **Zwei neue Zieltypen:** «signature» (Unterschriften holen, schon Vorhandenes zählt) und «count» (etwas mehrmals tun, gezählt ab jetzt).
- Alternativen: Quests von selbst beginnen lassen (zu viele auf einmal im Tagebuch); neue Pflichtaufgaben im Abzeichen (würde angefangene Etappen erschweren).
- Folgen: Ein Test spielt alle 24 durch und prüft, dass keine Etappe auf die Geschichte wartet. Details: [Abzeichen](../gameplay/abzeichen.md#quests-zu-den-etappen-e-167).

## E-168: Server-exe ohne Grafik

- Datum: 2026-12-30
- Wunsch (Entwickler): Der reine Server soll sehr schnell sein und gar keine Grafik laden; dazu eine eigene exe, die nur den Server startet und mitgeliefert wird.
- Ausgangslage: Der Server lud die Welt wie das Spiel im Profil «Hoch»: 650 m Umkreis mit Gras, Kleidern und Tieren, 24 700 Nodes, rund 1200 MB.
- **Zwei Wege, die sich ergänzen:** Der Code baut auf dem reinen Server nur auf, was für die Regeln zählt (`LaunchMode.is_pure_server`), und die exe enthält
  Bilder und Modelle gar nicht (Export-Vorlage «Server», `strip`). Das Erste hilft auch beim Start aus dem Projekt und in den Tests.
- **Dieselbe Welt:** Bäume, Höhen und Wände rechnet weiterhin derselbe Code. Weggelassen wird nur, was daraus gezeichnet würde; ein Test vergleicht beides.
- **30 Rechenschritte pro Sekunde** statt 60: Positionen kommen ohnehin nur 15-mal pro Sekunde an.
- **Eigener Speicherordner und keine Einstellungen:** Die exe teilt den Benutzerordner mit dem Spiel. Damit sie weder dessen Spielstand noch dessen
  Grafikeinstellungen verändert, speichert sie in `%APPDATA%\Scoutgame Server` und schreibt nie in `settings.cfg`.
- Alternativen: ein eigenes Server-Projekt (doppelter Code, die Regeln liefen auseinander); nur die exe ohne Änderung am Code (die Figuren, Animationen und
  Pflanzen wären trotzdem entstanden, nur ohne Bilder).
- Folgen: Neues, das nur zum Anschauen da ist, gehört in der Hauptszene in `Main.SCREEN_ONLY` oder fragt `LaunchMode.is_pure_server`. Nach jeder Änderung am Spiel
  die exe neu bauen. Linux: E-170. Messwerte: [Lasttest](../spieltests/lasttest.md), Anleitung: [Der Server](../multiplayer/dauerbetrieb.md#server-exe).

## E-169: Weniger Speicher für Bilder und Figuren

- Datum: 2026-12-30
- Wunsch (Entwickler): bessere Leistung auf Handy und PC.
- Gemessen: Die Bildrate ist auf dem PC in Ordnung, der Speicher nicht. Nach dem Start lagen 871 MB Bilder im Grafikspeicher, und jede Figur hielt alle
  Kleider und Frisuren bereit (18 MB pro Person, bei zwölf Personen und dem Dorf mehrere hundert MB).
- **Bilder beim Laden verkleinern statt doppelt mitliefern:** Die importierten Bilder enthalten jede Stufe schon. `SmallTextureLoader` lässt die feinste weg. Das
  braucht keinen Rechenaufwand und keine zweiten Dateien.
- **Figuren:** Ein Teil bekommt seine Form erst, wenn es getragen wird (`PlayerVisual`).
- Alternativen: Bilder kleiner importieren (träfe auch «Ultra»); zwei Fassungen im Projekt (doppelt so gross, zwei Stände); Texture-Streaming (kann Godot 4.8 nicht).
- Folgen: Die Bildgrösse wechselt erst mit einem Neustart. Messwerte: [Grafikprofile](grafikprofile.md#speicher-für-bilder-und-figuren-e-169).

## E-170: Server auf dem NAS als Docker-Paket

- Datum: 2026-12-31
- Wunsch (Entwickler): Der Server soll auf dem NAS in Docker laufen, mit eCamp und den Serverdateien des Spiels.
- **Ein fertiger Ordner statt eines Bauplans:** Der PC baut die Abbilder, das NAS lädt sie aus Dateien. So braucht es dort weder Quellcode noch Internet, und es
  läuft genau das, was geprüft wurde. Es wird nichts in ein öffentliches Verzeichnis geladen.
- **Der Spielserver startet kein Docker:** Dafür müsste er das ganze NAS steuern dürfen. Stattdessen startet Docker alles, und der Server wartet auf die Brücke.
- **Eigene Netze:** Von aussen ist nur der Spiel-Port offen. Das Spiel erreicht die Brücke, nur die Brücke erreicht eCamp.
- **Rechenkern auch für Linux,** sonst rechnet der Server die Landschaft zwei- bis dreimal so langsam.
- **Gefunden dabei:** Die Server-Exporte (auch die exe aus E-168) verloren Listen, die im Skript mit `= []` vorbelegt waren: Tore des Tannentals, Namen der Dörfer.
  An einer Stelle lag der Boden 2,5 m tiefer als im Spiel. Behoben; dazu ein Test, ein Vergleichsbefehl (`--land-check`), und vor jedem Bau wird Godots
  Zwischenspeicher geleert, der geänderte Skripte nicht bemerkt.
- Alternativen: Quellcode aufs NAS und dort bauen (langsam, braucht Klon und Internet); nur den Spielserver in Docker und eCamp anderswo (zwei Dinge zu betreiben);
  auch ARM (erst, wenn ein solches NAS da ist).
- Folgen: Nach jeder Änderung am Spiel `build_docker.ps1 -OnlyGame` und die Datei aufs NAS kopieren. Anleitung: [Server auf dem NAS](../multiplayer/nas.md).

## E-171: Gesprochene Dialoge mit künstlichen Stimmen

- Datum: 2026-12-31
- Wunsch (Entwickler): Die Dialoge sollen vorgelesen werden, jede Figur mit eigener Stimme, vorerst nur Deutsch. Neue Figuren sollen automatisch dazukommen.
- **Fertige Aufnahmen statt Stimmen des Betriebssystems:** Dort hängt der Klang vom Gerät ab, und es gibt nur wenige Stimmen (auf dem Entwickler-PC vier deutsche, keine
  italienische).
- **Sprachmodell auf dem eigenen Computer (Qwen3-TTS, Apache 2.0):** Eine Stimme entsteht aus einer Beschreibung in Worten. So gibt es beliebig viele, keine ahmt eine echte Person
  nach, und kein Text verlässt den Computer. Im Spiel läuft kein Modell.
- **Der angezeigte Absatz ist der Schlüssel,** wie bei den Übersetzungen (E-027). Quests, Figuren und Server mussten dafür nicht geändert werden.
- **Automatisch:** `make_voices.py` findet neue Figuren und Texte selbst, ein Test erinnert daran.
- **Schweizer Wörter vorgesprochen:** «Grüezi», «Sali», «Merci», «Rösti» und «Zvieri» las das Modell falsch. Der Entwickler hat sie vorgesprochen; das Modell übernimmt daraus nur die
  Aussprache, und eine Lauterkennung (wav2vec2, Apache 2.0) wählt den besten von vielen Versuchen. Die Aufnahmen bleiben auf dem Computer. Verworfen: Chatterbox VC (wandelt eine Stimme
  in eine andere um, verändert aber ü und ö); Modelle für Schweizerdeutsch (Lizenz, Zugang oder feste Stimmen passen nicht, und unsere Texte sind Hochdeutsch).
- Alternativen: Azure (Schweizer Stimmen, aber Konto und Cloud); Piper (klein, aber wenige Stimmen, jede mit eigener Lizenz); Menschen aufnehmen (am schönsten, aber jede
  Textänderung braucht eine neue Aufnahme; einzelne Dateien lassen sich später ersetzen).
- Folgen: Wechselnde Teile wie Dorfnamen spricht die Stimme allgemein. Nach neuen Texten braucht es einen Computer mit Nvidia-Grafikkarte. Anleitung: [Stimmen](../gameplay/stimmen.md).

## E-172: Abteilungen ohne Mitglied werden nach 90 Tagen gelöscht

- Datum: 2026-12-31
- Anlass: Trat das letzte Mitglied aus, blieb die Abteilung leer bestehen. Niemand konnte beitreten, und Name, Materiallagerplatz und Pfadiheim waren für immer belegt.
- Wunsch (Entwickler): Nach 90 Tagen ohne Mitglied löschen.
- **Nur ohne Mitglied:** Wer lange nicht spielt, bleibt Mitglied, und die Abteilung ruht wie bisher (E-028). Aufgelöste Abteilungen belegen nichts; ihre Datei bleibt liegen.
- **Alles geht mit:** Pfadiheim, Bauten, Material, Kasse und Chronik. Blieben die Bauten stehen, könnte sie niemand abbauen, und der Platz wäre weiter besetzt.
- **Die Frist beginnt mit dem Server-Takt nach dem Austritt** (`Department.empty_since`), bei Abteilungen, die schon vorher leer waren, mit dem ersten Start dieser Version.
- **Speichern:** Im Journal steht die gelöschte Abteilung als `null`, die Datei verschwindet beim nächsten vollen Speichern. In den Tagessicherungen bleibt sie, bis diese wegfallen.
- Alternativen: sofort löschen (ein Versehen wäre nicht mehr zu retten); nur Name und Platz freigeben und die Chronik behalten (Daten, die niemand mehr sieht).
- Folgen: Der Wert steht in `data/balancing/guilds.tres` (`empty_delete_days`). Das letzte Mitglied sieht vor dem Austreten einen Hinweis.

## E-173: Action durch Geländespiele, Wettkämpfe und Feste

- Datum: 2027-01-01
- Wunsch (Entwickler): Dem Spiel fehlt der Kick. Es soll Wettkampf, Action und wiederkehrende Events geben, aber kein Geballer. Sicher dabei: Ostern, 1. August, Winter und Weihnachten.
- Entscheid (Entwickler): Alle neun Vorschläge aus [Kapitel 13](../konzept/12-action-und-events.md#1310-die-entscheide) gelten:
  1. Gegenspieler, Zeitdruck und Verlieren sind erlaubt, aber nur in freiwilligen Runden. Wer verliert, bekommt dieselben XP und behält alles.
  2. Herzstück ist das Schmugglerspiel mit Bändeli.
  3. Schneebälle und Wasserballone wirft man nur mit Bändeli, ohne Schaden.
  4. Rivalen sind die fünf Jugendlichen der Abteilung Dohlenstein.
  5. Bestenlisten nur auf dem eigenen Server, abschaltbar.
  6. Die Jahreszeit folgt dem echten Kalender (bisher vorgesehen: Wechsel alle 8 Wochen).
  7. Feste kann man nachfeiern.
  8. Feuerwerk ohne Knall.
  9. Zuerst der Fangtest in der Testwelt, dann Ostern bis zum 20. März 2027.
- **Ersetzt:** «keine Gegner, kein Zeitdruck» aus Kapitel 2. Im Alltag, in der Geschichte und beim Bauen gilt das weiterhin.
- **Der Fangtest entscheidet, ob es weitergeht:** Beginnen nicht mindestens 3 von 5 Testpersonen von sich aus eine zweite Runde, ändern wir die Idee, bevor viel gebaut ist.
- Alternativen: Kämpfe mit Waffen (passt weder zur Pfadi noch zum Alter ab 12); nur Rennen gegen die eigene Zeit (niemand verfolgt einen, der Kick bleibt klein).
- Folgen: Die Schritte 0 bis 5 stehen in der [Arbeitsliste](../../entwicklung.md). Der Fangtest ist in [Fangtest](../gameplay/fangtest.md) beschrieben.

## E-174: Streiche an Haustüren und in der eigenen Gruppe

- Datum: 2027-01-01
- Wunsch (Entwickler): Streiche, die man anderen Spielern spielen kann, und vor allem an den Häusern der NPCs.
- **Harmlos und wieder gut:** Nichts geht kaputt, niemand verliert etwas. Was man anrichtet, putzt man selbst wieder weg, sonst macht es der Bewohner.
- **Der Kick ist die Mutprobe:** Nach jedem Streich kommt jemand heraus. Wer gleich wegrennt, ist sicher. Wer sich in der Nähe versteckt und unentdeckt bleibt, hat einen
  Meisterstreich. So wählt man selbst, wie viel man wagt (freiwillig, E-173).
- **Erwischt ist keine Strafe:** Gleich viele XP wie beim Entwischen. Vor dem nächsten Streich bringt man die Sache in Ordnung (putzen oder sich entschuldigen); nach fünf Minuten
  ist sie vergessen. XP zählen wie überall bei Wiederholungen immer weniger.
- **Nur Wohnhäuser.** Läden, Gasthaus, Altersheim und das Haus von Tante Vreni (Tür der Geschichte) haben keine Streich-Tür.
- **Unter Mitspielenden nur in der eigenen Gruppe:** Einer Gruppe tritt man freiwillig bei, im Gruppenfenster lässt es sich zusätzlich abschalten, und Blockierte können es nie. Ein
  Streich aufs Mal, danach Ruhe. Die Scherze schränken niemanden ein, fallen von selbst ab, und wer ihn abnimmt, erfährt, von wem er war. Zettel haben nur feste Texte.
- **Der Server entscheidet alles,** auch wohin der Bewohner rennt und wen er sieht; die anderen Programme zeigen ihn nur. Gespeichert wird nur die Einstellung.
- Alternativen: Streiche an allen in der Nähe (lädt zum Plagen ein); eigener Zetteltext (bräuchte Moderation, E-081); Batzen als Strafe (widerspricht «niemand verliert etwas»).
- Folgen: [Streiche](../gameplay/streiche.md), Werte in `data/balancing/pranks.tres`, jeder Streich ist eine Datei in `data/pranks/`.

## E-175: Anmeldung beim Server, Uniform nach Stufe, Leistungstest beim ersten Start

- Datum: 2027-01-01
- Anlass (Entwickler, Testergebnisse): Niemand soll auf einem Server anonym spielen oder eine fremde Figur übernehmen können, und man will am Handy weiterspielen, wo man am
  PC aufgehört hat. Dazu Wünsche zu Figur, Menü und Grafik.
- **Konto pro Server mit Name und Passwort.** Das schränkt die Regel «kein Login-Zwang» ein: Sie gilt weiter fürs Sologame, auf einem Server braucht es ein Konto. Es gibt keine
  Zentrale und keine E-Mail-Adresse; ein vergessenes Passwort setzt zurück, wer den Server betreibt.
- **Das Passwort bleibt auf dem Gerät.** Hinaus geht nur ein daraus berechneter Schlüssel, verschlüsselt für genau diesen Server. Der Server speichert davon eine Prüfsumme.
- **Angemeldet wird vor dem Spiel,** in der Anmeldephase von Godot. Wer nur am Schalter steht, sieht nichts von der Welt und kann dort nichts auslösen.
- **Ein Konto spielt auf einem Gerät aufs Mal.** Das neue übernimmt, das alte bekommt eine Meldung. Umgekehrt (das neue abweisen) käme man nach einem Funkloch nicht mehr herein.
- **Alte Konten** bleiben: Das Gerät wird erkannt, einmal wählt man Name und Passwort.
- **Aussehen gehört zum Konto** (ändert E-055). Im Sologame bleibt es auf dem Gerät.
- **Einladungscode** erst fragen, wenn der Server einen verlangt (E-102).
- **Uniform folgt der Stufe** (ändert E-137 und E-157). Neue Figuren sind immer in der Wolfstufe.
- **Unterschiede zwischen den Geschlechtern erst ab der Pfadistufe** (ändert E-147), und nur als Form der Kleider. Kinder der Wolfstufe sehen alle gleich aus.
- **Menü:** «Gemeinsam spielen» zuoberst mit gemerkten Servern, das Sologame klein zuunterst.
- **Leistungstest** beim ersten Programmstart statt fest «Hoch». Gemessen wird eine eigene kleine Szene statt des Namens der Grafikkarte, denn eine Namensliste wäre immer veraltet.
- Alternativen: zentrales Konto für alle Server (braucht einen Dienst, den jemand betreibt und schützt); Anmeldung mit Google oder Apple (fremder Dienst, echte Daten); nur
  ein Code zum Übertragen aufs zweite Gerät (schützt den Namen nicht).
- Folgen: Spiel und Server müssen zusammen erneuert werden, ältere Fassungen kommen nicht mehr herein. [Netzwerk](../multiplayer/netzwerk.md#anmelden-mit-konto-e-175),
  [Aussehen](../gameplay/aussehen.md), [Leistungstest](grafikprofile.md#leistungstest-beim-ersten-start-e-175).

## E-176: Neueres Spiel auf älterem Server, und ein schlanker Server

- Datum: 2027-01-01
- Wunsch (Entwickler): Ein neueres Spiel soll auch auf einen älteren Server kommen. Ist der Server neuer, sagt das Spiel es beim Beitreten; nur kleine Erweiterungen wie neue Farben
  sollen trotzdem gehen. Und der Server soll keine grossen Bild- oder Tondateien enthalten.
- Bisher (E-085) genügte ein einziger neuer Gegenstand oder eine andere Versionsnummer, und niemand kam mehr hinein.
- **Entscheid: Der Client vergleicht, was beide kennen.** Kennt er alles, was der Server kennt, darf er mitspielen. Der Server entscheidet ohnehin alles und lehnt Unbekanntes ab.
  Umgekehrt ginge es schief: Ein Gegenstand im Rucksack, den das Spiel nicht kennt, lässt sich weder zeigen noch benutzen.
- **Zwei harte Grenzen bleiben:** die Netzwerk-Funktionen (Godot nummeriert sie je Skript durch, eine neue verschiebt dort alle folgenden) und der Boden im Tannental (Figuren
  stünden in der Luft). Ein ganz neues Skript mit Netzwerk-Funktionen stört den älteren Server nicht.
- **Beide Seiten schreiben ins Protokoll, was verschieden ist.** Anlass: «Ihr habt beide Version 0.1.0, aber nicht denselben Stand» half beim ersten Beitritt auf dem NAS nicht weiter.
  Bei gleicher Nummer sagt die Meldung jetzt auch, wer den neueren Stand hat, sofern nur eine Seite mehr kennt.
- **Erst fragen, wenn der Stand verschieden ist.** Verglichen wird in der Anmeldephase (E-175), vor Name und Passwort. Fassungen von vor der Anmeldung passen nicht mehr dazu,
  gelockert ist es erst ab da.
- **Server:** Die Aufnahmen der Dialoge (E-171) und die Bodentexturen gehören nicht hinein. Das Datenpaket schrumpft von 104 auf 24 MB, die Landschaft ist Byte für Byte dieselbe.
- Alternativen: eine von Hand gepflegte Protokollnummer (wird vergessen); den Server Fehlendes nachliefern lassen (viel Code, Bilder und Modelle müssten mit).
- Folgen: Neue `@rpc`-Funktionen gehören wenn möglich in ein eigenes Skript. Wer eine bestehende ändert, braucht überall den neusten Stand. Tabelle: [Netzwerk](../multiplayer/netzwerk.md).

## E-177: Der Server auf dem NAS startet auch ohne passende Dateirechte

- Datum: 2027-01-01
- Anlass: Auf dem NAS (Synology) startete `spiel` endlos neu, weil der Benutzer aus der `.env` nicht in den Ordner `spielstand` schreiben durfte. Zu sehen war nur ein leerer Ordner.
- **Entscheid: Erst der eingestellte Benutzer, sonst root im Container.** Geprüft wird durch Ausprobieren, denn die Zugriffslisten einer Synology sieht man im Container nicht.
- Preis: Im Notfall läuft der Server mit mehr Rechten als nötig, aber nur im Container. Vom NAS sieht er dort einzig den Ordner `spielstand`. eCamp läuft ohnehin so.
- **Das Protokoll liegt zusätzlich im Ordner `spielstand`.** Es übersteht eine neue Version und lässt sich ohne Docker-Befehle öffnen.
- Alternativen: den Spielstand in einem Docker-Volume ablegen (keine Rechteprobleme, aber die Dateien wären versteckt und fehlten leicht in der Sicherung); `PUID` und `PGID`
  zwingend richtig verlangen (so war es, und es scheiterte beim ersten Versuch).
- Folgen: `PUID` und `PGID` sind freiwillig. Umsetzung: `server/nas/image/start.sh`, Anleitung: [Server auf dem NAS](../multiplayer/nas.md).

## E-178: Der Server wartet, bis ein Spiel fertig geladen hat

- Datum: 2027-01-01
- Anlass: Beim Prüfen der neuen [PC-Version](../tutorials/pc-version.md) stand das Spiel nach dem ersten Beitritt über 20 Sekunden still. Der Server trennte es nach 6 Sekunden, und im
  Spiel war davon nichts zu sehen. Die lange Geduld beim Laden endete schon, sobald die Hauptszene stand, also gerade vor dem langen Stillstand.
- **Entscheid (Entwickler): Die Geduld gilt bis zum Ende des Ladens.** Das Spiel schickt seine Position erst ohne Ladebild, und die erste Position beendet die Geduld auf beiden Seiten.
- **Keine neue Netzwerk-Funktion.** Sonst kämen ältere Spiele, etwa die App auf dem Handy, nicht mehr auf den neuen Server (E-176).
- Preis: Stürzt ein Spiel beim Laden ab, steht seine Figur bis zu 90 Sekunden herum.
- Alternativen: die Geduld immer 90 Sekunden lassen (auch im Spiel stünden Figuren so lange herum); eine eigene Nachricht «geladen» (sperrt ältere Spiele aus).
- Folgen: Der neue Server hilft meistens auch älteren Spielen. Ganz sicher ist es erst, wenn auch Spiel und App neu gebaut sind. Anleitung: [Netzwerk](../multiplayer/netzwerk.md#geduld-beim-laden-e-178).
