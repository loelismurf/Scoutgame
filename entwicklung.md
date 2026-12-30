# Entwicklungsstand – Checkliste bis zur Alpha

Arbeitsliste zum [Entwicklungsplan](documentation/konzept/09-entwicklungsplan.md). Nach jedem erledigten
Schritt wird hier abgehakt (`[x]`) – so ist in jeder neuen Sitzung sofort klar, wo es weitergeht.

**Nächster offener Punkt:** Die Liste «Fehler und Wünsche aus dem Spieltest» (28.12.2026) ist umgesetzt, die Welt ist wirklich endlos (E-133, E-134), Entdecktes bleibt auch nach Updates gleich (E-135), das Pausenmenü ist aufgeräumt (E-136), Etappen-Abzeichen kommen von selbst an den Ärmel (E-137), und Texte in der Welt sind ruhig und nur in der Nähe zu sehen (E-138). Auch die zweite Liste aus dem Spieltest (29.12.2026) ist umgesetzt: Knoten, Übungsposten, Werkzeuge in der Hand, geschorenes Schaf, Herstellungsfenster, Start-Quests (E-139 bis E-142). Der Pfadiname kommt neu erst am letzten Abend des ersten Lagers, und die Leute der Fuchsenrüti machen offene Lager für alle ohne Abteilung (E-143 bis E-146). Die dritte Liste (29.12.2026) ist umgesetzt: Karte im Estrich, 25 Start-Quests, Bauen nur auf eigenem Grund, Materiallagerplatz, Unterschriften im Pfadi-Pass, Rondo mit Griffen (E-152 bis E-158). **Als Nächstes liefert der Entwickler die Scans der Lieder und Griffe**, dann werden sie nach [dieser Anleitung](documentation/gameplay/lieder-importieren.md) übernommen (Rechte pro Lied klären; der Entwickler nennt die Lieder, die das gedruckte Rondo brauchen: `license: buch`, E-161). Der erste Schritt der Touch-Steuerung (E-159, X83) läuft auf einem Samsung S23, «Mittel» brachte es aber an die Grenze; dafür gibt es neu das Profil «Handy» mit 30 Bildern pro Sekunde (E-160, X84), das noch auf dem S23 zu messen ist. Jetzt prüft der Entwickler von Hand:
[Prüfplan](documentation/spieltests/pruefplan.md) Teile U bis X (neu X29 bis X39: alles aus dieser Liste, X40 bis X44: endlose Welt und Landbuch, X45: Texte über Figuren, X46 bis X53: zweite Liste aus dem Spieltest, X54 bis X58: Taufe im Lager, Fuchsenrüti und offene Lager, X59: Rock und Schürze beim Sitzen, X60 bis X66: Figur gestalten, Haare und Krawatteneditor, X67 bis X82: dritte Liste aus dem Spieltest, X85: Frage zum Rondo, X86: erstes Lied aus dem Buch, X87 bis X91: Touch-Steuerung, X92: Testwelt, X93: Anzeige der Gitarrenbedienung), Uniformen A3, Abzeichen am Ärmel S30 und Heime O25 bis O28; Kurse zur Ersten Hilfe fachlich gegenlesen lassen; dann die ganze
Geschichte (Kapitel 1–7) mit echten Personen spielen, dabei Geräusche anhören, die Knotentafel (E-089, E-095) mit einem echten Seil nachknüpfen,
Baukosten messen und Mengen der Stufen-Abzeichen (E-075) prüfen.
**Grafik, gewollt einfacher (E-121):** Streupflanzen und Bäume in «Mittel» und tiefer.
**Zurückgestellt (Entscheid Entwickler):** Moderation (E-081), Exe und Server-Export, Schnellreise per Karte (Befehle gibt es, E-131).
**Grafik:** Auftrag 0 (Blender-Werkzeuge, E-040), Auftrag 1 (Stil-Test, 10 Objekte, E-044), Auftrag 2 (Licht und Atmosphäre, E-056) und
Aufträge 3 (Vegetation, E-045), 4 (Sammelstellen), 5 (Bausätze), 6 (Bauten, E-048), 7 (Orte, E-049 bis E-051), 8 (Requisiten), 9 (Gegenstände), 10 (Leute im Dorf, E-052, und Aussehen der Spielfigur, E-055), 11 (Bewegungen), 12 (Tiere, E-053), 13 (Effekte, E-054) und 14 (2D-Grafik) umgesetzt.
Damit sind alle Aufträge 0–14 umgesetzt. **Realistische Menschen und Häuser mit Foto-Oberflächen (E-115), Haare und Kleider aus Fotovorlagen (E-116), Figur gestalten und Uniform pro Stufe (E-086), Abzeichen der vier Stufen (E-075), Geräusche (E-071), Angeln, Bogen und Musik, Kleider im Laden (E-073) und die Kapitel 4–7 (E-072, E-074) sind drin.** Bilder:
([Copilot-Auftrag](documentation/grafik/copilot-auftrag-objekte.md)). Die Rechte an den Copilot-Bildern sind vorhanden (Entwickler, 2026-12-25).
**Am Schluss gesammelt (macht der Entwickler):** Stil-Test M4 auf dem Referenz-PC (Schaukasten `tests/art/kit_showcase.tscn`),
Test auf echtem schwachem PC ([Ablauf](documentation/spieltests/schwacher-pc.md)),
Test mit 5 Personen ([Ablauf](documentation/spieltests/README.md)), danach Übergabe mit Tag `v0.1-prototyp`.
Spielspass-Test 2 mit 4–6 neuen Personen ([Ablauf](documentation/spieltests/README.md#spielspass-test-2-ende-block-d-meilenstein-m6)),
danach Tag `v0.2-slice`.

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
  ([Bilder](documentation/grafik/bauten_ergebnis/bauprojekte.jpg), E-048). Offen: Nähtisch hat noch keine Rezepte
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
- [x] Gemeinsames Bauen: Waldhütte mit Etappen, Mithelfen, Beitragsliste (2 Wo.) → [Gemeinsames Bauen](documentation/gameplay/gemeinsames-bauen.md), E-029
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
  dem Spielserver); pseudonyme Konten legt die Brücke an → [Lager 5](documentation/gameplay/lager.md#5-lagerfenster-mit-reitern-block-e)
- [x] Rollen, Ämtli, Lagerbudget, Lagervorlagen-Export (2 Wo.) – Ämtli an sich oder NPCs, eigene Ämtli als
  Aufgaben im Lager; Budget muss aufgehen, Überschuss in die Abteilungskasse; Export als eigene Vorlage für Solo
  (E-037) → [Lager 6](documentation/gameplay/lager.md#6-ämtli-lagerbudget-und-eigene-vorlagen-block-e-e-037)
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
- [ ] Beim ersten Export der Exe: Option «Shader Baker» einschalten ([Grafikprofile](documentation/architecture/grafikprofile.md#shader-werden-vor-dem-spiel-vorbereitet-e-101))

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
- [ ] Exe ohne Godot, Windows und Server (erst auf Ansage des Entwicklers)
- [~] Touch-Steuerung für Handy und Tablet (E-159, [Plan](documentation/gameplay/touch-steuerung-plan.md)): Schritt T1 gebaut → [Touch-Steuerung](documentation/gameplay/touch-steuerung.md). Auf dem S23 gemessen: läuft, aber «Mittel» ist an der Grenze. Profil «Handy» gebaut (E-160). T2 (Menü, Zurück-Taste, Chat, Fenster), T3 (Knöpfe je Situation), T4 (Bauen, Fotografieren), T5 (Karte und Minispiele) und T6 (Texte, Einstellungen, E-163) gebaut. Offen: T7 auf echten Geräten (Prüfplan X84, X87 bis X91), dazu das Profil «Handy» auf dem S23 messen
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

| Datum | Erledigt | Commit / Notiz |
|---|---|---|
| 2026-12-19 | Block A Woche 1 komplett + Interaktionssystem aus Woche 2 | Rauchtest 11/11 bestanden |
| 2026-12-19 | GUT 9.7.1 eingebunden, erste Unit-Tests | GUT 13/13, Rauchtest 11/11 |
| 2026-12-19 | Gegenstände, GameData, Inventar-Logik | GUT 28/28 |
| 2026-12-19 | Block A Wochen 2–4: Server-Anfragen, Sammeln, Rucksack-UI, Quests/NPC/Dialog, Werkbank, Bauen | GUT 41/41 (inkl. Durchspiel-Test), Rauchtest 11/11 |
| 2026-12-19 | Spielspass-Test 1 vorbereitet: Ablauf, Bogen, Spieltest-Modus | GUT 45/45, Rauchtest 11/11 |
| 2026-12-19 | Quest-Markierungen, Tagebuch, Sicherheitshinweise | GUT 46/46, Rauchtest 11/11 |
| 2026-12-19 | Pausenmenü, Sammel-/Bau-Effekte, Quest-Banner | GUT 52/52, Rauchtest 11/11 |
| 2026-12-19 | Speichern/Laden (Block B Woche 8, vorgezogen): Journal, Autosave, Backups | GUT 70/70, Rauchtest 11/11 |
| 2026-12-19 | Block B Woche 6: Network-Autoload, Startmenü, PlayerSync, Bewegungsprüfung, Namensfilter | GUT 77/77, Rauchtest 11/11, Netzwerk-Test (2 Programme) bestanden |
| 2026-12-19 | Block B Woche 7: Client-Autoload (Anfragen als RPC), WorldSync, Konten/Speichern pro Mitspieler | GUT 85/85, Rauchtest 11/11, Netzwerk-Test mit Probe-Client bestanden |
| 2026-12-19 | Block B Woche 8 fertig: Rechteprüfung permissions.gd, Abbauen eigener Gebäude (Solo und Netzwerk) | GUT 92/92, Rauchtest 11/11, Netzwerk-Test bestanden |
| 2026-12-19 | Block B Woche 9 (Teil): Compatibility-Renderer geprüft, Überbelichtung ausgeglichen | GUT 92/92, Rauchtest 11/11, Bildertour im Compatibility-Renderer |
| 2026-12-19 | Block B Woche 9: eCamp lokal (API, Datenbank, Varnish aus Quellcode), API erkundet, Godot-Probe | Probe meldet Anmeldung + 8 Lager gelesen; Schreiben und Rechte (403) mit curl geprüft |
| 2026-12-19 | Block C: Farbpalette + Shader, 23 Bausatz-Teile, Beispielhütte, Polygon-Budgets, Umstellung aller Objekte | GUT 103/103, Rauchtest 11/11, Bildertour in Forward+ und Compatibility |
| 2026-12-19 | Block C: Welt «Tannental» (Gelände aus Daten, Zonen-Streaming, Wald, Lindwil, Bahnhof, Pfadiheim, See), Grundsatz gute Grafik zuerst (E-021) | GUT 118/118, Rauchtest 11/11, Bildertour mit 7 Weltansichten |
| 2026-12-19 | Block C: Grafikprofile Sehr niedrig–Ultra (Forward+ mit SSAO/SSIL/SDFGI/vol. Nebel, Compatibility für schwache PCs), Einstellungsfenster | GUT 128/128, Rauchtest 11/11, Bildertour in Ultra, Hoch und Sehr niedrig |
| 2026-12-20 | Block C: Fähigkeiten, Pfadi-Rang, 20 Abzeichen, Batzen, Pfadi-Pass (P) | GUT 137/137, Rauchtest 11/11 |
| 2026-12-20 | Block C: Energie, Rasten/Essen, 2 Läden, 2 Jobs, Gute-Tat-Brett, Spieluhr (Grundlage) | GUT 146/146, Rauchtest 11/11 |
| 2026-12-20 | Block C: Spielzeit (Tag/Nacht, Wochentage) und Wetter (6 Arten, Regen, Nebel, Gewitter) | GUT 147/147, Rauchtest 11/11, Bildertour mit Abend, Nacht, Regen, Nebel |
| 2026-12-20 | Block C: Hauptgeschichte Kapitel 1–3 (11 Hauptaufgaben), Story-Instanz «verwildertes Falkennest», Tante Vreni, Pfadiname-Taufe, Wegzeichen | GUT 153/153, Rauchtest 11/11, Bildertour mit Instanz und Taufe |
| 2026-12-20 | Block C: Knoten-Minispiel (8 Knoten, Knotentafel, Knotenkunde), Karte (M) aus dem Gelände, Kompass | GUT 160/160, Rauchtest 11/11, Bildertour mit Knotentafel, Kompass, Karte |
| 2026-12-20 | Block C: NPC-Abteilung Falkennest (Luca, Ayla), Lager-Durchstich mit eCamp-JSON-Vorlage, Planer, Material, Missionen, Abbau, Chronik – M5 automatisch geprüft | GUT 169/169, Rauchtest 11/11, Bildertour mit Lagerplanung und Zelten |
| 2026-12-20 | Block C: Texte in localization/texte.csv (Deutsch als Schlüssel, Sammelwerkzeug, Vollständigkeitstest) – Block C fertig | GUT 173/173, Rauchtest 11/11 |
| 2026-12-20 | Block D: Spielerabteilungen (Gründen mit Logo-Editor, Beitreten, Rollen, Materiallager mit Tageslimit, Lagerplätze auf der Abteilungswiese, Wahlen und Ruhen bei Inaktivität, Krawatten in Abteilungsfarben, Text-/Datenfilter) | GUT 184/184, Rauchtest 11/11 |
| 2026-12-20 | Block D: Gemeinsames Bauen (Waldhütte in 4 Etappen, Material + Arbeitsschritte, Freigabe nur ich/Abteilung/alle, Beitragsliste, XP nach Beitrag + Bonus ab 5 %, Ehrentafel, Bauparzellen am Waldrand, Bauen auf Abteilungsplätzen) | GUT 189/189, Rauchtest 11/11 |
| 2026-12-20 | Block D: Gruppenquests (Spielgruppen mit Taste K, geteilte Einzelaktionen und Teamwork-Bonus für Gruppenquests, Luca/Ayla als Begleiter, Koop-Mission Seilbrücke am Tannbach mit Solo-Variante) | GUT 198/198, Rauchtest 11/11 |
| 2026-12-20 | Block D: Chat & Moderation (Kanäle Umgebung/Gruppe/Abteilung, Wortfilter mit Sternchen, Datenfilter, Spam-Schutz, Schnellchat und Emotes, Sprechblasen, Stumm/Blockieren/Melden, Chatsperre, Protokoll 30 Tage) | GUT 208/208, Rauchtest 11/11 |
| 2026-12-20 | Block D: Lasttest mit 12 Bots (reiner Server mit --stats, Bots laufen/sammeln/chatten/gruppieren) bestanden – Block D programmiert; Spielspass-Test 2 und Tag v0.2-slice am Schluss | GUT 208/208, Rauchtest 11/11, Lasttest 12/12 |
| 2026-12-20 | Block E: eCamp-Adapter spielerisch (E-036) – Docker-Stack startet mit dem Spielserver, Spiel-Brücke (Konten, Snapshot, Weiterreichen), `ecamp_client.gd`, `camp_mapper.gd`, eCamp-Lager als Vorlagen, Planung speichern | GUT 214/214, Rauchtest 11/11, Vertragstests 5/5 gegen echtes eCamp, Autostart mit `--server` geprüft |
| 2026-12-20 | Block E: Planer-Oberfläche – Lagerfenster mit Reitern (Programm, Kalender im eCamp-Stil, Lagerplaner), Vorlagen nach Herkunft, Verbindungsanzeige; Bildertour mit Kalender | GUT 214/214, Bildertour 35b/35c geprüft |
| 2026-12-20 | Block E: Ämtli (Küche, Feuer, Material, Sanität als Aufgaben im Lager), Lagerbudget (Beitrag, Zustupf, Miete, Lebensmittel, faires Budget, Überschuss in die Abteilungskasse), Export als eigene Vorlage für Solo (E-037) | GUT 221/221, Rauchtest bestanden, Bildertour 35d/35e geprüft |
| 2026-12-20 | Block E: Abteilungschronik (Lager, Bauten, Meilensteine automatisch, Symbole je Art, neueste zuerst) – Block E programmiert | GUT 222/222, Bildertour 38b geprüft |
| 2026-12-20 | Bugfix: Estrich-Kiste bei Tante Vreni wirkte tot – Arbeitsstellen melden jetzt «Hier gibt es gerade nichts zu tun.», Gegenstände aus Quest-Zielen erscheinen als «+1 × …» | GUT 222/222, Rauchtest bestanden |
| 2026-12-20 | Storyline geprüft und als Ablauf aufgeschrieben ([Storyline – Ablauf](documentation/gameplay/storyline-ablauf.md)): Kapitel 1–3 fertig und verkettet, Kompass-Richtungen 222°/47° stimmen, Kapitel 4–7 offen; Abweichungen zum Konzept aufgelistet | GUT 222/222 |
| 2026-12-20 | Fehlerbehebung Job «Wegpflege»: [E] bei Ästen gab keine Rückmeldung. Arbeitsstellen melden jetzt «Erledigt: …» oder warum nichts passiert (Reihenfolge, schon erledigt, Aufgabe fehlt, «Werkzeug benötigt: …»); neues optionales Feld `required_tool` im Ziel «interact» | GUT 227/227 |
| 2026-12-20 | Neuer Gegenstand Säge (Werkzeug, 15 Batzen im Dorfladen Imhof); Job «Wegpflege» verlangt sie für alle vier Asthaufen | GUT 227/227 (Streaming-Test einzeln geprüft) |
| 2026-12-20 | Grafik: Boden mit CC0-Texturen (ambientCG), 8 Bodenschichten, weiche Normalen, Boden-Shader, Wege gehen weich in den Boden über (E-038); Bildertour `--nur=gelaende` | GUT 231/231 (nach Merge mit main), Rauchtest bestanden, Bildertour Hoch und Sehr niedrig geprüft |
| 2026-12-20 | Endlose Geschichte (E-039): Geschichtenweber (Quests aus der ID, Kartenstapel für Themen/Figuren/Handlungen, Dativformen), 6 Themen, 14 Handlungsbausteine, 6 Ortsarten mit Wimpel, Entdecken durch Hingehen, Ersatzort nach dem Erledigen, Faden im Spielstand; Bildertour `--nur=geschichte` | GUT 248/248, Rauchtest bestanden, Netzwerk-Probe mit `--no-ecamp` wie vor der Änderung |
| 2026-12-20 | Endlose Geschichte sichtbar: Wimpel auf der Karte (M, «?» vor dem Entdecken, Name danach, Schalter `show_story_sites`), «Erlebte Geschichten» im Tagebuch (J); Orte höchstens 370 m vom Pfadiheim, damit alle auf der Karte liegen | GUT 248/248, Rauchtest bestanden, Bildertour `--nur=geschichte` geprüft |
| 2026-12-20 | Grafik-Auftrag 0: Blender-Werkzeuge (Modellskripte, Export .glb mit Palettenmaterial, Import-Nachbearbeitung, Budgets pro Bereich, Referenzfigur 1,70 m, Modell-Schaukasten Mittag/Abend/Nacht), Anleitung «Modelle mit Blender erstellen» (E-040) | GUT 252/252, Schaukasten-Bilder geprüft |
| 2026-12-20 | Open-World-Prüfung: Inhalte lagen in 4 von 16 Zonen → neuer Block «Welt füllen». 18 Sammelstellen draussen in der Welt, 10 Entdeckungsorte mit Landmarken (Steinmann, Steg, Gipfelbuch, Storchennest …), Banner «Entdeckt!», Abzeichen «Entdecker»/«Tannental-Kenner» (E-041) | GUT 237/237, Rauchtest bestanden, Bildertour `--nur=entdeckungen` geprüft |
| 2026-12-20 | Kompass-Rätsel 3.2/3.3 ohne Zielmarkierung: neue Felder `marker_delay_seconds` (jedes Ziel) und `compass_bearing` (Geh-zu-Ziel), orange Peilungsmarke im Kompassband, Markierung als Hilfe nach 180 s; Auftragstext korrigiert (Kompass ist oben, nicht unten) | GUT 238/238, Rauchtest bestanden, Bildertour `--nur=kompass` geprüft |
| 2026-12-20 | Quests nur zu bestimmten Zeiten (E-042): Felder `only_weekdays`, `only_from_hour`/`only_to_hour`, `only_weathers` in `QuestData`; Figur, Brett, «!» und Server prüfen fürs Annehmen, Hinweis «gibt es nur …»; `HourRange` für Jobs und Quests; neue Quests Markttag (Mi), Nachtwanderung (22–6), Nebel-OL (Nebel); Quest-Orte Fuchsenhubel und Birkensee-Steg | GUT 244/244, Rauchtest bestanden |
| 2026-12-20 | Tagespläne der Figuren (E-043): `NpcSchedule`/`NpcScheduleEntry` in `data/npc_schedules/`, 26 Treffpunkte `NpcSpot`, Position aus Spieluhr und Wetter berechnet (kein Netzverkehr); 7 Figuren mit Wochentags-/Regenvarianten (Markt Mi, Pfadi-Nachmittag Sa, Volleyball Fr, Förster auf dem Hochsitz), Tätigkeit unter dem Namen, Gruss passt dazu; Marktstand nur mittwochs (`TimedPresence`); Figuren auf der Karte | GUT 252/252, Rauchtest bestanden, Bildertour `--nur=tagesplan` geprüft |
| 2026-12-20 | Zweig «Welt füllen» mit `main` zusammengeführt (endlose Geschichte und Blender-Werkzeuge waren schon dort): eigene Entscheide neu nummeriert, weil E-039 (endlose Geschichte) und E-040 (Blender-Werkzeuge) schon vergeben waren: E-041 Entdeckungsorte, E-042 Quest-Bedingungen, E-043 Tagespläne; Karte zeigt Wimpel und Figuren; Übersetzungstabelle neu erzeugt; Doku grenzt feste Entdeckungsorte von Wimpel-Orten ab | GUT 273/273, Rauchtest bestanden, Bildertour `--nur=tagesplan` geprüft |
| 2026-12-21 | Grafik-Auftrag 1 (Stil-Test, E-044): Texturen aus den Konzeptbildern, 20 Blender-Modelle (Vegetation, `kit_holz`, Feuerstelle, Sitzbank, Spielfigur mit Skelett und Animationen), Laub-Shader mit Wind, Fernbilder für Bäume, `FigureAnimator`, Schaukasten `--einzeln`, Bildertour `--fps`, `documentation/.gdignore` | GUT 276/276, Rauchtest bestanden, Schaukasten und Bildertour (Hoch, Sehr niedrig) geprüft, 237–403 FPS |
| 2026-12-21 | Grafik-Auftrag 3 (Vegetation, E-045): 31 neue Modelle aus den Konzeptbildern, Pflanzen-Atlas, Rinde/Moos/Fels-Texturen, 8 neue Streu-Schichten, Schilf und Seerosen nach Wassertiefe, alte Buche mit Kerbe, Laub löst sich vor der Kamera auf, Bildertour `--nur=natur` | GUT 277/277, Rauchtest bestanden, Bildertour Hoch und Sehr niedrig geprüft, 113–375 FPS |
| 2026-12-21 | Grafik-Auftrag 4 (Sammelstellen): 6 Modelle voll/abgesammelt, Sammelstellen-Atlas, `GatherPoint` zeigt den abgesammelten Zustand (`Full`/`Depleted`/`Base`), Bildertour `--nur=natur` zeigt beide Zustände | GUT 278/278, Rauchtest bestanden, Bildertour Hoch und Sehr niedrig geprüft |
| 2026-12-21 | Grafik-Auftrag 5 (Bausätze): 14 Teile von `kit_stein`, `kit_pionier`, `kit_zaun` ersetzt, 5 neue Teile, 7 Texturen und Geranien; Türen und Blumenkisten an den Häusern (`make_world.py`), Kreuzbünde am Gerüst der Waldhütte, Bildertour `--nur=dorf` | GUT 278/278, Rauchtest bestanden, Bildertour Hoch, Mittel und Sehr niedrig geprüft |
| 2026-12-21 | Grafik-Auftrag 6, erster Teil (Lagerbauten): 17 Modelle zu 13 Bildern, Bibliothek `camp_shapes.py`, Lagerplatz neu aufgebaut (Tor, Zelte, Küche, Tische), Fahne in Abteilungsfarben, Truhe mit beweglichem Deckel, Hängebrücke aus Stücken, Unterstand auf dem Falkenhügel; ausgeblendetes Lager ohne Kollision; Bildertour `--nur=lager` | GUT 279/279, Rauchtest bestanden, Bildertour Hoch und Sehr niedrig geprüft, 237–506 FPS |
| 2026-12-21 | Grafik-Auftrag 6, zweiter Teil (Bauprojekte, E-048): Aussichtsturm (5 Etappen, Treppen) und Baumhaus (4 Etappen, Leiter) baubar mit Kosten aus dem Konzept, vier Baumhaus-Bäume mit festem Bauplatz (`BuildAnchor`), Klettern (`Ladder`, `climb_speed`), Waldhütte nach Bild, Nähtisch im Pfadiheim, Zelt im Biwak; Bildertour `--nur=bauen` erweitert; Truhendeckel-Test wartet auf den Zustand statt auf eine feste Zeit | GUT 285/285, Rauchtest bestanden, Bildertour Hoch und Sehr niedrig geprüft; Bildrate mit und ohne die neuen Bauten gleich (Messung bei belegter Grafikkarte) |
| 2026-12-21 | Bauen dokumentiert: heutiger Stand (6 Bauzonen, Lücken) und Zielbild Eigenheim und Vereinsheim in drei Stufen, automatisch entstehende Dörfer, Lagerbauten auf Zeit; Kosten aus dem Balancing, Platz für Dörfer gemessen (E-046) → [Bauen](documentation/gameplay/bauen.md) | Nur Dokumentation, kein Code geändert |
| 2026-12-21 | Ressourcen abbauen statt finden (E-047): alle Bäume und Feldsteine der Landschaft mit Schlägen abbaubar, Baum fällt um, Stamm zerlegen, Nachwachsen in 4 Grössen, Beil und Pickel; Werte in `data/harvest/`; Bretter und Zeltpflöcke nicht mehr verkäuflich; Netzwerktest repariert (Pfad mit Leerzeichen, frischer Spielstand pro Lauf, `--no-ecamp`) → [Ressourcen abbauen](documentation/gameplay/ressourcen-abbauen.md) | GUT 286/286, Rauchtest und Netzwerktest bestanden, Bildertour `--nur=abbauen` geprüft |
| 2026-12-24 | Grafik-Auftrag 7a (Dorf Lindwil, E-049): Häuser-Baukasten für Blender, 11 Häuser, Brunnen, Marktstand, Pflasterplatz, Texturen Putz/Ziegel/Schiefer/Pflaster; Generator `make_world.py` wieder auf dem Stand der Weltdaten; Test «Gebäude lassen Figuren und Objekte frei» | GUT 286/286, Rauchtest bestanden, Bildertour `--nur=dorf` geprüft |
| 2026-12-24 | `main` mit dem Grafik-Zweig zusammengeführt: Fällen und Nachwachsen arbeiten mit den neuen Bäumen (nah und Fernbild), Strunk als Modell `tree_stump_fresh`, Baumhöhe in `data/harvest/baum.tres` angepasst; Entscheidung «Grosse Bauten» heisst neu E-048 | GUT 299/299, Rauchtest bestanden, Bildertour `--nur=abbauen` geprüft |
| 2026-12-24 | Grafik-Auftrag 7b (Pfadiheim, E-050): begehbares Haus in fünf Modellen, Aussenseite wechselt nach der Quest «Dach flicken», verwildertes Heim der Geschichte mit demselben Raum; Nähtisch steht jetzt am Fenster neben der Tür | GUT 301/301, Rauchtest bestanden, Bildertour `--nur=heim` geprüft |
| 2026-12-24 | Grafik-Auftrag 7c (Wegmarken und Waldorte): zehn Modelle, Wegweiser rechnen Richtung und Entfernung selbst, neuer Weg vom Wanderweg über den Tannbach zur Hirschlichtung | GUT 305/305, Rauchtest bestanden, Bildertour `--nur=wegmarken` geprüft |
| 2026-12-24 | Grafik-Auftrag 7d (Alp, See, Schlucht, Bahn, Panorama, E-051): 18 Modelle, neue Geländeform «Schlucht», Bergpanorama mit Tageszeit; behoben: See lief im Süden über die Wiese, Treppenstreifen auf den Bächen | GUT 313/313, Rauchtest bestanden, Bildertour `--nur=orte` geprüft |
| 2026-12-24 | Grafik-Auftrag 8 (Requisiten): rund 45 Modelle, Bibliothek `prop_shapes.py`, letzte Klötzchen ersetzt, Requisiten in Dorf, Alp, See und Bahnhof verteilt, neue Plätze Sägerei und Spielwiese, Titel der Infotafeln passen sich der Breite an | GUT 316/316, Rauchtest bestanden, Bildertour `--nur=requisiten` geprüft |
| 2026-12-24 | Grafik-Auftrag 9 (Gegenstände): Icons freigestellt (`build_icons.py`), Modelle zu allen Gegenständen, `ItemData.model`, `ItemIcon` in allen Fenstern, Rucksack mit zehn Spalten; Modellbau: Rückseiten von Blättern und Riemen gehen nicht mehr verloren | GUT 319/319, Rauchtest bestanden, Bildertour `--nur=gegenstaende` geprüft |
| 2026-12-24 | Grafik-Auftrag 10 (Leute, E-052): Werkzeug `person.py` baut Figuren aus Konzeptblättern, `NpcData.model`, Gegenstände in der Hand (`HandItem`), wandernde Figuren mit Modell; behoben: Figuren versanken auf Wegen 10 cm, seltener Fehler beim Entfernen eines Objekts in Reichweite | GUT 324/324, Rauchtest bestanden, Bildertour `--nur=figuren` geprüft |
| 2026-12-24 | Grafik-Auftrag 11 (Bewegungen): `BodyPose` (Hände und Füsse an Orte setzen), 23 Bewegungen für alle 18 Figuren, `FigureAnimator.perform`, `FigureMoves`, Tätigkeiten im Koop über `PlayerSync`, Hinsetzen (`Player.sit_on`), Emotes mit Bewegung, zwei neue Emotes; Emotes stehen neu in der Übersetzungstabelle | GUT 332/332, Rauchtest bestanden, Netzwerktest mit zwei Programmen bestanden, Bildertour `--nur=bewegungen` geprüft |
| 2026-12-24 | Grafik-Auftrag 12 (Tiere, E-053): Werkzeug `animal.py` baut 13 Tierarten aus Konzeptblättern, `AnimalData`, `Animal`, `AnimalHerd`, 22 Orte in der Welt; Lichtungen im Wald (`TerrainMeadow`); behoben: Figuren steckten 10 cm im Pflaster des Dorfplatzes | GUT 343/343, Rauchtest bestanden, Bildertour `--nur=tiere` geprüft |
| 2026-12-24 | Grafik-Auftrag 13 (Effekte, E-054): `EffectLayer`, `GroundMarks`, `StepEffects`, `CloudLayer`, neun Effektszenen, `PathSurface`; behoben: Figuren standen zwischen zwei Wegpunkten bis 30 cm neben der gezeichneten Wegfläche, Regen fiel auch unter Dächern | GUT 352/352, Rauchtest bestanden, Bildertour `--nur=effekte` geprüft |
| 2026-12-24 | Grafik-Auftrag 14 (2D-Grafik): Bilder für Fähigkeiten, Abzeichen, Wetter, Tageszeit, Emotes und Karte (alle in `data/` eingetragen), `IconView`, 64 Abzeichen-Motive, gemalte Tagebuchseiten und Startmenü, 7 Muster und 3 Symbole für Abteilungslogos, Holzschilder an vier Häusern und am Bahnhof | GUT 358/358, Rauchtest bestanden, Bildertour `--nur=fenster` geprüft |
| 2026-12-24 | Grafik-Auftrag 10, zweiter Teil (Spielfigur, E-055): `player.glb` als Baukasten (11 Frisuren, 35 Kleidungsstücke, 6 Gesichter, 3 Staturen), `CharacterLook`, `GarmentData`, `PlayerVisual`, Fenster «Aussehen» (Startmenü und Pause), Aussehen im Profil und im Koop über `PlayerSync`, Fotostudio `tests/art/look_studio.tscn` | GUT 366/366, Rauchtest bestanden, Netzwerktest mit zwei Programmen bestanden (Aussehen geprüft), Fotostudio und Bildertour `--nur=fenster` geprüft |
| 2026-12-24 | Grafik-Auftrag 2 (Licht und Atmosphäre, E-056): `water.gdshader`, `TargetHighlight` mit `interaction_outline.gdshader`, globaler Shader-Wert `wetness`, Farbstimmung in `sky.tres`; behoben: Rasen glitzerte im Gegenlicht, gemalte Teile waren im Compatibility-Renderer fast schwarz (`model_import.gd`, alle Modelle werden einmal neu importiert) | GUT 371/371, Rauchtest bestanden, Bildertour `--nur=licht` in Forward+ und Compatibility geprüft |
| 2026-12-24 | Offenes Land mit 92 selbst entstehenden Dörfern (E-057): `WildPlanner`, `Settlement`, `wildland.tres`, Karte «Ganzes Land»; Gangarten neu (E-058): `figure_gaits.py`, alle 19 Figuren neu gebaut; Kleinkram am Boden (E-059): `GroundCover`, `data/world/cover/`; behoben: Absturzschutz setzte Figuren in tiefen Tälern zurück | GUT 393/393, Rauchtest und Netzwerktest bestanden, Bilder in beiden Renderern geprüft, Bildraten in vier Profilen gemessen |
| 2026-12-24 | Umbauten: Baumenü mit Bildern (E-060), Wasser mit Strömung und Tiefe (E-061), Tauchen mit Atem (E-062), Bauernhof mit drei neuen Tierarten, Produkten und Aufgaben (E-063), Minikarte und Wegweiser (E-064), Kapitel 3 bis zur alten Brücke und neuer Zieltyp «Dorf besuchen» (E-065); behoben: harte Rechtecke im Wasserfall | GUT 416/416, Rauchtest und Netzwerktest bestanden, Bilder in beiden Renderern geprüft; Bildrate am gewohnten Messpunkt wie zuvor (Hoch 157, Ultra 74) |
| 2026-12-24 | Pfadiheime und Eigenheime in jedem erzeugten Dorf (E-066): `TerrainLot`, `HomeService`, `HomeRules`, `HomePlacer`, Heim-Fenster, 558 Bauelemente, 16 Raumarten, 11 Bilderbücher, 3 Baupläne; Falkennest: Treppe und Nähtisch behoben → [Heime](documentation/gameplay/heime.md) | GUT 408/408 (nach dem Zusammenführen mit den Umbauten 432/432), Rauchtest und Netzwerktest bestanden (auch mit 572 Bauten beim Beitritt), Bildertour `--nur=bauheim` und `--nur=heim` geprüft |
| 2026-12-24 | Rezepte an Feuerstelle, Backofen und Nähtisch, Pilze und Kräuter (E-067); Marktstände, gesuchte Ware und acht Aufgaben in den Dörfern (E-068); Lagerfelder mit Pflicht zum Abbau (E-069); Ultra schneller (E-070) → [Bauen](documentation/gameplay/bauen.md), [Lager](documentation/gameplay/lager.md) | GUT 449/449, Smoke- und Netzwerktest bestanden; Alp Ultra 64 FPS (vorher 43) |
| 2026-12-25 | Geräusche und Schläge im Takt (E-071); Angeln, Bogenschiessen, Musik am Feuer; Kleider im Laden (E-073); Kapitel 4–7 mit Wolfsrudel, Hängebrücke des Tals (E-074), Nebeltal, Ruine Hohenfels und Sternenlager (E-072); behoben: «!» über ausgeblendeten Figuren, Begleiter und Geschichte blendeten dieselbe Figur gegeneinander ein | GUT 480/480, Rauchtest und Netzwerktest bestanden, Bilder in beiden Renderern geprüft; «Hoch» 107–150 FPS (1920 × 1080); Geräusche nur gemessen, nicht angehört |
| 2026-12-25 | Abzeichen der vier Stufen (E-075): 111 Abzeichen mit Aufgabenlisten, 112 Wissensfragen, neue Zähler (Strecke, Schwimmen, Sterne, Wetter, Tiere, Leute, Mahlzeiten …), Album nach Stufe und Pfad, 111 Bilder; behoben: Mithilfe bei Bauprojekten wurde nie gezählt, «Mit angepackt» war nicht verdienbar → [Abzeichen](documentation/gameplay/abzeichen.md) | GUT 496/496, Rauchtest und Netzwerktest bestanden, Album im Bild geprüft; Mengen noch nicht mit Personen gespielt |
| 2026-12-25 | Freischaltungen wirken (E-076): `required_skill`/`required_level` bei Rezepten, Abbauschritten und Quests, Prüfung auf dem Server, Hinweise in Kochfenster, Landschaft und Gespräch, Meldung beim Aufstieg aus den Daten → [Alltagssysteme](documentation/gameplay/alltagssysteme.md#freischaltungen-e-076) | GUT 499/499, Rauchtest und Netzwerktest bestanden |
| 2026-12-25 | Kapitel 1 ergänzt (E-077): Aufgabe «Der Weg zum Falkennest» mit Kartenklick (Zieltyp `map`), selbst gemachter Hebel für die Heimtür, Feuer-Minispiel (`data/minigames/feuer.tres`); alte Spielstände überspringen die neue Aufgabe; Abzeichen für Kapitel 1 und 2; Karte passt sich der Fensterhöhe an; Arbeitsliste berichtigt → [Minispiele](documentation/gameplay/minispiele.md) | GUT 504/504, Rauchtest und Netzwerktest bestanden, Karte und Feuerfenster im Bild geprüft |
| 2026-12-25 | Erster Eindruck (E-078): Ladebild bis die Landschaft steht, Start am Bahnhof mit Einleitung, Tastenhinweise statt Tastenzeile (F1 zeigt alle), Bildrate nur auf Wunsch, Startmenü mit drei Seiten → [Einstieg](documentation/gameplay/einstieg.md) | GUT 515/515, Rauchtest und Netzwerktest bestanden, ganzer Ablauf im Bild geprüft |
| 2026-12-25 | Grafik für 2K und 4K (E-079): Karten- und Logozeichen als SVG, Icons 512 px, Haus- und Rindentexturen doppelt so fein, Feinstruktur auf Boden, Holz, Stein und Laub, vier neue Sorten Kleinkram, Titelbild in 4K, FSR 2 → [Grafikprofile](documentation/architecture/grafikprofile.md) | GUT 518/518, Rauchtest und Netzwerktest bestanden, Bilder in 4K stehend und laufend geprüft; Bildrate gemessen (RTX 3060) |
| 2026-12-25 | Spielstände auf dem Server sicher (E-080): zweite Kopie jeder Datei, Rettung aus Kopie und Journal-Archiv, Mitspieler verlieren beim Absturz nichts mehr, vollständige Sicherung, `--list-backups` und `--restore=…`; keine Altersgruppen, Moderation zurückgestellt (E-081) → [Persistenz](documentation/architecture/persistenz.md) | GUT 535/535, Rauchtest, Netzwerk-Test und neuer Absturz-Test (`tests/network/server_crash.ps1`) bestanden |
| 2026-12-25 | Konto bleibt bei neuer Server-Adresse (E-082): Ausweis des Servers in `server.json`, geprüft bei jedem Beitreten → [Netzwerk](documentation/multiplayer/netzwerk.md) | GUT 543/543, Rauchtest, Netzwerk-Test, Absturz- und Umzugs-Test bestanden |
| 2026-12-25 | Persönliche Truhe, nichts geht bei vollem Rucksack verloren (E-083); Steuerung einstellbar, Tastennamen in Texten stimmen immer (E-084); Meldung bei falscher Spielversion (E-085); `tests/run_all.ps1` prüft alles parallel mit eigenem Benutzerordner | GUT 562/562, Rauchtest, Netzwerk-Test (auch mit alter Version) und Absturz-Test bestanden, Truhen und Fenster im Bild geprüft |
| 2026-12-25 | «Gestalte deine Figur» beim ersten Start in fünf Schritten; Uniformfarben pro Stufe mit Besatz, Zeichen und rotem Pio-Design (E-086); Augenfarbe wählbar; Kleider schärfer und mit Relief, Knöpfe und Taschen als Form → [Aussehen](documentation/gameplay/aussehen.md) | GUT 567/567, Rauchtest und Netzwerk-Test bestanden, Uniformen in beiden Renderern und alle fünf Schritte im Bild geprüft; Bildrate nicht gemessen |
| 2026-12-25 | Spielfigur viel feiner (E-087): Gesicht, Ohren, Hände und Füsse modelliert, Haare aus Strähnen, Poren und Stofffäden im Shader, neuer Kragen und Halstuch; Budget 90'000 Dreiecke → [Aussehen](documentation/gameplay/aussehen.md) | GUT 567/567, Rauchtest und Netzwerk-Test bestanden, im Fotostudio geprüft; 12 Figuren rund 0,65 ms pro Bild auf dem Entwicklungs-PC, schwacher PC und Absturz-Test nicht geprüft. Offen: helle Punkte am Ohr aus mittlerer Distanz |
| 2026-12-25 | Leute im Dorf: modellierte Hände mit Nägeln und Ohrmuscheln, Hautfarbe aus dem Konzeptblatt (E-088); Budget NPC 16'000 Dreiecke → [Entscheid](documentation/architecture/entscheidungen.md) | GUT 567/567, Rauchtest und Netzwerk-Test bestanden, alle 20 Figuren im Bild geprüft; Bildrate im Dorf nicht gemessen |
| 2026-12-25 | Wölfli Jonas und Noa: Umfärben trifft nur noch Haare und Brauen, nicht mehr Gesicht, Hals und Augen; fleckige Hosen behoben, beide neu gebaut → [Modelle erstellen](documentation/grafik/modelle-erstellen.md) | GUT 567/567 und Rauchtest bestanden, beide im Bild geprüft. Offen: Hautstreifen an den Schläfen (Kopfform) |
| 2026-12-25 | Mia, Eule, Imhof, Wanderin und Rover mit derselben Trennung von Haar und Haut neu gebaut; Mias fleckige Hosen behoben, Eule und Imhof haben wieder braune Augen wie im Blatt | GUT 567/567 und Rauchtest bestanden, alle fünf vorher/nachher im Bild verglichen. Offen: Hautstreifen und Haarspitzen an den Schläfen; Reste des orangen Halstuchs am Kragen von Imhof und Wanderin |
| 2026-12-25 | Knoten richtig geknüpft (E-089): Das Brett zeichnet echte Seilwege mit drüber, drunter und hinter der Stange, alle 8 Knoten mit neuen Schritten und Texten, «Tipp» zeigt das nächste Stück Seil → [Minispiele](documentation/gameplay/minispiele.md) | GUT 567/567 und Rauchtest bestanden (neu `test_knot_shapes.gd`: jede Kreuzung geprüft), alle Schritte im Bild geprüft (`tests/art/knot_sheet.gd`) |
| 2026-12-25 | Freundschaftsknoten (E-090): am Halstuch der Spielfigur und der sechs Leute mit Halstuch modelliert, Lederring entfernt; neunter Knoten an der Knotentafel mit sieben Schritten → [Minispiele](documentation/gameplay/minispiele.md). Test `test_first_impression` liess das Speichern ausgeschaltet zurück, behoben | GUT 573/573, Rauchtest und Netzwerk-Test bestanden, alle sieben Figuren und alle Schritte im Bild geprüft |
| 2026-12-25 | Prüfplan für die Prüfung von Hand: alle Aufgaben, Rezepte, Bauten, Minispiele und Interaktionen als Tabellen mit Link zur Doku → [Prüfplan](documentation/spieltests/pruefplan.md) | Aus den Spieldaten zusammengestellt, Links geprüft; noch nicht durchgespielt |
| 2026-12-25 | Doku an die Spieldaten angepasst: Summe der Hauptgeschichte (32 Aufgaben, 3630 XP), 10 gute Taten im Pool, alle Bauten in [Bauen 1.2](documentation/gameplay/bauen.md) | Mit `data/` verglichen; nur Doku, keine Tests nötig |
| 2026-12-25 | Spieltest 1 umgesetzt ([ToDo](documentation/spieltests/01_ToDo_Test.md)): Ausbildung in Lindwil mit Grenze und Anleitung (E-092), Vereinsleben in jedem Dorf (E-093), 19 Kurse Erste Hilfe, Übermitteln, Draussen sein (E-094), 15 Knoten und 5 Bünde (E-095), echte Abzeichen (E-091), dazu Umsehen-Modus, Minikarte ausblendbar, Rohstoffherkunft, Wege, Glocke und Wegpflege → [Ausbildung und Kurse](documentation/gameplay/ausbildung-und-kurse.md) | GUT 589/589 und Rauchtest bestanden, Fenster, Dörfer und Absperrung im Bild geprüft. Offen: Durchspielen von Hand (Prüfplan Teil U) |
| 2026-12-25 | Freies Bauen und Lagern (E-096): Bauzonen und Lagerfelder entfernt, Lagerplatz irgendwo im Land, Bauen für die Abteilung per Haken, Vorschau nennt den Grund → [Bauen](documentation/gameplay/bauen.md) | GUT 599/599, Rauchtest und Netzwerk-Test bestanden, Bilder geprüft; noch nicht von Hand gespielt |
| 2026-12-25 | Eigenheim und Pfadiheim überall im Land, auch im Tannental, ohne Dorf- und Strassenpflicht (E-097); Lagerplatz mit 5 m statt 3 m Höhenunterschied → [Heime](documentation/gameplay/heime.md) | GUT 605/605 (neu `test_free_homes.gd`), Rauchtest und Netzwerk-Test bestanden, Bilder geprüft; noch nicht von Hand gespielt |
| 2026-12-25 | Objekte nur auf öffentlichem Land, beim eigenen Eigenheim und bei der eigenen Abteilung (E-098); Sitzbank, Feuerstelle und andere Bauten gehen neu auch auf dem eigenen Grundstück («Andere Bauten» im Heim-Fenster) → [Bauen](documentation/gameplay/bauen.md) | GUT 607/607, Rauchtest und Netzwerk-Test bestanden; noch nicht von Hand gespielt |
| 2026-12-26 | Reitmodus (E-099): Stall in jedem Dorf, 8 Rassen kaufen oder mieten, Pflege, Reitbeteiligung für beide Seiten, 64 Stücke Zubehör, vier Gangarten und Sprung mit Figur im Sattel; Pferd neu und viel feiner modelliert → [Reiten](documentation/gameplay/reiten.md) | GUT 622/622, Rauchtest und Netzwerk-Test bestanden, Bilder geprüft. Renderer-Test liest eine fehlende Zeile `rendering_method` neu als Standardwert; altes Pferde-Material und -Bild entfernt. Noch nicht von Hand und nicht zu zweit geritten |
| 2026-12-26 | Nebel-Shader `fog_sheet.gdshader`: globales Uniform `daylight` als `vec4` wie in den anderen Shadern (Godot meldete im Editor einen Typfehler) | Alle 23 Shader im Editor-Modus (Forward+) ohne Fehler übersetzt; GUT nicht ausgeführt |
| 2026-12-26 | Profil Ultra von Grund auf neu (E-100): gescannte Bäume, Farn, Gras und Steine, dichtes Unterholz, räumliche Wolken, Spiegelungen, Pfützen, Bodenrelief, neues Licht; ab RTX 3060, nicht auf Android → [Umgebung im Profil Ultra](documentation/grafik/ultra-umgebung.md) | GUT 629/629, Rauchtest und Netzwerk-Test bestanden, Profilwechsel im laufenden Spiel und Bilder in Ultra, Hoch und Niedrig geprüft; noch nicht von Hand gespielt, auf Android nicht getestet |
| 2026-12-26 | Ultra und Hoch ruhig bei 60 Bildern pro Sekunde (E-101): Bildratengrenze passend zum Bildschirm, 49 Einstellungen einzeln, Shader hinter dem Ladebild vorbereitet, neue Zonen über viele Bilder verteilt; alte Buche, Baumhaus-Bäume, Moos und Fallholz neu; Warnzeichen für einen Engine-Wechsel → [Grafikprofile](documentation/architecture/grafikprofile.md) | GUT 637/637, Rauchtest und Netzwerk-Test bestanden; Ultra 70–99, Hoch 76–137 Bilder pro Sekunde (RTX 3060, Full HD); nach dem Laden keine Shader mehr übersetzt. Nicht auf GTX 1070/1080 und Android getestet, noch nicht von Hand gespielt |
| 2026-12-26 | Brezel / Schiffer: zweiter halber Schlag gegengleich zum ersten, auch am Schluss der Bünde und beim Spanner; Anleitung angepasst (Nachtrag E-095) → [Minispiele](documentation/gameplay/minispiele.md) | GUT 622/622, Rauchtest bestanden, Bilder geprüft |
| 2026-12-26 | Server-Betrieb fertig: Einladungscode und verschlüsselte Verbindung (E-102), Dauerbetrieb mit Neustart, zweiter Kopie und eCamp-Sicherung (E-103) → [Dauerbetrieb](documentation/multiplayer/dauerbetrieb.md) | Netzwerk-, Absturz- und neuer Dauerbetrieb-Test mit echten Programmen bestanden. Sicherung der eCamp-Datenbank und Netzlaufwerk nicht ausprobiert |
| 2026-12-26 | Abteilungen komplett (E-104): Kleingruppen mit Ziel, Kiste, Gruppenbuch und Chat; Kalender mit Erinnerung; Abstimmungen über Fragen, Bauten und Auflösung; Einkauf aus der Kasse; zweite Zustimmung | `test_department_life.gd`, `test_guilds.gd` |
| 2026-12-26 | Spiegelsee mit Steg, Verleih und Badeplatz; Kanu allein und zu zweit auf beiden Seen, Rundkurs mit Bojen, Aufgabe «Rund um die Bojen» (E-105) | `test_boats.gd`, Bildertour `--nur=see` |
| 2026-12-26 | Fünf Sammelgüter, die es nur in ihrem Gebiet gibt, mit fünf Rezepten; «neue Dörfer, wenn alle voll sind» abgeschlossen (E-106) | Tests zu Ernte, Modellen und Daten, Bildertour `--nur=sammeln` |
| 2026-12-26 | Fotomodus (Taste O) mit freier Kamera, Album auf dem eigenen Computer, Naturkunde-Album mit 16 Tierarten, zwei Aufgaben bei Förster Rüegg (E-107) | `test_photo.gd`, Bildertour `--nur=foto` |
| 2026-12-26 | Bedienungshilfen (Schriftgrösse, entspannte Minispiele, Haltetasten umschalten, Formen statt nur Farben) und Rückmeldung an den Server (E-108) | `test_accessibility.gd`, Bildertour `--nur=hilfen` |
| 2026-12-26 | Gras und Baumschatten sparsamer gezeichnet, Messung `--nur=leistung` (E-109) | `test_ground_cover.gd`, Bildvergleich vorher/nachher, Profile Hoch und Niedrig |
| 2026-12-26 | Figuren: Hautstreifen an den Schläfen, braune Reste am Scheitel und das orange Halstuch am Kragen von Imhof und Wanderin sind weg (7 Figuren neu gebaut); helle Punkte am Ohr der Spielfigur durch kleineren Schattenabstand der Sonne behoben | 55 Tests zu Modellen und Figuren, Köpfe von sechs Seiten vorher/nachher im Bild. Offen: Eule hat eine einzelne braune Strähne an der Wange |
| 2026-12-26 | Gesamtprüfung: Dauerbetrieb robuster (Beenden wirkt auch während des Starts, ein geöffnetes Tagebuch verhindert keinen Neustart mehr), Lasttest-Skript läuft in Ordnern mit Leerzeichen und hängt nicht mehr, Prüfplan Teil X (20 Punkte) | GUT 665/665 (663 im Gesamtlauf, 2 nach angepasster Erwartung einzeln), Rauchtest, Zwei-Fenster-, Absturz- und Dauerbetrieb-Test (3-mal) bestanden. Lasttest: 12/12 Bots, aber Server zu langsam, `main` ebenso → [Lasttest](documentation/spieltests/lasttest.md) |
| 2026-12-26 | Lasttest und Bildrate ohne andere Spiele neu gemessen | Lasttest: 12/12 Bots, Server beim Beitreten bis 134 ms, danach 9 bis 13 ms, «Server flüssig» nicht bestanden → [Lasttest](documentation/spieltests/lasttest.md). Bildrate Full HD: → [Grafikprofile](documentation/architecture/grafikprofile.md) |
| 2026-12-27 | Neue Grafik (E-100, E-101) mit den Spielfunktionen E-102 bis E-109 zusammengeführt. Bodenbewuchs, Weltlader und Baumschatten gelten in der Fassung von E-100/E-101; Tannzapfen neu (grösser, heller, freie Stelle im Unterholz) | GUT 679/680 im Gesamtlauf, der letzte (Kanu-Meter, Fehler im Test) korrigiert und 3-mal bestanden; Rauchtest und Netzwerk-Test bestanden; Lasttest weiterhin zu langsam beim Beitreten; Bilder in Ultra und Hoch |
| 2026-12-27 | Ruckeln beim Rennen behoben und Bild in Ultra nachgebessert (E-110): Landschaft ohne Physik-Interpolation und im Hintergrund gebaut, Kollision und nahe Bäume nur in der Nähe, runde Stämme, dunklere Nadeln, mehr Kontrast | Rennen mit 12 m/s: Bilder über 25 ms von 153 auf 2, längstes Bild von 67 auf 30 ms ([Messung](documentation/grafik/ultra-umgebung.md)); engste Waldstelle in Ultra 63 FPS. GUT 686/686, Rauchtest, Netzwerk- und Absturztest bestanden; Bilder in Ultra und Hoch |
| 2026-12-27 | Lager: [E] beim Abfall und an den anderen Arbeitsstellen gibt es nur noch, wenn gerade etwas zu tun ist (vorher im eigenen Lager immer). `clears_away` beschrieben → [Quests](documentation/gameplay/sammeln-quests-crafting-bauen.md) | GUT 685/685 (neu `test_quest_items.gd` mit zwei Personen, Lager-Test in `test_camp_building.gd`), Rauchtest bestanden |
| 2026-12-27 | Server starten nur noch über die Kommandozeile; «Spiel verlassen» im Pausenmenü führt gespeichert zurück ins Startmenü, dort Figur ändern oder anderswo beitreten (E-111) → [Netzwerk](documentation/multiplayer/netzwerk.md) | Neu `tests/leave_probe.tscn` (10 Prüfungen, mit und ohne Fenster bestanden); GUT 690/691, Rauchtest und Netzwerk-Test bestanden. `test_villages.gd` zählte manchmal zu wenige Häuser, auch ohne diese Änderung (mit E-113 behoben: Der Test wartet, bis die Häuser stehen) |
| 2026-12-27 | Schöne Grafik in Hoch, Ultra und neu Max, vereinfacht nur noch Mittel und tiefer (E-113): natürliche Farben, ferne Bäume rund statt gekreuzter Platten, fliessendes Wasser mit Ton in allen Brunnen, Spielfigur mit natürlicheren Massen und feinen Haarspitzen, echte Hauttöne im Dorf | GUT 692/692, Rauchtest bestanden (danach Zöpfe nachgebessert, Figuren-Tests nochmals); RTX 3060, Full HD: Hoch mindestens 88, Ultra mindestens 67 Bilder pro Sekunde, Rennen in Hoch 2 von 1201 Bildern über 25 ms, keine Shader im Spiel übersetzt; [Bilder](documentation/grafik/ultra-umgebung.md) |
| 2026-12-27 | Morsen: Merkhilfe erklärt (Silbe mit O = lang) und jedes O fett, Morsebaum als eigene SVG im Kurs und zum Drucken in A6 (E-114), neue Kurse «Morsen mit Flaggen» und «ICAO-Alphabet» (jetzt 21 Kurse, Abzeichen «Kurz und lang» braucht 8) → [Kurse](documentation/gameplay/ausbildung-und-kurse.md) | GUT 693/693, Rauchtest bestanden; Bilder `--nur=ausbildung`; Druck als PDF gemessen: 148 × 105 mm. Von Hand: Prüfplan U8b, U8c |
| 2026-12-27 | Morsekurse mit zwei Modi: Üben (Morsekarte bei jeder Aufgabe daneben einblendbar) und Prüfung (keine Karte, keine Hinweise, ★ in der Kursliste, Zähler `exam:<id>`) → [Kurse](documentation/gameplay/ausbildung-und-kurse.md) | GUT 693/694 im Gesamtlauf; der letzte (`test_villages.gd`) wartete zu kurz auf den Aufbau des Dorfs, siehe nächste Zeile; Rauchtest bestanden; Bilder `--nur=ausbildung`. Von Hand: Prüfplan U8d |
| 2026-12-27 | Morsekarte leuchtet mit: live beim Selbermorsen, beim Anklicken der Zeichen oder Flaggen-Figuren (Übersetzen) und beim Abspielen mit Lampe und Ton (Empfangen). Neue Kurse «Morsen: empfangen» und «Morsen: Zahlen» (jetzt 23 Kurse, Abzeichen «Kurz und lang» braucht 10). Werte in `data/balancing/morse.tres` → [Kurse](documentation/gameplay/ausbildung-und-kurse.md). Dorf-Test wartet, bis alle Häuser stehen (scheiterte bei ausgelastetem Computer) | GUT 697/697, Rauchtest bestanden; Bilder `--nur=ausbildung`. Von Hand: Prüfplan U8e, U8f (Ton anhören) |
| 2026-12-27 | Häuser und Menschen näher an ARK (E-115): Foto-Oberflächen mit Verwitterung, Spielfigur und 20 Dorfleute realistisch, 10 Gesichter und neue Knopfbilder in «Gestalte deine Figur», `figure_detail` für schwächere Profile, Umriss bei Menschen nur aussen herum | Nach dem Zusammenführen mit E-111, E-113 und E-114: GUT 698/698, Rauchtest, «Spiel verlassen», Netzwerk- und Absturz-Test bestanden. Offen: Der Absturz-Test scheiterte vorher in 2 von 10 Läufen, weil der Server das erste Sammeln ablehnte. Ultra 68 bis 100 FPS, Hoch 90 bis 143; vor dem Zusammenführen beim Rennen in Ultra 2 von 1441 Bildern über 25 ms → [Messung](documentation/grafik/ultra-umgebung.md) |
| 2026-12-27 | Menschen nochmals echter (E-116): 20 Dorfleute mit Haaren, Kleidern und Schuhen aus freien Fotovorlagen, Bärte aus Schichten, Schürzen, die über die Kleider fallen; 7 Frisuren der Spielfigur aus Fotovorlagen («Wellen» heisst neu «Lange Haare»); kein roter Fleck mehr auf der Wange → [Leute im Dorf](documentation/grafik/modelle-erstellen.md) | GUT 698/698, Rauchtest und «Spiel verlassen» bestanden; RTX 3060, Full HD vor 12 Personen: Mittel ab 138, Hoch ab 100, Ultra ab 73, Max ab 39 FPS; keine Shader im Spiel übersetzt. Von Hand: Prüfplan X23, X24 |
| 2026-12-27 | Alle Comic-Vorgaben gestrichen, Ziel ist überall realistisch (E-117): Konzept, Produktionsstandards, README und Bildvorgaben angepasst. MetaHuman geprüft: in Godot erlaubt und möglich, offen sind Kinder und Bildrate → [Prüfung](documentation/grafik/metahuman-pruefung.md) | Nur Dokumentation; Links geprüft |
| 2026-12-27 | Alle Menschen aus demselben Generator, MakeHuman (E-118): Haare und Bärte aus einzelnen Strähnen, Gesichtshaut mit Poren und Falten, Augen mit Tiefe und eigener Farbe. Tiere mit gerechnetem Fell und Gefieder, natürliche Oberflächen für Gegenstände, Requisiten, Bausätze und Bauten, Enten schwimmen tiefer. Spielfigur: Schläfen ohne Haarlücken, Ärmel mit sauberer Naht, Kragen aus dem echten Halsbund, Knopfbilder neu → [Entscheid](documentation/architecture/entscheidungen.md) | GUT 698/698, Rauchtest und «Spiel verlassen» bestanden; keine Shader im Spiel übersetzt; RTX 3060, Full HD: Hoch ab 86, Ultra ab 66 FPS, Max vor Personen ab 38. Von Hand: Prüfplan X21 bis X24 nochmals ansehen |
| 2026-12-27 | Pflanzen aus einzelnen Blättern und weiche Möbel (E-119): Brombeeren, Blumen, Schilf, Springkraut, Seerosen, Sammelstellen und Geranien wachsen aus Stängeln, Blättern und Blüten. Sofas, Betten, Sitzsäcke, Vorhänge und Kleider im Heim sind rund und haben Falten, Badewanne und WC neu, Zug mit runder Front und Drehgestellen, Eierschwämme neu, Kragen am Pfadihemd ohne Zacken → [Entscheid](documentation/architecture/entscheidungen.md) | GUT 698/698, Rauchtest und «Spiel verlassen» bestanden; Shader-Prüfung in Hoch 0; RTX 3060, Full HD: Hoch ab 80, Ultra ab 64 FPS |
| 2026-12-27 | Letzte gemalte Vorlagen ersetzt (E-120): Fische, Gitarre, Kompass und Kamera als echte Formen, Wanderkarte aus dem Gelände, geformte Masken, Fotos aus dem Spiel in den Bilderrahmen, Farn mit Wedeln an Bauten. Apfel, Brot, Zopf, Guetzli, Stoff und Halstücher neu, 25 Icons neu aufgenommen. Datengenerator der Heime stimmt wieder mit den Daten überein → [Entscheid](documentation/architecture/entscheidungen.md) | GUT 698/698, Rauchtest und «Spiel verlassen» bestanden; Shader-Prüfung in Hoch 0; RTX 3060, Full HD: Hoch ab 85, Max ab 31 FPS |
| 2026-12-27 | Kleine Gegenstände neu geformt (E-121): Gemüsekorb, Taschenlampe, Taschenmesser, Gartenschere, Schlafsack, Farbkübel mit Pinsel, Beeren, Heublumen und Harz. Weiche Schattierung für Töpfe, Steine und Holz in Modellen mit Pflanzen → [Entscheid](documentation/architecture/entscheidungen.md) | GUT 698/698, Rauchtest und «Spiel verlassen» bestanden (Heublumen danach nochmals gebaut, Modell-Tests 11/11); Shader-Prüfung in Hoch 0 |
| 2026-12-27 | Direct3D 12 als wählbarer Grafiktreiber im Fenster «Grafik», Vulkan bleibt voreingestellt; Shader werden beim ersten Start bis zu 60 Sekunden vorbereitet. Kein Ruckler mehr bei Entdeckungen: Geschlossene Fenster bauen ihre Listen nicht mehr neu auf (E-122) → [Entscheid](documentation/architecture/entscheidungen.md) | GUT 702/702, Rauchtest und «Spiel verlassen» bestanden; Shader-Prüfung in Hoch mit Direct3D 12: 0; RTX 3060, Full HD, Hoch: Wald 12,2 → 11,2 ms, Dorf 9,5 → 8,4 ms, längstes Bild beim Entdecken 45 → 19 ms. Von Hand: Prüfplan X25 |
| 2026-12-27 | Vollbild mit F11, Alt+Enter oder im Fenster «Grafik». Gespeichert wird im Hintergrund, ohne dass das Bild stockt. Weniger Rechenarbeit für Leute, Tiere, Bodenhöhen, Minikarte und Laub (E-123) → [Entscheid](documentation/architecture/entscheidungen.md) | GUT 708/708, Rauchtest und «Spiel verlassen» bestanden; Shader-Prüfung in Hoch 0; RTX 3060, Full HD, Hoch, Vulkan: Wald 12,3 → 11,2 ms, Dorf 9,7 → 9,3 ms, Skripte pro Physikschritt 0,8 → 0,3 ms, Pause beim automatischen Speichern 10–26 → 0,3 ms. Von Hand: Prüfplan X26 und X27 |
| 2026-12-28 | Landschaft rechnet ein Kern in C++ (`native/`, nur Windows, sonst GDScript mit gleichem Ergebnis). Bodenbewuchs mit fertigen Listen pro Fleck, GDScript der Landschaft sparsamer, Ladebild wartet nicht mehr auf einzelne Flecken (E-124) → [Entscheid](documentation/architecture/entscheidungen.md) | GUT 715/715, Rauchtest und «Spiel verlassen» bestanden; 22 Zonen bitgleich mit vorher; RTX 3060, Full HD, Hoch: Laden 8,4–8,9 → 4,3–4,5 s, Dorf 9,2 → 7,6 ms und Wald 11,0 → 9,8 ms Grafikkarte pro Bild. Von Hand: Prüfplan X28 |
| 2026-12-28 | Knoten nach Spieltest überarbeitet: Festziehen in Stufen, Karabiner und Stamm, Bünde richtig zusammengezogen. Anleitungen zum Drucken, Drucken der Morse-Karte behoben. Eule prüft einen Knoten. Figuren verweisen auf die laufende Aufgabe (`QuestObjective.reminder`, sonst aus der Beschreibung des Ziels) | Betroffene Tests bestanden (72), ganze Suite folgt am Schluss der Liste |
| 2026-12-28 | Feuerschale verwittert bis Kapitel 1.5, danach mit Wassereimer; Eule sitzt am Feuer, man setzt sich dazu. Der Umriss liegt nicht mehr auf den Flammen (gelbe Rechtecke). Waldweg führt südlich am Feuer vorbei. Falkenhügel flacher. Figuren bleiben beim Sprechen stehen (`TalkService`). Laub schwimmt im Brunnen | Betroffene Tests bestanden; Steigung im Spiel gemessen: 33 Grad |
| 2026-12-28 | Pfadibüchlein: Theorie zu allen 23 Kursen und 112 Wissensfragen, erreichbar im Pausenmenü, am Übungsposten und im Pfadipass. Erste Hilfe: Texte auf die Ampel ziehen, Notruf als Ablauf in fünf Schritten | Betroffene Tests bestanden, Fenster im Bild geprüft |
| 2026-12-28 | Bauen: Grundstücke je 8 m breiter (Pfadiheim 36 m, Eigenheim 24 m), Vereinsräume nur im Pfadiheim, Häkchen erst beim gebauten Geschoss. Pfadiheim kostet mehr und braucht die Vereinskasse, in die alle einzahlen; Vereinskiste auf dem Lagerplatz und am Gartentor. Baumenü nach Ort (E-125) | Betroffene Tests bestanden (`test_homes`, `test_free_homes`, `test_home_data`, `test_guilds`) |
| 2026-12-28 | Endloses Land: Jedes Abenteuer würfelt seine eigene Zahl, 62 km in jede Richtung, Dörfer unregelmässig, alle über Strassen verbunden, Werkbank in jedem Dorf (E-126). Strassenbelag ohne Lücken, auch in der Ferne. Wegzeiger: höchstens drei, ruhige Zahl, «!» nur in der Nähe | Betroffene Tests bestanden, Strassen im Bild geprüft; Verbindung in 9 Ländern nachgerechnet |
| 2026-12-28 | Karte mit Nebel über allem Unentdeckten (eigene Entdeckungen und die des Vereins), verschieben und zoomen, weitergehen mit offener Karte (E-127) | Betroffene Tests bestanden (neu `test_explored_map`, `test_map_fog`), Karte im Bild geprüft |
| 2026-12-28 | Bäume fällen nur mit Beil oder Säge, als Geschicklichkeitsspiel (Balken treffen, im Takt ziehen); Bäumchen von Hand; Holz und Dauer nach Grösse; Werkzeuge in drei Stufen (E-128). Laufen, Springen und Landen neu animiert, alle Figuren neu gebaut (E-129). Taschenlampe mit Taste L, auch für Mitspieler sichtbar | Betroffene Tests bestanden (`test_harvest`, neu `test_hand_lamp`), Bewegungen und Licht im Bild geprüft |
| 2026-12-28 | Feuerwache mit Warnung, Löschen und Übergeben (E-130). Fragen von Person zu Person mit T und U. Reisebefehle `/haus`, `/lindwil`, `/besuch` (E-131). Fremde Pferde nur mit Erlaubnis streicheln. Estrich von Tante Vreni zum Hineingehen, das Lagerbuch liegt dort offen | Neue Tests `test_fire_watch`, `test_travel`; betroffene Tests bestanden, Fenster und Estrich im Bild geprüft |
| 2026-12-28 | Die Taufe als Nachtszene: Lager im Fuchsenwald, drei Fackeln, Taufbecher, Name am Feuer, zwei Filmszenen, Nacht im Zeitraffer nur im eigenen Bild (E-132) | `test_story` spielt die Szene ganz durch, jeder Schritt im Bild geprüft |
| 2026-12-28 | Abschluss der Liste: Unterstand auf dem Falkenhügel steht eben (hing vorher bis 73 cm in der Luft). Die Erlaubnis zum Streicheln gilt im Umkreis von 600 m, also bis zur Alp (`petting_reach`). Tests und Netzwerkproben an die neuen Regeln angepasst; die Shaderprobe prüft neu auch Taschenlampe und Taufkreis | GUT 773/773, Rauchtest, Spiel verlassen, Netzwerktest mit zwei Programmen und Absturztest bestanden. Shaderprobe «Hoch»: bei Lampe und Taufkreis wird nichts nachgeladen, an einem der vier Orte 2 Varianten im Hintergrund |
| 2026-12-28 | Wirklich unendliche Welt, Schritt 1 (E-133): `WorldPosition` rechnet Weltorte mit 64 Bit, jedes Landstück, Dorf und jeder See rechnet von seiner eigenen Ecke aus, eigenes Rauschen (`LandNoise`) statt des 32-Bit-Rauschens von Godot. Der Rand bei 62 km ist weg | Alle Testdateien bestanden (neu `test_world_position`, `test_land_noise`); Landstücke passen auch eine Million Kilometer vom Tannental lückenlos zusammen; Land rund ums Tannental gleich wie vorher (höchstens 0.5 mm) |
| 2026-12-28 | Wirklich unendliche Welt, Schritte 2 bis 4 (E-133): Entfernt sich die Figur mehr als 4 km vom Nullpunkt, rückt die ganze Szene unsichtbar nach (`WorldShift`), jeder Rechner für sich. Spielstand und Netzwerk kennen nur noch genaue Stellen der Welt. Muster in den Shadern springen dabei nicht (`world_pattern.gdshaderinc`). Fernes Land und alte Kartenbilder werden vergessen | GUT 795/795 (neu `test_world_shift`: kein Ding und kein Skript behält eine alte Stelle), Rauchtest, Spiel verlassen, Netzwerktest mit zwei Programmen und Absturztest bestanden. Host 1600 km weit weg, Gast im Tannental: beide spielen normal. Reise über 330 km: Speicher wächst nicht |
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
| 2026-12-29 | Plan für die Touch-Steuerung (nur Dokument, kein Code, kein Export): Aufteilung, Knöpfe je Situation, Anpassungen der Fenster, sieben Schritte, offene Entscheide → [Plan](documentation/gameplay/touch-steuerung-plan.md) | Stick, Wischfläche und Knöpfe mit drei künstlichen Fingern in Godot 4.8 in einem Wegwerf-Projekt gemessen; auf keinem echten Gerät geprüft |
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
