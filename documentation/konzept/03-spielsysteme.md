# Kapitel 4: Übersicht über alle Spielsysteme

## 4.1 Systemkarte

Jedes System ist ein eigenes Modul mit eigenem Ordner (siehe [Technik-Kapitel](08-technik.md)).
Die Spalte «Version» zeigt, wann das System erstmals spielbar sein soll.

| # | System | Aufgabe | Version |
|---|---|---|---|
| 1 | **Charaktersteuerung** | Laufen, Rennen, Springen, Klettern (einfach), Schwimmen, Interaktion | Prototyp |
| 2 | **Kamera** | Third-Person-Kamera, Zoom, Kollision, Fotomodus | Prototyp |
| 3 | **Interaktion** | Einheitliches «Taste E: Benutzen» für NPCs, Gegenstände, Bauplätze | Prototyp |
| 4 | **Inventar & Gegenstände** | Rucksack, Truhen, Materiallager, Gegenstandsdatenbank | Prototyp |
| 5 | **Crafting** | Rezepte an Werkbank/Feuerstelle, Fähigkeits-abhängig | Prototyp |
| 6 | **Quests** | Haupt-, Neben-, Pfadi-, Tages-, Gemeinschaftsmissionen | Prototyp |
| 7 | **Dialoge** | NPC-Gespräche mit Auswahlmöglichkeiten | Prototyp |
| 8 | **NPC-Verhalten** | Tagesplan, einfache Bewegung, Reaktionen | Prototyp (einfach) |
| 9 | **Zeit & Wetter** | Spielzeit, Wochentage, Wetter, Licht | Prototyp (Zeit), Slice (Wetter) |
| 10 | **Bauen** | Baupläne, freie Platzwahl, Bau in Etappen, gemeinsames Bauen | Prototyp (einfach) |
| 11 | **Fähigkeiten & Fortschritt** | 10 Fähigkeiten, Pfadi-Erfahrung, Freischaltungen | Slice |
| 12 | **Abzeichen** | Abzeichen-Album als Langzeitziel | Slice |
| 13 | **Wirtschaft & Arbeit** | Batzen, Jobs, Läden, Preise | Slice |
| 14 | **Gute-Tat-Brett** | Freiwillige Tagesaufgaben ohne Login-Zwang | Slice |
| 15 | **Bedürfnisse (Survival-Light)** | Start nur mit Energie; erweiterbar (Hunger, Spass, Gemeinschaft …); ohne Tod und ohne Verfall offline | Slice (Energie), Ausbau (weitere) |
| 16 | **Multiplayer** | Server, Verbindung, Synchronisation, Instanzen | Spike im Prototyp, Slice |
| 17 | **Gruppen** | Spontane Gruppe (2–6) für gemeinsame Quests | Slice |
| 18 | **Abteilungen** | Vereinssystem, Rollen, Heim, Projekte, Kalender | Slice (einfach), Alpha |
| 19 | **Lager** | Lagerplanung, Lagerdurchführung, Lagerbauten | Slice (Lagerplatz), Alpha |
| 20 | **Minispiele & Freizeit** | Angeln, Knoten, Bogenschiessen, OL, Ballspiele, Musik … | Prototyp (Knoten), Slice (Knoten, Karte/OL, Kochen einfach), Alpha (6+) |
| 21 | **Kommunikation & Sicherheit** | Freier Chat mit Filtern, Schnellchat, Emotes, Melden, Blockieren, Stummschalten, Moderation | Slice |
| 22 | **Charakter-Anpassung** | Aussehen, Kleidung, Krawatte, Abzeichen am Hemd | Slice (Basis), Alpha |
| 23 | **Speichern** | Spielstände, Server-Persistenz, Versionierung | Prototyp (lokal), Alpha (Server) |
| 24 | **Benutzeroberfläche** | HUD, Menüs, Karte, Kompass, Tagebuch | durchgehend |
| 25 | **Einstellungen** | Grafikprofile, Steuerung, Audio, Barrierefreiheit | Prototyp (Basis) |

## 4.2 Wie die Systeme zusammenspielen

```
                  ┌──────────────────── Zeit & Wetter ────────────────────┐
                  │ (Bedingungen für Quests, NPC-Pläne, Jobs, Licht)      │
                  ▼                                                       ▼
   NPCs ──Dialog──► Quests ──Belohnung──► Fortschritt ──Freischaltung──► Crafting / Bauen
     ▲                │  ▲                 (XP, Fähigkeiten,               │       │
     │                │  │                  Abzeichen)                     │       │
     │         Ziele  │  │ Ereignisse                                      ▼       ▼
     │                ▼  │                                            Inventar ◄─ Ressourcen
     │           Interaktion ◄──── Charakter / Spieler ────► Wirtschaft (Batzen, Jobs, Läden)
     │                                   │
     └────── Abteilungen / Lager ◄───────┤  (gemeinsames Lager, Projekte, Rollen)
                                         │
                                  Multiplayer-Schicht
                       (Server prüft und speichert alle wichtigen Zustände)
```

