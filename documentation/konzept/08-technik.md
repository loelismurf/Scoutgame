# Kapitel 9: Technische Empfehlung und Engine

## 9.1 Engine-Vergleich

Stand der Lizenzinformationen: Dezember 2026 (vor einer Veröffentlichung erneut prüfen).

| Kriterium | **Godot 4.x** | **Unity 6** | **Unreal Engine 5** |
|---|---|---|---|
| **Lizenz & Kosten** | MIT, vollständig kostenlos, keine Umsatzbeteiligung, Quellcode offen | Personal kostenlos bis USD 200'000 Umsatz/Finanzierung pro Jahr, danach Pro (ca. USD 2'310/Jahr pro Platz) | Kostenlos bis USD 1 Mio. Umsatz pro Produkt, danach 5 % Lizenzgebühr |
| **Abhängigkeit vom Hersteller** | Keine – Engine kann notfalls selbst gepflegt werden | Hoch – Lizenzänderungen in der Vergangenheit (2023) haben Vertrauen gekostet | Mittel – stabile Bedingungen, aber proprietär |
| **Open World** | Kein fertiges World-Streaming; muss mit Zonen/Chunks und Hintergrundladen selbst gebaut werden (machbar für mittlere Weltgrösse) | Gute Werkzeuge (Terrain, Addressables, Streaming) | Sehr stark (World Partition, Landscape, Nanite) |
| **Multiplayer** | Eingebaute High-Level-API (ENet, Synchronizer, Spawner), Headless-Server aus demselben Projekt | Netcode for GameObjects, viele Lösungen, teils kostenpflichtige Dienste | Sehr ausgereift (Replication), aber komplex |
| **Schwache PCs** | Sehr gut – Compatibility-Renderer (OpenGL 3.3) läuft auch auf alter Hardware, kleine Exporte | Gut, mit Aufwand | Schwach – hohe Mindestanforderungen, grosse Builds |
| **Android später** | Ja, aus demselben Projekt | Ja, sehr ausgereift | Möglich, aber schwer und hardwarehungrig |
| **Entwicklungsaufwand** | Niedrig bis mittel; GDScript leicht lernbar; Editor schnell und klein (< 200 MB) | Mittel (C#) | Hoch (C++ / Blueprints), riesige Projektgrössen |
| **Manuell bearbeitbar / offen** | Szenen und Ressourcen sind **Textdateien** (`.tscn`, `.tres`) – lesbar, gut mit Git vergleichbar | Viele Binär-/YAML-Formate, Asset-Store-Abhängigkeiten | Viele Binärformate (`.uasset`) – schlecht mit Git vergleichbar |
| **Kostenlose Werkzeuge** | Alles enthalten; Blender-Import (glTF) direkt | Editor kostenlos (Personal), viele Plugins kostenpflichtig | Editor kostenlos, Marktplatz teils kostenlos |

## 9.2 Empfehlung: Godot 4.x mit GDScript

**Godot 4.x (Standard-Version, nicht .NET) mit GDScript** ist für dieses Projekt die beste Wahl:

1. **Unabhängigkeit und Kosten:** MIT-Lizenz, keine Umsatzgrenzen, keine Lizenzänderungs-Risiken.
   Erfüllt die Anforderung «ohne bestimmte Firma oder KI weiterentwickelbar» am besten.
2. **Bearbeitbarkeit:** Szenen und Daten sind Textdateien – jede Änderung ist in Git sichtbar und rückgängig machbar.
3. **Grafik und Leistung:** Leichtgewichtige Engine; der Forward+-Renderer bietet globale Beleuchtung,
   volumetrischen Nebel und eigene Shader für einen realistischen Look (E-033, E-117).
4. **Multiplayer:** Server-autoritatives Spiel mit eigenem Headless-Server ist mit Bordmitteln möglich –
   ohne kostenpflichtige Dienste.
5. **Lernbarkeit:** GDScript ist Python-ähnlich, gut lesbar und ideal zum Selberlernen.

**Ehrliche Schwäche:** Godot hat kein fertiges Open-World-Streaming wie Unreal. Das wird bewusst durch eine
**mittelgrosse, in Zonen aufgeteilte Welt** gelöst (siehe 9.5). Für ein Spiel mit
einer Welt von einigen Quadratkilometern ist das gut machbar. Eine «Skyrim-grosse» Welt ist nicht das Ziel.

### Nachtrag: Unity wäre kostenmässig auch möglich – warum trotzdem Godot?

Da kaum Umsatz erwartet wird, spielen die Lizenzkosten von Unity keine Rolle. Die Empfehlung bleibt
trotzdem Godot, vor allem wegen der Entwicklung mit KI-Unterstützung («Vibe Coding»):

| Punkt | Godot | Unity |
|---|---|---|
| KI kann Szenen und Daten direkt schreiben | Ja – `.tscn`/`.tres` sind kurze, lesbare Textdateien | Schwierig – Szenen/Prefabs sind YAML mit GUID-Verweisen in `.meta`-Dateien, die der Editor verwaltet |
| Automatisch testen ohne Editor-Fenster | `godot --headless` startet Tests und den Server direkt in der Kommandozeile | Batchmode möglich, aber schwerer und mit Lizenz-Aktivierung |
| Änderungen in Git nachvollziehen | Gut lesbare Diffs | Viele Änderungen in generierten Dateien |
| Projektgrösse, Startzeit | Klein, Editor startet in Sekunden | Gross, Importzeiten |
| Bekannte KI-Schwäche | Verwechslung von Godot-3- und Godot-4-Syntax → wird durch festgelegte Version und Tests abgefangen | Sehr gute KI-Kenntnisse von C# und Unity |
| Open-World-Werkzeuge | Selbst bauen (Zonen) | Besser ausgestattet |

Unitys grösster Vorteil (Open-World-Werkzeuge, Asset Store) ist bei einer mittelgrossen
Welt weniger wichtig als die bessere Bearbeitbarkeit durch Mensch und KI.

**Version:** Festgelegt zu Beginn von Phase 2: **Godot 4.8 stable** (siehe E-013). Ursprünglicher Text: Zu Beginn von Phase 2 wird die dann aktuelle stabile
Version festgelegt und im README eingetragen. Updates nur bewusst (eigener Branch, testen, dann übernehmen).

## 9.3 Projekt- und Ordnerstruktur

Angepasst an den Vorschlag aus dem Briefing. Grundidee: **Pro Spielsystem ein Ordner** in `scripts/` und
`scenes/`, **Daten getrennt in `data/`**.

```
Scoutgame/
├── project.godot                 Godot-Projektdatei
├── README.md                     Start- und Installationsanleitung
├── THIRD_PARTY_LICENSES.md       Alle fremden Inhalte mit Lizenz
│
├── autoload/                     Wenige globale Dienste (siehe 9.4)
│
├── scenes/
│   ├── main/                     Startszene, Hauptmenü, Ladebildschirm
│   ├── player/                   Spielerfigur, Kamera
│   ├── world/
│   │   ├── zones/                Eine Szene pro Zone (dorf_lindwil.tscn, fuchsenwald.tscn …)
│   │   └── common/               Wiederverwendbare Weltobjekte (Bäume, Zäune, Sammelpunkte)
│   ├── npc/                      NPC-Vorlage und Varianten
│   ├── buildings/                Baubare Objekte und Baustellen
│   ├── interactables/            Bretter, Truhen, Werkbänke
│   ├── minigames/                Ein Ordner pro Minispiel
│   └── ui/                       HUD, Menüs, Dialogfenster, Tagebuch
│
├── scripts/
│   ├── player/                   Steuerung, Kamera, Animation
│   ├── world/                    Zonen-Streaming, Zeit, Wetter
│   ├── npc/                      Tagesplan, Bewegung, Dialog-Anbindung
│   ├── interaction/              Interaktionssystem
│   ├── inventory/                Inventar, Truhen, Gegenstands-Logik
│   ├── crafting/                 Rezepte, Stationen
│   ├── building/                 Platzierung, Baustellen, Bauzonen
│   ├── quests/                   Quest-Manager, Zieltypen (eine Datei pro Zieltyp)
│   ├── progression/              XP, Fähigkeiten, Abzeichen
│   ├── economy/                  Batzen, Läden, Jobs
│   ├── guilds/                   Abteilungen, Rollen, Rechte, Lager
│   │   └── camp/                 eCamp-Adapter (ecamp_client.gd, camp_mapper.gd)
│   ├── needs/                    Bedürfnis-System (Energie, später weitere)
│   ├── multiplayer/              Verbindung, Server, Instanzen, Anfragen
│   ├── chat/                     Chat-Kanäle, Filter, Spam-Schutz (serverseitig)
│   ├── safety/                   Melden, Blockieren, Stummschalten, Moderation
│   ├── save/                     Speichern/Laden, Versionierung
│   ├── ui/                       UI-Logik
│   └── data_types/               Ressourcen-Klassen (ItemData, QuestData …)
│
├── data/                         Spielinhalte und Spielwerte (Godot-Ressourcen .tres)
│   ├── items/                    Ein Gegenstand pro Datei
│   ├── recipes/
│   ├── buildings/
│   ├── quests/                   main/, side/, scout/, daily/, community/
│   ├── npcs/                     NPC-Profile inkl. Tagesplan
│   ├── dialogs/
│   ├── skills/
│   ├── badges/
│   ├── rewards/                  Belohnungsprofile (short, medium, long, epic)
│   ├── needs/                    Bedürfnisse (energy.tres, später weitere)
│   ├── camps/                    eCamp-Kategoriezuordnung, Lagervorlagen (templates/)
│   ├── safety/                   Wortlisten, Filterregeln für den Chat
│   └── balancing/                balancing.tres, economy.tres, guilds.tres, world.tres
│
├── assets/
│   ├── models/                   .glb (Export aus Blender) + source/ mit .blend
│   ├── textures/  materials/  animations/  audio/  icons/  fonts/
│
├── localization/                 Übersetzungen als CSV (de, später fr, it, en)
├── native/                       Rechenkern der Landschaft in C++ (Zusatz, E-124)
├── addons/                       Nur geprüfte, kostenlose Plugins (z. B. Test-Framework)
├── tests/                        Automatische Tests und Datenprüfungen
└── documentation/                Diese Dokumentation
```

## 9.4 Architektur

### Schichten

```
┌───────────────────────────────────────────────────────────────┐
│  DARSTELLUNG  (Szenen, Animation, UI, Sound)                   │  läuft nur auf dem Client
│  zeigt an, was die Spiellogik sagt; schickt Spielerwünsche     │
├───────────────────────────────────────────────────────────────┤
│  SPIELLOGIK  (Inventar, Quests, Bauen, Wirtschaft, Abteilungen)│  läuft auf dem Server
│  entscheidet und prüft; einfache GDScript-Klassen              │  (im Solo-Spiel: lokaler Server)
├───────────────────────────────────────────────────────────────┤
│  DATEN  (data/*.tres – Gegenstände, Quests, Preise …)           │  von beiden gelesen
├───────────────────────────────────────────────────────────────┤
│  SPEICHERN  (JSON-Dateien pro Spieler/Abteilung/Welt)           │  nur auf dem Server
└───────────────────────────────────────────────────────────────┘
```

### Globale Dienste (Autoloads) – bewusst wenige

| Autoload | Aufgabe |
|---|---|
| `GameData` | Lädt beim Start alle Datenressourcen aus `data/` und bietet Zugriff per ID (`GameData.get_item("holz")`) |
| `WorldClock` | Spielzeit, Wochentag, Wetter (Server bestimmt, Clients erhalten Kopie) |
| `Network` | Verbindung, Rolle (Server/Client), Spielerliste |
| `SaveManager` | Speichern/Laden, Versionsnummern, Sicherungskopien |
| `Events` | Wenige globale Signale für systemübergreifende Ereignisse (`item_added`, `npc_talked`, `building_completed`) |

Alles andere sind normale Nodes und Skripte in Szenen. Keine eigenen Frameworks, keine Dependency-Injection,
keine tiefen Vererbungsketten.

### Datengetriebene Inhalte am Beispiel

```gdscript
# scripts/data_types/item_data.gd
# Beschreibt EINEN Gegenstand. Jede Datei in data/items/ ist eine Instanz davon.
class_name ItemData
extends Resource

@export var id: String = ""                 # Eindeutig, nie ändern (Spielstände verweisen darauf)
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export var max_stack: int = 99
@export var buy_price: int = 0              # 0 = nicht käuflich
@export var sell_price: int = 0             # 0 = nicht verkaufbar
@export var category: String = "material"   # material, food, tool, clothing, decoration
```

Ein neuer Gegenstand = im Godot-Editor *Neue Ressource → ItemData* anlegen, Felder ausfüllen, speichern.
Kein Code nötig. Analog: `QuestData`, `RecipeData`, `BuildingData`, `NpcData`, `BadgeData`.

### Quest-Zieltypen erweiterbar ohne Änderungen am Bestand

Jeder Zieltyp ist eine eigene Klasse mit derselben Schnittstelle (`is_completed()`, `on_event(event)`).
Ein neuer Zieltyp = neue Datei in `scripts/quests/objectives/`. Der Quest-Manager muss nicht verändert werden.

### Kommunikation zwischen Systemen
- Systeme senden **Signale**, andere Systeme hören zu. Beispiel: Inventar sendet `item_added("holz", 5)` →
  Quest-System prüft offene Sammelziele. Das Inventar weiss nichts von Quests.
- Die UI liest Zustände und reagiert auf Signale; sie verändert nie direkt Spielzustände, sondern sendet
  **Anfragen** an die Spiellogik.

## 9.5 Offene Welt und Performance

### Weltaufbau
- **Grösse:** Prototyp ein kleines Testgelände (ca. 200 × 200 m); Vertical Slice ca. 1 × 1 km (Dorf, Wald,
  Heim, Lagerwiese); **Alpha = MVP ca. 2 × 2 km** (zusätzlich See, Alp, Schlucht); später bis ca. 4 × 4 km.
- **Zonen:** Die Welt besteht aus Zonen-Szenen (z. B. 256 × 256 m). Nahe Zonen werden im Hintergrund
  nachgeladen (`ResourceLoader.load_threaded_request`), entfernte entladen.
- **Ferne Landschaft:** Ein sehr einfaches Gesamtgelände-Modell (wenige Polygone) ist immer geladen,
  damit Berge am Horizont sichtbar bleiben.
- **Gelände:** Prototyp mit in Blender modellierten Geländestücken (kein Plugin nötig). In Phase 3 wird
  geprüft, ob ein Gelände-Plugin (z. B. Terrain3D, MIT-Lizenz) Vorteile bringt – Entscheidung kommt ins
  Entscheidungslog.
- **Vegetation:** Bäume/Gras als `MultiMeshInstance3D` (tausende Objekte mit wenigen Draw Calls),
  Sichtweiten über `visibility_range` (eingebautes LOD/HLOD).

### Kunststil und Grafikqualität (geändert, siehe E-021)
- **Hauptziel ist ein richtig gutes Aussehen** auf aktuellen PCs (Forward+, volle Effekte: weiche Schatten,
  Umgebungsverdeckung, globale Beleuchtung, volumetrischer Nebel, dichter Bewuchs). Schwache PCs sind
  **Zweitziel**: Das Profil «Niedrig»/«Sehr niedrig» (Compatibility-Renderer) muss spielbar bleiben, darf aber
  deutlich schlichter aussehen.
- Alles ist austauschbar angelegt – Bausatz-Teile,
  Streu-Objekte (Bäume, Büsche) und das Bodenmaterial lassen sich durch detaillierte, texturierte Modelle
  ersetzen, ohne Code zu ändern (Produktionsstandards Abschnitt 3, WorldData).
- Wenige Materialien und MultiMesh für Bewuchs bleiben wichtig – nicht wegen schwacher PCs, sondern damit
  dichte, detailreiche Welten überhaupt flüssig laufen.

### Grafikprofile

Umgesetzt in Block C, aktuelle Werte: [Grafikprofile](../architecture/grafikprofile.md). Standard ist «Hoch».

| Profil | Renderer | Schatten | Sichtweite | Vegetation | Effekte | Zielgerät |
|---|---|---|---|---|---|---|
| **Sehr niedrig** | Compatibility (OpenGL) | aus | 200 m | 30 % | keine | Bürolaptop mit integrierter Grafik |
| **Niedrig** | Compatibility | 1 Stufe | 300 m | 50 % | minimal | ältere integrierte Grafik |
| **Mittel** | Forward+ | 2 Stufen | 450 m | 75 % | SSAO, Leuchten | Einsteiger-Grafikkarte |
| **Hoch** | Forward+ | 4 Stufen, weich | 650 m | 100 % | + gescannte Natur, räumliche Wolken, Spiegelungen, Pfützen, volumetrischer Nebel | Mittelklasse, nur PC (E-113) |
| **Ultra** | Forward+ | 4 Stufen, sehr weich | 900 m | 100 % + Grasschatten | + SDFGI, SSIL, feineres Relief | ab RTX 3060, nur PC (E-100) |
| **Max** | Forward+ | 4 Stufen, sehr weich | 1100 m | 100 % + Grasschatten | alles aus Ultra, dichter und weiter | etwa ab RTX 4070, nur PC (E-113) |

### Zielbild Kunststil: realistisch (E-117)
- **Zielbild:** Richtung ARK: echte Proportionen, Oberflächen aus Fotos und Scans, natürliche Farben, Figuren mit
  Skelett und Animationen. Schwächere Profile zeigen dasselbe mit weniger Details. Was gewollt einfacher bleibt, steht in E-121.
- **Wirkung durch Licht und Atmosphäre:** globale Beleuchtung, volumetrischer Nebel, Himmel und Tageszeit,
  Gras und Bäume im Wind, Farbkorrektur. Das bringt mehr als zusätzliche Polygone.
- **Gemeinsame Texturatlanten pro Bausatz** halten die Zahl der Materialien und Draw Calls klein und den
  Look einheitlich (Details in den [Produktionsstandards](../architecture/produktionsstandards.md)).
- **Austauschbar:** Platzhalter und Bausatz-Teile behalten Namen und Pivot, damit bessere Modelle ohne
  Umbau eingesetzt werden können.
- **Renderer (E-035):** Forward+ ist der Hauptrenderer für «Mittel» bis «Max». Der Compatibility-Renderer
  bleibt als Rückfall für «Sehr niedrig» und «Niedrig», damit schwache PCs spielbar bleiben (E-021).
- **Grafiktreiber (E-122):** Forward+ läuft mit Vulkan; unter Windows ist auch Direct3D 12 wählbar.
- **Vollbild (E-123):** F11, Alt+Enter oder im Fenster «Grafik»; voreingestellt ist das Fenster.
- **Rechenkern (E-124):** Die Landschaft rechnet ein kleiner Kern in C++ (`native/`). Fehlt er für ein System, rechnet GDScript dasselbe, nur langsamer.


Zusätzlich: Auflösungs-Skalierung (50–100 %, später FSR), FPS-Begrenzung, V-Sync.

### Performance-Budgets (Startwerte, werden im Prototyp gemessen)

| Budget | Niedrig | Mittel und höher |
|---|---|---|
| Ziel-FPS | stabil 30 | 60+ |
| Draw Calls sichtbar | < 1'500 | < 3'000 |
| Dreiecke sichtbar | < 2'000'000 | < 5'000'000 |
| Aktive NPCs mit voller Logik | 15 | 25 |
| Texturgrösse (Standard) | 1'024 px | 2'048 px (Ausnahmen begründen) |
| Arbeitsspeicher | < 6 GB | < 8 GB |
| Ladezeit Spielstart | < 20 s (SSD) | < 15 s (SSD) |

**Vorläufige Mindestanforderungen** (müssen durch Tests bestätigt werden): Windows 10/11 64-Bit,
6-Kern-CPU (ca. 2018 oder neuer), 16 GB RAM, Vulkan-fähige Grafikkarte der Klasse GTX 1060 6 GB / RX 580,
10 GB Speicherplatz auf SSD. **Empfohlen (Referenz-PC):** Grafikkarte der Klasse RTX 3060 / RX 6600 oder besser.

**Profiling:** Godot-Profiler und Monitore in jeder Phase; ein **Referenz-PC der Mittelklasse** wird ab
Phase 2 jede zweite Woche getestet, ein Gerät nahe der Mindestanforderung vor jedem Meilenstein.

### NPC-Optimierung
- NPCs nahe bei Spielern: volle Logik (Navigation, Animation, Reaktionen).
- Mittlere Entfernung: vereinfachte Bewegung, reduzierte Animationsrate.
- Weit entfernt: keine Simulation – beim Näherkommen wird die Position aus dem Tagesplan berechnet.

## 9.6 Multiplayer-Architektur

### Grundmodell: Ein Code-Weg für Solo und Multiplayer
- **Solo-Spiel = lokaler Server im selben Programm.** Dieselbe Spiellogik läuft im Solo- wie im
  Multiplayer-Modus. Dadurch gibt es keine zwei Versionen, die auseinanderlaufen.
- **Dedizierter Server:** Dasselbe Godot-Projekt, als eigene [Server-exe](../multiplayer/dauerbetrieb.md#server-exe) ohne Grafik (Feature-Tag
  `dedicated_server`) oder aus dem Projekt mit `--headless`. Keine zweite Programmiersprache nötig.
- **Transport:** ENet (UDP) über die eingebaute `ENetMultiplayerPeer`.

### Wer entscheidet was? (Autorität)

| Bereich | Entscheidet | Begründung |
|---|---|---|
| Bewegung des eigenen Charakters | Client, Server prüft Plausibilität (Geschwindigkeit, Teleport) | Fühlt sich sofort flüssig an; in einem kooperativen Spiel ohne Kampf ist Bewegungs-Schummeln harmlos |
| Inventar, Batzen, XP, Quests | **Server** | Schutz vor manipulierten Clients |
| Bauen, Abteilungen, Rechte | **Server** | Gemeinsame, dauerhafte Daten |
| Minispiel-Ablauf | Client, Server prüft Ergebnis auf Plausibilität (min. Dauer, max. Punktzahl) | Einfach, ausreichend sicher |
| Zeit, Wetter, NPC-Tagesplan | **Server** | Alle sehen dieselbe Welt |
| Chat | **Server** filtert, verteilt und protokolliert | Filter lassen sich nicht durch manipulierte Clients umgehen |
| Lagerplanung (eCamp) | **Server** spricht als einziger mit dem eCamp-Fork | Keine eCamp-Zugangsdaten auf Clients |

**Ablauf einer Aktion:** Client sendet *Anfrage* (`request_craft("brett")`) → Server prüft (Material da?
Station in Reichweite? Fähigkeit ausreichend?) → Server ändert Zustand → Server meldet Ergebnis →
Client zeigt an. Der Client verändert wichtige Zustände nie selbst.

### Instanzen

| Instanz | Spieler | Inhalt |
|---|---|---|
| Welt-Instanz | 8–12 (Startwert, Lasttest in Phase 3) | Öffentliche Welt |
| Story-Instanz | 1–4 | Story-Orte in persönlichem Zustand |

Vereinsheime und Eigenheime stehen frei in der Welt-Instanz, nicht in eigenen Instanzen (E-046, E-097).

**Alpha-Vereinfachung:** Ein Serverprogramm betreibt **eine** Welt (mit ihren Story-Instanzen).
Mehrere Welten mit gemeinsamer Datenbank sind erst Phase 5.

### Synchronisation und Bandbreite
- `MultiplayerSynchronizer` für Spielerpositionen (ca. 10–20 Updates/s, nur an Spieler in derselben oder
  benachbarten Zone = *Interest Management*).
- Selten veränderte Zustände (Bauten, Inventare) werden nur bei Änderung übertragen.

### Lokale Tests und Hosting (Kostenübersicht)

| Stufe | Lösung | Kosten |
|---|---|---|
| Entwicklung | Mehrere Instanzen im Godot-Editor auf einem PC | kostenlos |
| Tests im Heimnetz | Ein PC als Server, andere im selben Netzwerk | kostenlos |
| Tests mit Freunden über Internet | Eigener PC als Server mit Port-Weiterleitung am Router (UDP-Port freigeben) | kostenlos (eigener Strom/Internet) |
| eCamp-Fork (Lagerplanung) | Lokal mit Docker, in der Alpha auf demselben Server wie der Spielserver – siehe [eCamp-Integration](../architecture/ecamp-integration.md) | kostenlos (Open Source), braucht aber zusätzlichen Arbeitsspeicher |
| Geschlossene Alpha | Kleiner gemieteter Linux-Server (VPS) mit Headless-Godot | laufende Monatskosten – **aktuelle Anbieterpreise vor Entscheidung prüfen**; Speicherbedarf pro Welt-Instanz wird in Phase 3 gemessen |
| Grösseres Live-Spiel | Mehrere Server, Datenbank, Account-Dienst, Backups, Moderation | deutlich höhere laufende Kosten + Moderationsaufwand – eigene Entscheidung vor Phase 5 |

Kein kostenpflichtiger Backend-Dienst ist für die Grundfunktionen nötig.

## 9.7 Speichern und Accounts

Das vollständige Persistenzmodell (IDs, Besitz und Rechte, Transaktionen beim Tauschen, Verhalten bei
Abstürzen, Wiederherstellung von Bauprojekten, Konflikte) steht in
[architecture/persistenz.md](../architecture/persistenz.md). Kurzfassung:

- **Format:** JSON-Dateien pro Spieler, Abteilung und Welt (lesbar, leicht zu sichern, offene Formate).
  Jede Datei hat eine `save_version`. Beim Laden älterer Versionen laufen kleine Umwandlungsfunktionen
  (`migrate_v1_to_v2`), damit alte Spielstände nach Updates funktionieren.
- **Sicher schreiben:** Erst in eine Temporärdatei schreiben, dann umbenennen (kein kaputter Spielstand bei
  Absturz). Automatisches Speichern alle 60 s und beim Ausloggen, tägliche Sicherungskopien (7 behalten).
- **IDs statt Namen:** Spielstände speichern IDs (`"holz"`), nie Anzeigenamen – Umbenennen bricht nichts.
- **Später:** Bei vielen Spielern Umstieg auf eine Datenbank (SQLite pro Server, später ggf. PostgreSQL)
  hinter derselben `SaveManager`-Schnittstelle, sodass Spiellogik nicht angepasst werden muss.
- **Accounts in der Alpha:** Nur Spielername + vom Server erzeugter Zugangsschlüssel, lokal gespeichert.
  Keine E-Mail, kein echter Name; kein Alter (E-081). Geschlossener Testerkreis.
- **Chatprotokolle:** Serverseitig 30 Tage aufbewahrt (nur für Meldungen und Moderation), dann automatisch gelöscht.
- **Später (vor öffentlichem Start):** Richtiges Account-System mit Passwort-Hashing, Elternzustimmung
  für Kinder, Datenschutzerklärung gemäss Schweizer DSG (und DSGVO, falls Spieler aus der EU).

## 9.8 Plattform-Zukunft (Android, weitere Systeme)

Schon jetzt beachten:
- Eingaben nur über **Input-Map-Aktionen** (nie fest verdrahtete Tasten) → Touch-Steuerung später nachrüstbar.
- **UI mit Ankern und Containern** und skalierbarer Schrift → funktioniert auf Bildschirmen jeder Grösse.
- Android braucht wegen des detaillierten Looks eine eigene, stark vereinfachte Grafikfassung (Mobile-Renderer,
  einfachere Modelle und Texturen). Das wird in Phase 5 neu bewertet (E-033).
- Keine Windows-spezifischen Plugins oder Systemaufrufe.
- Netzwerkprotokoll ist plattformunabhängig → Crossplay später ohne Neuentwicklung möglich.

## 9.9 Tests und Qualität

- **Test-Framework:** GUT (Godot Unit Test, MIT-Lizenz) als einziges Entwicklungs-Addon. Getestet werden
  vor allem die Spiellogik-Klassen (Inventar, Rezepte, Belohnungen, Rechte).
- **Datenprüfung:** Ein Testskript prüft alle Dateien in `data/`: eindeutige IDs, existierende Verweise
  (Quest verweist auf existierenden NPC/Gegenstand), XP/Min. im Zielbereich, max. 1 Sammelziel pro Quest.
- **Manuelle Testliste** pro Phase in `documentation/uebergaben/`.

## 9.10 Code-Regeln (Kurzfassung)

1. Offizieller GDScript-Stil (snake_case für Variablen/Funktionen, PascalCase für Klassen).
2. **Statische Typisierung** verwenden (`var gold: int = 0`) – findet Fehler früh und dokumentiert den Code.
3. Funktionen kurz halten (Richtwert < 40 Zeilen), eine Aufgabe pro Funktion.
4. Jede Skriptdatei beginnt mit einem Kommentar: Wozu dient sie? Mit welchen Systemen arbeitet sie zusammen?
5. Keine Zahlenwerte für Balancing im Code – immer aus `data/balancing/` lesen.
6. Kommentare auf Deutsch, Code-Bezeichner auf Englisch.

### Quellen zu Lizenzbedingungen
- Godot: <https://godotengine.org/license>, Versionen: <https://github.com/godotengine/godot/releases>
- Unity-Preise: <https://unity.com/products/pricing-updates>
- Unreal-Lizenz: <https://www.unrealengine.com/license>
