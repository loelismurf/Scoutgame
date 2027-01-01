# Dokumentation – Übersicht

Alle Dokumente sind auf Deutsch geschrieben. Technische Begriffe und Code-Bezeichnungen bleiben Englisch.

## Gesamtkonzept (Phase 1)

Das Gesamtkonzept ist in Kapitel aufgeteilt, damit einzelne Teile unabhängig bearbeitet werden können.
Die Reihenfolge entspricht dem ursprünglichen Auftrag.

| Nr. | Kapitel | Datei |
|---|---|---|
| 0 | Kurzfassung und wichtigste Designentscheidungen | [konzept/00-kurzfassung.md](konzept/00-kurzfassung.md) |
| 1–2 | Spielnamen und Spielerlebnis | [konzept/01-name-und-spielerlebnis.md](konzept/01-name-und-spielerlebnis.md) |
| 3 | Geschichte und Setting der Spielwelt | [konzept/02-welt-und-geschichte.md](konzept/02-welt-und-geschichte.md) |
| 4 | Übersicht aller Spielsysteme | [konzept/03-spielsysteme.md](konzept/03-spielsysteme.md) |
| 5 | Vereins- und Abteilungssystem (inkl. Lager) | [konzept/04-vereinssystem.md](konzept/04-vereinssystem.md) |
| 6 | Quest-System mit Beispielen | [konzept/05-quest-system.md](konzept/05-quest-system.md) |
| 7 | Balancing Solo und Multiplayer | [konzept/06-balancing.md](konzept/06-balancing.md) |
| 8 | Belohnungen, Fortschritt, Ressourcen | [konzept/07-belohnung-fortschritt-ressourcen.md](konzept/07-belohnung-fortschritt-ressourcen.md) |
| 9 | Technische Empfehlung und Engine | [konzept/08-technik.md](konzept/08-technik.md) |
| 10 | Entwicklungsplan bis zur PC-Alpha | [konzept/09-entwicklungsplan.md](konzept/09-entwicklungsplan.md) |
| 11 | Umfang der ersten Version (MVP) | [konzept/10-mvp.md](konzept/10-mvp.md) |
| 12 | Risiken und Lösungen | [konzept/11-risiken.md](konzept/11-risiken.md) |
| 13 | Action, Wettkampf und Events | [konzept/12-action-und-events.md](konzept/12-action-und-events.md) |

## Weitere Ordner

