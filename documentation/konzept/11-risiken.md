# Kapitel 12: Grösste Risiken und Lösungsvorschläge

Bewertung: **W** = Wahrscheinlichkeit, **A** = Auswirkung (hoch / mittel / niedrig).

## 12.1 Projekt- und Spielrisiken

| # | Risiko | W | A | Lösung |
|---|---|---|---|---|
| 1 | **Umfang sprengt das Projekt** (Open World + MMO-Elemente + Aufbau + Vereinssystem ist für ein kleines Team riesig) | hoch | hoch | Strikter MVP (Kapitel 11), Phasen mit Prüfpunkten, jede neue Idee muss eine bestehende verdrängen oder in den «Später»-Stapel. Lieber 5 Systeme, die sich gut anfühlen, als 20 halbe |
| 2 | **Inhalte (3D-Modelle, Animationen, Quests) dauern viel länger als Code** | hoch | hoch | Durch den realistischen Stil (E-117) noch wichtiger: freie Scans und Fotovorlagen statt Handarbeit, Wirkung über Licht und Atmosphäre, gemeinsame Texturatlanten und ein gemeinsames Figuren-Skelett, Stil-Test vor dem Weltbau, CC0-Asset-Pakete als Grundlage (z. B. Poly Haven, ambientCG, MakeHuman – Lizenz je Paket prüfen), modulare Bausätze (ein Hausbausatz ergibt 20 Häuser), datengetriebene Quests |
| 3 | **Spiel fühlt sich leer an**, weil wenige Spieler online sind | hoch | mittel | Kleine Instanzen (8–12), lebendige NPCs, NPC-Begleiter und NPC-Abteilung, NPC-Grundbeitrag bei Gemeinschaftsprojekten, gemeinsame Treffpunkte (Gute-Tat-Brett, Lagerfeuer) |
| 4 | **Wirkt wie Lernsoftware**, Nicht-Pfadis springen ab | mittel | hoch | Lernen nur durch Anwenden, Humor, Geschichte im Vordergrund; Spieltests mit Nicht-Pfadis ab dem Vertical Slice |
| 5 | **Vereinssystem wird zur Verwaltungsarbeit** | mittel | mittel | Leitgedanke «Gemeinschaft statt Verwaltung», jede Funktion mit Spielwirkung, Vorlagen statt Formulare, Funktion streichen, wenn Tests Langeweile zeigen |
| 6 | **Motivationsloch ohne Login-Zwang** | mittel | mittel | Starke Langzeitziele (Abzeichen, Bauen, Abteilungsphasen), soziale Bindung, regelmässige kleine Inhaltsupdates statt Druckmechaniken |
| 7 | **Balancing-Fehler** (Exploits, zu schneller/langsamer Fortschritt) | hoch | mittel | Alle Werte zentral, Testskript für XP/Min., Wiederholungs-Abschwächung, kein Spielermarkt, Telemetrie in Testversionen |
| 8 | **Solo- und Gruppenspieler fühlen sich gegenseitig benachteiligt** | mittel | mittel | Regeln aus Kapitel 7 (max. ~20 % Gruppenvorteil, Solo-Varianten), gezielte Tests mit beiden Gruppen |
| 9 | **Motivationsverlust des Entwicklers** bei langer Laufzeit | mittel | hoch | Früh Spielbares, kleine sichtbare Erfolge, Phasen-Abschlüsse feiern, Community früh einbinden (Testgruppe aus Bekannten/Pfadi) |

## 12.2 Technische Risiken

