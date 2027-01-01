# Entwicklungsstand – Checkliste bis zur Alpha

Arbeitsliste zum [Entwicklungsplan](documentation/konzept/09-entwicklungsplan.md). Nach jedem erledigten
Schritt wird hier abgehakt (`[x]`) – so ist in jeder neuen Sitzung sofort klar, wo es weitergeht.

**Nächster offener Punkt:** Anmeldung am echten Server mit PC und Handy ausprobieren (Punkt 0, E-175), dann Fangtest und Streiche. Die Streiche sind schon im richtigen Spiel, der Fangtest nur in der Testwelt. Macht der Fangtest Spass, kommt als Nächstes Ostern (Schritt 1), sonst ändern wir die Idee.

**Jetzt beim Entwickler:**

0. **Anmeldung und neue Figur prüfen** ([Prüfplan](documentation/spieltests/pruefplan.md) X104 bis X109): Konto am PC anlegen, am Handy weiterspielen; Leistungstest auf dem S23
   und auf einem schwächeren PC. Der Server auf dem NAS braucht dafür die neue Version (`tools/export/build_docker.ps1 -OnlyGame`), Fassungen von vor der Anmeldung passen nicht dazu. Server,
   PC-Version und App vom 1. Januar 2027 (abends) passen zusammen und liegen in `builds`.
   **Fangtest spielen:** Testwelt → «Fangtest: Kiwi» und «Fangtest: Zöllner» ([Anleitung](documentation/gameplay/fangtest.md), X102), zuerst selbst, dann mit 5 Personen.
   Beginnen mindestens 3 von sich aus eine zweite Runde? Ostersonntag ist am 28. März 2027, das Osterfest müsste bis zum 20. März stehen.
   Dann **Streiche spielen:** Testwelt → «Streiche» ([Anleitung](documentation/gameplay/streiche.md), X103).
1. **Von Hand prüfen:** [Prüfplan](documentation/spieltests/pruefplan.md), zuerst die Teile U bis X, dort vor allem das Neuste: X87 bis X91 (Handy), X92 (Testwelt), X94 und X95
   (Schenken und Tauschen zu zweit), X96 und X97 (Quests zu den Etappen), X98 (Server-exe auf einem anderen Computer), X99 (kleinere Bilder), X100 (Server auf dem NAS),
   X101 (Stimmen anhören).
2. **Handy:** Profil «Handy» auf dem S23 messen und Kapitel 1 nur mit den Fingern spielen ([Android-App](documentation/tutorials/android-app.md)).
3. **Geschichte** Kapitel 1 bis 7 mit echten Personen spielen, dabei Geräusche anhören, Knoten mit einem echten Seil nachknüpfen (E-089), Baukosten und Mengen der
   Stufen-Abzeichen (E-075) beurteilen.
4. **Liefern:** Scans der Lieder und Griffe ([Anleitung](documentation/gameplay/lieder-importieren.md)); Rechte pro Lied, auch für «Eine Seefahrt»; welche Lieder das gedruckte
   Rondo brauchen (`license: buch`, E-161).
5. **Gegenlesen lassen:** Kurse zur Ersten Hilfe durch eine Fachperson.
6. **Meilensteine:** Stil-Test M4 (`tests/art/kit_showcase.tscn`), [Test auf schwachem PC](documentation/spieltests/schwacher-pc.md),
   [Test mit 5 Personen](documentation/spieltests/README.md) → Tag `v0.1-prototyp`; Spielspass-Test 2 mit 4 bis 6 neuen Personen → Tag `v0.2-slice`.

**Zurückgestellt (Entscheid Entwickler):** Moderation (E-081), Schnellreise per Karte
(Befehle gibt es, E-131).
**Grafik, gewollt einfacher (E-121):** Streupflanzen und Bäume in «Mittel» und tiefer.

Legende: `[x]` erledigt · `[ ]` offen · `[~]` teilweise / vorläufig erledigt (Bemerkung dahinter)

---

## Phase 2 – Prototyp

### Block A – Spielspass beweisen

#### Woche 1: Projekt, Spielerfigur, Kamera, Testgelände
- [x] Godot-Version festlegen (4.8 stable, E-013) und im README eintragen
- [x] `project.godot` mit Eingabebelegung (Tastatur + Gamepad), Physik-Ebenen, Autoload `Events`
- [x] Ordnerstruktur nach Technik-Kapitel 9.3 (nur benötigte Ordner)
- [x] Konfigurationsressourcen `PlayerConfig` / `CameraConfig` mit Werten in `data/balancing/` (E-014)
- [x] Spielerfigur: Gehen, Rennen, Springen (Kojotenzeit, Sprungpuffer), Drehen, Sturz-Rücksetzung
- [x] Third-Person-Kamera: Maus/Gamepad, Zoom, SpringArm gegen Wände, Physik-Interpolation
- [x] Testgelände 120 × 120 m (CSG-Blockout): Weg, Pfadiheim-Klotz, Sprungkisten, Aussichtspunkt mit Rampe
      und Steilhang, Wäldchen, Himmel/Licht/Nebel
- [x] Rauchtest ohne Fenster (`tests/smoke_test.tscn`, 11 Prüfungen)
- [x] GUT einrichten – in Woche 2 nachgeholt (siehe dort)

#### Woche 2: Interaktion, Gegenstände, Inventar, Sammeln
- [x] Interaktionssystem: `Interactable` + `Interactor` + HUD-Hinweis «[E] …»
- [x] Beispielobjekte: Infotafel (Meldung im HUD), Laterne (an/aus)
- [x] GUT 9.7.1 als Test-Framework eingebunden, Lizenz eingetragen, erste Tests (13/13): Interaktion,
      Datenprüfung `data/balancing/`
- [x] `ItemData`-Ressourcenklasse + 9 Gegenstände in `data/items/` (Holz, Brett, Stein, Fasern, Seil …)
- [x] `GameData`-Autoload: lädt alle Ressourcen aus `data/`, Zugriff per ID
- [x] Inventar-Logik (`Inventory`, ganz-oder-gar-nicht), 12 Tests
- [x] Server-Anfragen (`Server`-Autoload, E-016): Sammeln, Sprechen, Herstellen, Bauen → prüfen → Ergebnis
- [x] Sammelpunkte in der Welt (Totholz, Steine, Brennnesseln, Beeren), wachsen nach 5 Min. nach
- [x] Einfache Rucksack-UI (Tab/I, 30 Plätze mit Anzahl), Meldungen rechts («+2 Holz»)
- [x] Datenprüfung: eindeutige IDs, Dateiname = ID (`test_game_data.gd`)
- **Fertig, wenn:** Holz sammeln und im Rucksack sehen

#### Woche 3: Quests, NPC, Dialog
- [x] `QuestData` + Quest-Tagebuch (`QuestLog` pro Spieler, Vorbedingungen), 6 Tests
- [x] 7 Zieltypen (je eine Datei in `scripts/quests/objectives/`): Sammeln, Bringen, Sprechen, Ort erreichen,
      Benutzen, Herstellen, Bauen
- [x] NPC-Vorlage (Platzhalter-Figur, Namensschild) mit Dialogfenster; Förster Rüegg und die Eule
- [x] Drei Quests von Annahme bis Belohnung (Feuerholz → Aussicht → Sitzbank), Datenregeln getestet
- [x] Quest-Anzeige im HUD (oben links: aktuelles Ziel mit Fortschritt), Tagebuch-Fenster (J)
- **Fertig, wenn:** Eine Quest von Annahme bis Belohnung spielbar

#### Woche 4: Crafting und Bauen
- [x] `RecipeData` + Werkbank (5 Rezepte), Logik nach Anfrage-Muster
- [~] `BuildingData` + Bauzone mit Platzierung (Vorschau grün/rot, 15°-Drehung, Raster 0,25 m,
      Schulterkamera) – vereinfacht: sofort fertig, keine Bauetappen/Mithelfen (kommt mit Netzwerk)
- [x] Baubare Objekte: Sitzbank (hinsetzen), Feuerstelle (anzünden/löschen)
- [x] Durchspiel-Test `tests/integration/test_quest_playthrough.gd` (alle 3 Quests im echten Gelände);
      Bildertour `tests/visual_tour.tscn` für Bildschirmfotos
- **Fertig, wenn:** Gesammeltes Material wird zu einem benutzbaren Gebäude

#### Woche 5: Spielspass-Test 1 (Meilenstein M2)
- [x] Testablauf nach Kapitel 10.7 vorbereiten: [Ablauf](documentation/spieltests/README.md),
      [Beobachtungsbogen](documentation/spieltests/vorlage.md), Spieltest-Modus `-- --spieltest`
      (Protokoll mit Zeitstempeln, «!!» nach 2 Min. ohne Ereignis, F9 füllt Sammelpunkte nach)
- [x] Vor dem Test verbessert: Quest-Markierungen («!» / «▼» mit Entfernung), Tagebuch-Fenster (J),
      Sicherheitshinweise bei Feuer und Werkzeug (Konzept 6), Pausenmenü mit Steuerung (Esc),
      Rückmeldung beim Sammeln/Bauen, Banner beim Quest-Abschluss
- [ ] Test mit 5 Personen durchführen, Protokoll in `documentation/spieltests/`
- [ ] Wichtigste Probleme beheben
- **Fertig, wenn:** 3 von 5 wollen weiterspielen, niemand > 2 Min. ratlos

### Block B – Technische Grundlage

#### Woche 6: Netzwerk
- [x] `Network`-Autoload: lokaler Server (Solo) + Clients über ENet; Startmenü (Solo/Host/Beitreten), Kommandozeile
- [x] Spieler spawnen/synchronisieren – eigene RPCs in `PlayerSync` statt Spawner/Synchronizer (E-018), Namen mit Filter
- **Fertig, wenn:** Zwei Instanzen sehen sich gegenseitig ✔ (`tests/network/two_instances.ps1`)

#### Woche 7: Server-Autorität
- [x] Inventar, Sammeln, Quests, Crafting, Bauen als Server-Anfragen (RPC) – `Client`-Autoload, `WorldSync`, Konten mit Zugangsschlüssel
- [x] Plausibilitätsprüfung Bewegung (Tempo, Teleport) – `MovementCheck`, schon in Woche 6 eingebaut
- **Fertig, wenn:** Ein manipulierter Client kann sich kein Material geben ✔ (`test_network_authority.gd`, Probe-Client in `two_instances.ps1`)

