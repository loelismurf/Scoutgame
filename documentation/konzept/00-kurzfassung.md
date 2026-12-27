# Kurzfassung des Gesamtkonzepts

**Arbeitstitel:** *Scoutgame – Abenteuer im Tannental* (finaler Name vor Veröffentlichung, siehe Kapitel 1)
**Genre:** Kooperatives Open-World-Abenteuer mit Aufbau-, Lebenssimulations- und Vereinselementen
**Plattform (erste Version):** Windows-PC · **Engine:** Godot 4.x mit GDScript
**Zielgruppe:** ab 12 Jahren, Pfadis und Nicht-Pfadis
**Spieler:** Solo vollständig spielbar · Multiplayer mit 8–12 Spielern pro Welt-Instanz
**Entwicklung:** grösstenteils Vibe Coding mit KI; der Code bleibt trotzdem für Menschen lesbar und dokumentiert

> Du kommst in ein verschlafenes Schweizer Tal, öffnest ein verlassenes Pfadiheim wieder und baust –
> alleine oder mit Freunden – eine Gemeinschaft auf, die das ganze Tal verändert.

## Die wichtigsten Designentscheidungen

| # | Entscheidung | Warum | Status | Kapitel |
|---|---|---|---|---|
| 1 | **Freier Chat ab dem Vertical Slice**, mit Kanälen, serverseitigen Wort- und Datenfiltern, Spam-Schutz, Melden mit Kontext, Moderation; kein Welt-Chat; vorerst keine Privatnachrichten (E-081) | Kommunikation ist zentral für Gemeinschaft; Schutz für Zielgruppe ab 12 | entschieden | [4](03-spielsysteme.md) |
| 2 | **Bedürfnis-System** mit zuerst nur «Energie», später erweiterbar (Hunger, Spass, Gemeinschaft …) wie in Lebenssimulationen; kein Tod, kein Verfall offline | Einfach starten, später ausbauen | entschieden | [4](03-spielsysteme.md) |
| 3 | **«Man muss arbeiten» = Arbeit ist die Hauptquelle für Spielgeld** – keine Miete, kein Verhungern | Alltag als Spielinhalt, ohne Zwang; gute Taten bleiben unbezahlt | vorgeschlagen | [4](03-spielsysteme.md) |
| 4 | **Stufen auf zwei Ebenen:** Spieler wählen Pfadi-/Pio-/Roverstufe; Biber, Wölfe und inklusive Gruppe sind NPC-Gruppen, die Spieler **leiten** | Keine Altersabfrage nötig; Leitungserlebnis als Spielinhalt | **bestätigt** | [5](04-vereinssystem.md) |
| 5 | **Lagerplanung mit einem eCamp-Fork**, den der Spielserver über die API ansteuert; Lagervorlagen für Solo/offline | Ausgereifte Planung, echter Lerneffekt, Updates vom Original | entschieden | [5](04-vereinssystem.md), [eCamp-Integration](../architecture/ecamp-integration.md) |
| 6 | **Story-Instanzen statt Phasing** | Einfacher zu bauen und zu testen | vorgeschlagen | [3](02-welt-und-geschichte.md) |
| 7 | **Gute Taten bleiben hängen** (max. 6), keine Streaks | Kein Login-Zwang | vorgeschlagen | [6](05-quest-system.md) |
| 8 | **Gruppenvorteil max. ~20 %**, Solo-Varianten mit NPC-Begleitern | Solo-Fairness | vorgeschlagen | [7](06-balancing.md) |
| 9 | **Fähigkeiten schalten Inhalte frei, keine Prozentboni** | Zeitaufwand macht niemanden «wertvoller» | vorgeschlagen | [8](07-belohnung-fortschritt-ressourcen.md) |
| 10 | **Kein Spielermarkt, keine Premium-Währung, keine Lootboxen** | Inflation, Betrug, Jugendschutz | vorgeschlagen | [8](07-belohnung-fortschritt-ressourcen.md) |
| 11 | **Persönliche Sammelpunkte** | Keine Konkurrenz um Ressourcen | vorgeschlagen | [8](07-belohnung-fortschritt-ressourcen.md) |
| 12 | **Godot statt Unity**, obwohl Unity-Kosten kein Hindernis wären | Szenen und Daten als Text → ideal für Vibe Coding und Git | **bestätigt** | [9](08-technik.md) |
| 13 | **Solo-Spiel = lokaler Server** mit derselben Spiellogik | Multiplayer nicht nachträglich anflanschen | vorgeschlagen | [9](08-technik.md) |
| 14 | **Mittelgrosse Zonen-Welt** (MVP ca. 2 × 2 km) | Machbar in Godot, mit Inhalten füllbar | vorgeschlagen | [9](08-technik.md) |
| 15 | **Detailliert-stilisierter Look** (Richtung Valheim / Breath of the Wild) mit Texturen, Animationen und starkem Licht; Menschen, Haus-Oberflächen und die Natur in Ultra realistisch (E-100, E-115), verbindliche [Produktionsstandards](../architecture/produktionsstandards.md) | Wirkung durch Licht und Atmosphäre statt Detailmenge, für ein kleines Team erreichbar | **entschieden** | [9](08-technik.md) |
| 16 | **Journal-basierte Persistenz** mit IDs, Besitzrechten und Transaktionen | Kein Verlust von Gegenständen bei Abstürzen, Bauprojekte rekonstruierbar | vorgeschlagen | [Persistenzmodell](../architecture/persistenz.md) |
| 17 | **Spielspass-Tests** mit 5 fremden Personen nach Block A und D | Spass lässt sich nicht im Konzept beweisen | vorgeschlagen | [10](09-entwicklungsplan.md) |
| 18 | **Lager-Durchstich** mit lokaler Vorlage, bevor eCamp angebunden wird | Ein Lager muss funktionieren, bevor die Planung ausgebaut wird | vorgeschlagen | [10](09-entwicklungsplan.md) |
| 19 | **Ziel-Hardware Mittelklasse-PC**, nur Forward+-Renderer; schwache PCs sind nicht mehr der Fokus | Nötig für den gewünschten Look | **entschieden** | [9](08-technik.md) |

