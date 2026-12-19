# Kapitel 11: Umfang der ersten Version (MVP)

## 11.1 Definition

**MVP = die geschlossene PC-Alpha (Ende Phase 4).** Sie beweist die vier Kernversprechen des Spiels:

1. **Erleben:** Eine kleine, lebendige Welt mit einer berührenden Solo-Geschichte.
2. **Aufbauen:** Eigene Bauten und gemeinsame Bauprojekte, die dauerhaft bleiben.
3. **Gemeinschaft:** Abteilungen, Gruppen und ein erstes Lager.
4. **Sicherheit:** Ein kindgerechtes, faires Spiel ohne Zwang.

Alles, was diese vier Punkte nicht direkt stützt, gehört **nicht** in die erste Version.

## 11.2 Im MVP enthalten

| Bereich | Umfang |
|---|---|
| **Plattform** | Windows-PC, Tastatur/Maus + Gamepad |
| **Welt** | Lindwil (Dorf), Fuchsenwald, Pfadiheim Falkennest, Lagerwiese, Spiegelsee, Alp Sonnenegg, Schlucht – ca. 2 × 2 km |
| **Zeit & Wetter** | Tag/Nacht, 7 Wochentage mit Bedeutung, Sonne/Bewölkt/Regen/Nebel, fix Spätsommer |
| **Story** | Kapitel 1–5 (ca. 5–7 Stunden), vollständig solo spielbar |
| **Quests** | ca. 15 Nebenquests, 8 Pfadi-Missionen, 20 gute Taten im Pool, 1 Gemeinschaftsprojekt (Hängebrücke), 1 Koop-Mission |
| **NPCs** | ca. 15 benannte NPCs mit Tagesplan, NPC-Begleiter Luca & Ayla, NPC-Wolfsrudel |
| **Fähigkeiten** | Alle 10 Fähigkeiten, Stufen 1–10, je 3–4 Freischaltungen |
| **Abzeichen** | ca. 50 |
| **Wirtschaft** | Batzen, 3 Jobs, 4 Läden, ca. 80 Gegenstände, 30 Rezepte |
| **Bauen** | 15 Baupläne (Bank bis Baumhaus), persönliche Parzelle, Abteilungsgelände, Mithelfen |
| **Minispiele** | Knoten, Angeln, Kochen, Orientierungslauf, Bogenschiessen, Fotografieren |
| **Multiplayer** | Dedizierter Server (1 Welt, 8–12 Spieler), Gruppen, Tausch/Schenken |
| **Abteilungen** | Gründen/Beitreten, alle 5 Rollen, Kleingruppen, Materiallager, Kalender, Chronik, Abstimmungen |
| **Lager** | Lagerplanung mit eCamp-Fork (Oberfläche im Spiel + Browser), Budget im Spiel, Wochenendlager + Zeltlager, Lagerbauten, Lagerchronik; Solo-Lager mit Lagervorlagen der NPC-Abteilung |
| **Kommunikation** | Freier Chat (Umgebung, Gruppe, Abteilung, Privatnachrichten eingeschränkt) mit Wort-/Datenfilter und Spam-Schutz, Schnellchat, Emotes |
| **Sicherheit** | Zielgruppe ab 12, Altersgruppe statt Geburtsdatum, Melden mit Chat-Kontext, Blockieren, Stummschalten, Moderationswerkzeuge, Chatprotokoll 30 Tage, keine Personendaten |
| **Charakter** | Editor mit Grundauswahl, ca. 40 Kleidungsstücke, Krawatte, Abzeichen am Hemd |
| **Technik** | Grafikprofile Niedrig–Ultra (Forward+), Speichern mit Versionierung und Backups, Barrierefreiheits-Grundoptionen |
| **Sprache** | Deutsch (Texte bereits über Übersetzungsdateien, damit weitere Sprachen später möglich sind) |

## 11.3 Bewusst NICHT im MVP

| Nicht enthalten | Grund | Geplant für |
|---|---|---|
| Brunnstadt, Nebeltal, Gratspitz-Gipfel | Content-Aufwand | Ausbau |
| Story-Kapitel 6–7 | Bauen auf neuen Gebieten auf | Ausbau |
| Sprachchat, Welt-Chat für alle | Moderation & Jugendschutz | frühestens nach Alpha |
| Weitere Bedürfnisse (Hunger, Spass, Gemeinschaft …) | Erst Energie testen | Ausbau |
| Finanzmodul in eCamp | Fehlt im Original, Budget zuerst im Spiel | Ausbau, idealerweise upstream |
| Regionen / Kantonalverbände / Weltbund | Braucht mehrere Server mit gemeinsamer Datenbank | Phase 5 |
| Mehrere Welten / Server-Verbund | Technische Komplexität | Phase 5 |
| Spielermarkt / Auktionshaus | Wirtschaftsrisiko, Betrug | evtl. nie |
| Jahreszeitenwechsel, Schnee | Doppelter Grafikaufwand | Ausbau |
| Wanderlager, Gemeinschaftslager mehrerer Abteilungen | Baut auf Lager-System auf | Ausbau |
| Fussball, Volleyball, Seilpark, Musik-Rhythmusspiel | Freizeit-Erweiterung | Alpha-Update / Ausbau |
| Spieler-erstellte Schatzsuchen | Editor-Aufwand, Moderation | Ausbau |
| Android, Linux, macOS, Crossplay | Fokus | Phase 5+ |
| Echtgeld jeder Art | Vertrauen, Kinderschutz | Entscheidung später |
| Öffentliche Accounts mit E-Mail | Datenschutzaufwand | vor öffentlichem Start |
| Weitere Sprachen | Fokus | nach Alpha |

## 11.4 Erfolgskriterien für den MVP

- Testpersonen spielen **freiwillig über mindestens 3 Wochen** weiter.
- Mindestens **die Hälfte** der Tester spielt mehrmals gemeinsam mit anderen.
- Solo-Tester bewerten die Geschichte als «vollständig» (nicht «man braucht andere»).
- **Kein Datenverlust** während der Alpha.
- 60 FPS auf dem Referenz-PC (Mittelklasse) mit «Hoch», 30 FPS auf einem PC mit Mindestanforderung mit «Niedrig».
- Keine Meldungen von Belästigung, die das System nicht abfangen konnte.