**Wichtigste Regel für die Kopplung:** Systeme rufen sich nicht kreuz und quer auf. Ein System meldet
Ereignisse («Gegenstand erhalten», «NPC angesprochen», «Bau fertig») über Signale. Das Quest-System hört
zu und prüft, ob ein Questziel erfüllt ist. So kann das Inventar geändert werden, ohne das Quest-System
anzufassen – und umgekehrt.

## 4.3 Beschreibung der zentralen Systeme

### Charakter und Steuerung
- Third-Person, Tastatur+Maus und Gamepad von Anfang an (Godot *Input Map* mit benannten Aktionen wie
  `move_forward`, `interact` – nie direkt Tasten abfragen; das erleichtert später Android-Touch).
- Bewegungsarten: Gehen, Rennen (kostet keine Energie, nur Ausdauer-Animation), Springen, Schwimmen,
  **einfaches Klettern** an markierten Stellen (Kletterwand, Felsband) statt freiem Klettern – deutlich
  weniger Aufwand bei Animation und Kollision.
- Kein Fallschaden mit Todesfolge. Wer abstürzt, landet weich oder wird zum nächsten Wegpunkt gesetzt.

### Inventar
- **Rucksack** (30 Plätze, erweiterbar durch bessere Rucksäcke auf max. 45 – kosmetisch unterschiedlich,
  Plätze nur gering besser).
- **Persönliche Truhe** im Heim/der Hütte (200 Plätze), **Abteilungs-Materiallager** (gemeinsam, mit Protokoll).
- Stapelbare Materialien (z. B. Holz bis 99 pro Platz). Nichts verdirbt, nichts verschwindet offline.

### Crafting
- Rezepte sind Daten (`data/recipes/`), nicht Code. Ein Rezept nennt Zutaten, Ergebnis, benötigte Station
  (Werkbank, Feuerstelle, Nähtisch), Mindest-Fähigkeit und Dauer.
- Herstellen dauert wenige Sekunden mit kurzer Animation – **keine** langen Wartezeiten.
- Manche Rezepte haben ein kurzes optionales Minispiel (z. B. Kochen: Zutaten im richtigen Moment
  dazugeben). Gelingt es gut, gibt es eine «schöne» Variante (kosmetisch) oder etwas mehr Fähigkeits-XP –
  nie eine Strafe beim Misslingen.

### Bauen
Die sechs Schritte aus dem Briefing werden direkt abgebildet:

| Schritt | Umsetzung |
|---|---|
| 1. Projekt auswählen | Baumenü zeigt bekannte und gesperrte Baupläne (gesperrte mit Hinweis, wie man sie bekommt) |
| 2. Bauplan erhalten | Durch Quest, Fähigkeitsstufe, Kauf (Batzen) oder Abteilungsfortschritt |
| 3. Material sammeln | Materialliste mit Haken; fehlendes Material wird auf Wunsch als Ziel auf der Karte markiert |
| 4. Bauplatz finden | Überall, wo Platz ist (E-096). Platzierungsvorschau grün/rot, Raster mit Feinjustierung, Drehung in 15°-Schritten |
| 5. Bauen | Projekt wird als «Baustelle» platziert. Material wird in Etappen eingebracht (Fundament → Wände → Dach). Jede Etappe hat eine kurze Tätigkeit (Hämmern, Seil knüpfen). Andere Spieler können mithelfen |
| 6. Nutzen | Fertiges Gebäude schaltet Funktionen frei (Hütte = Schlafplatz/Schnellreise, Feuerstelle = Kochen) |

- **Gebäude verfallen nie** und werden nie zerstört, wenn jemand offline ist.
- **Drei Orte zum Bauen** (E-046, [Bauen](../gameplay/bauen.md)): Eigenheim (eines pro Spieler) und Vereinsheim
  (eines pro Abteilung) überall im Land (E-097), je in drei Stufen vom Zelt bis zum grossen Haus, Lager (nur bis zum Lagerabschluss, dann Abbau).
- **Limits:** Eigenheim-Grundstück (Grösse begrenzt, Anzahl Bauteile begrenzt, z. B. 150),
  Abteilungsgelände (z. B. 600 Bauteile). Limits stehen in einer Konfigurationsdatei.