| # | Risiko | W | A | Lösung |
|---|---|---|---|---|
| 10 | **Multiplayer spät eingebaut** → alles muss umgeschrieben werden | hoch (wenn ignoriert) | hoch | Netzwerk in Block B (Woche 6–8), aber schon in Block A alle Logik nach dem Muster «Anfrage → Server prüft»; Solo = lokaler Server |
| 11 | **Open World in Godot** ohne fertiges Streaming | mittel | mittel | Mittelgrosse Welt, eigene einfache Zonen-Ladelogik, MultiMesh für Vegetation, früher Stil- und Performancetest (Meilenstein M4) |
| 12 | **Schlechte Performance auf der Ziel-Hardware (Mittelklasse) und auf schwachen PCs** | mittel | hoch | Budgets ab Woche 1, Referenz-PC alle zwei Wochen, teure Effekte (SDFGI, volumetrischer Nebel) über Grafikprofile abschaltbar, Test nahe Mindestanforderung vor jedem Meilenstein (E-033); schwache PCs sind Zweitziel (E-021), Compatibility-Renderer als Rückfall (E-035) – «Niedrig» darf schlichter aussehen |
| 13 | **Spielstände gehen kaputt** nach Updates | mittel | hoch | `save_version` + Migrationsfunktionen, IDs statt Namen, atomares Schreiben, tägliche Backups, Tests mit alten Spielständen |
| 14 | **Server-Kosten und -Betrieb** wachsen | niedrig (Alpha) | mittel | Alpha auf eigenem PC oder kleinem VPS; keine kostenpflichtigen Backend-Dienste; Kosten vor jedem Ausbau neu prüfen |
| 15 | **Schummeln / manipulierte Clients** | mittel | niedrig–mittel | Server-Autorität für alle wichtigen Zustände, Plausibilitätsprüfungen; kein Wettbewerb um knappe Güter reduziert den Anreiz |
| 16 | **Abhängigkeit von Plugins** die nicht mehr gepflegt werden | niedrig | mittel | Möglichst keine Plugins; jedes Plugin im Entscheidungslog begründen; nur Open Source mit Quellcode im Repo |
| 17 | **Engine-Updates brechen das Projekt** | mittel | mittel | Version festschreiben, Updates nur auf eigenem Branch mit Tests |
| 18 | **Code wird unverständlich** – beim Vibe Coding besonders wahrscheinlich, weil schnell viel Code entsteht, den niemand Zeile für Zeile geschrieben hat | hoch | hoch | Code-Regeln (Kapitel 9.10), statische Typen, kleine Dateien, Kommentare, Dokumentation im selben Commit, pro Funktion ein Commit mit Test, KI erklärt jede grössere Funktion; regelmässig selbst kleine Änderungen von Hand machen |
| 19 | **Android-Port später schwierig**, mit dem detaillierten Look nur als eigene, stark vereinfachte Fassung möglich (E-033) | hoch | mittel | Input-Map, skalierbare UI, keine Windows-spezifischen Funktionen von Anfang an; in Phase 5 neu bewerten |

## 12.3 Rechtliche, Sicherheits- und Community-Risiken

