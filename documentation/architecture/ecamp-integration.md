# eCamp-Integration: Lagerplanung mit einem eCamp-Fork

Stand: Konzept (Dezember 2026). Grundlage: öffentliches Repository <https://github.com/ecamp/ecamp3>
(Standard-Branch `devel`).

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
OpenAPI-Dokumentation unter `/api`. Anmeldung per E-Mail/Passwort mit JWT (Cookies), zusätzlich
OAuth (MiData der PBS, Google).

**Nicht vorhanden:** Ein Budget- bzw. Finanzmodul wurde im Backend nicht gefunden.

## 3. Architektur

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
Godot-Server allein. Das wird beim Lasttest in Phase 3 gemessen und bei der Serverwahl berücksichtigt.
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