- **Abbauen** gibt 100 % des Materials zurück – Experimentieren wird nicht bestraft.

### Arbeit und Jobs («Man muss arbeiten»)

**Designentscheidung:** «Arbeiten müssen» wird so umgesetzt, dass Arbeit die **wichtigste Quelle für Batzen**
(Spielgeld) ist – nicht, dass man ohne Arbeit verhungert oder Miete zahlen muss.
Gute Taten bringen Dankbarkeit, Ansehen und Erfahrung, aber bewusst wenig Geld. Das ist pädagogisch
stimmig: Helfen ist kein Geschäft.

- Jobs sind **kurze Schichten (5–10 Min.)** mit einem eigenen Minispiel und an Tageszeiten/Wochentage
  gebunden: Bäckerei (frühmorgens), Marktstand (Mittwoch/Samstag), Stall auf der Alp (morgens/abends),
  Bootsverleih (sonnige Tage), Sägerei, Gemeindearbeiten (Wege freischneiden).
- Jobs haben **Stufen**: Wer öfter in der Bäckerei hilft, darf später Zöpfe flechten (anderes Minispiel,
  etwas höherer Lohn, kosmetische Belohnung «Bäckerschürze»).
- Kein Arbeitszwang für Fortschritt: Wer nicht arbeiten mag, verdient langsamer Batzen durch Quests und
  den Verkauf von Handwerksgegenständen.

### Bedürfnisse (Survival-Light, erweiterbar)

**Start mit einem Wert:** In Vertical Slice und Alpha gibt es nur das Bedürfnis **Energie**. So bleibt das
Spiel am Anfang einfach.

**Später erweiterbar wie bei Lebenssimulationen:** Das System wird von Anfang an als allgemeines
**Bedürfnis-System** gebaut. Jedes Bedürfnis ist eine Datendatei (`data/needs/`, Ressource `NeedData`) mit
Name, Symbol, Abnahme pro aktiver Minute, Schwellenwerten und Wirkungen. Ein neues Bedürfnis = neue
Datei + eventuell eine kleine Wirkungsfunktion, ohne das bestehende System umzubauen.

| Mögliche spätere Bedürfnisse | Wird erfüllt durch | Wirkung bei niedrigem Wert |
|---|---|---|
| Hunger | Essen, gemeinsam kochen | Energie regeneriert langsamer |
| Hygiene | Waschen am Brunnen, Schwimmen im See | Kleine Stimmungs-Abnahme, Fliegen-Effekt (humorvoll) |
| Spass | Minispiele, Freizeitaktivitäten | Stimmung sinkt |
| Gemeinschaft | Zeit mit anderen Spielern oder NPCs, Lagerfeuer | Stimmung sinkt |
| Komfort | Schlafen im Zelt/in der Hütte, Sitzplätze | Rasten wirkt schwächer |

Aus allen Bedürfnissen ergibt sich eine **Stimmung** (Gesichtsausdruck, Animationen, kleine Komfort-Boni).

**Feste Regeln, auch nach einer Erweiterung:** kein Tod, keine Ohnmacht, kein Gegenstandsverlust,
**keine Abnahme offline**, Wirkungen nur mild. Ein Einstellungs-Schalter «Entspannt» schaltet alle
Bedürfnisse ausser Energie ab, ohne Belohnungsnachteil. Ob weitere Bedürfnisse Spass machen oder nerven,
wird in Spieltests geprüft, bevor sie fest ins Spiel kommen.

**Energie im Detail:**

- Energie (0–100) sinkt langsam bei körperlichen Tätigkeiten (Bauen, Holzhacken, Wandern bergauf).
- Bei wenig Energie: langsameres Rennen, Bauen dauert etwas länger, Hinweis «Zeit für eine Pause!».
  **Nie** Tod, Ohnmacht oder Verlust von Gegenständen.
- Auffüllen durch Essen (selbst gekocht = mehr Energie und kleiner Bonus) und Rasten am Lagerfeuer.
- Regen ohne Regenjacke: «nass» → Energie sinkt etwas schneller, bis man sich am Feuer wärmt.
- **Offline sinkt nichts.** Wer nach zwei Wochen zurückkehrt, hat dieselbe Energie wie beim Ausloggen.

### Fähigkeiten und Fortschritt
Siehe [Kapitel 8](07-belohnung-fortschritt-ressourcen.md). Kurz: 10 Fähigkeiten (Naturkenntnisse,
Orientierung, Handwerk, Kreativität, Teamfähigkeit, Kochen, Erste Hilfe, Überleben in der Natur,
Organisation, Baukunst) mit je 10 Stufen. Sie schalten **Inhalte** frei, keine Überlegenheit.