#### Woche 8: Speichern/Laden
Vorgezogen vor den Spielspass-Test (Entscheid 2026-12-19, E-017) – hängt kaum vom Testergebnis ab.
- [x] `SaveSession` + `SaveStore` nach [Persistenzmodell](documentation/architecture/persistenz.md): Spieler-UUID,
      Objekt-IDs mit Besitzer, Journal mit Transaktions-ID, `save_version` + Migrationen
- [x] Sicheres Schreiben (Temp-Datei + Umbenennen), Autosave 60 s, tägliche Backups (7 Tage)
- [x] Absturz-Test `tests/integration/test_save_load.gd`: Rucksack, Quests, Gebäude kommen aus dem Journal
      zurück, nichts doppelt; neuere Spielstand-Version wird nicht überschrieben
- [x] Rechteprüfung `scripts/save/permissions.gd` – erste Aktion: eigene Gebäude abbauen (X), Material zurück
- **Fertig, wenn:** Server abschiessen, neu starten → kein Verlust ausser max. 60 s Bewegung ✔ (im Test simuliert)

#### Woche 9: Prüfung und Übergabe (Meilenstein M3)
- [~] Test auf schwachem PC (Compatibility-Renderer), Fehler beheben – auf dem Entwickler-PC geprüft, Überbelichtung
  behoben (`RendererCompensation`, `graphics.tres`); Test auf echtem schwachem PC offen ([Ablauf](documentation/spieltests/schwacher-pc.md))