| Ordner | Inhalt | Ab Phase |
|---|---|---|
| `architecture/` | [Entscheidungslog](architecture/entscheidungen.md), [eCamp-Integration](architecture/ecamp-integration.md), [Persistenzmodell](architecture/persistenz.md), [Produktionsstandards](architecture/produktionsstandards.md), [Farbpalette](architecture/farbpalette.md), [Welt und Zonen](architecture/welt-und-zonen.md), [Grafikprofile](architecture/grafikprofile.md), [Übersetzungen](architecture/uebersetzungen.md) | 1 |
| `spieltests/` | [Prüfplan](spieltests/pruefplan.md) mit allen Aufgaben und Interaktionen zum Abhaken, [Ablauf](spieltests/README.md) und Protokolle der Spielspass-Tests, [Test auf schwachem PC](spieltests/schwacher-pc.md), [Lasttest](spieltests/lasttest.md) | 2 |
| `grafik/` | [Copilot-Auftrag: Bilder für alle Spielobjekte](grafik/copilot-auftrag-objekte.md) – Objektliste, Bild-Prompts für Copilot, Übergabe an Claude Code; Bilder ablegen in `grafik/bilder/`. [Modelle mit Blender erstellen](grafik/modelle-erstellen.md) – Blender-Skripte, Export, Import, Prüfung. [Umgebung ab «Hoch»](grafik/ultra-umgebung.md), [Licht](grafik/licht.md), [Effekte](grafik/effekte.md), [2D-Grafik](grafik/2d-grafik.md) | 2 |
| `tutorials/` | Anleitungen, z. B. [Git-Grundlagen](tutorials/git-grundlagen.md), [Tests schreiben](tutorials/tests-schreiben.md), [Testwelt](tutorials/testwelt.md), [PC-Version bauen](tutorials/pc-version.md), [Android-App bauen und messen](tutorials/android-app.md); später: neue Quest/NPC/Gegenstand/Gebäude erstellen | 1 |
| `gameplay/` | Alle Spielsysteme, siehe [unten](#spielsysteme) | 2 |
| `multiplayer/` | [Netzwerk](multiplayer/netzwerk.md): zusammen spielen und lokal testen; [Der Server](multiplayer/dauerbetrieb.md): eigene exe und Dauerbetrieb; [Server auf dem NAS](multiplayer/nas.md): mit eCamp in Docker; [Plan für den Server-Betrieb](multiplayer/server-moderation-plan.md) | 2 |
| `uebergaben/` | Technische Übergabe am Ende jeder Phase | 2 |

Was wann gebaut wurde: [Arbeitsliste](../entwicklung.md), ältere Einträge im [Protokoll bis 28. Dezember 2026](protokoll-bis-2026-12-28.md).

## Spielsysteme

| Thema | Dokumente (`gameplay/`) |
|---|---|
| Grundlage | [Sammeln, Rucksack, Quests, Herstellen](gameplay/sammeln-quests-crafting-bauen.md), [Bewegung, Kamera und Interaktion](gameplay/bewegung-kamera-interaktion.md), [Alltagssysteme](gameplay/alltagssysteme.md) (Zeit, Wetter, Läden, Jobs), [Ressourcen abbauen](gameplay/ressourcen-abbauen.md) |
| Geschichte | [Ablauf](gameplay/storyline-ablauf.md) (was man tut), [Technik](gameplay/hauptgeschichte.md), [Endlose Geschichte](gameplay/endlose-geschichte.md), [Einstieg](gameplay/einstieg.md) |
| Pfadi | [Ausbildung und Kurse](gameplay/ausbildung-und-kurse.md), [Abzeichen und Etappen](gameplay/abzeichen.md), [Lager](gameplay/lager.md), [Abteilungen](gameplay/abteilungen.md) |
| Bauen | [Bauen](gameplay/bauen.md) (wo, was, Bauprojekte), [Heime](gameplay/heime.md) (Eigenheim und Pfadiheim) |
| Zusammen spielen | [Gruppenquests und Begleiter](gameplay/gruppenquests.md), [Schenken und Tauschen](gameplay/schenken-und-tauschen.md), [Chat](gameplay/chat-und-moderation.md) |
| Freizeit | [Minispiele](gameplay/minispiele.md), [Lieder importieren](gameplay/lieder-importieren.md), [Reiten](gameplay/reiten.md), [Kanu](gameplay/kanu.md), [Schwimmen und Tauchen](gameplay/schwimmen-und-tauchen.md), [Fotografieren](gameplay/fotografieren.md), [Streiche](gameplay/streiche.md), [Fangtest](gameplay/fangtest.md) (nur Testwelt) |
| Welt | [Tiere](gameplay/tiere.md), [Bauernhof](gameplay/bauernhof.md), [Orientierung](gameplay/orientierung.md), [Geräusche](gameplay/geraeusche.md), [Stimmen](gameplay/stimmen.md) |
| Figur und Bedienung | [Aussehen](gameplay/aussehen.md), [Touch-Steuerung](gameplay/touch-steuerung.md), [Bedienungshilfen und Rückmeldung](gameplay/bedienungshilfen.md) |

## Regeln für die Dokumentation

1. Wer ein Spielsystem ändert, aktualisiert die zugehörige Dokumentation im **gleichen Commit**.
2. Wichtige technische Entscheidungen kommen ins [Entscheidungslog](architecture/entscheidungen.md).
3. Konzeptkapitel sind lebende Dokumente: Wird im Test etwas anders entschieden, wird das Kapitel angepasst
   (nicht nur der Code).