### Minispiele und Freizeit

Freizeitaktivitäten sind wichtige Inhalte, keine Beigabe. Sie sollen auch ohne Belohnung Spass machen.

| Aktivität | Mechanik (kurz) | Solo | Gemeinsam | Version |
|---|---|---|---|---|
| **Knoten** | Seil-Puzzle: Seilende mit Maus/Stick in der richtigen Reihenfolge führen | ✔ | Wettknoten | Prototyp |
| **Angeln** | Wurf, Biss abwarten, Spannung halten; Fischarten nach Tageszeit/Wetter | ✔ | nebeneinander | Alpha |
| **Kochen** | Rezept-Rhythmusspiel am Feuer (einfache Version im Lager-Durchstich) | ✔ | gemeinsames Kochen (je eine Aufgabe) | Slice (einfach), Alpha |
| **Orientierungslauf** | Posten mit Karte und Kompass finden, Zeit messen, Bestzeiten | ✔ | Staffel | Slice |
| **Bogenschiessen** | Zielscheibe, Wind, Punkte – nur auf Scheiben | ✔ | Turnier | Alpha |
| **Schatzsuche** | Rätselhinweise, Koordinaten; Spieler können eigene Schatzsuchen auslegen | ✔ | ✔ | Alpha |
| **Lagerfeuer & Musik** | Rhythmus-Spiel mit Gitarre/Mundharmonika; Lieder (gemeinfrei oder selbst komponiert) | ✔ | gemeinsames Singen | Alpha |
| **Fotografieren** | Fotomodus, Foto-Album, Tierbeobachtungs-Aufträge | ✔ | Fotowettbewerb | Alpha |
| **Schwimmen & Kanu** | Freies Schwimmen, Kanu-Rundkurs am See | ✔ | Kanu zu zweit | Alpha |
| **Fussball / Volleyball** | Einfache Physik, kleine Teams | – | ✔ | Alpha |
| **Geländespiele** | Schmuggler und Zöllner, Fahnenraub, Nachtüberfall ([Kapitel 13](12-action-und-events.md#133-geländespiele)) | ✔ (gegen Figuren) | ✔ | Fangtest, dann Alpha |
| **Seilpark / Klettergarten** | Parcours mit markierten Kletterstellen | ✔ | Wettlauf | Ausbau |
| **Eigene Wettbewerbe** | Vorlage: Disziplin wählen, Start/Ziel setzen, Rangliste | – | ✔ | Ausbau |

### Multiplayer und soziale Interaktion

- **Welt-Instanzen** mit 8–12 Spielern (Startwert, wird in Lasttests überprüft).
- **Vereinsheim in der offenen Welt:** Das Heim einer Abteilung steht irgendwo im Land und ist für alle sichtbar;
  bauen dürfen dort nur die Mitglieder (E-046, ersetzt die frühere Idee einer eigenen Abteilungs-Instanz).
- **Spontane Gruppe:** Einladen per Klick auf einen Spieler → gemeinsame Quests, geteilte Questziele,
  Gruppenmarker auf der Karte.
- **Austausch:** Gegenstände direkt schenken/tauschen (beide bestätigen). **Kein Auktionshaus**
  und kein Spielermarkt in der Alpha – das verhindert Wirtschaftsprobleme, Echtgeldhandel und Betrug.
- **Gemeinsames Bauen:** Jeder kann an einer Baustelle mithelfen, wenn der Besitzer das erlaubt
  (Einstellung: niemand / Gruppe / Abteilung / alle).
- **Events:** Abteilungen und Spieler können Termine im Kalender eintragen (Lagerfeuerabend, Turnier). Dazu kommen die Feste im Jahr
  (Ostern, 1. August, Winter), siehe [Kapitel 13](12-action-und-events.md#137-die-drei-feste).
- **Bestenlisten** gibt es nur auf dem eigenen Server, und man kann sie für sich abschalten (E-173).

### Kommunikation und Sicherheit (Zielgruppe ab 12 Jahren)

Das Spiel hat von Anfang an einen **freien Text-Chat**, ergänzt durch **Schnellchat** (vorgefertigte Sätze
wie «Hallo!», «Brauchst du Hilfe?», «Danke!», «Folge mir») und **Emotes** (Winken, Pfadigruss, Daumen hoch,
Tanzen). Der Schnellchat bleibt nützlich für Gamepad-Spieler und Spieler, die nicht tippen möchten.

**Chat-Kanäle**

| Kanal | Wer liest mit | Standard |
|---|---|---|
| Umgebung | Spieler im Umkreis von ca. 30 m | an |
| Gruppe | Mitglieder der aktuellen Spielgruppe | an |
| Abteilung / Kleingruppe | Mitglieder der Abteilung bzw. Kleingruppe | an |
| Privatnachricht | Zurückgestellt, bis Moderation ansteht (E-081) | – |
| Welt (alle auf dem Server) | – | **nicht vorhanden** (schwer zu moderieren, wenig Nutzen bei 12 Spielern) |

**Schutzmassnahmen im Chat (alle Nachrichten laufen über den Server)**

| Massnahme | Umsetzung |
|---|---|
| Wortfilter | Bearbeitbare Wortlisten in `data/safety/` (Deutsch, Schweizerdeutsch, später weitere Sprachen); Treffer werden durch Sternchen ersetzt |
| Filter für persönliche Daten | Telefonnummern, E-Mail-Adressen, Links, Social-Media-Namen und Adressmuster werden blockiert; Hinweis an den Absender: «Teile keine persönlichen Daten» |
| Spam-Schutz | Max. Länge 200 Zeichen, max. 5 Nachrichten pro 10 Sekunden, Wiederholungen werden zusammengefasst |
| Neue Spieler | Freier Chat erst nach dem Einstiegs-Tutorial (ca. 15 Min.); vorher nur Schnellchat |
| Einstellungen | Jeder Kanal einzeln abschaltbar, «nur Schnellchat»-Modus, Filter nicht abschaltbar |
| Melden | Meldung enthält automatisch die letzten 50 Chatnachrichten des Kanals als Kontext |
| Protokoll | Chatnachrichten werden 30 Tage auf dem Server gespeichert (nur für Meldungen/Moderation), danach gelöscht. Steht in der Datenschutzerklärung |
| Moderation | Moderationsliste für Meldungen, Werkzeuge: verwarnen, Chat sperren (Stunden/Tage), Konto sperren. In der Alpha moderiert der Projektinhaber selbst |

**Alter:** Zielgruppe ab 12 Jahren. Das Spiel fragt weder Alter noch Altersgruppe ab, für alle gelten dieselben
Einstellungen (E-081). Vor einem öffentlichen Start muss rechtlich geklärt werden, ob für 12–15-Jährige
eine Einwilligung der Eltern nötig ist (Schweizer DSG, DSGVO bei Spielern aus der EU).

Weitere Grundfunktionen ab dem ersten Multiplayer-Test:

| Funktion | Beschreibung |
|---|---|
| **Melden** | Jeder Spieler kann gemeldet werden (Grund wählen). Meldung enthält automatisch die letzten Ereignisse |
| **Blockieren** | Blockierte Spieler sehen/hören einen nicht mehr und können nicht einladen oder tauschen |
| **Stummschalten** | Chat, Schnellchat und Emotes einer Person ausblenden |
| **Persönlicher Abstand** | Andere Spieler können einem nicht «auf die Pelle rücken» (optional einschaltbar) |
| **Keine echten Daten** | Nur Spielername und Pfadiname sichtbar. Kein Wohnort, kein echter Name, kein Alter öffentlich |
| **Moderation** | Abteilungsleitungen können Mitglieder entfernen; Server-Admins können Spieler sperren |
| **Keine realen Nachweise** | Gute Taten finden im Spiel statt. Keine Fotos, Standorte oder Belege aus dem echten Leben |

### Charakter-Anpassung
Körper, Gesicht, Hautton, Frisur, Kleidung (Wanderhose, Pfadihemd, Pulli, Regenjacke), Hüte, Rucksäcke,
**Krawatte** (Halstuch) mit frei gestaltbaren Farben der eigenen Abteilung, Abzeichen am Hemd, Accessoires.
Alles kosmetisch. Kleidungsstücke sind modular (Oberteil/Unterteil/Kopf/Rücken), damit sie effizient
kombiniert und später leicht neue hinzugefügt werden können.

### Barrierefreiheit (von Beginn an mitgedacht)
- Untertitel für alles, gross skalierbare Schrift, farbenblind-freundliche Markierungen (Form + Farbe).
- Minispiele mit «Entspannt»-Modus (langsamer, grösseres Zeitfenster) ohne Belohnungsnachteil.
- Tasten frei belegbar, Haltetasten wahlweise als Umschalter.
- Dies ist zugleich die spielerische Umsetzung der **inklusiven Pfadi-Idee**: Jede Aktivität hat einen Weg,
  wie alle mitmachen können.