| # | Risiko | W | A | Lösung |
|---|---|---|---|---|
| 20 | **Belästigung / Grooming gegenüber Jugendlichen** – durch den freien Chat erhöht | mittel–hoch | **sehr hoch** | Kein Welt-Chat; keine Privatnachrichten (E-081); Wort- und Datenfilter serverseitig; Melden mit Chat-Kontext; Blockieren/Stummschalten; Chatprotokoll 30 Tage für Moderation; Moderationswerkzeuge ab dem Vertical Slice. **Die grösste Lücke ist menschlich:** Meldungen müssen zeitnah gelesen werden. In der Alpha macht das der Projektinhaber, vor einem öffentlichen Start braucht es ein Moderationsteam mit klaren Abläufen |
| 21 | **Datenschutz** (Schweizer DSG, DSGVO bei EU-Spielern; Zielgruppe ab 12, Chatprotokolle) | mittel | hoch | Datensparsamkeit (Alpha: keine E-Mail, kein Alter), Chatprotokolle nach 30 Tagen löschen, Datenschutzerklärung vor öffentlichem Start, rechtlich klären, ob für 12–15-Jährige eine Einwilligung der Eltern nötig ist, Daten auf eigenen/europäischen Servern, Telemetrie nur mit Zustimmung |
| 22 | **Marken- und Namensrechte** (PBS, WOSM, WAGGGS, eCamp, Logos, Abzeichen) | mittel | hoch | Keine offiziellen Logos/Abzeichen/Namen als Spielinhalte, klarer Hinweis «keine offizielle Verbindung», fiktiver «Weltbund», Name «eCamp» nur nach Absprache mit den Entwicklern. Optional später: Kontakt zur PBS für eine mögliche Zusammenarbeit |
| 23 | **Urheberrecht bei Assets und Liedern** | mittel | hoch | Nur CC0/MIT/CC-BY, Liste in `THIRD_PARTY_LICENSES.md`, Lagerlieder nur gemeinfrei (Urheberrecht des Liedtexts *und* der Melodie geprüft) oder selbst geschrieben |
| 24 | **Spieler machen gefährliche Aktivitäten real nach** | niedrig | hoch | Freundliche Sicherheitshinweise beim ersten Mal, keine Aufforderungen zu realen Aktivitäten, keine realen Nachweise (Fotos, Standort) |
| 25 | **Toxische Abteilungen / Machtmissbrauch durch Leitungen** | mittel | mittel | Vier-Augen-Prinzip, Protokolle, Abstimmungen, Leitungswechsel bei Inaktivität, Server-Admins können eingreifen |
| 26 | **Unklare Projektlizenz** erschwert spätere Mitarbeit | mittel | mittel | Vor erstem externen Mitwirken entscheiden. Empfehlung: Code unter MIT oder GPL, eigene Grafik/Story unter CC-BY-SA oder «alle Rechte vorbehalten» – je nachdem, ob das Spiel offen oder kommerziell werden soll |

## 12.4 Risiken der eCamp-Integration

| # | Risiko | W | A | Lösung |
|---|---|---|---|---|
| 27 | **API-Änderungen im Original** brechen den Adapter beim Übernehmen von Updates | mittel | mittel | Fork-Stand pro Spielversion festlegen, API-Vertragstests, Updates auf eigenem Branch, nur eine Adapter-Stelle im Code, Absprache mit den eCamp-Entwicklern |
| 28 | **Fork driftet ab** und lässt sich nicht mehr aktualisieren | mittel | mittel | Eigene Änderungen klein und abgegrenzt halten, Erweiterungen upstream anbieten |
| 29 | **AGPL-Pflichten** übersehen | niedrig | hoch | Fork öffentlich, Quellcode-Link im Spiel, keinen eCamp-Code ins Spiel kopieren, unklare Lizenzangabe (`api/composer.json`: MIT vs. AGPL) mit den Entwicklern klären |
| 30 | **Mehr Betriebsaufwand** (PHP, PostgreSQL, Docker zusätzlich zum Godot-Server) | hoch | mittel | Docker Compose für alles, Arbeitsspeicher in Phase 3 messen, Sicherungen der eCamp-Datenbank zusammen mit den Spielständen |
| 31 | **Echte Identitäten** gelangen ins Spiel (MiData-/Google-Anmeldung im Fork) | niedrig | hoch | Externe Anmeldung, E-Mail-Versand und freie Registrierung im Fork abschalten; nur pseudonyme Konten durch den Spielserver |
| 32 | **Solo-Spiel offline** kann eCamp nicht nutzen | sicher | niedrig | Lagervorlagen aus eCamp als JSON mit dem Spiel ausliefern |

## 12.5 Die drei wichtigsten Gegenmassnahmen

1. **Klein anfangen und früh spielen lassen.** Der erste Spielspass-Test findet nach 5 Wochen statt; der Prototyp muss nach ca. 2 Monaten von anderen Menschen
   gespielt werden können.
2. **Multiplayer und Sicherheit von Anfang an mitdenken** – beides lässt sich nicht nachträglich «einbauen».
3. **Inhalte billig machen:** Stil, Bausätze und Datendateien so wählen, dass eine neue Quest in einer Stunde
   und ein neues Gebäude an einem Abend entsteht.
