# eCamp-Integration: Lagerplanung mit einem eCamp-Fork

Stand: Block E umgesetzt (Dezember 2026), siehe [Abschnitt 11](#11-umsetzung-block-e-spielerisch-e-036) und
Entscheidung E-036. Grundlage: öffentliches Repository <https://github.com/ecamp/ecamp3> (Standard-Branch `devel`).

> **Wichtig (E-036):** eCamp ist im Spiel **spielerisch** umgesetzt – nicht jede Funktion und Schnittstelle.
> Der Spielserver startet eCamp selbst (Docker) und spricht nur über die **Spiel-Brücke** damit. Abschnitte 1–9
> beschreiben das ursprüngliche Konzept; wo Abschnitt 11 abweicht, gilt Abschnitt 11.

## 1. Idee

Die Lagerplanung im Spiel verwendet **eCamp v3** – das Open-Source-Planungswerkzeug, das viele
Pfadi-Leitende aus dem echten Leben kennen. Wir betreiben einen **eigenen Fork** als Spiel-Instanz und steuern
ihn über seine API an. Vorteile:

- Ausgereifte Planungslogik (Lagerabschnitte, Tage, Programmblöcke, Kategorien, Verantwortliche,
  Materiallisten, Checklisten), die wir nicht selbst bauen müssen.
- Wer eCamp im Spiel lernt, kann es im echten Pfadileben verwenden – echter Lerneffekt.
- Verbesserungen aus dem Original-Repository können übernommen werden.
- Kontakt zu den eCamp-Entwicklern ist vorhanden (API-Stabilität und Rückführung von Erweiterungen absprechen).

## 2. Was eCamp mitbringt (geprüft im Repository)

| Bereich | eCamp-Entitäten | Nutzung im Spiel |
|---|---|---|
| Lager | `Camp`, `CampCollaboration`, `UserCamp` | Ein Abteilungslager im Spiel = ein Camp im Fork |
| Zeit | `Period`, `Day` | Lagerabschnitt und Lagertage → Lagertage im Spiel |
| Programm | `Activity`, `ScheduleEntry`, `ActivityProgressLabel` | Programmblöcke → werden im Lager zu Missionen |
| Kategorien | `Category` | Bestimmt, welche Spielmechanik eine Aktivität erhält (siehe Zuordnung) |
| Verantwortung | `DayResponsible`, `ActivityResponsible` | Ämtli und Blockverantwortung der Spieler |
| Material | `MaterialList`, `MaterialItem`, `PeriodMaterialItem` | Materialbedarf → muss im Spiel bereitliegen |
| Checklisten | `Checklist`, `ChecklistItem` | Sicherheits- und Vorbereitungs-Checklisten |
| Inhalte | `ContentNode`, `ContentType`, `Comment` | Blockbeschreibungen (Text, Ablauf) |

**Technik:** PHP mit Symfony und API Platform, PostgreSQL, Vue.js-Frontend, Betrieb über Docker
(`docker-compose.yml`, zusätzlich Helm-Ordner für Kubernetes). REST-API mit HAL- und JSON:API-Ausgabe,
OpenAPI-Beschreibung unter `/docs.jsonopenapi`. Anmeldung per E-Mail/Passwort mit JWT (Cookies, auch als
`Authorization: Bearer` nutzbar), zusätzlich OAuth (MiData der PBS, Google). Details: Abschnitt 10.

**Nicht vorhanden:** Ein Budget- bzw. Finanzmodul wurde im Backend nicht gefunden.

## 3. Architektur (ursprüngliches Konzept – umgesetzt ist Abschnitt 11)

```
┌──────────────┐  ENet   ┌──────────────────┐  HTTPS / JSON   ┌───────────────────────────┐
│ Godot-Client │◄───────►│ Godot-Spielserver │◄──────────────►│ eCamp-Fork (Spiel-Instanz)│
│ Lagerplaner- │         │  CampService      │  Service-Konto │ API Platform + PostgreSQL │
│ Oberfläche   │         │  (einzige Stelle, │                │ + Vue-Frontend            │
└──────┬───────┘         │   die eCamp kennt)│                └─────────────▲─────────────┘
       │                 └──────────────────┘                              │
       └──── «Im Browser öffnen» (Einmal-Anmeldelink) ──────────────────────┘
```

**Regeln:**
1. **Nur der Spielserver spricht mit eCamp.** Clients bekommen nie eCamp-Zugangsdaten. Das passt zum
   server-autoritativen Prinzip und schützt die eCamp-Instanz.
2. **Eine einzige Adapter-Stelle:** `scripts/guilds/camp/ecamp_client.gd` (HTTP-Aufrufe) und
   `camp_mapper.gd` (Umwandlung eCamp ↔ Spiel). Ändert sich die eCamp-API, wird nur hier angepasst.
3. **Zwei Bedienwege:**
   - *Im Spiel:* Eigene Godot-Oberfläche für das Wichtigste (Tage, Programmraster, Kategorien,
     Ämtli, Material). Reicht für die meisten Spieler.
   - *Im Browser:* Knopf «Ausführlich in eCamp planen» öffnet das eCamp-Frontend des Forks im Standard-Browser
     (für Spieler, die eCamp kennen und alles nutzen wollen).
   - Ein in das Spiel eingebetteter Browser wird **nicht** verwendet: Godot hat keinen eingebauten, und
     Browser-Plugins sind gross, plattformabhängig und schwer zu warten.
4. **Spielerkonten im Fork:** Der Spielserver legt pro Spieler ein pseudonymes eCamp-Konto an
   (z. B. `spieler-4f2a@scoutgame.invalid`) – keine echte E-Mail. Für den Browser-Weg braucht der Fork
   einen **Einmal-Anmeldelink**, den der Spielserver ausstellt (Erweiterung im Fork).
5. **Im Fork abgeschaltet:** MiData- und Google-Anmeldung, E-Mail-Versand, Registrierung von aussen.
   Es dürfen keine echten Identitäten oder Konten der Pfadibewegung ins Spiel gelangen.

## 4. Zuordnung eCamp → Spiel

| eCamp | Spiel |
|---|---|
| Camp (`Camp`) | Lager einer Abteilung; Spiel speichert nur die `camp_id` |
| Lagerabschnitt + Tage | Lagertage im Spiel (Tag 1 des Abschnitts = Lagertag 1). Die Uhrzeit eines Blocks wird auf die Spielzeit abgebildet; das echte Kalenderdatum ist im Spiel bedeutungslos |
| Kategorie (z. B. Lagersport, Lageraktivität, Essen) | Tabelle `data/camps/category_mapping.tres`: Kategorie → Aktivitätstyp/Minispiel (Lagersport → Ballspiele/OL, Lageraktivität → Geländespiel, Essen → Kochen) |
| Aktivität + Programmblock | Wird beim Lagerstart zu einer Lagermission nach Vorlage des Aktivitätstyps |
| Tages-/Blockverantwortliche | Ämtli und Rollen der Spieler im Lager |
| Materialartikel | Freitext in eCamp → Zuordnung zu Spiel-Gegenständen. Im Spiel-Planer wählt man nur aus Spiel-Gegenständen; der Artikel trägt dann eine Kennung (Spaltenvorschlag im Fork: `gameItemId`) |
| Budget | **Nicht in eCamp.** Phase 1: Lagerbudget im Spielserver. Später: Finanzmodul im Fork entwickeln und den eCamp-Entwicklern zur Übernahme anbieten (wäre auch für echte Lager nützlich) |

## 5. Solo- und Offline-Spiel

eCamp braucht einen Server mit Datenbank. Im Solo-Spiel ohne Internet läuft er nicht mit.

**Lösung:** **Lagervorlagen.** Die Lager der NPC-Abteilung Falkennest und weitere Vorlagen werden *in eCamp
geplant*, als JSON exportiert und unter `data/camps/templates/` mit dem Spiel ausgeliefert. Offline wählt
man eine Vorlage und passt sie im Spiel leicht an (Ämtli, Menü). Online steht der volle Planer zur Verfügung.

Nebeneffekt: Lagerinhalte für das Spiel lassen sich bequem in eCamp erstellen – ohne Code.

## 6. Fork-Strategie

- Fork auf GitHub, Upstream `ecamp/ecamp3` als zweites Remote.
- **Eigene Änderungen klein halten** und klar abgrenzen (eigene Module/Konfiguration, Feature-Flags),
  damit Upstream-Updates ohne grosse Konflikte übernommen werden können.
- Jede Spielversion ist an einen **getesteten Fork-Stand** (Tag) gebunden. Upstream-Updates werden auf einem
  Branch übernommen und erst nach bestandenen API-Tests freigegeben.
- **API-Vertragstests** im Spiel-Repository (`tests/ecamp/`): prüfen gegen die lokale Fork-Instanz, ob die
  verwendeten Endpunkte und Felder noch so funktionieren, wie der Adapter es erwartet.
- Mit den eCamp-Entwicklern absprechen: Stabilität der benötigten Endpunkte, Einmal-Anmeldelink, `gameItemId`,
  Finanzmodul – alles, was upstream aufgenommen wird, verkleinert den Fork.

## 7. Lizenz (AGPL-3.0)

eCamp steht unter der **GNU AGPL v3**. Folgen:

- Der Fork muss Open Source bleiben. Weil Spieler ihn über das Netzwerk nutzen, muss ihnen der Quellcode des
  Forks **angeboten** werden (z. B. Link «Quellcode des Lagerplaners» im Spiel und im Fork-Frontend).
- Das Spiel selbst kommuniziert nur über HTTP mit dem Fork und ist ein eigenständiges Programm. Nach üblicher
  Auslegung wird es dadurch nicht AGPL-pflichtig. Deshalb: **keinen eCamp-Code ins Spiel kopieren.**
- Unklarheit: Die Datei `api/composer.json` nennt «MIT», die Lizenzdatei im Hauptordner AGPL-3.0. Mit den
  Entwicklern klären. Diese Einschätzung ist keine Rechtsberatung; vor einer Veröffentlichung prüfen lassen.
- Name und Logo «eCamp» nur nach Absprache verwenden. Im Spiel z. B. «Lagerplaner (basiert auf eCamp)».

## 8. Betrieb und Kosten

| Umgebung | Betrieb |
|---|---|
| Entwicklung | Fork lokal mit Docker (`docker compose up`); Spielserver verbindet sich auf `localhost` |
| Geschlossene Alpha | Fork auf demselben Server wie der Godot-Spielserver |
| Später | Eigener Server oder Container für den Fork |

Der eCamp-Stack (PHP, PostgreSQL, Frontend, Proxy) braucht deutlich mehr Arbeitsspeicher als der
Godot-Server allein. Gemessen (Dezember 2026, ohne Frontend): API 150 MB, Datenbank 55 MB, Zwischenspeicher
100 MB – zusammen rund 300 MB im Leerlauf. Das wird beim Lasttest in Phase 3 gemessen und bei der Serverwahl berücksichtigt.
Lokal braucht es Docker; die Lizenzbedingungen von Docker Desktop vorher prüfen.

## 9. Umsetzungsreihenfolge

| Schritt | Phase |
|---|---|
| Fork anlegen, lokal starten, API erkunden, Gespräch mit eCamp-Entwicklern | Ende Phase 2 (Block B) |
| Lager-Durchstich mit lokaler Vorlage im eCamp-kompatiblen Format, **noch ohne eCamp** | Phase 3 (Block C) |
| `ecamp_client.gd` + `camp_mapper.gd`, API-Vertragstests, ein eCamp-Lager im Spiel spielen | Phase 4 (Block E) |
| Spieler-Konten, Planer-Oberfläche im Spiel, Kategorie- und Material-Zuordnung, Einmal-Anmeldelink | Phase 4 (Block E) |
| Ämtli, Budget im Spielserver, Vorlagen-Export, Abteilungschronik | Phase 4 (Block E) |
| Finanzmodul im Fork / upstream | Ausbau |

Siehe [Entwicklungsplan](../konzept/09-entwicklungsplan.md), Abschnitte 10.6 und 10.8.

## 10. Erkundung der API (Dezember 2026)

Stand: eCamp `devel`, Commit `22dcc7d8a`, lokal mit Docker. Geprüft mit `curl` und mit Godot
([`tests/ecamp/ecamp_probe.gd`](../../tests/ecamp/ecamp_probe.gd)). Ein Fork ist noch nicht angelegt – erkundet
wurde das Original; der Fork kommt in Block E.

### 10.1 Lokale Instanz starten

Die Docker-Hub-Images von eCamp sind veraltet (`latest` von 2023). Deshalb wird die API aus dem geklonten
Quellcode gebaut (rund eine Minute). Für die Erkundung reichen **drei Dienste**: Datenbank, API und der
Zwischenspeicher Varnish. Frontend, Druckdienst, Mail und Proxy werden nicht gebraucht.

1. eCamp **ausserhalb des Spielordners** klonen: `git clone https://github.com/ecamp/ecamp3.git ecamp3-scoutgame`
2. [`tests/ecamp/docker-compose.scoutgame.yml`](../../tests/ecamp/docker-compose.scoutgame.yml) in den Klon kopieren.
   Die Datei vergibt eigene Container-Namen (`sg-ecamp3-…`) und öffnet nur `127.0.0.1:3101`.
3. `docker compose -f docker-compose.scoutgame.yml -p ecamp3-scoutgame up -d --build`
4. Einmalig Datenbank füllen und Anmelde-Schlüssel erzeugen (Befehle stehen oben in der Compose-Datei).
   Die Datenbank bekommt die **Entwicklungsdaten** von eCamp: 5 Testkonten (Passwort `test`) und 7 Lager.
5. Prüfen: `godot --headless --path . -s tests/ecamp/ecamp_probe.gd` → «ECAMP: … Lager gelesen – FERTIG»

Stolpersteine, die beim Einrichten auftraten:

| Beobachtung | Ursache | Lösung |
|---|---|---|
| Anmeldung → HTTP 500 | Datenbank leer; das Produktions-Image migriert nicht selbst | `migrate-database` einmal ausführen |
| Anmeldung → HTTP 500 (danach) | Keine JWT-Schlüssel in `config/jwt/` | Schlüssel erzeugen; Ordner liegt in einem Volume und bleibt erhalten |
| Schreiben → HTTP 500 | Die API meldet jede Änderung an Varnish (`http-cache`); ohne Varnish bricht sie ab | Varnish mitstarten (kein Port nach aussen nötig) |
| Umlaute kaputt (`Malformed UTF-8`) | Konsole von Git Bash, nicht eCamp | JSON-Text als UTF-8 senden (Godot tut das) |

### 10.2 Anmeldung

- `POST /authentication_token` mit `{"identifier": "<E-Mail>", "password": "<Passwort>"}` → **204** ohne Inhalt.
  Falsches Passwort → **401** `{"code":401,"message":"Invalid credentials."}`.
- Das JWT kommt **in zwei Cookies**: `<prefix>jwt_hp` (Kopf + Inhalt, für JavaScript lesbar) und
  `<prefix>jwt_s` (Signatur, HttpOnly), dazu `<prefix>refresh_token`. Lokal ist der Prefix `localhost_`.
- **Für den Spielserver:** beide Hälften mit einem Punkt verbinden und als `Authorization: Bearer <jwt>`
  senden – das funktioniert ohne Cookie-Verwaltung (in Godot geprüft).
- Der Token-Inhalt nennt die eigene Benutzer-IRI (`"user": "/users/<id>"`) und gilt **12 Stunden**.
  Erneuern: `POST /token/refresh` mit dem Refresh-Token.
- Ohne Anmeldung → 401. Ausnahmen: Einstieg `/`, `/docs…`, `/content_types`, Registrierung `POST /users`.

### 10.3 Aufbau der API

- **Einstieg `GET /`** (HAL) listet alle Sammlungen mit URI-Vorlagen und Filtern, z. B.
  `/camps{/id}{?campCollaborator,isPrototype}`, `/schedule_entries{/id}{?period,…,start[after],…}`.
  Der Adapter soll Adressen hier ablesen, statt sie fest einzubauen.
- Antwortformate über `Accept`: `application/hal+json` (empfohlen, Verweise unter `_links`, eingebettete
  Objekte unter `_embedded`), `application/ld+json`, `application/vnd.api+json`.
- Objekte werden über **IRIs** referenziert (`/camps/6973c230d6b1`), nicht über nackte IDs.
- **Lagerliste braucht einen Filter:** `GET /camps` ohne Filter → 400. Eigene Lager:
  `GET /camps?campCollaborator=/users/<id>`; Vorlagen: `GET /camps?isPrototype=true`.

### 10.4 Was ein Lager enthält (gemessen am Testlager «Harry Potter Lager»)

| Sammlung | Anzahl | Wichtige Felder | Verweise |
|---|---|---|---|
| `camps` | – | `title`, `shortTitle`, `motto`, `kind`, `isPrototype`, Adresse | `periods`, `categories`, `activities`, `materialLists`, `campCollaborations`, `checklists` |
| `periods` | 2 | `description`, `start`, `end` (Datum) | `days`, `scheduleEntries`, `materialItems` |
| `days` | 8 | `number`, `dayOffset`, `start`, `end` | – |
| `schedule_entries` | 60 | `start`, `end` (ISO, UTC), `dayNumber`, `number` («1.1») | `activity`, `day`, `period` |
| `categories` | 5 | `short`, `name`, `color`, `numberingStyle` (z. B. LS Lagersport, LA Lageraktivität, ES Essen) | `rootContentNode`, `preferredContentTypes` |
| `activities` | 39 | `title`, `location` | `category`, `scheduleEntries`, `rootContentNode`, `activityResponsibles`, `progressLabel` |
| `material_items` | 29 | `article` (Freitext), `quantity`, `unit`, `done` | `materialList`, `period` |
| `camp_collaborations` | 7 | `role` (`guest`, `member`, `manager`), `status`, `abbreviation` | `user` |

Für die Zuordnung (Abschnitt 4) heisst das: Lagertag = `dayNumber`, Uhrzeit aus `start`/`end`,
Aktivitätstyp über `category.short`, Material als Freitext – die geplante Spalte `gameItemId` fehlt wie erwartet.
Die Blockbeschreibung steckt im Inhaltsbaum (`rootContentNode` → `content_nodes`); für Missionen reicht vorerst
der Titel.

### 10.5 Schreiben (getestet)

| Schritt | Anfrage | Ergebnis |
|---|---|---|
| Lager anlegen | `POST /camps` mit `title`, `shortTitle`, `motto` und eingebetteten `periods` | 201; Abschnitt und Ersteller-Rolle `manager` werden mit angelegt |
| Kategorie anlegen | `POST /categories` mit `camp`, `short`, `name`, `color`, `numberingStyle` | 201 |
| Programmblock anlegen | `POST /activities` mit `title`, `location`, `category` und eingebetteten `scheduleEntries` (`period`, `start`, `end`) | 201; Nummer «1.1» vergeben. Das Feld `camp` ist **nicht** erlaubt – das Lager ergibt sich aus der Kategorie |
| Als Gast ändern | `PATCH /camps/<id>` (`application/merge-patch+json`) | 403 – die Rechte prüft eCamp selbst |

Ein neues Lager hat **keine Kategorien**. eCamp kopiert sie normalerweise aus einer Vorlage
(`campPrototype` beim Anlegen). Für das Spiel heisst das: eine Spiel-Vorlage im Fork mit den Kategorien
anlegen, die `data/camps/category_mapping.tres` kennt, und neue Lager immer davon ableiten.

### 10.6 Folgerungen für den Adapter (Block E)

1. `ecamp_client.gd` verwendet **Bearer-Token** (aus den zwei Cookies gebaut) statt Cookies. Ein Token pro
   Spielerkonto, im Spielserver gehalten, nie an Clients geschickt. Vor Ablauf (12 h) erneuern.
2. Adressen aus dem Einstieg `/` lesen; Filter immer setzen (`campCollaborator`, `camp`, `period`).
3. Eine **Spiel-Lagervorlage** (Prototyp) mit festen Kategorie-Kürzeln ist Voraussetzung für die Zuordnung.
4. **Konten:** `POST /users` ist offen, verlangt aber reCAPTCHA und eine Aktivierung per E-Mail
   (`/users/{id}/activate`). Für pseudonyme Spielerkonten braucht der Fork einen eigenen Weg (vom Spielserver
   angelegte, sofort aktive Konten) – zusammen mit dem Einmal-Anmeldelink mit den eCamp-Entwicklern besprechen.
   Noch nicht getestet.
5. **Budget:** Im Quellcode bestätigt – kein Finanzmodul (`budget` kommt im Backend nirgends vor).
6. Für **API-Vertragstests** taugt die Probe als Ausgangspunkt: Anmelden, Lager lesen, Felder aus 10.4 prüfen.

## 11. Umsetzung Block E: spielerisch (E-036)

### 11.1 Aufbau

```
┌────────────┐ ENet ┌──────────────────────────────┐ HTTP 127.0.0.1:3180 ┌─────────────┐ Docker-Netz ┌──────────────┐
│ Godot-     │─────►│ Spielserver (Godot)          │  + X-Scoutgame-Key  │ camp-bridge │────────────►│ eCamp-API    │
│ Client     │      │ CampService → Server.ecamp   │────────────────────►│ (PHP, eigen)│             │ + PostgreSQL │
│ (Lager-    │      │   EcampStack: docker compose │                     │ schneller   │──── SQL ───►│ (unverändert)│
│  fenster)  │      │   EcampClient: HTTP          │                     │ Zugang      │             └──────────────┘
└────────────┘      └──────────────────────────────┘                     └─────────────┘
```

- **Clients sprechen nie mit eCamp.** Sie schicken Lager-Anfragen an den Spielserver (`Client.camp(…)`),
  bekommen das Ergebnis über ihren Spielerzustand (`CampState`) zurück.
- **Der Spielserver startet die Dienste** (`scripts/guilds/camp/ecamp_stack.gd`): `docker compose up -d` in
  einem eigenen Thread, danach wartet `EcampLink` auf `/health` der Brücke. Einstellungen:
  `data/balancing/ecamp.tres` (wann starten, Zeitlimits, Datum und Blockdauer für eCamp).
- **eCamp ist nur im Docker-Netz erreichbar** (kein `ports:`). Die Brücke ist nur auf `127.0.0.1` offen und
  verlangt den Schlüssel aus `server/.env` (nicht im Repository; fehlt sie, legt der Spielserver sie an).
- **Auf dem NAS** läuft auch der Spielserver in Docker. Dort startet er nichts, sondern wartet auf die Brücke im selben Docker-Netz
  ([Server auf dem NAS](../multiplayer/nas.md)).

| Datei | Aufgabe |
|---|---|
| `server/docker-compose.yml` | Dienste `ecamp-db`, `ecamp-setup` (Migrationen, JWT-Schlüssel), `api`, `camp-bridge` |
| `server/camp-bridge/bridge.php` | Spiel-Brücke: Schlüsselprüfung, Konten, Snapshot, Weiterreichen an `/api/…` |
| `scripts/guilds/camp/ecamp_link.gd` | `Server.ecamp`: Start, Status, «Lager anbieten» und «Planung speichern» |
| `scripts/guilds/camp/ecamp_stack.gd` | `.env` anlegen/lesen, `docker compose` starten/stoppen |
| `scripts/guilds/camp/ecamp_client.gd` | HTTP-Aufrufe (Brücke und eCamp-API), Anmeldung pro Spieler zwischenspeichern |
| `scripts/guilds/camp/camp_mapper.gd` | Umwandlung eCamp ↔ Spiel (reine Funktionen, ohne Netzwerk testbar) |

### 11.2 Endpunkte der Brücke

| Anfrage | Zweck |
|---|---|
| `GET /ping` | Gesundheitsprüfung für Docker (ohne Schlüssel) |
| `GET /health` | Läuft eCamp dahinter? |
| `POST /accounts/token` `{player, name}` | Pseudonymes Konto zum Spielkonto anlegen (sofort aktiv, `spieler-<hash>@scoutgame.invalid`) und anmelden → `{user, token}` |
| `GET /camps?user=/users/<id>` | Lager, in denen das Konto mitplant |
| `GET /camps/<id>/snapshot` | Ganzes Lager in einem Aufruf: Abschnitte, Kategorien, Aktivitäten, Programmblöcke (Minuten ab Abschnittsbeginn), Material (mit Aktivität), Mitplanende |
| `* /api/<pfad>` | Unverändert an die eCamp-API (Schreiben: Lager, Kategorien, Aktivitäten, Material) |

Die Brücke speichert die Zugangsdaten der pseudonymen Konten im eigenen Schema `scoutgame` der eCamp-Datenbank;
die eCamp-Tabellen werden nur gelesen – ausser beim Anlegen eines Kontos (`profile`, `user`).

### 11.3 Was im Spiel davon ankommt (spielerisch)

| Spiel | eCamp |
|---|---|
| Lagerplanungs-Tafel: «Lager aus dem Lagerplaner» | Lager, in denen das pseudonyme Konto mitplant (Snapshot → Lagervorlage) |
| «Im Lagerplaner speichern» / automatisch beim Lagerstart | Lager mit einem Abschnitt, Kategorien, Aktivitäten mit Programmblock, Materialbaustein mit Artikeln |
| Lagertag × Block (Morgen/Nachmittag/Abend) | Programmblock am Tag, Beginn = `camp_rules.slot_hours`, Dauer = `block_duration_hours` |
| Materialliste (Spiel-Gegenstände) | Materialartikel mit dem Namen des Gegenstands; zurück wird der Name wieder erkannt |
| Lager aus eCamp läuft | Kopie der Vorlage im Spielstand – läuft auch ohne eCamp zu Ende |
| Reiter «Kalender» im Lagerfenster | Kalenderansicht von eCamp (Tagesspalten, Kategorie-Farben) – ersetzt «In eCamp öffnen» |

Nicht umgesetzt (bewusst): eCamp im Browser öffnen, Einmal-Anmeldelink, Mitplanende einladen,
Checklisten, Blockinhalte (Storyboard, Notizen), Druck. Budget und Ämtli gehören dem Spielserver.

### 11.4 Betrieb

```powershell
# von Hand starten / stoppen (der Spielserver macht das sonst selbst)
docker compose -f server/docker-compose.yml -p scoutgame up -d
docker compose -f server/docker-compose.yml -p scoutgame stop
```

- Vorbereitung einmalig: eCamp **ausserhalb** des Spielordners klonen und in `server/.env` als `ECAMP_SOURCE`
  eintragen. Fehlt das Image `scoutgame-ecamp-api:devel`, baut Docker es daraus (rund eine Minute).
- Reiner Server: `Godot --headless --path . -- --server` startet die Dienste mit. Solo mit Lagerplaner:
  `-- --solo --ecamp`. Abschalten: `--no-ecamp`.
- «password authentication failed» bei `ecamp-setup`: Die `server/.env` ist neuer als die Datenbank, ihr Passwort passt nicht mehr. Die alte `.env` zurückholen, oder,
  wenn die Lager darin nicht gebraucht werden, mit `docker compose -f server/docker-compose.yml -p scoutgame down -v` neu anfangen (löscht sie).
- Der Erkundungs-Stack aus Abschnitt 10 (`sg-ecamp3-…`) wird nicht mehr gebraucht.

### 11.5 API-Vertragstests

`tests/ecamp/test_ecamp_contract.gd` prüft gegen die laufenden Dienste: Schlüsselpflicht, pseudonymes Konto,
Lager schreiben und per Snapshot gleich zurücklesen (Tage, Blöcke, Material), Aktualisieren statt doppelt
anlegen, und den ganzen Weg über `Server.ecamp` (speichern → als Angebot an der Tafel). Laufen die Dienste
nicht, meldet GUT die Tests als «ausstehend».

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/ecamp/
```

Stolpersteine beim Bau: Das eCamp-Image hat OPcache ohne Zeitstempelprüfung – die Brücke läuft deshalb mit
`opcache.enable_cli=0`, sonst wirken Änderungen erst nach einem Neustart. Leere Antworten (`204` nach DELETE)
gibt die Brücke als `200 {}` weiter, weil Godots `HTTPRequest` sie sonst als Verbindungsfehler meldet.