- [x] eCamp lokal starten und API erkunden – Original-eCamp (noch kein Fork) mit Docker, Anmeldung, Lesen und
  Schreiben geprüft, Godot-Probe `tests/ecamp/ecamp_probe.gd` ([Ergebnisse](documentation/architecture/ecamp-integration.md#10-erkundung-der-api-dezember-2026));
  Gespräch mit den eCamp-Entwicklern offen
- [ ] Übergabe in `documentation/uebergaben/`, Tag `v0.1-prototyp`

---

## Phase 3 – Vertical Slice

### Block C – Pfadi-Identität
- [x] Kunststil & Produktionsstandards: Farbpalette, Bausatz-Teile, Polygon-Budgets (2 Wo.) – Palette
  (`data/art/palette.tres`, [Feldtabelle](documentation/architecture/farbpalette.md)), ein Shader-Material, 23 Bausatz-Teile
  als Godot-Szenen, Beispielhütte, Budget-Test; alle Objekte umgestellt (E-020). Blender-Modelle folgen später
- [x] Grafik-Auftrag 0 – Blender-Werkzeuge: Modellskripte `tools/blender/<bereich>/make_<name>.py`, gemeinsames
  Export-Skript, Import mit Palettenmaterial, Budgets nach E-034 pro Bereich, Referenzfigur 1,70 m, Schaukasten
  `tests/art/model_showcase.tscn` (E-040, [Anleitung](documentation/grafik/modelle-erstellen.md)).
- [x] Grafik-Auftrag 1 – Stil-Test: Tanne, Birke, Gras, Farn, Stein, `kit_holz` (12 Teile), Feuerstelle, Sitzbank und
  Spielfigur (Skelett, 4 Animationen) aus den Konzeptbildern, im Spiel eingebaut (E-044)
- [x] Look des Stil-Tests vom Entwickler abgenommen
- [x] Grafik-Auftrag 3 – Vegetation: 7 neue Bäume, Büsche, Blumen, Schilf, Seerosen, Totholz, Findling, Bachsteine und
  Felswand-Baukasten; alle Platzhalter-Pflanzen ersetzt, neue Streu-Schichten für Wald, Berge und See (E-045)
- [x] Grafik-Auftrag 4 – Sammelstellen: Totholz, Steinhaufen, Beerenstrauch, Brennnesseln mit sichtbarem abgesammeltem
  Zustand; Modelle für Speisepilze und Kräuter liegen bereit (Gegenstände dazu: «Gebietseigene Sammelgüter»)
- [x] Grafik-Auftrag 5 – Bausätze: Stein, Pionier und Zaun als Modelle, neu Pfeiler, Tür, Geländer, Leiter, Blumenkiste;
  Dorfhäuser mit Türen und Geranien
- [x] Grafik-Auftrag 6 – Baubare Gebäude und Lagerbauten: Werkbank, Zelte, Lagertor, Fahnenmast, Wimpelkette,
  Lagerküche, Truhe, Materialregal, Holzunterstand, Picknicktisch, Unterstand und Hängebrücke
  ([Bilder](documentation/grafik/bauten_ergebnis/lagerplatz.jpg)); dazu Aussichtsturm und Baumhaus als begehbare
  Bauprojekte mit Kosten und Etappen, Waldhütte nach Bild, Nähtisch, schlecht aufgestelltes Zelt im Biwak
  ([Bilder](documentation/grafik/bauten_ergebnis/bauprojekte.jpg), E-048)
- [x] Grafik-Auftrag 7 – Orte:
  - [x] 7a Dorf Lindwil: 11 Häuser, Brunnen, Marktstand, gepflasterter Dorfplatz; Hotel und Altersheim neu im Dorf
    ([Bilder](documentation/grafik/orte_ergebnis/lindwil.jpg), E-049)
  - [x] 7b Pfadiheim: begehbar mit Stube, Kamin, Küche und Treppe; aussen verfallen, nach dem Dachflicken renoviert
    ([Bilder](documentation/grafik/orte_ergebnis/pfadiheim.jpg), E-050)
  - [x] 7c Wegmarken und Waldorte: Hochsitz zum Klettern, Fuchsbau, Aussichtskanzel, Bachsteg mit neuem Weg zur
    Hirschlichtung, vier Wegweiser mit Namen und Metern, Wegkreuz, Steinmänner
    ([Bilder](documentation/grafik/orte_ergebnis/wegmarken.jpg))
  - [x] 7d Alp Sonnenegg, Birkensee (Steg, Bootsverleih, Badeplatz, Volleyballfeld), Tannbachschlucht mit Wasserfall und
    Brückenruine, Bahnhof mit Gleisen und Zug, Bergpanorama ([Bilder](documentation/grafik/orte_ergebnis/orte_7d.jpg), E-051)
- [x] Grafik-Auftrag 8 – Requisiten: rund 45 Modelle, alle Klötzchen bei Interaktionen, Entdeckungsorten und Tafeln ersetzt;
  neu Sägerei, Spielwiese am See, Boote am Steg, OL-Posten im Wald, Sessel in der Stube, Schatztruhe in der Ruine
  ([Bilder](documentation/grafik/requisiten_ergebnis/requisiten.jpg))
- [x] Grafik-Auftrag 9 – Gegenstände: 55 Icons und 55 Modelle, Icons in Rucksack, Laden, Werkbank, Materiallager und
  Lagerplanung; Gitarre, Kompass und Dankeskarte in der Stube
  ([Bilder](documentation/grafik/gegenstaende_ergebnis/fenster_und_stube.jpg))
- [x] Grafik-Auftrag 10 – Leute (E-052): 17 Figuren aus den Konzeptblättern mit Skelett und Bewegungen, Eule mit Wanderstock,
  sieben neue Leute in der Welt, Figuren stehen auf der Wegfläche statt darin
  ([Bilder](documentation/grafik/figuren_ergebnis/figuren.jpg))
- [x] Grafik-Auftrag 11 – Bewegungen: 23 Tätigkeiten und Gesten für alle Figuren (hacken, sägen, sammeln, klettern, sitzen,
  kneten, winken …), Werkzeug in der Hand, Emotes, Leute arbeiten laut Tagesplan, Hinsetzen auf Bänke
  ([Bilder](documentation/grafik/figuren_ergebnis/bewegungen.jpg))
- [x] Grafik-Auftrag 12 – Tiere (E-053): 13 Arten mit Skelett und Bewegungen, 22 Orte in der Welt, scheu oder zahm, mit
  Tageszeit; neue Lichtungen (Alpweide, Rehlichtung) ([Anleitung](documentation/gameplay/tiere.md))
- [x] Grafik-Auftrag 13 – Effekte (E-054): Feuer, Rauch, Gischt, Wolken, Regenringe, Fuss- und Tierspuren, Staub und
  Blätter beim Arbeiten ([Effekte](documentation/grafik/effekte.md))
- [x] Grafik-Auftrag 14 – 2D-Grafik: Icons, Abzeichen-Album, Kartenmarkierungen, Tagebuchseiten, Startmenü, Logo-Muster und
  fünf Holzschilder ([2D-Grafik](documentation/grafik/2d-grafik.md))
- [x] Grafik-Auftrag 10, zweiter Teil – Spielfigur (E-055): 3 Staturen, 6 Gesichter, 11 Frisuren und 35 Kleidungsstücke, Fenster
  «Aussehen», im Koop sichtbar ([Aussehen](documentation/gameplay/aussehen.md))
- [x] Grafik-Auftrag 2 – Licht und Atmosphäre (E-056): Wasser mit Wellen und Tiefe, nasser Boden, Farbstimmung nach Tageszeit,
  Umriss um Benutzbares; Farben im Compatibility-Renderer berichtigt ([Licht](documentation/grafik/licht.md))
- [x] Kleider im Laden kaufen (E-073)
- [ ] Stil-Test auf Referenz-PC – Meilenstein M4 (am Schluss, Schaukasten `tests/art/kit_showcase.tscn`)
- [x] Welt: Lindwil, Fuchsenwald, Pfadiheim, Lagerwiese (ca. 1 × 1 km), Zonen-Streaming, Himmel/Licht (4 Wo.) –
  Welt «Tannental» aus Daten (`data/world/tannental.tres`), 4 × 4 Zonen, Fernlandschaft, Bach und See, Wald als
  MultiMesh, Gebäude aus Bausatz-Teilen; Testgelände ersetzt (E-022, [Welt und Zonen](documentation/architecture/welt-und-zonen.md))
- [x] Grafikprofile (Sehr niedrig–Ultra) mit Renderer-Wahl – 5 Profile in `data/graphics/`, Autoload `Graphics`,
  Fenster «Grafik» im Start- und Pausenmenü, Renderer-Wechsel nach Neustart (E-023,
  [Grafikprofile](documentation/architecture/grafikprofile.md))
- [x] Boden mit Texturen: 8 Bodenschichten (Gras, Waldboden, trockenes Gras, Fels, Ufer, Schnee, Weg, Kies),
  weiche Normalen, Boden-Shader mit Höhen-Mischung, Wege mit weichem Rand (E-038,
  [Welt und Zonen](documentation/architecture/welt-und-zonen.md#bodenschichten-und-texturen))
- [x] Alltagssysteme: Fähigkeiten, Pfadi-Rang, 20 Abzeichen, Batzen, 2 Jobs, Läden, Gute-Tat-Brett,
      Energie (Bedürfnis-System E-008), Spielzeit & Wetter (4 Wo.)
  - [x] Abzeichen der vier Stufen: 12 Etappen, 99 Spezabzeichen, 112 Wissensfragen (E-075) → [Abzeichen](documentation/gameplay/abzeichen.md)
  - [x] Fähigkeitsstufen schalten Rezepte, Pilze, Aufgaben und Baupläne wirklich frei (E-076); offen: Inhalte für Kreativität, Team, Erste Hilfe, Überleben, Organisation
  - [x] Fähigkeiten (10), Pfadi-Rang mit Titeln, 20 Abzeichen, Batzen – `Progression`, Pfadi-Pass (P),
    Quest-Belohnungen mit XP/Batzen ([Alltagssysteme](documentation/gameplay/alltagssysteme.md))
  - [x] 2 Jobs (Bäckerei, Wegpflege), 2 Läden, Gute-Tat-Brett (7 gute Taten), Energie – Jobs/gute Taten als
    wiederholbare Quests (E-024), Energie-Anzeige, Essen im Rucksack, Rasten
  - [x] Spielzeit & Wetter – `WorldClock` (48-Min.-Tag, Wochentage, gespeichert), 6 Wetterarten aus Daten,
    `SkyController` (Sonne/Mond, Himmel, Nebel, Regen, Blitze)
- [x] Story-Kapitel 1–3 inkl. Story-Instanz, Eule, Pfadiname (2 Wo.) → [Hauptgeschichte](documentation/gameplay/hauptgeschichte.md), E-025
- [x] Minispiele: Knoten (alle 8), Karte & Kompass (1 Wo.) → [Minispiele](documentation/gameplay/minispiele.md)
- [x] NPC-Abteilung Falkennest + Lager-Durchstich (7 Schritte aus 10.8) – Meilenstein M5 (2 Wo.) → [Lager](documentation/gameplay/lager.md), E-026, Prüfung `tests/integration/test_camp.gd`
- [x] Texte in Übersetzungsdateien (CSV) auslagern → [Übersetzungen](documentation/architecture/uebersetzungen.md), E-027

### Block D – Gemeinschaft
- [x] Spielerabteilungen: Gründen, Beitreten, Rollen, Lagerplatz, Materiallager, Inaktivitätsregeln (2 Wo.) → [Abteilungen](documentation/gameplay/abteilungen.md), E-028
- [x] Gemeinsames Bauen: Waldhütte mit Etappen, Mithelfen, Beitragsliste (2 Wo.) → [Gemeinsames Bauen](documentation/gameplay/bauen.md), E-029
- [x] Gruppenquests: Spielgruppen, Koop-Mission Seilbrücke, NPC-Begleiter (2 Wo.) → [Gruppenquests](documentation/gameplay/gruppenquests.md), E-030
- [x] Chat & Moderation: Kanäle, Wort-/Datenfilter, Spam-Schutz, Schnellchat, Emotes, Melden/Blockieren (2 Wo.) → [Chat und Moderation](documentation/gameplay/chat-und-moderation.md), E-031
- [x] Lasttest 8–12 Spieler – 12 Bots stabil, Server bis 4,6 ms pro Bild (2026-12-20; am 2026-12-26 über der Grenze, auch ohne andere Spiele: Ruckler beim Beitreten, noch zu beheben) → [Lasttest](documentation/spieltests/lasttest.md), E-032
- [ ] Spielspass-Test 2 – Meilenstein M6 (am Schluss gesammelt, macht der Entwickler)
- [ ] Tag `v0.2-slice`

---

## Phase 4 – Alpha

### Block E – Erweiterte Lagerplanung
- [x] eCamp-Adapter: `ecamp_client.gd`, `camp_mapper.gd`, API-Vertragstests (2 Wo.) – spielerisch nach E-036:
  kein eigener Fork, eCamp unverändert; der Spielserver startet eCamp + Spiel-Brücke selbst
  (`server/docker-compose.yml`), eCamp nur über die Brücke erreichbar (schneller Zugang: Lager in einem Aufruf,
  pseudonyme Konten). Vertragstests `tests/ecamp/test_ecamp_contract.gd` → [eCamp-Integration 11](documentation/architecture/ecamp-integration.md#11-umsetzung-block-e-spielerisch-e-036)
- [x] Planer-Oberfläche & Lagerkalender, «In eCamp öffnen», pseudonyme Konten (3 Wo.) – Lagerfenster mit Reitern
  Programm / Kalender / Lagerplaner; «In eCamp öffnen» ersetzt durch den Kalender im Spiel (eCamp bleibt hinter
  dem Spielserver); pseudonyme Konten legt die Brücke an → [Lager 5](documentation/gameplay/lager.md#5-lagerfenster-mit-reitern)
- [x] Rollen, Ämtli, Lagerbudget, Lagervorlagen-Export (2 Wo.) – Ämtli an sich oder NPCs, eigene Ämtli als
  Aufgaben im Lager; Budget muss aufgehen, Überschuss in die Abteilungskasse; Export als eigene Vorlage für Solo
  (E-037) → [Lager 6](documentation/gameplay/lager.md#6-ämtli-lagerbudget-und-eigene-vorlagen-e-037)
- [x] Abteilungschronik (1 Wo.) – schreibt sich selbst: Lager der Mitglieder, fertige Abteilungsbauten mit
  Helfenden, Meilensteine (Mitglieder, Anzahl Lager) → [Abteilungen](documentation/gameplay/abteilungen.md)

### Welt füllen (vor neuen Gebieten, Entscheid 2026-12-20)
Prüfung der Open World (2026-12-20): Alle Spielinhalte lagen in 4 von 16 Zonen, fast alles höchstens 130 m vom
Pfadiheim. Wochentage, Wetter und Nacht hatten keine spielerische Wirkung. Bevor neue Gebiete dazukommen, wird die
bestehende Welt (1 × 1 km) bespielt.
**Stand 2026-12-20:** 5 von 7 Punkten erledigt und in `main` gemergt. Die Welt hat jetzt Inhalte in mehr als der
Hälfte der Zonen (10 Entdeckungsorte, 18 neue Sammelstellen), Wochentag/Tageszeit/Wetter wirken auf Quests
(Markttag, Nachtwanderung, Nebel-OL), und 7 Figuren gehen nach Tagesplan durchs Tal. Offen: gebietseigene
Sammelgüter und – am wichtigsten – Spielspass-Test 1 mit echten Personen.
- [x] Sammelstellen in die Welt verteilen (Wald, Bachufer, Seeufer, Hänge) – die Stellen beim Heim bleiben für die Geschichte;
  18 neue Stellen → [Welt und Zonen](documentation/architecture/welt-und-zonen.md#entdeckungsorte-und-sammelstellen-in-der-ganzen-welt), E-041
- [x] Entdeckungsorte mit Entdeckungs-XP (10 feste Orte mit Landmarke, auch in den leeren Zonen – nicht die Wimpel-Orte
  der endlosen Geschichte), Abzeichen «Entdecker» und «Tannental-Kenner»;
  Landmarken aus Bausatz-Teilen, Banner «Entdeckt!», Bildertour `--nur=entdeckungen`
- [x] Kompass-Rätsel (3.2/3.3) ohne Zielmarkierung auf der Karte – Peilungsmarke im Kompassband, Hilfe nach 180 s
  → [Minispiele 3](documentation/gameplay/minispiele.md#3-kompass)
- [x] Quest-Bedingungen Wochentag / Tageszeit / Wetter (Konzept 6.1) – Markttag (Mi), Nachtwanderung (22–6 Uhr),
  Nebel-Orientierungslauf (Nebel) → [Alltagssysteme 6](documentation/gameplay/alltagssysteme.md#quests-nur-zu-bestimmten-zeiten), E-042
- [x] Einfache Tagespläne für 2–3 NPCs – ausgebaut auf 7 Figuren mit Wochentags- und Regenvarianten, Marktstand
  am Mittwoch, Figuren auf der Karte → [Alltagssysteme](documentation/gameplay/alltagssysteme.md) Abschnitt 7, E-043
- [x] Gebietseigene Sammelgüter mit Verwendung – Pilze und Kräuter (E-067); Schilf, Tannzapfen, Heublumen, Bergkristall und Harz (E-106)
- [x] Kapitel 1 nach Konzept ergänzt: Karte lesen, Hebel für die Heimtür, Feuer-Minispiel (E-077)
- [x] Abzeichen für Kapitel 1 und 2
- [ ] Spielspass-Test 1 nachholen (5 Personen, Kapitel 1–3)

### Open World, Dörfer, Bewegung und Landschaft (Wunsch Entwickler, 2026-12-24)
- [x] Offenes Land rund ums Tannental, 5,1 × 5,1 km, ohne Ladebildschirm → [Welt und Zonen](documentation/architecture/welt-und-zonen.md#offenes-land-und-dörfer), E-057
- [x] Dörfer entstehen in der ganzen Welt von selbst, wachsen mit den Spieltagen, Karte «Ganzes Land»
- [x] Gehen, Traben und Rennen neu, Füsse rutschen nicht mehr (E-058)
- [x] Landschaft viel detailreicher: dichter Kleinkram am Boden, feineres Gelände (E-059)
- [x] Aufgaben und Handel in den neuen Dörfern (E-068)

### Umbauten: Baumenü, Wasser, Tauchen, Minikarte, Bauernhof (Wunsch Entwickler, 2026-12-24)
- [x] Baumenü mit Bildern, Material beim Darüberfahren, «i» für Touch → [Bauen](documentation/gameplay/bauen.md), E-060
- [x] Wasser mit Strömung und Tiefe → [Licht](documentation/grafik/licht.md), E-061
- [x] Schwimmen und Tauchen mit Atemvorrat → [Schwimmen und Tauchen](documentation/gameplay/schwimmen-und-tauchen.md), E-062
- [x] Minikarte mit Zoom, Wegweiser zum nächsten Dorf → [Orientierung](documentation/gameplay/orientierung.md), E-064
- [x] Bauernhof: Schwein, Pferd, Katze, Jungtiere, Milch/Eier/Wolle, 4 Aufgaben, Job, 2 Tagesaufgaben → [Bauernhof](documentation/gameplay/bauernhof.md), E-063
- [x] Storyline abgeglichen, Kapitel 3 um zwei Aufgaben ergänzt → [Storyline](documentation/gameplay/storyline-ablauf.md), E-065
- [x] Verwendung für Milch, Eier und Wolle in Rezepten (E-067)
- [x] Bildrate auf «Ultra» bei der Alp verbessert, 64 statt 43 Bilder pro Sekunde (E-070)
- [x] Profil Ultra mit gescannter Natur, neuem Licht und neuen Shadern (E-100)
- [x] 60 Bilder pro Sekunde in Ultra und Hoch, Bildratengrenze, jede Grafik-Einstellung einzeln, Shader vor dem Spiel vorbereitet (E-101)
- [ ] «Hoch» auf einer echten GTX 1070 oder 1080 messen (bisher nur geschätzt)
- [x] Beim ersten Export der Exe: Option «Shader Baker» einschalten ([Grafikprofile](documentation/architecture/grafikprofile.md#shader-werden-vor-dem-spiel-vorbereitet-e-101))

### Ressourcen abbauen (Wunsch Entwickler, E-047)
Beschreibung und Werte: [Ressourcen abbauen](documentation/gameplay/ressourcen-abbauen.md).
- [x] Bäume fällen (fallen um), Stamm zerlegen, Nachwachsen in 4 Grössen, Steine abklopfen
- [x] Beil und Pickel an der Werkbank, Totholz und Steinhaufen brauchen Schläge
- [x] Speichern, Mehrspieler, Tests, Quest-Texte
- [ ] Raten im Spieltest messen, danach Baukosten aus E-046 neu festlegen
- [x] Geräusche und Schlagbewegung der Figur → [Geräusche](documentation/gameplay/geraeusche.md), E-071 (anhören steht noch aus)

### Bauen an drei Orten (Wunsch Entwickler, E-046)
Zielbild, Schritte und offene Fragen: [Bauen](documentation/gameplay/bauen.md).
- [x] Heutiges Bausystem und Zielbild dokumentiert
- [x] Grundlage: überall bauen, wo Platz ist, gleiche Prüfung in Vorschau und Server, Obergrenzen (E-069, E-096)
- [x] Lager: Platz frei wählbar, Lagerbauten, Abschluss erst nach vollständigem Abbau (E-069, E-096)
- [x] Grundstück: Stelle wählen, einebnen, roden, automatischer Weg – in jedem Dorf im offenen Land statt in Lindwil (E-066)
- [x] Eigenheim Stufe 2 und 3: Etappen, drei Ausbauten, Umziehen, Dekoration; Kosten neu festlegen (E-047) → frei bauen statt Stufen (E-066); Kosten im Spieltest messen
- [x] Vereinsheim: dieselben drei Stufen auf grösserem Grundstück, alle Mitglieder dürfen alles → bis vier Geschosse, 558 Bauelemente (E-066)
- [x] Neue Dörfer: 92 Dörfer entstehen und wachsen von selbst, mit Strassen und Karte (E-057), Grundstücke darin (E-066). Weitere Dörfer,
  wenn alle voll sind, braucht es nicht mehr: Heime stehen frei, wo das Gelände passt (E-097, E-106)

### Fehler und Wünsche aus dem Spieltest (Entwickler, 2026-12-28)
Knoten
- [x] Alle gemeldeten Fehler an Knoten und Bünden; Festziehen erst, wenn der Knoten so weit ist; «zusammenziehen» statt «würgen»
- [x] Knotentafel: Anleitung pro Knoten zum Drucken, mit Bild und Text zu jedem Schritt
- [x] Morse-Karte: Knopf «Drucken» öffnet das Blatt auch, wenn der Benutzerordner einen Gedankenstrich enthält
- [x] Eule prüft in «Knotenkunde» einen der drei Knoten; nach einem Fehler zuerst wieder an die Knotentafel

Aufgaben, Figuren und Feuer
- [x] Beteiligte Figuren verweisen auf die laufende Aufgabe statt auf ihren üblichen Gruss
- [x] Tante Vreni und Eule: eigene Hinweistexte in Kapitel 1
- [x] Figuren bleiben stehen, solange man mit ihnen spricht
- [x] Falkenhügel von vorne begehbar (Weg höchstens 33 statt 54 Grad)
- [x] Feuerschale: verwittert bis Kapitel 1.5, Weg führt daran vorbei, Wassereimer, keine gelben Rechtecke, Eule setzt sich dazu
- [x] Laub schwimmt sichtbar im Dorfbrunnen; in den Dörfern im offenen Land nur, wenn es eine Aufgabe dazu gibt
- [x] Feuer nicht allein lassen: Warnung, löschen oder Feuerwache übergeben → [Feuerwache](documentation/gameplay/minispiele.md#feuerwache), E-130

Theorie
- [x] Erste Hilfe: Ampel mit festen Farben, Texte zuordnen; Notruf als Ablauf (Wo, Wer, Was, Wie viele, Warten)
- [x] Theorie zu den Fragen und Kursen zum Nachlesen: Pfadibüchlein mit 36 Seiten

Bauen und Verein
- [x] Keine Vereinsräume im Eigenheim, grössere Bauplätze, Häkchen beim Erdgeschoss erst mit Haus
- [x] Pfadiheim teurer und nur mit Verein; Vereinskasse und Vereinskiste
- [x] Baumenü zeigt, was am Ort gebaut werden kann

Welt und Karte
- [x] Strassennetz durchgehend verbunden → [Welt und Zonen](documentation/architecture/welt-und-zonen.md), E-126
- [x] Endlose Welt aus dem Seed, Dörfer mit Weg dorthin und Dorfkern mit Werkbank (E-126)
- [x] Karte zeigt nur, was man selbst oder der Verein gefunden hat → [Karte](documentation/gameplay/minispiele.md#2-karte-taste-m), E-127
- [x] Weniger Wegpunkte, ruhigere Entfernungszahl, Gehen mit offener Karte → [Orientierung](documentation/gameplay/orientierung.md)

Werkzeuge, Bewegung, Geschichte
- [x] Taschenlampe als Gegenstand, Taste L → [Taschenlampe](documentation/gameplay/bewegung-kamera-interaktion.md#taschenlampe), E-129
- [x] Fällen mit Axt und Säge als Geschicklichkeitsspiel, kleine Bäume von Hand, Holz und Dauer nach Grösse, Werkzeugstufen → [Ressourcen abbauen](documentation/gameplay/ressourcen-abbauen.md), E-128
- [x] Laufbewegung und Springen natürlicher (E-129)
- [x] Taufe als eigene Szene in der Nacht → [Taufe](documentation/gameplay/lager.md#7-die-taufe-am-letzten-abend-e-144), E-132; seit E-144 am letzten Abend des ersten Lagers
- [x] Fuchsenrüti: Dorf mit Player-NPCs, offene Lager für alle ohne Abteilung → [Offene Lager](documentation/gameplay/lager.md#8-offene-lager-die-fuchsenrüti-e-145-e-146), E-145, E-146
- [x] Figur: Geschlechtswahl, 10 neue Hosen und Röcke mit Farbwahl, Rock schwingt im Wind, Gürtel, 5 Brillen mit Glasfarbe, 21 Frisuren mit einzelnen Haaren → [Aussehen](documentation/gameplay/aussehen.md), E-147, E-148, E-151
- [x] Foulard, Krawatte oder Schleifchen im ganzen Spiel → [Aussehen](documentation/gameplay/aussehen.md#pfadikrawatte-und-ihr-name-e-149), E-149
- [x] Krawatteneditor pro Abteilung mit höchstens zwei Mustern und Kantonsvorlagen → [Abteilungen](documentation/gameplay/abteilungen.md#krawatteneditor-e-150), E-150
- [ ] Echte Krawatten der Abteilungen als Vorlagen: zuerst Erlaubnis bei pfadikrawatten.ch einholen (macht der Entwickler), E-150
- [x] Befehle: nach Hause, nach Lindwil, zu Kollegen (mit Zustimmung) → [Befehle](documentation/gameplay/chat-und-moderation.md#befehle), E-131
- [x] Warnung beim Streicheln fremder Pferde, Erlaubnis im Stall → [Pferde](documentation/gameplay/reiten.md#3-pflege)
- [x] Lagerbuch liegt offen im Dachstock von Tante Vreni, durch ihre Haustür begehbar

### Dritte Liste aus dem Spieltest (Entwickler, 2026-12-29)

- [x] Fünf Fehler: Bank auf dem Falkenhügel, Knotenprüfung bei Eule, junge Tannen, «Stein ausgraben», Beeren für Bäcker Gisler, E-152
- [x] Geschichte: Karte im Estrich, Knotenkunde nach dem Feuer, Ayla sitzt dazu, Bauaufträge erst mit Grundstück, E-153
- [x] 25 Start-Quests, bevor die Welt aufgeht → [Einstieg](documentation/gameplay/einstieg.md), E-154
- [x] Bauen nur auf eigenem Grund, zweites Eigenheim für fünffache Kosten → [Heime](documentation/gameplay/heime.md), E-155
- [x] Materiallagerplatz zieht mit dem Pfadiheim um → [Abteilungen](documentation/gameplay/abteilungen.md), E-156
- [x] Pfadi-Pass: Unterschriften bei den Fachleuten, Aufstieg ab der Wolfstufe → [Abzeichen](documentation/gameplay/abzeichen.md), E-157
- [x] Rondo, Spielen mit Griffen, 90 % gilt als gelernt, Lieder-Import → [Minispiele](documentation/gameplay/minispiele.md), E-158
- [ ] Echte Lieder und Griffe aus den Scans übernehmen (Scans kommen vom Entwickler) → [Lieder importieren](documentation/gameplay/lieder-importieren.md)

### Action und Feste (Wunsch Entwickler, E-173)
Reihenfolge aus [Kapitel 13](documentation/konzept/12-action-und-events.md#139-reihenfolge). Jeder Schritt wartet, bis der vorige Spass macht.
- [~] Schritt 0: Fangtest in der Testwelt, Kiwi rennt weg und ein Zöllner rennt nach → [Fangtest](documentation/gameplay/fangtest.md); offen: mit Menschen prüfen
- [x] Streiche an Haustüren und in der eigenen Gruppe (E-174) → [Streiche](documentation/gameplay/streiche.md)
- [ ] Schritt 1: Ostern mit «Haltet den Hasen!», Eiersuche und Eiertütschen (bis 20. März 2027)
- [ ] Schritt 2: Geländespiele, Schmugglerspiel zu mehreren (Frühling)
- [ ] Schritt 3: 1. August (bis 24. Juli 2027)
- [ ] Schritt 4: Einsätze, Abendspiele, Postenlauf, Wochenpokal (Herbst)
- [ ] Schritt 5: Winter und Weihnachten (bis 1. Dezember 2027)
### Ausbau zur Alpha
- [x] Erster Eindruck: Ladebild, Ankunft am Bahnhof mit Einleitung, Tastenhinweise, Startmenü → [Einstieg](documentation/gameplay/einstieg.md), E-078
- [x] Grafik für 2K und 4K: Vektorsymbole, schärfere Icons, Feinstruktur in den Shadern, FSR 2 → [Grafikprofile](documentation/architecture/grafikprofile.md), E-079
- [x] Server-Betrieb → [Plan](documentation/multiplayer/server-moderation-plan.md): Spielstände sicher (E-080), Konto unabhängig von der Adresse (E-082), Einladungscode und Verschlüsselung (E-102), Dauerbetrieb (E-103)
- [x] Persönliche Truhe, Belohnungen gehen bei vollem Rucksack nicht mehr verloren → [Truhe](documentation/gameplay/sammeln-quests-crafting-bauen.md#persönliche-truhe-e-083), E-083
- [x] Steuerung einstellbar → [Steuerung](documentation/gameplay/bewegung-kamera-interaktion.md), E-084
- [x] Meldung bei falscher Spielversion → [Netzwerk](documentation/multiplayer/netzwerk.md), E-085
- [x] Schenken und Tauschen (E-166) → [Schenken und Tauschen](documentation/gameplay/schenken-und-tauschen.md)
- [x] Quests zu den Etappen der Wolf- und Pfadistufe, unabhängig von der Hauptgeschichte (E-167) → [Abzeichen](documentation/gameplay/abzeichen.md#quests-zu-den-etappen-e-167)
- [ ] Schnellreise per Karte (später, Entscheid Entwickler; Reisebefehle im Chat gibt es, E-131)
- [ ] Moderation (zurückgestellt, E-081)
- [x] Server-exe für Windows, ohne Grafik (E-168) → [Der Server](documentation/multiplayer/dauerbetrieb.md#server-exe)
- [x] Exe des Spiels ohne Godot → [PC-Version](documentation/tutorials/pc-version.md)
- [x] Der Server wartet, bis ein Spiel fertig geladen hat, und trennt es nicht mehr beim ersten Start (E-178) → [Netzwerk](documentation/multiplayer/netzwerk.md#geduld-beim-laden-e-178)
- [~] Touch-Steuerung für Handy und Tablet (E-159, E-163) → [Touch-Steuerung](documentation/gameplay/touch-steuerung.md), Profil «Handy» (E-160), kleinere Bilder (E-169); offen: auf dem Handy messen und durchspielen
- [x] Abteilungen komplett: alle Rollen, Kleingruppen, Kalender, Abstimmungen, Kasse mit zweiter Zustimmung (E-104, [Abteilungen](documentation/gameplay/abteilungen.md))
- [x] Neue Gebiete: Alp Sonnenegg, Schlucht mit Hängebrücke, Nebeltal und Spiegelsee (E-105)
- [x] Story-Kapitel 4–7 mit Wolfsrudel, Hängebrücke, Nebeltal und Sternenlager → [Storyline](documentation/gameplay/storyline-ablauf.md), E-072, E-074
- [x] Endlose Geschichte (Wunsch Entwickler): Geschichtenweber erfindet nach dem letzten Kapitel endlos
  Geschichten in 3 Episoden, ab Kapitel 1 immer 3 Entdeckungsorte mit Wimpel in der Welt und auf der Karte,
  erlebte Geschichten im Tagebuch (E-039,
  [Endlose Geschichte](documentation/gameplay/endlose-geschichte.md))
- [x] Kleider im Laden und als Belohnung → [Aussehen](documentation/gameplay/aussehen.md), E-073
- [x] Freizeit & Charakter: Angeln, Bogenschiessen und Musik am Feuer sind drin ([Minispiele](documentation/gameplay/minispiele.md)); [Kanu](documentation/gameplay/kanu.md) und [Fotomodus](documentation/gameplay/fotografieren.md) auch (E-105, E-107)
- [~] Qualität & Alpha-Start: [Bedienungshilfen und Rückmeldung](documentation/gameplay/bedienungshilfen.md) sind drin (E-108); Leistung: Ultra und Hoch über 60 Bilder pro Sekunde (E-101); auf dem Entwickler-PC in Full HD «Hoch» 75 bis 104, «Ultra» 59 bis 83 Bilder pro Sekunde; offen: Bildrate auf schwachem PC, 20–40 Testpersonen (2 Wo.)
- [ ] Meilenstein M7, Tag `v0.3-alpha`

---

## Protokoll

Ältere Einträge: [Protokoll bis 28. Dezember 2026](documentation/protokoll-bis-2026-12-28.md).

| Datum | Erledigt | Commit / Notiz |
|---|---|---|
| 2026-12-29 | Wirklich unendliche Welt, Schritt 5 (E-134): rund alle 10 km eine andere Gegend (Hügelland, Seenland, Hochalpen, Tiefer Wald, Jurahöhen, Kornland, Birkenmoor; Werte in `data/world/regions/`), mit eigenen Bäumen, Banner und Namen auf der Karte. Dreimal so viele Wörter für Dorfnamen. `/zurück` führt ans Ende der letzten langen Reise | GUT 806/806 (neu `test_land_regions`), Rauchtest, Spiel verlassen, Netzwerk- und Absturztest bestanden. Shaderprobe: nichts wird im Spiel nachgeladen. Reise bis 1935 km in drei Etappen: keine Fehler, Speicher bleibt bei rund 1.7 GB. Jede Gegend im Bild geprüft |
| 2026-12-29 | Landbuch, Schritt 1 (E-135): Jedes Abenteuer speichert seine Landschaftswerte, seine Gegenden und welche in welchem Quadrat liegt (`LandBook`, `LandValues`). Wo jemand war, bleibt das Land gleich, auch wenn sich Dateien unter `data/world/` ändern. Ältere Abenteuer bekommen das Buch aus ihren aufgedeckten Karten | Neu `test_land_book`: Land aus dem Buch gleich wie aus den Dateien (Höhen, Dörfer, Häuser, Strassen, Seen, Bäume an vier Stellen bis 410 km). `test_save_load` um zwei Fälle ergänzt. Nachschauen kostet 2 bis 4 ms, einmal pro neuem Kilometer |
| 2026-12-29 | Landbuch, Schritt 2 (E-135): Wer beitritt, bekommt das Landbuch vom Server und rechnet damit statt mit den eigenen Dateien. Der Vergleich beim Beitreten umfasst jetzt auch das Tannental und die Bewohner der Dörfer; fehlt ein Modell, gibt es eine verständliche Meldung | Netzwerktest bestanden, neu mit einem Client, der andere Gegenden und Dorfabstände hat: sein Land ist trotzdem genau das des Servers. `test_game_version` und `test_land_book` ergänzt |
| 2026-12-29 | Landbuch, Schritt 3 (E-135): Prüfung mit einem erfundenen Update im echten Spiel (achte Gegend dazu, Hochalpen höher, Dorfabstand anders, danach die Gegend wieder entfernt) | Neu `test_new_region`: Boden, Pflanzen, Dörfer und Namen an sechs besuchten Orten bis 29 km genau gleich; die neue Gegend beginnt frühestens 12,6 km hinter dem Entdeckten, im Mittel nach rund 21 km. Ohne Landbuch schlägt der Test an. GUT 820/820, Rauchtest, Spiel verlassen, Netzwerk- und Absturztest bestanden, Shaderprobe: nichts wird im Spiel nachgeladen |
| 2026-12-29 | Pausenmenü aufgeräumt (E-136): «Einstellungen» führt zu Grafik, Ton und Bedienungshilfen (`SettingsPanel`), «Steuerung» zeigt alle Tasten und lässt sie ändern. Die Tastenliste im Pausenmenü fällt weg, die Unterfenster haben «Zurück» | GUT 823/823 (neu: Wege durch die Fenster, jede Taste steht im Fenster «Steuerung»), Rauchtest, Spiel verlassen bestanden. Bildertour `--nur=hilfen` bei 100 % und 150 % Schrift angeschaut |
| 2026-12-29 | Uniform und Abzeichen getrennt (E-137): Die beige Piostufe sieht gleich aus wie die Pfadistufe (brauner statt roter Besatz). Der Ärmel ist am Anfang leer; die höchste verdiente Etappe der getragenen Stufe erscheint von selbst, auch bei Mitspielern (`PlayerState.get_step_badge`). Behoben: Der Host verschickte sein Aussehen, bevor sein Spielstand geladen war | GUT 828/828 (neu: 5 Tests zu gleichem Hemd, leerem Ärmel, höchster Etappe, Schummeln, sofortigem Erscheinen), Rauchtest, Spiel verlassen und Netzwerktest bestanden. Fotostudio (neu `--only=etappen`) angeschaut |
| 2026-12-29 | Texte in der Welt (E-138): Name, «!» und Sprechblase zeichnet `FigureTextLayer` scharf auf den Bildschirm, sichtbar bis 22 m und nicht durch Wände, die Tätigkeit bis 8 m. Schilder (`WorldLabel`) zeigen ihre Schrift nur, solange man sie lesen kann. Werte in `data/balancing/world_text.tres` | GUT 831/831 (neu `test_figure_texts`), Rauchtest, Spiel verlassen und Netzwerktest bestanden. Shaderprobe: nichts wird im Spiel nachgeladen. Flimmern am Startplatz gemessen: vorher 13, jetzt 0,7 von 255 Stufen pro Bild |
| 2026-12-29 | Zweite Liste aus dem Spieltest. **Knoten:** Spierenstich mit beiden Seilen, Doppelter Achter um den Stamm, enge Bünde, Parallelbund mit mehr Abstand. **Übungsposten:** ICAO-Tabelle lesbar, Morsekarte öffnet beim Empfangen erst mit der Lösung. **Werkzeuge (E-139):** sechs neue Bewegungen, neun bereitliegende Werkzeuge, Melkschemel, Schaf ohne Wolle. **Bäume (E-140):** Bäumchen brechen, dürre Bäume fällbar. **Fenster (E-141, E-142):** Herstellen wie das Baumenü, Start-Quests im Tagebuch. **Behoben:** Aufwärmen an der kalten Feuerstelle, Schweben beim Bergaufrennen | GUT 855/855 (neu `test_handwork`, `test_slopes`), Rauchtest, Spiel verlassen und Netzwerktest bestanden. Shaderprobe: nichts wird im Spiel nachgeladen. Knoten, Kurse, Fenster, Melken, Scheren, Arbeitsstellen und Abbrechen im Bild geprüft; Bildertour `--nur=abbauen` stand am falschen Ort, korrigiert |
| 2026-12-29 | Pfadiname und offene Lager. **Start (E-143):** Taufe aus Kapitel 1 entfernt, Krawatte beim Feuer, sechs Start-Quests. **Taufe (E-144):** am letzten Abend des ersten Lagers, der Server stellt den Taufplatz neben dem Lager auf. **Fuchsenrüti (E-145):** Dorf im Fuchsenwald mit sechs Figuren, die aussehen wie Spielfiguren, eigenen Häusern, Tagesplänen und gehütetem Dorffeuer. **Offene Lager (E-146):** drei Lager für alle ohne Abteilung, sofort, wiederholbar, jederzeit verlassbar | GUT 869/869 (neu `test_camp_baptism`, `test_open_camps`), Rauchtest, Spiel verlassen und Netzwerktest bestanden. Shaderprobe mit Dorf, Lagerplatz und Taufkreis: nichts wird im Spiel nachgeladen. Dorf, Leute, Lagerplatz, Taufkreis, Fenster und Wegweiser im Bild geprüft. |
| 2026-12-29 | Wanderrock und Bäckerschürze legen sich beim Sitzen, Knien, Reiten, Paddeln und Rennen auf die Beine, statt steif abzustehen: neue Formen im Modell (`add_lap_shapes`), eingestellt von `ClothDrape` nach der Haltung jedes Beins. Tinte trägt wieder den Rock | GUT 871/871 (neu: Stoff liegt beim Sitzen an und fällt im Stehen, jede Seite folgt ihrem Bein), Rauchtest, Spiel verlassen und Netzwerktest bestanden. Shaderprobe: nichts wird im Spiel nachgeladen. Bank, Boden, Pferd, Kanu, Gehen, Rennen und kräftige Statur im Bild geprüft. Bekannt: In vollem Lauf blitzt an der Hüfte noch ein kleiner Fleck Hose durch die Schürze |
| 2026-12-29 | Figur und Krawatten. **Figur (E-147, E-148, E-151):** Wahl Männlich, Weiblich, Divers (nur Schulterbreite, immer angezogen), Hosen ohne Stoff im Schritt, 10 neue Hosen und Röcke in 15 Farben, Röcke schwingen im Wind (`ClothSway`), 2 Gürtel, 5 Brillen mit Glasfarbe, 21 neue Frisuren, einzelne Haare auf allen Frisuren, lange Haare dicht. **Krawatte (E-149, E-150):** Foulard, Krawatte oder Schleifchen im ganzen Spiel (`TieWords`), Krawatteneditor mit höchstens zwei Mustern pro Abteilung und Kantonsvorlagen; keine Muster von pfadikrawatten.ch, die Erlaubnis fehlt | GUT 883/884, der eine Fehler war das Dreieck-Budget der ganzen Datei (angehoben, E-151), danach dieser Test bestanden; Rauchtest, Spiel verlassen und Netzwerktest bestanden |
| 2026-12-29 | Dritte Liste aus dem Spieltest, Teil 1: fünf Fehler (E-152). Bank auf dem Falkenhügel und am Rastplatz zum Hinsetzen, Knotenprüfung bleibt nach dem Schliessen offen, junge Tannen in allen Profilen abbaubar, «Stein ausgraben», Gisler und andere bitten in eigenen Worten | Neu `test_playtest_list_3`; betroffene Tests bestanden |
| 2026-12-29 | Dritte Liste, Teil 2: Geschichte (E-153). Karte im Estrich finden, Knotenkunde nach dem Feuer, Ayla setzt sich ans Feuer, Feuerstelle und Bank erst mit eigenem Grundstück | Neu: Ayla am Feuer, umbenannte Aufgabe in alten Spielständen, Karte gesperrt bis zum Fund; Geschichte, Karte, Aufgaben: grün |
| 2026-12-29 | Dritte Liste, Teil 3: 25 Start-Quests in fünf Runden (E-154), Meldung für mehrere Aufgaben, alte Spielstände überspringen sie | Neu in `test_tutorial.gd`: Runden, alle Ziele liegen im Tal, alte Spielstände; Geschichte und Spieldaten: grün |
| 2026-12-29 | Dritte Liste, Teil 4: Bauen nur auf eigenem Grund, zweites Eigenheim für fünffache Kosten (E-155) | Neu in `test_free_building`: freies Land gesperrt, eigenes Grundstück, Pfadiheim, zweites Grundstück mit Kosten, Umzug und Aufgeben; Bauen, Lager, Speichern: grün |
| 2026-12-29 | Dritte Liste, Teil 5: Materiallagerplatz umbenannt, zieht mit dem Pfadiheim um (E-156) | Neu in `test_guilds`: Umzug, alte Bauten, freier Platz; Abteilungen und Heime: grün |
| 2026-12-29 | Dritte Liste, Teil 6: Pfadi-Pass mit Unterschriften, Stufen mit Aufstieg (E-157) | Neu `test_pass_exam`, `test_stage_badges` erweitert; Pass, Uniform, Netzwerkrechte: grün |
| 2026-12-29 | Dritte Liste, Teil 7: Rondo, Spielen mit Griffen, Lieder-Import (E-158) | Neu `test_songbook` (9 Tests), Bilder des Fensters und des Fundorts angesehen. Ganze Reihe nach allen sieben Teilen: 912 Tests, Rauchtest, Netzwerk-Test mit zwei Programmen, keine Shader mitten im Spiel |
| 2026-12-29 | **Röcke (E-148):** Der Stoff hängt an der Hüfte, der Shader legt ihn beim Gehen, Rennen und Sitzen über beide Beine (`ClothDrape`, `player_clothes.gdshader`, Werte in `cloth_sway.tres`). Flachere Falten ohne helle Striche, dunkles Futter, kurze Radlerhose unter jedem Rock. Neu im Studio: `--only=rock` | GUT 885/885 (neu: Röcke kennen die Haltung der Beine), Rauchtest und Spiel verlassen bestanden. Stehen, Gehen, Rennen, Bank und Boden im Bild geprüft; Knien, Reiten und kräftige Statur nicht. Bekannt: Im Sitzen ist der Saum des langen Rocks seitlich noch etwas ausgefranst |
| 2026-12-29 | Plan für die Touch-Steuerung (nur Dokument, kein Code, kein Export): Aufteilung, Knöpfe je Situation, Anpassungen der Fenster, sieben Schritte, offene Entscheide → [Plan](documentation/gameplay/touch-steuerung.md) | Stick, Wischfläche und Knöpfe mit drei künstlichen Fingern in Godot 4.8 in einem Wegwerf-Projekt gemessen; auf keinem echten Gerät geprüft |
| 2026-12-29 | Touch-Steuerung, Schritt T1 (E-159): Stick mit Rennen über den Ring hinaus, Wischen für die Kamera, zwei Finger für den Zoom, Knöpfe Benutzen, Springen und Menü, Umschalten von selbst, Minikarte mit Touch oben rechts. Werte in `data/balancing/touch.tres` → [Touch-Steuerung](documentation/gameplay/touch-steuerung.md) | GUT 884/884 (neu: 13 Tests mit künstlichen Fingern), Rauchtest, Spiel verlassen und Netzwerktest bestanden. Bilder in 16:9 und im Handyformat mit Schrift 100 und 130 % angeschaut. Auf keinem echten Gerät geprüft |
| 2026-12-29 | Android-Export für die Messung auf dem Handy: `export_presets.cfg`, Texturen zusätzlich im Handy-Format (686 `.import`-Dateien geändert, Godot importiert einmal neu), kein Neustart-Hinweis im Grafikfenster auf dem Handy → [Android-App bauen und messen](documentation/tutorials/android-app.md) | GUT 884/884, Rauchtest und Spiel verlassen bestanden. Test-APK gebaut (1 GB, arm64), Signatur und Inhalt geprüft; noch auf keinem Handy gestartet |
| 2026-12-30 | Messung auf dem Samsung S23 mit der Test-APK, Profil «Mittel»: GPU 100 %, CPU 90 %, sehr warm, erhöhter Akkuverbrauch → [Messungen](documentation/tutorials/android-app.md#messungen). Nächster Schritt: sparsameres Profil fürs Handy | Vom Entwickler gemessen; Bildrate nicht gemeldet |
| 2026-12-30 | Grafikprofil «Handy» (E-160): 30 Bilder pro Sekunde, 70 % Auflösung, weniger Gras, kürzere Sicht und Schatten; nur auf Handy und Tablet, dort der erste Start; am PC mit `-- --touch` ansehen. Werte in `data/graphics/handy.tres` → [Grafikprofile](documentation/architecture/grafikprofile.md#profil-handy-e-160) | GUT 901/901, Rauchtest und Spiel verlassen bestanden. Am PC braucht es rund halb so viel GPU-Zeit wie «Mittel»; auf dem Handy noch nicht gemessen, keine neue APK |
| 2026-12-30 | Touch-Steuerung, Schritt T2: «Menü» klappt grosse Knöpfe auf, Zurück-Taste wirkt wie Esc, Anfragen mit «Ja» und «Nein», Chat oben, höhere Knöpfe, Fenster rollen beim Wischen über Knöpfen → [Touch-Steuerung](documentation/gameplay/touch-steuerung.md) | GUT 908/908, Rauchtest und Spiel verlassen bestanden; Bilder in 1560 × 720 mit 100 und 130 % Schrift angesehen |
| 2026-12-30 | Touch-Steuerung, Schritt T3: nur Knöpfe, die gerade etwas bewirken – im Wasser, auf dem Pferd, im Kanu, beim Angeln, mit Beil und Säge; Lampe, Pferd rufen und Abbauen bei Bedarf; Meldungen und Anzeigen weichen den Daumen aus | GUT 913/913, Rauchtest und Spiel verlassen bestanden; Bilder angesehen |
| 2026-12-30 | Touch-Steuerung, Schritt T4: Bauen und Heim mit Aufstellen, Drehen, Geschoss und Fertig; Fotomodus mit eigenen Knöpfen; beim Herstellen und Bauen wählt der erste Tipp nur aus. Behoben: Ein Knopf, der unter dem Finger verschwindet, reagierte danach nie mehr | GUT 949 Tests (948 im Gesamtlauf, der letzte nach Anpassung einzeln), Rauchtest und Spiel verlassen bestanden; Bilder angesehen |
| 2026-12-30 | Touch-Steuerung, Schritt T5: Karte mit zwei Fingern zoomen, Bogen durch Wischen zielen, Gitarre mit zwei Daumen, Knoten und Morsezeichen leichter zu treffen, Fenster rücken über die Bildschirmtastatur | GUT 955/955, Rauchtest und Spiel verlassen bestanden; Bilder angesehen |
| 2026-12-30 | Touch-Steuerung, Schritt T6 (E-163): Texte nennen Knöpfe statt Tasten, Hinweise für Neue mit Touch, Erklärungen beim Antippen, Einstellungen für Grösse, Deckkraft, Tempo und Seiten; Banner «Entdeckt!» weicht den Meldungen aus | GUT 964/964, Rauchtest, Spiel verlassen und Netzwerktest bestanden; Bilder angesehen. Auf echten Geräten noch nicht geprüft |
| 2026-12-30 | Frage nach dem gedruckten Rondo (E-161): Pflichtschritt beim Gestalten der Figur, einmalige Frage für ältere Profile, änderbar in den Einstellungen. Lieder mit `license: buch` sind ohne Buch gesperrt, geprüft auf dem Server; das Import-Werkzeug verlangt die Angabe bei jedem Lied im Rondo → [Lieder importieren](documentation/gameplay/lieder-importieren.md) | GUT 932 Tests (931 im Gesamtlauf, der letzte nach Anpassung einzeln), Rauchtest, Spiel verlassen und Netzwerktest bestanden, Bilder angeschaut. Noch ist kein Lied gesperrt |
| 2026-12-30 | Erstes Lied aus dem Rondo importiert: «Eine Seefahrt» mit sieben Strophen und Refrain, nur mit Griffen und nur mit gedrucktem Buch. Neu: `modes: griffe` im Import, `SongData.chords_only`, Liederstudio zum Anhören (`tests/song_studio.tscn`) → [Lieder importieren](documentation/gameplay/lieder-importieren.md) | GUT 933/933, Rauchtest, Spiel verlassen und Netzwerktest bestanden, das Lied im Liederstudio fehlerfrei durchgespielt (336 von 336). Rechte offen; Klang noch vom Entwickler zu beurteilen |
| 2026-12-30 | Mit Griffen klingt nur, was man richtig spielt (E-162): Melodie nur zu getroffenen Anschlägen, falscher Griff, falsche Saite oder falscher Moment klingen verstimmt und schnarren. Wert `wrong_detune` in `scripts/data_types/leisure_config.gd`, neues Geräusch `guitar_buzz` → [Minispiele](documentation/gameplay/minispiele.md) | GUT 935/935 (neu: 2 Tests), Rauchtest, Spiel verlassen, Netzwerktest und Liedprüfung bestanden. Klang noch vom Entwickler zu beurteilen |
| 2026-12-30 | Touch-Steuerung T2 bis T6 (E-163) mit «Eine Seefahrt» und E-162 aus `main` zusammengeführt; die Bildertour `touchspiele` zeigt neu auch das Lied aus dem Buch | GUT 967/967, Rauchtest, Spiel verlassen und Netzwerktest bestanden; Lied mit Touch im Handyformat angesehen |
| 2026-12-30 | Testwelt (E-164): Startmenü «Testwelt» oder `-- --testwelt=gitarre`, dort F10. Alles ist offen, ein Klick führt zu Gitarre, Angeln, Bogen, Reiten, Kanu, Werkbank oder Bauplatz, dazu alle Gegenstände; der echte Spielstand bleibt unberührt. Vorbereitungen in `data/testing/setups/` → [Testwelt](documentation/tutorials/testwelt.md) | GUT 938 Tests: im Gesamtlauf 937 bestanden, der letzte (neuer Bauplatz-Test, zufällige Schatzruine im Weg) nach der Korrektur viermal einzeln bestanden. Nach dem Zusammenführen mit E-161 bis E-163 GUT 976/976, Rauchtest, Spiel verlassen und Netzwerktest bestanden. Startmenü, Testfenster, Gitarre, Angeln und Bauen im Spiel als Bild angeschaut |
| 2026-12-30 | Gitarre mit Griffen zeigt die Bedienung an (E-165): Übersicht aller Tasten, der nächste Handgriff («Griff G [1] dann [Q] zupfen») und die Taste auf Saiten, Tönen und Griffen; mit Gamepad dessen Knöpfe, mit Touch in Worten. Mit grosser Schrift bleibt während eines Lieds alles sichtbar → [Minispiele](documentation/gameplay/minispiele.md) | GUT 978/978, Rauchtest und Spiel verlassen bestanden; Tastatur, Gamepad, Touch und grosse Schrift als Bild angeschaut |
| 2026-12-30 | Schenken und Tauschen (E-166): im Gruppenfenster, beide müssen zustimmen, ohne Batzen; beide Rucksäcke in einer Journal-Buchung → [Schenken und Tauschen](documentation/gameplay/schenken-und-tauschen.md) | 14 neue Tests, darunter Absturz direkt nach dem Tausch; Fenster als Bild angesehen. Zu zweit über das Netz noch nicht von Hand geprüft |
| 2026-12-30 | Geschichte geprüft: alle 25 Start-Quests, 1.6 und Kapitel 2 und 3 werden neu im Test wirklich durchgespielt (bisher nur Kapitel 1 bis 1.5 und 4 bis 7), dazu 14 Nebenaufgaben ohne die Geschichte. Gefunden: ein falscher Ort im Text von 6.4 und vier Generatoren in `tools/data/`, die neuere Texte überschrieben hätten; beides korrigiert | `test_story_middle.gd` 5/5, `test_story_late.gd` 8/8 |
| 2026-12-30 | Quests zu den Etappen (E-167): je vier für Jungwolf, Sternwolf, Zweisternwolf und die 1. bis 3. Etappe, unabhängig von der Hauptgeschichte → [Abzeichen](documentation/gameplay/abzeichen.md#quests-zu-den-etappen-e-167) | Alle 24 im Test durchgespielt (`test_step_quests.gd` 8/8); Pass und Tagebuch als Bild angesehen |
| 2026-12-30 | Kleider optimiert: Der lange Rock fällt im Sitzen, Knien und Reiten rund um die Knie statt in Fetzen, Pfadihemden haben Bilder in der Farbe ihrer Stufe, und eine Figur hält nur noch bereit, was sie trägt (18 → 2 MB Grafikspeicher pro Person) → [Aussehen](documentation/gameplay/aussehen.md) | `test_character_look.gd` 25/25 (2 neu); alle Röcke in 6 Haltungen von 3 Seiten, auch mit kräftiger Statur, und alle Kragen als Bild angesehen |
| 2026-12-30 | Reiner Server ohne Grafik (E-168): baut nur auf, was für die Regeln zählt, und rechnet 30-mal pro Sekunde. Bilder auf Handy und im Profil «Sehr niedrig» in halber Grösse (E-169) → [Der Server](documentation/multiplayer/dauerbetrieb.md), [Grafikprofile](documentation/architecture/grafikprofile.md#speicher-für-bilder-und-figuren-e-169) | Lasttest mit 12 Bots erstmals seit dem 20.12. wieder bestanden: Beitreten 14 statt 123 ms, 476 statt 1235 MB. Handy: Bilder 304 statt 871 MB. RTX 3060, Full HD: «Hoch» 152 bis 159, «Ultra» 115 bis 121 Bilder pro Sekunde, kein Ruck über 25 ms |
| 2026-12-30 | Server-exe für Windows (E-168): `tools/export/build_server.ps1` baut den Ordner `builds\server` mit «Server starten» und «Server beenden» → [Server-exe](documentation/multiplayer/dauerbetrieb.md#server-exe) | Lasttest gegen die exe bestanden (12 Bots, 335 MB im Ganzen); Starten, Speichern, Beenden, Dauerbetrieb, Absturz und Netzwerktest bestanden. Auf einem anderen Computer noch nicht geprüft |
| 2026-12-30 | Dokumentation vereinfacht: Bauen in einem Dokument statt zwei (der längst gebaute Plan ist weg), Touch-Plan in die Anleitung aufgenommen, Storyline und Hauptgeschichte ohne Doppeltes und mit richtigen Zahlen, diese Arbeitsliste halb so lang (älteres Protokoll eigene Datei), Doku-Übersicht nach Themen, Einstieg im README neu | Alle Links und Sprungmarken in 81 Dokumenten geprüft, keiner kaputt; Rechte und Zahlen mit Code und Daten verglichen |
| 2026-12-31 | Server auf dem NAS (E-170): `tools/export/build_docker.ps1` baut den Ordner `builds\nas` mit Spielserver für Linux, eCamp, Brücke und Datenbank als Docker-Abbilder. Dabei gefunden und behoben: Die Server-Exporte verloren Listen mit `= []` als Vorbelegung (Tore, Dorfnamen), der Boden lag an einer Stelle 2,5 m tiefer → [Server auf dem NAS](documentation/multiplayer/nas.md) | In Docker geprüft: von null einrichten, eCamp-Vertragstests 5/5, Lasttest mit 12 Bots bestanden, Anhalten, Absturz, Stillstand, Zurückspielen, gleiche Landschaft wie unter Windows. Offen: echtes NAS (X100) |
| 2026-12-31 | Gesprochene Dialoge auf Deutsch (E-171): jede Figur mit eigener Stimme, dazu eine Erzählstimme für Zwischenszenen, Kapitel und die endlose Geschichte. Regler «Stimmen» im Fenster «Ton», Knopf «Nochmals anhören» im Dialog. Neue Figuren und Texte vertont `python tools/voices/make_voices.py` von selbst → [Stimmen](documentation/gameplay/stimmen.md) | GUT 1030/1030 (neu: 11 Tests), Rauchtest und Spiel verlassen bestanden; Dialog und Ton-Fenster im Spiel angesehen. Alle 1400 Aufnahmen gemessen (Länge, Pausen, Satzenden, Tonlage), **noch nicht mit den Ohren geprüft**: X101 |
| 2026-12-31 | Schweizer Wörter in den Dialogen: Grüezi, Sali, Merci, Rösti und Zvieri klingen jetzt so, wie der Entwickler sie vorgesprochen hat, in 46 Sätzen und bei neuen Figuren von selbst (`data/voices/pronunciation.json`). Mia, Kiwi und Noa haben natürlichere Stimmen → [Stimmen](documentation/gameplay/stimmen.md#schweizer-wörter) | GUT 1030/1030, Rauchtest und Spiel verlassen bestanden. 16 der 46 Sätze hat der Entwickler angehört und gutgeheissen, alle 46 bestehen die Lautprüfung |
| 2026-12-31 | Durchsicht von Server und Tests, erstmals alles unter Linux. Behoben: Beim Abbauen mit nur einem freien Platz ging Material verloren; persönliche Dinge liessen sich über Materiallager, Gruppenkiste und Pfadiheim weitergeben (→ [Schenken und Tauschen](documentation/gameplay/schenken-und-tauschen.md)); verschwand ein Bau, während gespeichert wurde, blieb das Journal stehen (das volle Speichern jede Minute lief weiter); eine Leitungswahl endete zu früh oder wartete auf Entfernte; eine Einladung in eine volle Gruppe kostete die eigene; beim Herstellen zählte der Platz der verbrauchten Zutaten nicht; ungültige Blickrichtung und falsche Datentypen einer veränderten App werden abgewiesen | GUT 1042/1042 (neu: 12 Tests; die Fehler vorher mit Tests oder zufälligen Anfragen nachgewiesen), Rauchtest, Spiel verlassen und Netzwerk-Test bestanden, alles ohne Fenster unter Linux. Beil-Test und Verlassen-Probe liefen dort zuerst nicht, das lag an den Tests; beide angepasst, unter Windows noch nicht wieder gelaufen. Zufällige Anfragen an den Server ohne Absturz; Preise: Kaufen, Herstellen und Verkaufen bringt nirgends Gewinn |
| 2026-12-31 | Abteilungen, in denen 90 Tage lang niemand mehr Mitglied ist, löscht der Server samt Pfadiheim und Bauten; Name und Plätze sind wieder frei (E-172). Hinweis vor dem Austreten für das letzte Mitglied → [Abteilungen](documentation/gameplay/abteilungen.md) | GUT 1046/1046 (neu: 4 Tests, darunter Absturz direkt nach dem Löschen und Neustart), Rauchtest und Spiel verlassen bestanden, unter Linux ohne Fenster. Den Hinweis im Fenster noch nicht als Bild angesehen |
| 2027-01-01 | Konzept für mehr Action: Geländespiele, Wettkämpfe, Einsätze und drei Feste → [Kapitel 13](documentation/konzept/12-action-und-events.md). Alle neun Vorschläge angenommen (E-173) | Nur Text |
| 2027-01-01 | Schritt 0, der Fangtest in der Testwelt: Kiwi rennt weg, ein Zöllner rennt nach, dazu Puste, Tempogefühl, Trommeln und «Nochmals» → [Fangtest](documentation/gameplay/fangtest.md). Spieltest-Protokoll geht jetzt auch in der Testwelt | GUT 1073/1073, Rauchtest und «Spiel verlassen» bestanden; Bots fangen Kiwi überlegt 8 von 8 Mal und stur nie, am Zöllner kommen sie schleichend 8 von 16 Mal vorbei; Bilder angesehen, Klänge nicht angehört |
| 2027-01-01 | Streiche: an Haustüren klingeln, Zahnpasta, Tannzapfen, und jemand kommt heraus und rennt einem nach; in der eigenen Gruppe Kuhglocke, Zettel und Schnauz → [Streiche](documentation/gameplay/streiche.md) (E-174). Der Test für den reinen Server startet kein eCamp in Docker mehr | GUT 1091/1091, Rauchtest und «Spiel verlassen» bestanden, Netzwerk-Test mit Streich bestanden; Bilder angesehen, Klänge nicht angehört, nicht mit Menschen gespielt |
| 2027-01-01 | Erster Start auf einem echten NAS (E-170): eCamp scheiterte dort an `setfacl`, das sein Dateisystem nicht kann. `api` startet jetzt ohne dieses Skript, dazu Hilfe bei Startproblemen in der `LIESMICH.txt` → [Server auf dem NAS](documentation/multiplayer/nas.md) | Am PC mit scheiterndem `setfacl` nachgestellt: vorher endloser Neustart, nachher nach 14 s bereit, eCamp-Vertragstests 5/5. Auf dem NAS ist `api` jetzt nach 19 s bereit. Offen: warum dort auch `spiel` neu startete (X100) |
| 2027-01-01 | Ein neueres Spiel kommt auf einen älteren Server, solange nur Neues dazugekommen ist; sonst sagt es, wer den neusten Stand braucht (E-176) → [Netzwerk](documentation/multiplayer/netzwerk.md). Server ohne Sprachaufnahmen und Bodentexturen: Datenpaket 24 statt 104 MB | GUT 1052/1052 (neu: 6 Tests), Rauchtest und Spiel verlassen bestanden; Netzwerktest 19/19 mit neuerem und älterem Spiel; Landschaft mit `--land-check` Byte für Byte gleich. Offen: `spiel` lief auf dem NAS noch nicht (nächste Zeile) |
| 2027-01-01 | Der Spielserver startet auf dem NAS auch, wenn der Benutzer aus der `.env` nicht in `spielstand` schreiben darf (E-177). Sein Protokoll steht neu in `spielstand/protokoll.txt`, `starten.sh` sagt am Schluss, ob er läuft, und die `LIESMICH.txt` erklärt, wie man alles löscht → [Server auf dem NAS](documentation/multiplayer/nas.md) | Am PC nachgestellt: vorher endloser Neustart mit leerem Ordner, nachher läuft er. Sieben Fälle geprüft (Rechte, Zahl mit Namen, schreibgeschützt, Anhalten, Absturz, langes Protokoll, Sicherungen zeigen), ganzes Paket samt eCamp gestartet, zwei echte Spiele beigetreten und gesammelt, Löschen ohne Reste. Auf dem NAS noch zu bestätigen (X100) |
| 2027-01-01 | Kommt jemand mit einem anderen Stand, schreiben Spiel und Server ins Protokoll, was genau verschieden ist; bei gleicher Nummer sagt die Meldung, wer den neueren hat. Ein neues Skript mit Netzwerk-Funktionen sperrt ein neueres Spiel nicht mehr aus (E-176) → [Netzwerk](documentation/multiplayer/netzwerk.md). Der Server nennt beim Start, wann und woraus er gebaut ist. Auf dem NAS läuft er, der Beitritt ist noch zu bestätigen (X100) | GUT 1100/1100 (neu: 3 Tests), Rauchtest und Spiel verlassen bestanden; Netzwerktest 23/23. Mit dem fertigen Docker-Abbild: das Projekt auf `main` tritt bei und spielt alles durch, ein neueres kommt mit Hinweis hinein, ein älteres bekommt die Meldung |
| 2027-01-01 | Testergebnisse des Entwicklers umgesetzt (E-175): Konto mit Passwort pro Server, weiterspielen auf einem zweiten Gerät, Einladungscode nur wenn nötig → [Anmelden](documentation/multiplayer/netzwerk.md#anmelden-mit-konto-e-175); neues Startmenü mit Serverliste; Leistungstest beim ersten Start → [Grafikprofile](documentation/architecture/grafikprofile.md#leistungstest-beim-ersten-start-e-175); Figur: Uniform nach Stufe, Unterschiede erst ab der Pfadistufe, neue Zöpfe und Brillen, Gürtel durch Ösen, Zoom → [Aussehen](documentation/gameplay/aussehen.md). Nebenbei behoben: Haare in «Niedrig» und «Sehr niedrig» waren graue Flächen | GUT 1121/1121, Rauchtest, «Spiel verlassen», Netzwerk-Test (23 Punkte, mit Gerätewechsel), Absturz-Test und Lasttest (12 Bots, 10,6 ms pro Bild) bestanden; Menü auch in der Touch-Ansicht gegen einen echten Server durchgespielt. Nicht geprüft: echtes Handy, schwacher PC, NAS |
| 2027-01-01 | Anmeldung (E-175) und NAS-Arbeit (E-176, E-177) zusammengeführt: Der Vergleich der Spielstände läuft jetzt in der Anmeldephase, vor Name und Passwort → [Netzwerk](documentation/multiplayer/netzwerk.md) | GUT 1131/1131, Rauchtest und «Spiel verlassen» bestanden, Netzwerk-Test 27/27 (älteres und neueres Spiel, falscher Code, Gerätewechsel) |
| 2027-01-01 | PC-Version auf Wunsch des Entwicklers: `tools/export/build_game.ps1` baut `builds\pc` mit `Scoutgame.exe`, Shader im Voraus übersetzt → [PC-Version](documentation/tutorials/pc-version.md) | Mit leerem Benutzerordner geprüft: erster Start mit Leistungstest und Menü, Sologame, Beitritt zum Docker-Abbild fürs NAS, gleiche Landschaft in neun Zonen. Dabei gefunden: Beim allerersten Beitritt trennte der Server (nächste Zeile) |
| 2027-01-01 | Der Server wartet, bis ein Spiel fertig geladen hat (E-178): Die erste Position kommt erst ohne Ladebild und beendet die lange Geduld → [Netzwerk](documentation/multiplayer/netzwerk.md#geduld-beim-laden-e-178) | Vorher mit der exe unter Direct3D 12 nachgestellt: 22 s Stillstand, nach 6 s getrennt. Nachher mit den fertigen Dateien (`builds\nas`, `builds\pc`): 14,5 s Stillstand, Verbindung bleibt. GUT 1132/1132 (neu: 1 Test), Rauchtest und «Spiel verlassen» bestanden, Netzwerk-Test 29/29 (neu: 12 s Stillstand beim Laden). Fällt der Server aus, ist das Spiel nach höchstens 18 s im Startmenü |
| 2027-01-01 | In `main` zusammengeführt, PC-Version und App daraus neu gebaut (`builds\pc`, `builds\scoutgame.apk`) | PC-Version: Beitritt zum Docker-Abbild fürs NAS. App: Signatur wie bisher, Internet-Berechtigung und neuer Stand geprüft; auf einem Handy noch nicht ausprobiert |