## Kernzahlen

| | |
|---|---|
| Spieltag | 48 Echtminuten, 7 Wochentage mit Bedeutung |
| XP-Ziel | 4–5 XP pro Minute; kurz 30 / mittel 60 / gross 100 XP |
| Fähigkeiten | 10, je Stufe 1–10, alle auf 10 nach ca. 100 Std. |
| Grösste persönliche Baute | ≤ 2,5 Std. Aufwand solo |
| Welt-Instanz | 8–12 Spieler (Startwert) |
| Weg zur Alpha | 55 Arbeitswochen à 10–15 Std. mit Vibe Coding ≈ 13 Monate, mit Puffer 13–15 Monate |
| Reihenfolge | A Spielspass → B Technik → C Pfadi-Identität → D Gemeinschaft → E eCamp-Lagerplanung |
| Boni | Sozialboni (Team + Mentoring) addiert, höchstens +25 % |

## Entscheidungen und offene Punkte

| Thema | Stand |
|---|---|
| Spielname | Arbeitstitel «Scoutgame»; finaler Name vor Veröffentlichung |
| Mindestalter | 12 Jahre |
| Engine | Godot 4.x mit GDScript (bestätigt); genaue Version zu Beginn von Phase 2 |
| Projektlizenz | offen. Hinweis: Der eCamp-Fork muss wegen AGPL Open Source sein, das Spiel selbst nicht |
| Team | Hauptsächlich Vibe Coding mit KI; Hilfe für 3D-Modelle, Texte und Musik offen |
| Gespräch mit eCamp-Entwicklern | Themen: API-Stabilität, Einmal-Anmeldelink, Feld für Spiel-Gegenstände, Finanzmodul, Lizenzangabe in `api/composer.json`, Nutzung des Namens |
