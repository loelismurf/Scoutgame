# Prüfplan: alles, was man im Spiel tun kann

Stand: 2026-12-26. Liste zum Abhaken für die Prüfung von Hand. Quelle sind die Spieldaten (`data/`), die Szenen und die
Doku. Der Plan selbst ist nicht durchgespielt: Was nicht wie erwartet läuft, kann ein Fehler im Spiel oder im Plan sein.

**So geht es:** Schritt ausführen, mit «Erwartet» vergleichen, ☐ durch ✅ (gut), ❌ (Fehler) oder ➖ (nicht geprüft) ersetzen.
Bei ❌ kurz notieren, was passiert ist. Der Link in der Spalte «Doku» erklärt die Funktion.

## Vorbereitung

**Eigener Spielstand für die Prüfung.** Im Projektordner starten. Profil und Spielstand sind getrennt von deinem echten Spiel und bleiben
beim nächsten Start erhalten. Für einen neuen Anfang überall `pruefplan` durch z. B. `pruefplan2` ersetzen:

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64.exe" --path . -- --profile=pruefplan --save-dir=user://pruefplan
```

**Sammelstellen sofort nachfüllen:** Dieselbe Prüfung im Spieltest-Modus fortsetzen. Er startet direkt allein, **F9** füllt alles nach:

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64.exe" --path . -- --spieltest --profile=pruefplan --save-dir=user://pruefplan
```

**Zwei Personen auf einem Rechner** (für Teil Q und R): Zuerst den Host mit deinem Prüf-Spielstand starten, dann den Gast. Der Gast beginnt
bei null und hat freien Chat erst nach Aufgabe 1.2.

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64.exe" --path . -- --host --profile=pruefplan --save-dir=user://pruefplan
```

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64.exe" --path . -- --join=127.0.0.1 --name=Dachs --profile=pruefgast
```

**Zeit und Wetter abwarten dauert lange:** Ein Spieltag hat 48 Minuten, die Woche beginnt am Montag um 8 Uhr. Zum Prüfen darfst du vorübergehend
ändern (danach zurücksetzen, nicht einchecken):

| Für | Datei | Wert |
|---|---|---|
| Mittwoch, Samstag, Nacht | `data/balancing/time.tres` | `real_minutes_per_day` kleiner, z. B. 6 |
| Nebel, Regen | `data/weather/nebel.tres`, `data/weather/regen.tres` | `weight` viel grösser, z. B. 100 |

**Empfohlene Reihenfolge:** A bis C, dann die Hauptgeschichte (E). Die übrigen Teile unterwegs prüfen, sobald sie frei sind: Knotenkunde nach
Kapitel 1, Abteilung nach Kapitel 1, Dörfer nach 3.3. Q und R am Schluss.

## Übersicht

| Teil | Inhalt | Punkte | Geprüft am | Ergebnis |
|---|---|---|---|---|
| A | [Start, Menüs und Einstellungen](#a-start-menüs-und-einstellungen) | 14 | | |
| B | [Bewegung, Kamera und Wasser](#b-bewegung-kamera-und-wasser) | 8 | | |
| C | [Anzeige, Karte und Fenster](#c-anzeige-karte-und-fenster) | 9 | | |
| D | [Sammeln und Abbauen](#d-sammeln-und-abbauen) | 16 | | |
| E | [Hauptgeschichte](#e-hauptgeschichte) | 39 | | |
| F | [Nebenaufgaben](#f-nebenaufgaben) | 31 | | |
| G | [Gute Taten (Gute-Tat-Brett)](#g-gute-taten-gute-tat-brett) | 11 | | |
| H | [Jobs](#h-jobs) | 6 | | |
| I | [Herstellen und Kochen](#i-herstellen-und-kochen) | 25 | | |
| J | [Bauen](#j-bauen) | 19 | | |
| K | [Minispiele](#k-minispiele) | 24 | | |
| L | [Läden, Energie und Truhe](#l-läden-energie-und-truhe) | 12 | | |
| M | [Entdecken und Tiere](#m-entdecken-und-tiere) | 24 | | |
| N | [Zeit, Wetter und Leute](#n-zeit-wetter-und-leute) | 13 | | |
| O | [Dörfer, Eigenheim und Pfadiheim](#o-dörfer-eigenheim-und-pfadiheim) | 28 | | |
| P | [Lager](#p-lager) | 22 | | |
| Q | [Abteilung](#q-abteilung) | 11 | | |
| R | [Mehrspieler, Gruppe und Chat](#r-mehrspieler-gruppe-und-chat) | 16 | | |
| S | [Abzeichen und Fortschritt](#s-abzeichen-und-fortschritt) | 29 | | |
| T | [Speichern](#t-speichern) | 3 | | |
| U | [Neu nach Spieltest 1](#u-neu-nach-spieltest-1) | 14 | | |
| V | [Frei bauen und lagern](#v-frei-bauen-und-lagern) | 7 | | |
| W | [Reiten und Ställe](#w-reiten-und-ställe) | 12 | | |
| X | [Kanu, Fotos, Bedienungshilfen und Abteilungen](#x-kanu-fotos-bedienungshilfen-und-abteilungen) | 20 | | |
| | **Total** | **413** | | |

## A. Start, Menüs und Einstellungen

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| A1 | Spiel zum ersten Mal starten | Startmenü mit «Abenteuer beginnen», «Gemeinsam spielen», «Einstellungen», «Beenden» | [Einstieg](../gameplay/einstieg.md#so-funktioniert-es) | ✅ | |
| A2 | «Abenteuer beginnen»: «Gestalte deine Figur» durchgehen (Name und Stufe, Körper, Gesicht, Haare, Kleider) | Fünf Schritte, Vorschau ändert sich sofort, «Zurück» und «Weiter» gehen, «Zufällig» würfelt | [Gestalte deine Figur](../gameplay/aussehen.md#gestalte-deine-figur) | ☐ | |
| A3 | Alle 5 Uniformen anwählen | Wolf türkisblau, Pfadi beige, Pio beige und rot, Rover grün | [Uniform](../gameplay/aussehen.md#uniform-der-stufe-e-086) | ☐ | |
| A4 | «Fertig» drücken | Ladebild mit Balken und Tipps, bis die Landschaft steht | [Einstieg](../gameplay/einstieg.md#so-funktioniert-es) | ☐ | |
| A5 | Einleitung ansehen (zweiter Durchgang: mit einer Taste überspringen) | Drei Kamerafahrten mit je einem Satz, danach steht die Figur am Bahnhof | [Einstieg](../gameplay/einstieg.md#so-funktioniert-es) | ☐ | |
| A6 | Tastenhinweise befolgen (gehen, rennen, springen …) | Immer nur ein Hinweis; er verschwindet, sobald man die Taste benutzt hat | [Einstieg](../gameplay/einstieg.md#so-funktioniert-es) | ☐ | |
| A7 | F1 | Alle Tasten werden angezeigt | [Einstieg](../gameplay/einstieg.md#so-funktioniert-es) | ☐ | |
| A8 | Esc | Pausenmenü mit Weiterspielen, Pfadi-Pass, Aussehen, Grafik, Ton, Steuerung, Beenden | [Rückmeldung](../gameplay/sammeln-quests-crafting-bauen.md#rückmeldung-damit-sich-sammeln-und-bauen-gut-anfühlen) | ☐ | |
| A9 | Grafik: alle 5 Profile wählen | Bild ändert sich; bei «Sehr niedrig» und «Niedrig» steht «nach einem Neustart aktiv» | [Grafikprofile](../architecture/grafikprofile.md#profile) | ☐ | |
| A10 | Grafik: V-Sync, Bildrate anzeigen, FSR umschalten | Bildrate erscheint oben rechts, Einstellungen bleiben nach Neustart | [Grafikprofile](../architecture/grafikprofile.md#grosse-bildschirme-2k-4k-und-feinstruktur-e-079) | ☐ | |
| A11 | Ton: jeden Regler bewegen | Lautstärke ändert sich hörbar | [Geräusche](../gameplay/geraeusche.md) | ☐ | |
| A12 | Steuerung: Mausempfindlichkeit, Hoch/Runter umkehren | Kamera reagiert entsprechend | [Steuerung](../gameplay/bewegung-kamera-interaktion.md#fenster-steuerung-pause-und-startmenü--einstellungen) | ☐ | |
| A13 | Steuerung: «Benutzen» auf eine schon belegte Taste legen, danach «Alles auf Standard zurücksetzen» | Beide Aktionen tauschen, der Hinweis im Spiel nennt die neue Taste; Esc ist nicht belegbar | [Steuerung](../gameplay/bewegung-kamera-interaktion.md#fenster-steuerung-pause-und-startmenü--einstellungen) | ☐ | |
| A14 | Pausenmenü → Aussehen: Kleid, Frisur und Farbe wechseln | Figur in der Welt sieht sofort so aus; nicht gekaufte Stücke sagen, woher man sie bekommt | [Kleiderschrank](../gameplay/aussehen.md#kleiderschrank-und-laden-e-073) | ☐ | |

## B. Bewegung, Kamera und Wasser

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| B1 | WASD, Pfeiltasten, Shift | Gehen, Traben, Rennen; Füsse rutschen nicht | [Gangarten](../gameplay/bewegung-kamera-interaktion.md#gehen-traben-rennen) | ☐ | |
| B2 | Leertaste, auch kurz nach einer Kante und kurz vor der Landung | Sprung klappt trotzdem | [Bewegung](../gameplay/bewegung-kamera-interaktion.md#wie-die-bewegung-funktioniert) | ☐ | |
| B3 | Maus drehen, Mausrad, in eine enge Ecke stellen | Kamera folgt weich, Zoom hat Grenzen, Kamera geht nicht durch Wände | [Kamera](../gameplay/bewegung-kamera-interaktion.md#wie-die-kamera-funktioniert) | ☐ | |
| B4 | Dasselbe mit Gamepad (falls vorhanden) | Alle Aktionen gemäss Tabelle | [Steuerung](../gameplay/bewegung-kamera-interaktion.md#steuerung) | ☐ | |
| B5 | In den Birkensee gehen | Ab etwa 1,35 m Tiefe schwimmt die Figur, Shift schneller, Leertaste ans Ufer | [Schwimmen](../gameplay/schwimmen-und-tauchen.md#so-spielt-es-sich) | ☐ | |
| B6 | C halten, dann Leertaste; danach nichts drücken | Hinunter, hinauf, langsam nach oben treiben | [Tauchen](../gameplay/schwimmen-und-tauchen.md#so-spielt-es-sich) | ☐ | |
| B7 | Unter Wasser bleiben, bis der Atem leer ist | Warnung bei 30 %, nach 30 s steigt die Figur von selbst auf, nichts geht verloren | [Tauchen](../gameplay/schwimmen-und-tauchen.md#so-spielt-es-sich) | ☐ | |
| B8 | Leiter am Hochsitz (Fuchsenwald): «Hinaufklettern», «Hinunterklettern», unterwegs springen | Figur klettert; Springen lässt los | [Klettern](../gameplay/gemeinsames-bauen.md#im-spiel) | ☐ | |

## C. Anzeige, Karte und Fenster

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| C1 | Tab oder I | Rucksack mit 30 Plätzen, Symbolen und Anzahl | [Steuerung](../gameplay/sammeln-quests-crafting-bauen.md#steuerung-neu) | ☐ | |
| C2 | J | Tagebuch mit laufenden und erledigten Aufgaben, später «Erlebte Geschichten» | [Tagebuch](../gameplay/sammeln-quests-crafting-bauen.md#orientierung-markierungen-und-tagebuch) | ☐ | |
| C3 | P | Pfadi-Pass: Rang, Batzen, 10 Fähigkeiten, Abzeichen, Fischbuch | [Fortschritt](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| C4 | M: beide Ansichten «Tannental» und «Ganzes Land» | Eigene Position, Ortsnamen, Raster, Ziele, Figuren als blaue Punkte, Dörfer | [Karte](../gameplay/minispiele.md#2-karte-taste-m) | ☐ | |
| C5 | Minikarte mit Bild hoch/runter und Num +/− zoomen | 5 Stufen, Norden bleibt oben | [Minikarte](../gameplay/orientierung.md#bedienung) | ☐ | |
| C6 | N | Oranger Wegweiser zum nächsten Dorf in Welt, Kompassband (mit Kompass), Minikarte und Karte; N schaltet wieder aus | [Wegweiser](../gameplay/orientierung.md#bedienung) | ☐ | |
| C7 | Uhr und Wetter oben rechts beobachten | Wochentag, Zeit und Wetter stimmen mit Himmel überein | [Zeit und Wetter](../gameplay/alltagssysteme.md#6-spielzeit-und-wetter-konzept-33) | ☐ | |
| C8 | Figur mit «!» suchen, Aufgabe annehmen | «!» verschwindet, «▼» zeigt das Ziel mit Entfernung ab 8 m | [Markierungen](../gameplay/sammeln-quests-crafting-bauen.md#orientierung-markierungen-und-tagebuch) | ☐ | |
| C9 | Kompass erhalten (Ende Kapitel 2 oder Dorfladen) | Kompassband oben, Grad stimmt mit Blickrichtung überein | [Kompass](../gameplay/minispiele.md#3-kompass) | ☐ | |

## D. Sammeln und Abbauen

Orte: [Sammelstellen](../architecture/welt-und-zonen.md#sammelstellen). Nach dem Sammeln ist die Stelle sichtbar leer und kommt nach der Zeit wieder.

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| D1 | Baum fällen ([E] halten) | 16 Schläge, Baum fällt von dir weg, 1 Holz | [Abbauen](../gameplay/ressourcen-abbauen.md#so-spielt-es-sich) | ☐ | |
| D2 | Liegenden Stamm zerlegen | 12 Schläge, 3 Holz, Strunk bleibt | [Abbauen](../gameplay/ressourcen-abbauen.md#so-spielt-es-sich) | ☐ | |
| D3 | Nach 5, 10, 15 und 20 Min. zum Strunk zurück | Baum wächst in vier Grössen nach | [Abbauen](../gameplay/ressourcen-abbauen.md#so-spielt-es-sich) | ☐ | |
| D4 | Feldstein abklopfen | 12 Schläge, 2 Steine, nach 10 Min. zurück | [Abbauen](../gameplay/ressourcen-abbauen.md#so-spielt-es-sich) | ☐ | |
| D5 | Totholz zerlegen | 6 Schläge, 2 Holz, nach 5 Min. zurück | [Abbauen](../gameplay/ressourcen-abbauen.md#so-spielt-es-sich) | ☐ | |
| D6 | Steinhaufen abklopfen | 8 Schläge, 2 Steine, nach 5 Min. zurück | [Abbauen](../gameplay/ressourcen-abbauen.md#so-spielt-es-sich) | ☐ | |
| D7 | Mit Beil einen Baum, mit Pickel einen Stein | Nur halb so viele Schläge | [Abbauen](../gameplay/ressourcen-abbauen.md#so-spielt-es-sich) | ☐ | |
| D8 | Beeren pflücken | 1 Griff, 3 Beeren | [Daten Sammeln](../gameplay/sammeln-quests-crafting-bauen.md#daten--was-du-ohne-programmieren-ändern-kannst) | ☐ | |
| D9 | Fasern sammeln (Brennnesseln) | 1 Griff, 2 Fasern | [Daten Sammeln](../gameplay/sammeln-quests-crafting-bauen.md#daten--was-du-ohne-programmieren-ändern-kannst) | ☐ | |
| D10 | Kräuter auf der Wiese pflücken | Kräuter im Rucksack, beim ersten Mal Sicherheitshinweis | [Sicherheitshinweise](../gameplay/sammeln-quests-crafting-bauen.md#sicherheitshinweise) | ☐ | |
| D11 | Pilze im Wald sammeln | Unter Naturkenntnisse Stufe 3 sagt der Hinweis, welche Stufe fehlt; danach klappt es, mit Sicherheitshinweis | [Freischaltungen](../gameplay/alltagssysteme.md#freischaltungen-e-076) | ☐ | |
| D12 | Eier einsammeln (3 Nester, Alp) | 1 Griff, 2 Eier | [Bauernhof](../gameplay/bauernhof.md#was-man-tun-kann) | ☐ | |
| D13 | Kuh melken | 5 Schläge, 2 Milch | [Bauernhof](../gameplay/bauernhof.md#was-man-tun-kann) | ☐ | |
| D14 | Ziege melken | 3 Schläge, 1 Milch | [Bauernhof](../gameplay/bauernhof.md#was-man-tun-kann) | ☐ | |
| D15 | Schaf scheren (2 Schafe) | 5 Schläge, 2 Wolle | [Bauernhof](../gameplay/bauernhof.md#was-man-tun-kann) | ☐ | |
| D16 | Rucksack füllen und weiter sammeln | «Kein Platz im Rucksack», nichts geht verloren | [Truhe](../gameplay/sammeln-quests-crafting-bauen.md#persönliche-truhe-e-083) | ☐ | |

## E. Hauptgeschichte

Jede Aufgabe beginnt von selbst nach der vorigen. Zusätzlich bei jeder prüfen: Schritte zählen im HUD weiter, Texte passen, Banner am Schluss.


### Kapitel 1 – Das Lagerbuch

| Nr. | Aufgabe | Schritte | Belohnung / besonders prüfen | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|
| E1 | **1.1 Ankunft in Lindwil** | 1. Geh ins Dorf Lindwil<br>2. Begrüsse Tante Vreni<br>3. Räum die alte Kiste aus dem Estrich aus<br>4. Zeig Tante Vreni, was du gefunden hast | 60 XP, 10 Batzen | [1.1](../gameplay/storyline-ablauf.md#11-ankunft-in-lindwil-main_1_1) | ☐ | |
| E2 | **1.1b Der Weg zum Falkennest** | 1. Öffne die Karte (M) und klick auf das Wegkreuz: dort, wo sich die Felder D4, E4, D5 und E5 berühren<br>2. Geh auf der Strasse nach Norden bis zum Wegkreuz<br>3. Folge dem Wegweiser zum Falkenhügel und schau dich um | 60 XP.<br>Daneben geklickt: Spiel nennt die Himmelsrichtung. Markierung zum Falkenhügel erst nach 60 s | [1.1b](../gameplay/storyline-ablauf.md#11b-der-weg-zum-falkennest-main_1_weg) | ☐ | |
| E3 | **1.2 Die Eule** | 1. Bring das Lagerbuch zur Eule beim Pfadiheim<br>2. Stell an der Werkbank einen Hebel her (2 Holz, Totholz liegt am Waldrand)<br>3. Heble die klemmende Tür des Pfadiheims auf | 60 XP.<br>Ohne Hebel klemmt die Tür. Danach freier Chat | [1.2](../gameplay/storyline-ablauf.md#12-die-eule-main_1_2) | ☐ | |
| E4 | **1.3 Ein verwildertes Heim** | 1. Schneide die Brombeerranken zurück<br>2. Öffne die alte Truhe<br>3. Bring das Halstuch der Eule | 80 XP.<br>Truhe geht erst nach den Brombeeren | [1.3](../gameplay/storyline-ablauf.md#13-ein-verwildertes-heim-main_1_3) | ☐ | |
| E5 | **1.4 Die Taufe** | 1. Sprich mit der Eule am Pfadiheim<br>2. Wähle deinen Pfadinamen | 60 XP, 1 × Pfadi-Krawatte.<br>Name nur einmal wählbar. Abzeichen «Pfadiname» | [1.4](../gameplay/storyline-ablauf.md#14-die-taufe-main_1_4) | ☐ | |
| E6 | **1.5 Feuer im Kamin** | 1. Hole 4 Holz im Wald<br>2. Bereite die Feuerschale vor und mach Feuer<br>3. Setz dich zur Eule ans Feuer | 80 XP, 15 Batzen.<br>Falscher Handgriff wird erklärt, Glut anblasen klappt. Wimpel-Orte erscheinen danach | [1.5](../gameplay/storyline-ablauf.md#15-feuer-im-kamin-main_1_5) | ☐ | |
| E7 | Kapitel 1 abgeschlossen (nach 1.6, siehe U4) | Schlusstext des Kapitels lesen, Pfadi-Pass (P) öffnen | Abzeichen «Das Lagerbuch» | [Kapitel](../gameplay/hauptgeschichte.md#2-die-kapitel) | ☐ | |

### Kapitel 2 – Ein Dach über dem Kopf

| Nr. | Aufgabe | Schritte | Belohnung / besonders prüfen | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|
| E8 | **2.1 Das Dach flicken** | 1. Stell 4 Bretter an der Werkbank her<br>2. Flick das Dach (Leiter beim Heim)<br>3. Erzähl es der Eule | 90 XP, 20 Batzen.<br>Leiter am Heim; danach sieht das Heim renoviert aus | [2.1](../gameplay/storyline-ablauf.md#21-das-dach-flicken-main_2_1) | ☐ | |
| E9 | **2.2 Das Dorf hilft mit** | 1. Erzähl Frau Imhof vom Heim<br>2. Bring Bäcker Gisler 3 Beeren<br>3. Frag Förster Rüegg um Hilfe<br>4. Erzähl der Eule, wer alles hilft | 90 XP, 20 Batzen | [2.2](../gameplay/storyline-ablauf.md#22-das-dorf-hilft-mit-main_2_2) | ☐ | |
| E10 | **2.3 Eine Feuerstelle fürs Heim** | 1. Bau eine Feuerstelle<br>2. Zeig sie der Eule | 90 XP, 25 Batzen, 1 × Kompass.<br>Kompassband erscheint | [2.3](../gameplay/storyline-ablauf.md#23-eine-feuerstelle-fürs-heim-main_2_3) | ☐ | |
| E11 | Kapitel 2 abgeschlossen | Schlusstext des Kapitels lesen, Pfadi-Pass (P) öffnen | Abzeichen «Ein Dach über dem Kopf» | [Kapitel](../gameplay/hauptgeschichte.md#2-die-kapitel) | ☐ | |

### Kapitel 3 – Die Karte spricht

| Nr. | Aufgabe | Schritte | Belohnung / besonders prüfen | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|
| E12 | **3.1 Die Karte spricht** | 1. Lass dir von der Eule die Karte erklären<br>2. Finde das erste Wegzeichen am Waldweg (Karte: Zeichen 1)<br>3. Schau dir das Wegzeichen genau an | 100 XP, 20 Batzen | [3.1](../gameplay/storyline-ablauf.md#31-die-karte-spricht-main_3_1) | ☐ | |
| E13 | **3.2 Dem Kompass nach** | 1. Geh mit dem Kompass Richtung 222° zum Fuchsbau<br>2. Schau dir das zweite Wegzeichen an | 100 XP, 20 Batzen.<br>Keine Markierung, orange Peilung; Hilfe nach 180 s | [3.2](../gameplay/storyline-ablauf.md#32-dem-kompass-nach-main_3_2) | ☐ | |
| E14 | **3.3 Das dritte Zeichen** | 1. Geh mit dem Kompass Richtung 47° zum Wanderweg Nord<br>2. Schau dir das dritte Wegzeichen an<br>3. Erzähl der Eule von den drei Zeichen | 120 XP, 30 Batzen.<br>Keine Markierung, orange Peilung; Hilfe nach 180 s | [3.3](../gameplay/storyline-ablauf.md#33-das-dritte-zeichen-main_3_3) | ☐ | |
| E15 | **3.4 Was der Bauer noch weiss** | 1. Wandere hinauf zur Alp Sonnenegg<br>2. Bauer Zbinden hat alle Hände voll: Füttere die Schweine<br>3. Frag Bauer Zbinden nach der Brücke | 100 XP, 20 Batzen, 2 × Milch | [3.4](../gameplay/storyline-ablauf.md#34-was-der-bauer-noch-weiss-main_3_4) | ☐ | |
| E16 | **3.5 Die alte Brücke** | 1. Such die alte Brücke in der Tannbachschlucht<br>2. Lies die Inschrift am Brückentor<br>3. Erzähl der Eule von der Inschrift | 130 XP, 30 Batzen | [3.5](../gameplay/storyline-ablauf.md#35-die-alte-brücke-main_3_5) | ☐ | |
| E17 | Kapitel 3 abgeschlossen | Schlusstext des Kapitels lesen, Pfadi-Pass (P) öffnen | Abzeichen «Falkennest lebt» | [Kapitel](../gameplay/hauptgeschichte.md#2-die-kapitel) | ☐ | |

### Kapitel 4 – Wölfe am Samstag

| Nr. | Aufgabe | Schritte | Belohnung / besonders prüfen | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|
| E18 | **4.1 Drei auf dem Dorfplatz** | 1. Sprich mit Mia auf dem Dorfplatz in Lindwil<br>2. Frag Jonas, was die drei vorhaben<br>3. Häng beim Anschlagbrett im Dorf einen Zettel auf<br>4. Erzähl der Eule von den Kindern | 90 XP, 20 Batzen | [4.1](../gameplay/storyline-ablauf.md#41-drei-auf-dem-dorfplatz-main_4_1) | ☐ | |
| E19 | **4.2 Gut vorbereitet** | 1. Frag Tante Vreni nach einem Zvieri für die Kinder<br>2. Näh oder besorg einen Wimpel für das Rudel<br>3. Hiss den Wimpel beim Falkennest<br>4. Zeig ihn der Eule | 100 XP, 20 Batzen, 3 × Kekse.<br>Wimpel am Nähtisch | [4.2](../gameplay/storyline-ablauf.md#42-gut-vorbereitet-main_4_2) | ☐ | |
| E20 | **4.3 Die erste Übung** | 1. Begrüss das Rudel beim Falkennest<br>2. Zeig am Knotentisch einen Knoten vor<br>3. Lass Jonas den Knoten nachmachen<br>4. Zähl durch. Frag Mia, wo Noa ist | 100 XP, 20 Batzen | [4.3](../gameplay/storyline-ablauf.md#43-die-erste-übung-main_4_3) | ☐ | |
| E21 | **4.4 Wo ist Noa?** | 1. Such beim Waldweg nach einer Spur<br>2. Folge dem Weg und such die nächste Spur<br>3. Schau dich weiter vorn unter den Ästen um<br>4. Bring die gute Nachricht zu Mia | 110 XP, 20 Batzen.<br>Spuren erst nach 75 s markiert | [4.4](../gameplay/storyline-ablauf.md#44-wo-ist-noa-main_4_4) | ☐ | |
| E22 | **4.5 Samstag ist Pfaditag** | 1. Back Schlangenbrot am Feuer und bring Mia drei Stück<br>2. Frag Noa, wie es war<br>3. Schau, ob es Jonas geschmeckt hat<br>4. Schreib im Dorf am Anschlagbrett den nächsten Termin dazu | 130 XP, 30 Batzen, Geflochtenes Armband | [4.5](../gameplay/storyline-ablauf.md#45-samstag-ist-pfaditag-main_4_5) | ☐ | |
| E23 | Kapitel 4 abgeschlossen | Schlusstext des Kapitels lesen, Pfadi-Pass (P) öffnen | Abzeichen «Rudelleitung» | [Kapitel](../gameplay/hauptgeschichte.md#2-die-kapitel) | ☐ | |

### Kapitel 5 – Über die Schlucht

| Nr. | Aufgabe | Schritte | Belohnung / besonders prüfen | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|
| E24 | **5.1 Für alle, die hinüberwollen** | 1. Frag Förster Rüegg nach gutem Holz für eine Brücke<br>2. Geh zur Tannbachschlucht<br>3. Miss die Schlucht aus<br>4. Sprich mit Herrn Gubler vom Hotel über die Brücke | 110 XP, 25 Batzen, 4 × Seil | [5.1](../gameplay/storyline-ablauf.md#51-für-alle-die-hinüberwollen-main_5_1) | ☐ | |
| E25 | **5.2 Das Dorf packt an** | 1. Hol Bauer Zbinden auf der Alp dazu<br>2. Frag Frau Imhof nach Nägeln<br>3. Bring Rüegg drei Seile zum Prüfen | 110 XP, 25 Batzen, 10 × Holz, 10 × Brett, 5 × Seil, 6 × Nägel | [5.2](../gameplay/storyline-ablauf.md#52-das-dorf-packt-an-main_5_2) | ☐ | |
| E26 | **5.3 Die Hängebrücke** | 1. Bau mit dem Tal die Hängebrücke über die Schlucht<br>2. Geh über die Brücke ans andere Ufer | 160 XP, 40 Batzen.<br>Material siehe J, Etappen sichtbar, Brücke begehbar | [5.3](../gameplay/storyline-ablauf.md#53-die-hängebrücke-main_5_3) | ☐ | |
| E27 | **5.4 Die Einweihung** | 1. Schneide am westlichen Tor das Band durch<br>2. Hör dir an, was Herr Gubler sagt<br>3. Geh zur Eule | 130 XP, 30 Batzen | [5.4](../gameplay/storyline-ablauf.md#54-die-einweihung-main_5_4) | ☐ | |
| E28 | Kapitel 5 abgeschlossen | Schlusstext des Kapitels lesen, Pfadi-Pass (P) öffnen | Abzeichen «Brückenbau» | [Kapitel](../gameplay/hauptgeschichte.md#2-die-kapitel) | ☐ | |

### Kapitel 6 – Der vergessene Pfad

| Nr. | Aufgabe | Schritte | Belohnung / besonders prüfen | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|
| E29 | **6.1 Geröll auf dem Weg** | 1. Folge dem alten Weg hinter der Brücke nach Osten<br>2. Räum das Geröll weg<br>3. Räum den nächsten Haufen weg<br>4. Räum den letzten Haufen weg | 120 XP, 25 Batzen | [6.1](../gameplay/storyline-ablauf.md#61-geröll-auf-dem-weg-main_6_1) | ☐ | |
| E30 | **6.2 Steinmännchen** | 1. Bau am Weg ein Steinmännchen<br>2. Bau vor dem Aufstieg ein zweites<br>3. Steig auf den Nebelgrat | 120 XP, 25 Batzen | [6.2](../gameplay/storyline-ablauf.md#62-steinmännchen-main_6_2) | ☐ | |
| E31 | **6.3 Im Nebel** | 1. Nimm eine Fackel mit (Werkbank)<br>2. Steig ins Nebeltal hinunter zur Ruine Hohenfels<br>3. Lies die Inschrift im Hof | 120 XP, 25 Batzen | [6.3](../gameplay/storyline-ablauf.md#63-im-nebel-main_6_3) | ☐ | |
| E32 | **6.4 Vier Steine** | 1. Drück die vier Zeichensteine in der richtigen Reihenfolge<br>2. Öffne die Truhe im Turm<br>3. Erzähl der Eule, was du gefunden hast | 160 XP, 40 Batzen.<br>Falsche Reihenfolge beginnt von vorn. Lösung: Wasser, Tanne, Adler, Sonne. Hilfe nach 240 s | [6.4](../gameplay/storyline-ablauf.md#64-vier-steine-main_6_4) | ☐ | |
| E33 | Kapitel 6 abgeschlossen | Schlusstext des Kapitels lesen, Pfadi-Pass (P) öffnen | Abzeichen «Hohenfels» | [Kapitel](../gameplay/hauptgeschichte.md#2-die-kapitel) | ☐ | |

### Kapitel 7 – Das Sternenlager

| Nr. | Aufgabe | Schritte | Belohnung / besonders prüfen | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|
| E34 | **7.1 Parkplatz oder Wiese** | 1. Frag Herrn Gubler nach seinem Parkplatz<br>2. Such beim Falkennest im Lagerbuch nach alten Fotos<br>3. Zeig Herrn Gubler, was du gefunden hast | 130 XP, 30 Batzen | [7.1](../gameplay/storyline-ablauf.md#71-parkplatz-oder-wiese-main_7_1) | ☐ | |
| E35 | **7.2 Das ganze Tal ist eingeladen** | 1. Lad auf der Alp Frau Zbinden ein<br>2. Lad Rüegg ein<br>3. Lad Frau Imhof ein<br>4. Bring Bäcker Gisler Kräuter für das Festbrot | 120 XP, 30 Batzen | [7.2](../gameplay/storyline-ablauf.md#72-das-ganze-tal-ist-eingeladen-main_7_2) | ☐ | |
| E36 | **7.3 Die Festwiese** | 1. Häng bei der Lagerwiese Wimpel auf<br>2. Schichte den Feuerstoss<br>3. Deck die Tische<br>4. Frag Luca, ob noch etwas fehlt | 130 XP, 30 Batzen | [7.3](../gameplay/storyline-ablauf.md#73-die-festwiese-main_7_3) | ☐ | |
| E37 | **7.4 Die Laterne über den Grat** | 1. Zünd in der Ruine Hohenfels die Sternenlaterne an<br>2. Trag sie über den Nebelgrat<br>3. Trag sie über die Hängebrücke<br>4. Bring sie zur Festwiese | 170 XP, 40 Batzen.<br>Laterne sichtbar in der Hand | [7.4](../gameplay/storyline-ablauf.md#74-die-laterne-über-den-grat-main_7_4) | ☐ | |
| E38 | **7.5 Unter den Sternen** | 1. Zünd mit der Laterne das Feuer an<br>2. Spiel auf der Gitarre das Lied vom Sternenlager<br>3. Setz dich zur Eule | 300 XP, 60 Batzen, Lager-T-Shirt.<br>Danach beginnt die endlose Geschichte | [7.5](../gameplay/storyline-ablauf.md#75-unter-den-sternen-main_7_5) | ☐ | |
| E39 | Kapitel 7 abgeschlossen | Schlusstext des Kapitels lesen, Pfadi-Pass (P) öffnen | Abzeichen «Sternenlager» | [Kapitel](../gameplay/hauptgeschichte.md#2-die-kapitel) | ☐ | |

## F. Nebenaufgaben


### Falkennest, Lindwil und Birkensee

| Nr. | Aufgabe | Bei wem / wann | Schritte | Belohnung | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|---|
| F1 | **Feuerholz fürs Falkennest** | Förster Rüegg<br>sofort | 1. Hole Holz im Wäldchen<br>2. Bring das Holz der Eule beim Pfadiheim<br>3. Zünde das Feuer in der Feuerschale an<br>4. Erzähl Förster Rüegg davon | 50 XP, 20 Batzen, 3 × Brett | [Test-Quests](../gameplay/sammeln-quests-crafting-bauen.md#die-drei-test-quests) | ☐ | |
| F2 | **Den Überblick behalten** | Margrit «Eule» Brunner<br>nach «Feuerholz fürs Falkennest» | 1. Steig auf den Aussichtspunkt<br>2. Lies die Tafel auf dem Aussichtspunkt<br>3. Erzähl der Eule, was du gesehen hast | 60 XP, 10 Batzen, 2 × Seil, 4 × Fasern | [Test-Quests](../gameplay/sammeln-quests-crafting-bauen.md#die-drei-test-quests) | ☐ | |
| F3 | **Eine Bank fürs Falkennest** | Margrit «Eule» Brunner<br>nach «Den Überblick behalten» | 1. Stelle an der Werkbank 2 Bretter her<br>2. Baue eine Sitzbank, wo sie dir gefällt<br>3. Zeig der Eule die neue Bank | 60 XP, 20 Batzen, 2 × Zeltpflock, 4 × Stein | [Test-Quests](../gameplay/sammeln-quests-crafting-bauen.md#die-drei-test-quests) | ☐ | |
| F4 | **Knotenkunde** | Margrit «Eule» Brunner<br>nach «Die Taufe» | 1. Knüpfe an der Knotentafel einen Samariterknoten<br>2. Knüpfe einen Achterknoten<br>3. Knüpfe einen Mastwurf<br>4. Zeig der Eule deine Knoten | 60 XP, 10 Batzen, 2 × Seil | [Knoten](../gameplay/minispiele.md#1-knoten-knotentafel) | ☐ | |
| F5 | **Seilbrücke am Tannbach** | Luca<br>nach «Knotenkunde» | 1. Baut die Seilbrücke über den Tannbach (4 Seile, 6 Holz): eine Person hält das Seil am Ostufer, eine knüpft am Westufer den Mastwurf<br>2. Erzähl Luca, wie es war | 80 XP, 25 Batzen, 2 × Zeltpflock | [Seilbrücke](../gameplay/gruppenquests.md#im-spiel) | ☐ | |
| F6 | **Ein Lied fürs Feuer** | Ayla<br>sofort | 1. Spiel am Feuer beim Falkennest «Funken»<br>2. Spiel «Am Tannbach»<br>3. Frag Ayla, wie es geklungen hat | 50 XP, 10 Batzen | [Musik](../gameplay/minispiele.md#6-musik-am-feuer) | ☐ | |
| F7 | **Ruhige Hand** | Luca<br>sofort | 1. Schiess auf der Spielwiese eine Runde mit dem Bogen<br>2. Schaff eine Runde mit 36 Punkten<br>3. Erzähl es Luca | 50 XP, 10 Batzen | [Bogen](../gameplay/minispiele.md#5-bogenschiessen) | ☐ | |
| F8 | **Der erste Fang** | Bootsverleiher<br>sofort | 1. Besorg dir eine Angelrute (Werkbank oder Dorfladen)<br>2. Fang zwei Fische<br>3. Zeig dem Bootsverleiher, was du gelernt hast | 50 XP, 15 Batzen, 3 × Kräuter | [Angeln](../gameplay/minispiele.md#4-angeln) | ☐ | |
| F9 | **Die versunkene Glocke** | Bootsverleiher<br>sofort | 1. Tauch zur Glocke im Birkensee und wisch den Schlamm von der Inschrift<br>2. Frag Vreni in Lindwil, was sie über die Glocke weiss<br>3. Bring dem Bootsverleiher die ganze Geschichte | 60 XP, 20 Batzen | [Tauchen](../gameplay/schwimmen-und-tauchen.md#so-spielt-es-sich) | ☐ | |
| F10 | **Markttag in Lindwil** (wiederholbar) | Frau Imhof<br>nur Mittwoch | 1. Sammle 5 Beeren für den Marktstand<br>2. Bring die Beeren zu Frau Imhof | 25 XP, 15 Batzen | [Bedingungen](../gameplay/alltagssysteme.md#quests-nur-zu-bestimmten-zeiten) | ☐ | |
| F11 | **Samstag beim Rudel** (wiederholbar) | Mia<br>nach «Samstag ist Pfaditag», nur Samstag, 14–18 Uhr | 1. Zeig dem Rudel am Knotentisch einen Knoten<br>2. Lauf mit dem Rudel auf den Falkenhügel<br>3. Verabschiede dich von Mia | 45 XP, 10 Batzen | [Nebenaufgaben](../gameplay/storyline-ablauf.md#4-nebenaufgaben-die-an-der-geschichte-hängen) | ☐ | |
| F12 | **Nachtwanderung** | Margrit «Eule» Brunner<br>nach «Den Überblick behalten», 22–6 Uhr, Orientierung Stufe 3 | 1. Wandere in der Nacht zum Steg am Birkensee<br>2. Erzähl der Eule von der Nacht am See | 60 XP, 15 Batzen | [Bedingungen](../gameplay/alltagssysteme.md#quests-nur-zu-bestimmten-zeiten) | ☐ | |
| F13 | **Nebel-Orientierungslauf** | Margrit «Eule» Brunner<br>nach «Dem Kompass nach», nur bei Nebel, Orientierung Stufe 4 | 1. Geh im Nebel mit dem Kompass Richtung 328° zum Fuchsenhubel<br>2. Melde dich bei der Eule zurück | 70 XP, 15 Batzen | [Bedingungen](../gameplay/alltagssysteme.md#quests-nur-zu-bestimmten-zeiten) | ☐ | |
| F14 | **Über den Talrand** | Margrit «Eule» Brunner<br>nach «Das dritte Zeichen» | 1. Besuche ein Dorf ausserhalb des Tannentals<br>2. Erzähl der Eule von deiner Reise | 90 XP, 25 Batzen | [Nebenaufgaben](../gameplay/storyline-ablauf.md#4-nebenaufgaben-die-an-der-geschichte-hängen) | ☐ | |
| F15 | **Bedingung nicht erfüllt** | Eule oder Frau Imhof | Ausserhalb der Zeit oder beim falschen Wetter ansprechen | Hinweis, wann es die Aufgabe gibt; angenommene Aufgaben bleiben | [Bedingungen](../gameplay/alltagssysteme.md#quests-nur-zu-bestimmten-zeiten) | ☐ | |

### Alp Sonnenegg

| Nr. | Aufgabe | Bei wem / wann | Schritte | Belohnung | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|---|
| F16 | **Ein Morgen im Stall** | Bauer Zbinden<br>sofort | 1. Beim Stall ausmisten<br>2. Die Schweine füttern<br>3. Melk die Kuh: 2 Milch<br>4. Bring die Milch zu Bäuerin Zbinden | 60 XP, 25 Batzen, 1 × Milch | [Bauernhof](../gameplay/bauernhof.md#was-man-tun-kann) | ☐ | |
| F17 | **Das ausgerissene Ferkel** | Nino Zbinden<br>sofort | 1. Such das Ferkel bei den Schafen<br>2. Es ist weitergerannt: Such es unten am Weg<br>3. Führ das Ferkel zum Gehege zurück<br>4. Sag Nino, dass alle Ferkel da sind | 55 XP, 15 Batzen, 2 × Ei | [Bauernhof](../gameplay/bauernhof.md#was-man-tun-kann) | ☐ | |
| F18 | **Nero macht sich schön** | Bauer Zbinden<br>nach «Ein Morgen im Stall» | 1. Hol beim Stall Heu für Nero<br>2. Füttere und putz Nero<br>3. Zeig Bauer Zbinden, wie Nero glänzt | 50 XP, 20 Batzen | [Bauernhof](../gameplay/bauernhof.md#was-man-tun-kann) | ☐ | |
| F19 | **Warme Wolle für Vreni** | Bäuerin Zbinden<br>nach «Ein Morgen im Stall» | 1. Schere die Schafe: 4 Wolle<br>2. Bring die Wolle zu Vreni in Lindwil | 70 XP, 30 Batzen | [Bauernhof](../gameplay/bauernhof.md#was-man-tun-kann) | ☐ | |

### Dörfer im offenen Land

Alle sind wiederholbar. Hofladen, Alpladen und Marktstand gibt es je nach Art des Dorfes. Zu den Aufgaben selbst gibt es keine eigene Beschreibung, der Link zeigt auf die Dörfer.

| Nr. | Aufgabe | Bei wem / wann | Schritte | Belohnung | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|---|
| F20 | **Laub im Trog** (wiederholbar) | Hofbäuerin<br>sofort | 1. Räum das Laub aus dem Trog<br>2. Sag im Hofladen Bescheid | 20 XP, 10 Batzen | [Dörfer](../architecture/welt-und-zonen.md#offenes-land-und-dörfer) | ☐ | |
| F21 | **Eine Decke für die Alphütte** (wiederholbar) | Senn<br>sofort | 1. Strick eine Wolldecke an einem Nähtisch<br>2. Bring die Decke in einen Alpladen | 40 XP, 38 Batzen | [Dörfer](../architecture/welt-und-zonen.md#offenes-land-und-dörfer) | ☐ | |
| F22 | **Kompott auf Vorrat** (wiederholbar) | Hofbäuerin<br>sofort | 1. Koch 2 Gläser Beerenkompott an einer Feuerstelle<br>2. Bring die Gläser in einen Hofladen | 35 XP, 28 Batzen | [Dörfer](../architecture/welt-und-zonen.md#offenes-land-und-dörfer) | ☐ | |
| F23 | **Kräuter für den Hofladen** (wiederholbar) | Hofbäuerin<br>sofort | 1. Pflück 4 Kräuter auf den Wiesen<br>2. Bring sie in einen Hofladen | 25 XP, 14 Batzen | [Dörfer](../architecture/welt-und-zonen.md#offenes-land-und-dörfer) | ☐ | |
| F24 | **Pilze für die Älplermagronen** (wiederholbar) | Senn<br>Naturkenntnisse Stufe 3 | 1. Sammle 4 Pilze im Wald<br>2. Bring sie in einen Alpladen zur Kontrolle | 30 XP, 20 Batzen | [Dörfer](../architecture/welt-und-zonen.md#offenes-land-und-dörfer) | ☐ | |
| F25 | **Post fürs Nachbardorf** (wiederholbar) | Marktfahrer<br>sofort | 1. Geh in ein anderes Dorf<br>2. Wirf die Briefe dort in den Briefkasten | 35 XP, 18 Batzen | [Dörfer](../architecture/welt-und-zonen.md#offenes-land-und-dörfer) | ☐ | |
| F26 | **Suppe für den Dorfplatz** (wiederholbar) | Marktfahrer<br>Kochen Stufe 2 | 1. Koch 2 Gemüsesuppen an einer Feuerstelle<br>2. Bring die Suppe an einen Marktstand | 35 XP, 32 Batzen | [Dörfer](../architecture/welt-und-zonen.md#offenes-land-und-dörfer) | ☐ | |
| F27 | **Wimpel fürs Dorffest** (wiederholbar) | Marktfahrer<br>sofort | 1. Näh einen Wimpel an einem Nähtisch<br>2. Bring den Wimpel an einen Marktstand | 35 XP, 26 Batzen | [Dörfer](../architecture/welt-und-zonen.md#offenes-land-und-dörfer) | ☐ | |

### Endlose Geschichte

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| F28 | Nach Kapitel 1 die Karte öffnen | Drei Wimpel mit «?» im Tal | [Endlose Geschichte](../gameplay/endlose-geschichte.md#1-was-die-spielenden-erleben) | ☐ | |
| F29 | Zu einem roten Wimpel gehen, seine Aufgabe erledigen | «Neuer Ort entdeckt», danach verschwindet der Ort und ein neuer entsteht | [Endlose Geschichte](../gameplay/endlose-geschichte.md#1-was-die-spielenden-erleben) | ☐ | |
| F30 | Möglichst alle Ortsarten finden: Mauer, Biwak, Quelle, Weggabelung, Feuerstelle, Steinmannli | Arbeitsstelle («Untersuchen» oder ähnlich) ist erreichbar, wandernde Figuren antworten | [Endlose Geschichte](../gameplay/endlose-geschichte.md#1-was-die-spielenden-erleben) | ☐ | |
| F31 | Nach Kapitel 7 eine Geschichte mit 3 Episoden spielen | Auftakt, Mitte, Finale an drei Orten; Titel im Tagebuch, danach beginnt die nächste | [Endlose Geschichte](../gameplay/endlose-geschichte.md#1-was-die-spielenden-erleben) | ☐ | |

## G. Gute Taten (Gute-Tat-Brett)

Zettel hängen am Brett beim Pfadiheim und auf dem Dorfplatz. Die Zettel sind zufällig, darum über mehrere echte Tage verteilt prüfen.

| Nr. | Aufgabe | Schritte | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|
| G1 | **Brett lesen** | Erster Besuch, dann das zweite Brett ansehen | 3 Zettel, an beiden Brettern dieselben; pro echten Tag 3 mehr, höchstens 6 | [Gute-Tat-Brett](../gameplay/alltagssysteme.md#5-gute-tat-brett-konzept-65-e-024) | ☐ | |
| G2 | **Abfall am Tannbach** | 1. Abfall beim Wegkreuz aufheben<br>2. Abfall weiter oben am Bach aufheben<br>3. Abfall an der Biegung aufheben<br>4. Förster Rüegg Bescheid geben | 20 XP (beim ersten Mal +50 %), 5 Batzen | [Gute-Tat-Brett](../gameplay/alltagssysteme.md#5-gute-tat-brett-konzept-65-e-024) | ☐ | |
| G3 | **Beeren für die Bäckerei** | 1. Sammle 3 Beeren<br>2. Bring die Beeren zu Bäcker Gisler | 20 XP (beim ersten Mal +50 %), 5 Batzen | [Gute-Tat-Brett](../gameplay/alltagssysteme.md#5-gute-tat-brett-konzept-65-e-024) | ☐ | |
| G4 | **Laub im Dorfbrunnen** | 1. Laub aus dem Brunnen fischen<br>2. Frau Imhof Bescheid geben | 20 XP (beim ersten Mal +50 %), 5 Batzen | [Gute-Tat-Brett](../gameplay/alltagssysteme.md#5-gute-tat-brett-konzept-65-e-024) | ☐ | |
| G5 | **Eier für den Zopf** | 1. Sammle 2 Eier in den Hühnernestern<br>2. Bring die Eier zu Bäcker Gisler | 20 XP (beim ersten Mal +50 %), 5 Batzen | [Gute-Tat-Brett](../gameplay/alltagssysteme.md#5-gute-tat-brett-konzept-65-e-024) | ☐ | |
| G6 | **Einkäufe für Herrn Huber** | 1. Die Einkäufe bei Frau Imhof abholen<br>2. Den Korb vor Herrn Hubers Tür stellen<br>3. Frau Imhof erzählen, dass es geklappt hat | 20 XP (beim ersten Mal +50 %), 5 Batzen | [Gute-Tat-Brett](../gameplay/alltagssysteme.md#5-gute-tat-brett-konzept-65-e-024) | ☐ | |
| G7 | **Holz für die Eule** | 1. Hole 4 Holz im Wald<br>2. Bring das Holz der Eule | 20 XP (beim ersten Mal +50 %), 5 Batzen | [Gute-Tat-Brett](../gameplay/alltagssysteme.md#5-gute-tat-brett-konzept-65-e-024) | ☐ | |
| G8 | **Milch für die Linde** | 1. Melk auf der Alp Sonnenegg: 2 Milch<br>2. Bring die Milch zum Wirt Zur Linde | 20 XP (beim ersten Mal +50 %), 5 Batzen | [Gute-Tat-Brett](../gameplay/alltagssysteme.md#5-gute-tat-brett-konzept-65-e-024) | ☐ | |
| G9 | **Sauberer Seegrund** | 1. Abfall am Seegrund beim Steg heraufholen<br>2. Abfall zwischen den Wasserpflanzen heraufholen<br>3. Abfall weiter draussen heraufholen<br>4. Dem Bootsverleiher Bescheid geben | 25 XP (beim ersten Mal +50 %), 5 Batzen | [Gute-Tat-Brett](../gameplay/alltagssysteme.md#5-gute-tat-brett-konzept-65-e-024) | ☐ | |
| G10 | **Das Vogelhaus am Dorfplatz** | 1. Bring Frau Imhof 1 Brett<br>2. Das Vogelhaus flicken | 20 XP (beim ersten Mal +50 %), 5 Batzen | [Gute-Tat-Brett](../gameplay/alltagssysteme.md#5-gute-tat-brett-konzept-65-e-024) | ☐ | |
| G11 | **Umgefallener Wegweiser** | 1. Den Wegweiser aufrichten<br>2. Förster Rüegg Bescheid geben | 20 XP (beim ersten Mal +50 %), 5 Batzen | [Gute-Tat-Brett](../gameplay/alltagssysteme.md#5-gute-tat-brett-konzept-65-e-024) | ☐ | |

## H. Jobs

Lohn 40 / 50 / 60 Batzen ab 0 / 3 / 8 Schichten.

| Nr. | Job | Bei wem / wann | Schritte | Besonders prüfen | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|---|
| H1 | **Bäckerei Gisler** | Bäcker Gisler<br>5–14 Uhr | 1. Teig kneten (Teigtisch)<br>2. Brote in den Ofen schieben<br>3. Brote in den Korb legen<br>4. Noch einmal Teig kneten<br>5. Zweites Blech in den Ofen<br>6. Brote in den Korb legen<br>7. Bei Bäcker Gisler abmelden | Bäckerschürze nach der ersten Schicht | [Jobs](../gameplay/alltagssysteme.md#4-jobs-e-024) | ☐ | |
| H2 | **Stalldienst Sonnenegg** | Bauer Zbinden<br>5–20 Uhr | 1. Beim Stall ausmisten<br>2. Heu bereitlegen<br>3. Die Schweine füttern<br>4. Eier einsammeln: 4 Eier<br>5. Bring die Eier zu Bäuerin Zbinden | Eier werden abgegeben | [Bauernhof](../gameplay/bauernhof.md#was-man-tun-kann) | ☐ | |
| H3 | **Wegpflege** | Förster Rüegg<br>7–19 Uhr | 1. Äste beim Waldrand wegräumen<br>2. Äste bei der Wegbiegung wegräumen<br>3. Äste im Wald wegräumen<br>4. Die letzten Äste wegräumen<br>5. Förster Rüegg Bescheid geben | Ohne Säge (15 Batzen, Dorfladen): «Werkzeug benötigt: Säge» | [Jobs](../gameplay/alltagssysteme.md#4-jobs-e-024) | ☐ | |
| H4 | **Ausserhalb der Zeit** | alle drei | Am Abend nach einer Schicht fragen | Figur nennt die Öffnungszeit | [Jobs](../gameplay/alltagssysteme.md#4-jobs-e-024) | ☐ | |
| H5 | **Aufstieg** | ein Job | 3 Schichten machen | Neuer Stufenname, Lohn 50; XP nehmen in derselben Woche ab | [Jobs](../gameplay/alltagssysteme.md#4-jobs-e-024) | ☐ | |
| H6 | **Falsche Reihenfolge** | Bäckerei | In der Schicht zuerst zum Ofen, ohne Schicht zum Teigtisch | «Zuerst: …» bzw. «Dafür brauchst du zuerst die Aufgabe …» | [Rückmeldung](../gameplay/sammeln-quests-crafting-bauen.md#zieltypen-für-quests) | ☐ | |

## I. Herstellen und Kochen

Bei jedem Rezept prüfen: Zutaten verschwinden, Ergebnis kommt in den Rucksack, ohne Zutaten geht es nicht.


### Werkbank (beim Pfadiheim)

| Nr. | Rezept | Zutaten | Ergebnis | Voraussetzung | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|---|
| I1 | **Angelrute machen** | 3 × Holz, 2 × Garn, 1 × Nägel | 1 × Angelrute | Handwerk Stufe 2 | [Freischaltungen](../gameplay/alltagssysteme.md#freischaltungen-e-076) | ☐ | |
| I2 | **Beil machen** | 2 × Holz, 3 × Stein | 1 × Beil | Handwerk Stufe 2, Sicherheitshinweis | [Freischaltungen](../gameplay/alltagssysteme.md#freischaltungen-e-076) | ☐ | |
| I3 | **Brett zuschneiden** | 2 × Holz | 1 × Brett | –, Sicherheitshinweis | [Herstellen](../gameplay/sammeln-quests-crafting-bauen.md#der-grundgedanke-anfrage--prüfung--ergebnis) | ☐ | |
| I4 | **Fackel binden** | 1 × Holz, 1 × Fasern | 1 × Fackel | – | [Herstellen](../gameplay/sammeln-quests-crafting-bauen.md#der-grundgedanke-anfrage--prüfung--ergebnis) | ☐ | |
| I5 | **Hebel aus einem Ast schnitzen** | 2 × Holz | 1 × Hebel | –, Sicherheitshinweis | [Herstellen](../gameplay/sammeln-quests-crafting-bauen.md#der-grundgedanke-anfrage--prüfung--ergebnis) | ☐ | |
| I6 | **Pickel machen** | 2 × Holz, 3 × Stein | 1 × Pickel | Handwerk Stufe 2, Sicherheitshinweis | [Freischaltungen](../gameplay/alltagssysteme.md#freischaltungen-e-076) | ☐ | |
| I7 | **Seil drehen** | 3 × Fasern | 1 × Seil | – | [Herstellen](../gameplay/sammeln-quests-crafting-bauen.md#der-grundgedanke-anfrage--prüfung--ergebnis) | ☐ | |
| I8 | **Wanderstock machen** | 2 × Holz, 1 × Seil | 1 × Wanderstock | –, Sicherheitshinweis | [Herstellen](../gameplay/sammeln-quests-crafting-bauen.md#der-grundgedanke-anfrage--prüfung--ergebnis) | ☐ | |
| I9 | **Zeltpflöcke schnitzen** | 1 × Holz | 2 × Zeltpflock | –, Sicherheitshinweis | [Herstellen](../gameplay/sammeln-quests-crafting-bauen.md#der-grundgedanke-anfrage--prüfung--ergebnis) | ☐ | |

### Feuerstelle (Feuer muss brennen)

| Nr. | Rezept | Zutaten | Ergebnis | Voraussetzung | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|---|
| I10 | **Beeren einkochen** | 4 × Beeren, 1 × Apfel | 1 × Beerenkompott | – | [Herstellen](../gameplay/sammeln-quests-crafting-bauen.md#der-grundgedanke-anfrage--prüfung--ergebnis) | ☐ | |
| I11 | **Fisch braten (Egli)** | 1 × Egli, 1 × Kräuter | 1 × Bratfisch | – | [Herstellen](../gameplay/sammeln-quests-crafting-bauen.md#der-grundgedanke-anfrage--prüfung--ergebnis) | ☐ | |
| I12 | **Fisch braten (Forelle)** | 1 × Forelle, 1 × Kräuter | 1 × Bratfisch | – | [Herstellen](../gameplay/sammeln-quests-crafting-bauen.md#der-grundgedanke-anfrage--prüfung--ergebnis) | ☐ | |
| I13 | **Gemüsesuppe kochen** | 2 × Gemüse, 1 × Kräuter | 1 × Gemüsesuppe | Kochen Stufe 2 | [Freischaltungen](../gameplay/alltagssysteme.md#freischaltungen-e-076) | ☐ | |
| I14 | **Tee aufgiessen** | 2 × Kräuter | 1 × Kräutertee | – | [Herstellen](../gameplay/sammeln-quests-crafting-bauen.md#der-grundgedanke-anfrage--prüfung--ergebnis) | ☐ | |
| I15 | **Pilze braten** | 2 × Pilze, 1 × Kräuter | 1 × Pilzpfanne | Kochen Stufe 2, Sicherheitshinweis | [Freischaltungen](../gameplay/alltagssysteme.md#freischaltungen-e-076) | ☐ | |
| I16 | **Rührei braten** | 2 × Ei, 1 × Milch, 1 × Kräuter | 1 × Rührei | Kochen Stufe 2 | [Freischaltungen](../gameplay/alltagssysteme.md#freischaltungen-e-076) | ☐ | |
| I17 | **Schlangenbrot backen** | 1 × Mehl, 1 × Milch | 2 × Schlangenbrot | – | [Herstellen](../gameplay/sammeln-quests-crafting-bauen.md#der-grundgedanke-anfrage--prüfung--ergebnis) | ☐ | |

### Nähtisch (im Pfadiheim oder selbst gebaut)

| Nr. | Rezept | Zutaten | Ergebnis | Voraussetzung | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|---|
| I18 | **Zeltblache nähen** | 2 × Stoff, 1 × Garn | 1 × Zeltblache | – | [Herstellen](../gameplay/sammeln-quests-crafting-bauen.md#der-grundgedanke-anfrage--prüfung--ergebnis) | ☐ | |
| I19 | **Garn spinnen** | 1 × Wolle | 2 × Garn | – | [Herstellen](../gameplay/sammeln-quests-crafting-bauen.md#der-grundgedanke-anfrage--prüfung--ergebnis) | ☐ | |
| I20 | **Schlafsack nähen** | 2 × Stoff, 2 × Wolle, 1 × Garn | 1 × Schlafsack | Handwerk Stufe 4 | [Freischaltungen](../gameplay/alltagssysteme.md#freischaltungen-e-076) | ☐ | |
| I21 | **Wimpel nähen** | 1 × Stoff, 1 × Garn, 1 × Farbe | 1 × Wimpel | – | [Herstellen](../gameplay/sammeln-quests-crafting-bauen.md#der-grundgedanke-anfrage--prüfung--ergebnis) | ☐ | |
| I22 | **Wolldecke stricken** | 3 × Wolle, 1 × Garn | 1 × Wolldecke | – | [Herstellen](../gameplay/sammeln-quests-crafting-bauen.md#der-grundgedanke-anfrage--prüfung--ergebnis) | ☐ | |

### Backofen (nur als Bauelement im eigenen Heim)

| Nr. | Rezept | Zutaten | Ergebnis | Voraussetzung | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|---|
| I23 | **Brot backen** | 2 × Mehl | 1 × Brot | Kochen Stufe 4 | [Freischaltungen](../gameplay/alltagssysteme.md#freischaltungen-e-076) | ☐ | |
| I24 | **Guetzli backen** | 1 × Mehl, 1 × Ei, 1 × Apfel | 4 × Kekse | Kochen Stufe 4 | [Freischaltungen](../gameplay/alltagssysteme.md#freischaltungen-e-076) | ☐ | |
| I25 | **Zopf backen** | 2 × Mehl, 1 × Milch, 1 × Ei | 1 × Zopf | Kochen Stufe 4 | [Freischaltungen](../gameplay/alltagssysteme.md#freischaltungen-e-076) | ☐ | |

## J. Bauen

Gebaut wird überall, wo Platz ist (Teil V). Lagerbauten gehen nur rund um das eigene Lager (Teil P).

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| J1 | B, Maus über eine Kachel | Name, Beschreibung und Material mit eigenem Vorrat | [Baumenü](../gameplay/bauen.md#15-technik) | ☐ | |
| J2 | Bau wählen, bewegen, mit R drehen | Vorschau grün oder rot, Drehung in 15°-Schritten | [Ablauf](../gameplay/bauen.md#13-ablauf) | ☐ | |
| J3 | Auf dem Weg, am Hang, auf einem anderen Bau und ohne Material klicken | Bauen wird abgelehnt, mit Grund | [Ablauf](../gameplay/bauen.md#13-ablauf) | ☐ | |
| J4 | Rechtsklick und Esc während der Vorschau | Bauen bricht ab, kein Material weg | [Ablauf](../gameplay/bauen.md#13-ablauf) | ☐ | |
| J5 | Eigenen Bau mit X abbauen | Alles Material zurück | [Ablauf](../gameplay/bauen.md#13-ablauf) | ☐ | |

### Einzelne Bauten

| Nr. | Bau | Material | Besonders prüfen | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|
| J6 | **Sitzbank** | 6 × Holz, 2 × Brett | Hinsetzen, Energie steigt | [Bauen](../gameplay/bauen.md#12-was-man-bauen-kann) | ☐ | |
| J7 | **Feuerstelle** | 10 × Stein, 4 × Holz | Anzünden (Sicherheitshinweis), kochen, im Kochfenster wieder löschen | [Bauen](../gameplay/bauen.md#12-was-man-bauen-kann) | ☐ | |
| J8 | **Nähtisch** | 4 × Holz, 4 × Brett, 2 × Nägel | Nähen möglich | [Bauen](../gameplay/bauen.md#12-was-man-bauen-kann) | ☐ | |
| J9 | **Zweierzelt** | 2 × Zeltblache, 4 × Zeltpflock | Nur im Lager; am Schluss wieder abbauen | [Bauen](../gameplay/bauen.md#14-das-lager-und-das-bauen) | ☐ | |
| J10 | **Gruppenzelt** | 4 × Zeltblache, 8 × Zeltpflock, 1 × Seil | Nur im Lager; am Schluss wieder abbauen | [Bauen](../gameplay/bauen.md#14-das-lager-und-das-bauen) | ☐ | |
| J11 | **Lagertor** | 8 × Holz, 2 × Seil | Nur im Lager; am Schluss wieder abbauen | [Bauen](../gameplay/bauen.md#14-das-lager-und-das-bauen) | ☐ | |
| J12 | **Fahnenmast** | 4 × Holz, 1 × Seil, 1 × Wimpel | Nur im Lager; am Schluss wieder abbauen | [Bauen](../gameplay/bauen.md#14-das-lager-und-das-bauen) | ☐ | |
| J13 | **Wimpelkette** | 2 × Holz, 1 × Seil, 2 × Wimpel | Nur im Lager; am Schluss wieder abbauen | [Bauen](../gameplay/bauen.md#14-das-lager-und-das-bauen) | ☐ | |
| J14 | **Lagertisch** | 4 × Brett, 4 × Nägel | Nur im Lager; am Schluss wieder abbauen | [Bauen](../gameplay/bauen.md#14-das-lager-und-das-bauen) | ☐ | |

### Bauprojekte in Etappen

| Nr. | Bau | Material total | Besonders prüfen | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|
| J15 | **Waldhütte** | 6 × Stein, 60 × Holz, 10 × Seil, 20 × Brett | Baukunst 4, 4 Etappen | [Bauprojekte](../gameplay/gemeinsames-bauen.md#bauprojekte) | ☐ | |
| J16 | **Baumhaus** | 80 × Holz, 20 × Seil, 40 × Brett, 10 × Nägel | Baukunst 6, rastet nur am Baumhaus-Baum im Fuchsenwald ein, Leiter benutzbar | [Bauprojekte](../gameplay/gemeinsames-bauen.md#bauprojekte) | ☐ | |
| J17 | **Aussichtsturm** | 20 × Stein, 120 × Holz, 60 × Brett, 30 × Seil | Baukunst 8, 5 Etappen, Treppen begehbar | [Bauprojekte](../gameplay/gemeinsames-bauen.md#bauprojekte) | ☐ | |
| J18 | **Hängebrücke** | 8 × Stein, 10 × Holz, 6 × Seil, 14 × Brett, 6 × Nägel | Steht schon als Baustelle an der Schlucht (Kapitel 5), nicht im Baumenü, nicht abreissbar | [Bauprojekte](../gameplay/gemeinsames-bauen.md#bauten-des-ganzen-tals-e-074) | ☐ | |
| J19 | **Ablauf an der Baustelle** | – | «Bringen», «Mitarbeiten», Gerüst, Punkte und Anteil, am Schluss XP und Ehrentafel | [Im Spiel](../gameplay/gemeinsames-bauen.md#im-spiel) | ☐ | |

## K. Minispiele

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| K1 | Knotentafel beim Pfadiheim öffnen | 9 Knoten in fester Reihe; der nächste ist erst nach dem vorigen offen | [Knoten](../gameplay/minispiele.md#1-knoten-knotentafel) | ☐ | |
| K2 | Knoten: **Samariterknoten** mit «Tipp» und einmal mit falschem Punkt | Tipp blinkt, falscher Punkt wackelt, Knoten zieht sich richtig fest und lässt sich mit echtem Seil nachknüpfen | [Knoten](../gameplay/minispiele.md#1-knoten-knotentafel) | ☐ | |
| K3 | Knoten: **Achterknoten** mit «Tipp» und einmal mit falschem Punkt | Tipp blinkt, falscher Punkt wackelt, Knoten zieht sich richtig fest und lässt sich mit echtem Seil nachknüpfen | [Knoten](../gameplay/minispiele.md#1-knoten-knotentafel) | ☐ | |
| K4 | Knoten: **Mastwurf** mit «Tipp» und einmal mit falschem Punkt | Tipp blinkt, falscher Punkt wackelt, Knoten zieht sich richtig fest und lässt sich mit echtem Seil nachknüpfen | [Knoten](../gameplay/minispiele.md#1-knoten-knotentafel) | ☐ | |
| K4b | Knoten: **Freundschaftsknoten** mit «Tipp» und einmal mit falschem Punkt | Tipp blinkt, falscher Punkt wackelt, Knoten zieht sich richtig fest und lässt sich mit echtem Seil nachknüpfen | [Knoten](../gameplay/minispiele.md#1-knoten-knotentafel) | ☐ | |
| K5 | Knoten: **Spierenstich** mit «Tipp» und einmal mit falschem Punkt | Tipp blinkt, falscher Punkt wackelt, Knoten zieht sich richtig fest und lässt sich mit echtem Seil nachknüpfen | [Knoten](../gameplay/minispiele.md#1-knoten-knotentafel) | ☐ | |
| K6 | Knoten: **Weberknoten** mit «Tipp» und einmal mit falschem Punkt | Tipp blinkt, falscher Punkt wackelt, Knoten zieht sich richtig fest und lässt sich mit echtem Seil nachknüpfen | [Knoten](../gameplay/minispiele.md#1-knoten-knotentafel) | ☐ | |
| K7 | Knoten: **Zimmermannsstich** mit «Tipp» und einmal mit falschem Punkt | Tipp blinkt, falscher Punkt wackelt, Knoten zieht sich richtig fest und lässt sich mit echtem Seil nachknüpfen | [Knoten](../gameplay/minispiele.md#1-knoten-knotentafel) | ☐ | |
| K8 | Knoten: **Palstek** mit «Tipp» und einmal mit falschem Punkt | Tipp blinkt, falscher Punkt wackelt, Knoten zieht sich richtig fest und lässt sich mit echtem Seil nachknüpfen | [Knoten](../gameplay/minispiele.md#1-knoten-knotentafel) | ☐ | |
| K9 | Knoten: **Kreuzbund** mit «Tipp» und einmal mit falschem Punkt | Tipp blinkt, falscher Punkt wackelt, Knoten zieht sich richtig fest und lässt sich mit echtem Seil nachknüpfen | [Knoten](../gameplay/minispiele.md#1-knoten-knotentafel) | ☐ | |
| K10 | Feuerschale in 1.5: falsche Reihenfolge, nasse Äste, dann richtig | Erklärung bei Fehlern; Glut im grünen Bereich halten | [Feuer](../gameplay/minispiele.md#1b-feuer-machen-feuerschale) | ☐ | |
| K11 | Angeln am tiefen Wasser: auswerfen, Biss, einholen | Spannung steuern mit E halten und loslassen; bei Riss ist nur der Fisch weg | [Angeln](../gameplay/minispiele.md#4-angeln) | ☐ | |
| K12 | Fisch fangen: **Egli** | Beisst am besten 8–18 Uhr, bei Sonnig, ab 0,6 m Tiefe. Eintrag im Fischbuch; unter 15 cm schwimmt er zurück | [Angeln](../gameplay/minispiele.md#4-angeln) | ☐ | |
| K13 | Fisch fangen: **Forelle** | Beisst am besten 5–8 Uhr und 18–21 Uhr, bei Regen oder Bewölkt, ab 0,8 m Tiefe. Eintrag im Fischbuch; unter 24 cm schwimmt er zurück | [Angeln](../gameplay/minispiele.md#4-angeln) | ☐ | |
| K14 | Fisch fangen: **Felchen** | Beisst am besten 6–10 Uhr, bei Leicht bewölkt, ab 2,0 m Tiefe. Eintrag im Fischbuch; unter 25 cm schwimmt er zurück | [Angeln](../gameplay/minispiele.md#4-angeln) | ☐ | |
| K15 | Fisch fangen: **Hecht** | Beisst am besten 6–9 Uhr und 17–20 Uhr, bei Bewölkt oder Nebel, ab 1,2 m Tiefe. Eintrag im Fischbuch; unter 45 cm schwimmt er zurück | [Angeln](../gameplay/minispiele.md#4-angeln) | ☐ | |
| K16 | Fisch fangen: **Saibling** | Beisst am besten 4–7 Uhr und 21–24 Uhr, bei Regen oder Nebel, ab 2,6 m Tiefe. Eintrag im Fischbuch; unter 22 cm schwimmt er zurück | [Angeln](../gameplay/minispiele.md#4-angeln) | ☐ | |
| K17 | Bogenschiessen auf der Spielwiese am See, beide Stände | 6 Pfeile, zu langes Halten zittert, Punkte stimmen mit den Treffern überein | [Bogen](../gameplay/minispiele.md#5-bogenschiessen) | ☐ | |
| K18 | Lied an der Leihgitarre: **Funken** | Vier Tasten im Takt, ab 60 % Treffern gelungen, Melodie passt zu den Tönen | [Musik](../gameplay/minispiele.md#6-musik-am-feuer) | ☐ | |
| K19 | Lied an der Leihgitarre: **Morgentau** | Vier Tasten im Takt, ab 60 % Treffern gelungen, Melodie passt zu den Tönen | [Musik](../gameplay/minispiele.md#6-musik-am-feuer) | ☐ | |
| K20 | Lied an der Leihgitarre: **Sieben Wege** | Vier Tasten im Takt, ab 60 % Treffern gelungen, Melodie passt zu den Tönen | [Musik](../gameplay/minispiele.md#6-musik-am-feuer) | ☐ | |
| K21 | Lied an der Leihgitarre: **Sternenlager** | Vier Tasten im Takt, ab 60 % Treffern gelungen, Melodie passt zu den Tönen | [Musik](../gameplay/minispiele.md#6-musik-am-feuer) | ☐ | |
| K22 | Lied an der Leihgitarre: **Am Tannbach** | Vier Tasten im Takt, ab 60 % Treffern gelungen, Melodie passt zu den Tönen | [Musik](../gameplay/minispiele.md#6-musik-am-feuer) | ☐ | |
| K23 | Mit eigener Gitarre (Dorfladen) spielen | Geht ohne Leihgitarre | [Musik](../gameplay/minispiele.md#6-musik-am-feuer) | ☐ | |

## L. Läden, Energie und Truhe

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| L1 | **Dorfladen Imhof**: etwas kaufen und verkaufen | Batzen und Rucksack stimmen; falsche Warengruppe wird nicht angekauft | [Läden](../gameplay/alltagssysteme.md#3-läden) | ☐ | |
| L2 | **Bäckerei Gisler**: etwas kaufen und verkaufen | Batzen und Rucksack stimmen; falsche Warengruppe wird nicht angekauft | [Läden](../gameplay/alltagssysteme.md#3-läden) | ☐ | |
| L3 | **Marktstand** in einem Dorf im offenen Land: kaufen, verkaufen | Eigenes Angebot; das gesuchte Produkt des Dorfes wird besser bezahlt | [Dörfer](../architecture/welt-und-zonen.md#offenes-land-und-dörfer) | ☐ | |
| L4 | **Hofladen** in einem Dorf im offenen Land: kaufen, verkaufen | Eigenes Angebot; das gesuchte Produkt des Dorfes wird besser bezahlt | [Dörfer](../architecture/welt-und-zonen.md#offenes-land-und-dörfer) | ☐ | |
| L5 | **Alpladen** in einem Dorf im offenen Land: kaufen, verkaufen | Eigenes Angebot; das gesuchte Produkt des Dorfes wird besser bezahlt | [Dörfer](../architecture/welt-und-zonen.md#offenes-land-und-dörfer) | ☐ | |
| L6 | Zu wenig Batzen, voller Rucksack | Kauf wird mit Grund abgelehnt | [Läden](../gameplay/alltagssysteme.md#3-läden) | ☐ | |
| L7 | Kleidungsstück kaufen und gleich anziehen | Stück bleibt im Fenster «Aussehen» verfügbar | [Kleider](../gameplay/aussehen.md#kleiderschrank-und-laden-e-073) | ☐ | |
| L8 | Arbeiten, bis die Energie unter 20 ist | Hinweis «Zeit für eine Pause!», etwas langsamer, kein Verlust | [Energie](../gameplay/alltagssysteme.md#2-energie-bedürfnis-system-e-008) | ☐ | |
| L9 | Rasten auf Baumstamm, Lehnstuhl und Bank | Figur sitzt, Energie steigt | [Energie](../gameplay/alltagssysteme.md#2-energie-bedürfnis-system-e-008) | ☐ | |
| L10 | Im Rucksack etwas essen | Energie steigt um den angezeigten Wert | [Energie](../gameplay/alltagssysteme.md#2-energie-bedürfnis-system-e-008) | ☐ | |
| L11 | Truhe beim Pfadiheim füllen, die in Lindwil öffnen | Gleicher Inhalt; «Alle einlagern», «Alle nehmen» klappen | [Truhe](../gameplay/sammeln-quests-crafting-bauen.md#persönliche-truhe-e-083) | ☐ | |
| L12 | Mit vollem Rucksack eine Belohnung holen | Sie liegt in der Truhe, mit Meldung | [Truhe](../gameplay/sammeln-quests-crafting-bauen.md#persönliche-truhe-e-083) | ☐ | |

## M. Entdecken und Tiere

| Nr. | Ort / Tier | Wo | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|
| M1 | **Glocke im Birkensee** | auf dem Grund | Banner «Entdeckt!», 30 XP, nur beim ersten Mal | [Entdeckungsorte](../architecture/welt-und-zonen.md#entdeckungsorte) | ☐ | |
| M2 | **Steg am Birkensee** | 146/98 | Banner «Entdeckt!», 20 XP, nur beim ersten Mal | [Entdeckungsorte](../architecture/welt-und-zonen.md#entdeckungsorte) | ☐ | |
| M3 | **Fuchsbau** | −260/40 | Banner «Entdeckt!», 20 XP, nur beim ersten Mal | [Entdeckungsorte](../architecture/welt-und-zonen.md#entdeckungsorte) | ☐ | |
| M4 | **Gipfel des Fuchsenhubels** | −150/−250 | Banner «Entdeckt!», 30 XP, nur beim ersten Mal | [Entdeckungsorte](../architecture/welt-und-zonen.md#entdeckungsorte) | ☐ | |
| M5 | **Gipfel des Grauhorns** | −260/−440 | Banner «Entdeckt!», 50 XP, nur beim ersten Mal | [Entdeckungsorte](../architecture/welt-und-zonen.md#entdeckungsorte) | ☐ | |
| M6 | **Alter Grenzstein** | −160/296 | Banner «Entdeckt!», 20 XP, nur beim ersten Mal | [Entdeckungsorte](../architecture/welt-und-zonen.md#entdeckungsorte) | ☐ | |
| M7 | **Hirschlichtung** | 330/−120 | Banner «Entdeckt!», 25 XP, nur beim ersten Mal | [Entdeckungsorte](../architecture/welt-und-zonen.md#entdeckungsorte) | ☐ | |
| M8 | **Alter Hochsitz** | −203/−69 | Banner «Entdeckt!», 20 XP, nur beim ersten Mal | [Entdeckungsorte](../architecture/welt-und-zonen.md#entdeckungsorte) | ☐ | |
| M9 | **Rastplatz am Wanderweg** | −131/−291 | Banner «Entdeckt!», 20 XP, nur beim ersten Mal | [Entdeckungsorte](../architecture/welt-und-zonen.md#entdeckungsorte) | ☐ | |
| M10 | **Storchennest im Ried** | 300/320 | Banner «Entdeckt!», 25 XP, nur beim ersten Mal | [Entdeckungsorte](../architecture/welt-und-zonen.md#entdeckungsorte) | ☐ | |
| M11 | **Gumpe am Tannbach** | 62/−222 | Banner «Entdeckt!», 25 XP, nur beim ersten Mal | [Entdeckungsorte](../architecture/welt-und-zonen.md#entdeckungsorte) | ☐ | |

Lage = x/z in Metern (x: Osten, z: Süden).

| Nr. | Ort / Tier | Wo | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|
| M12 | **Kuh** streicheln | Alp | «Muh!» | [Tiere](../gameplay/tiere.md#wie-sie-sich-verhalten) | ☐ | |
| M13 | **Ziege** streicheln | Alp | «Mäh!» | [Tiere](../gameplay/tiere.md#wie-sie-sich-verhalten) | ☐ | |
| M14 | **Schaf** streicheln | Alp | «Bäh!» | [Tiere](../gameplay/tiere.md#wie-sie-sich-verhalten) | ☐ | |
| M15 | **Schwein** streicheln | Alp | «Grunz!» | [Tiere](../gameplay/tiere.md#wie-sie-sich-verhalten) | ☐ | |
| M16 | **Pferd** streicheln | Alp | «Hühü!» | [Tiere](../gameplay/tiere.md#wie-sie-sich-verhalten) | ☐ | |
| M17 | **Katze** streicheln | Hof und Lindwil | «Miau!» | [Tiere](../gameplay/tiere.md#wie-sie-sich-verhalten) | ☐ | |
| M18 | **Bläss** streicheln | Lindwil | «Wuff!», wedelt | [Tiere](../gameplay/tiere.md#wie-sie-sich-verhalten) | ☐ | |
| M19 | **Reh** (17–10 Uhr) und **Fuchs** (17–9 Uhr) | Hochsitz, Hirschlichtung, Fuchsbau | Flüchten; wer stillsteht, kommt näher | [Tiere](../gameplay/tiere.md#wie-sie-sich-verhalten) | ☐ | |
| M20 | **Igel** (19–7 Uhr) | Pfadiheim, Lindwil | Rollt sich ein | [Tiere](../gameplay/tiere.md#wie-sie-sich-verhalten) | ☐ | |
| M21 | **Rotkehlchen, Eichhörnchen, Murmeltier** | Pfadiheim, Wald, Alp | Flüchten | [Tiere](../gameplay/tiere.md#wie-sie-sich-verhalten) | ☐ | |
| M22 | **Huhn, Ente, Steinadler** | Alp, Birkensee, in der Luft | Bewegen sich natürlich | [Tiere](../gameplay/tiere.md#wie-sie-sich-verhalten) | ☐ | |
| M23 | **Tafeln lesen** | Wegkreuz, Pfadiheim, Aussichtspunkt | Text passt zum Ort | [Interaktion](../gameplay/bewegung-kamera-interaktion.md#wie-interaktion-funktioniert) | ☐ | |
| M24 | **Laternen** an und aus | beim Pfadiheim | Licht wechselt | [Interaktion](../gameplay/bewegung-kamera-interaktion.md#wie-interaktion-funktioniert) | ☐ | |

## N. Zeit, Wetter und Leute

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| N1 | Einen ganzen Spieltag beobachten | Morgenrot, Tag, Abendrot, Nacht; nachts bleibt der Weg sichtbar | [Zeit](../gameplay/alltagssysteme.md#6-spielzeit-und-wetter-konzept-33) | ☐ | |
| N2 | Jede Wetterart sehen: Bewölkt, Gewitter, Leicht bewölkt, Nebel, Regen, Sonnig | Himmel, Nebel, Regen und Blitze passen zur Anzeige | [Wetter](../gameplay/alltagssysteme.md#6-spielzeit-und-wetter-konzept-33) | ☐ | |
| N3 | **Gisler** zu verschiedenen Zeiten besuchen | 5 Uhr Backstube, 12 Uhr Brunnen, 18 Uhr Dorfplatz; Sonntag zu. Text unter dem Namen passt, niemand springt oder steckt fest | [Tagespläne](../gameplay/alltagssysteme.md#7-tagespläne-der-figuren-konzept-2-npc-tagesabläufe-e-043) | ☐ | |
| N4 | **Imhof** zu verschiedenen Zeiten besuchen | Laden, 12 Uhr Brunnen; Mittwoch Marktstand. Text unter dem Namen passt, niemand springt oder steckt fest | [Tagespläne](../gameplay/alltagssysteme.md#7-tagespläne-der-figuren-konzept-2-npc-tagesabläufe-e-043) | ☐ | |
| N5 | **Eule** zu verschiedenen Zeiten besuchen | 6 Uhr Aussichtspunkt, dann Heim, 20 Uhr am Feuer. Text unter dem Namen passt, niemand springt oder steckt fest | [Tagespläne](../gameplay/alltagssysteme.md#7-tagespläne-der-figuren-konzept-2-npc-tagesabläufe-e-043) | ☐ | |
| N6 | **Rüegg** zu verschiedenen Zeiten besuchen | Waldrundgang, beim Heim, 17 Uhr auf dem Hochsitz. Text unter dem Namen passt, niemand springt oder steckt fest | [Tagespläne](../gameplay/alltagssysteme.md#7-tagespläne-der-figuren-konzept-2-npc-tagesabläufe-e-043) | ☐ | |
| N7 | **Vreni** zu verschiedenen Zeiten besuchen | Garten, 15 Uhr Brunnen; Samstag im Heim. Text unter dem Namen passt, niemand springt oder steckt fest | [Tagespläne](../gameplay/alltagssysteme.md#7-tagespläne-der-figuren-konzept-2-npc-tagesabläufe-e-043) | ☐ | |
| N8 | **Luca** zu verschiedenen Zeiten besuchen | beim Heim, 20 Uhr am Feuer; Freitag am Birkensee. Text unter dem Namen passt, niemand springt oder steckt fest | [Tagespläne](../gameplay/alltagssysteme.md#7-tagespläne-der-figuren-konzept-2-npc-tagesabläufe-e-043) | ☐ | |
| N9 | **Ayla** zu verschiedenen Zeiten besuchen | beim Heim, 20 Uhr am Feuer; Samstag-Nachmittag am Feuer. Text unter dem Namen passt, niemand springt oder steckt fest | [Tagespläne](../gameplay/alltagssysteme.md#7-tagespläne-der-figuren-konzept-2-npc-tagesabläufe-e-043) | ☐ | |
| N10 | **Mia, Jonas, Noa** zu verschiedenen Zeiten besuchen | Dorfplatz; Samstag ab 13:15 beim Falkennest. Text unter dem Namen passt, niemand springt oder steckt fest | [Tagespläne](../gameplay/alltagssysteme.md#7-tagespläne-der-figuren-konzept-2-npc-tagesabläufe-e-043) | ☐ | |
| N11 | Bahnhofvorstand, Wirt, Gubler, Bootsverleiher, Familie Zbinden ansprechen | Jede Figur antwortet passend | – | ☐ | |
| N12 | Auf Schritte, Schläge, Wasser, Tiere, Wetter und Knöpfe hören | Klingt passend und nicht zu laut (noch nie mit Ohren geprüft) | [Geräusche](../gameplay/geraeusche.md) | ☐ | |
| N13 | Auf Rauch, Gischt, Regenringe, Fussspuren und Staub achten | Effekte erscheinen am richtigen Ort | [Effekte](../grafik/effekte.md) | ☐ | |

## O. Dörfer, Eigenheim und Pfadiheim

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| O1 | Mit N ein Dorf im offenen Land besuchen | Kein Ladebildschirm, Dorfname am Eingang, danach mit Namen auf der Karte | [Dörfer](../architecture/welt-und-zonen.md#offenes-land-und-dörfer) | ☐ | |
| O2 | B → Eigenheim → «Platz suchen» (6 Holz, 2 Seil) | Grundstück 16 × 16 m, grün oder rot mit Grund | [Ablauf](../gameplay/heime.md#ablauf) | ☐ | |
| O3 | Zu nah an Weg, Haus, Hang, Baum versuchen | Ablehnung mit passendem Grund | [Ablauf](../gameplay/heime.md#ablauf) | ☐ | |
| O4 | Abstecken | Boden wird eben, Weg zur Strasse entsteht (wenn eine in der Nähe ist), Schild mit Spielname | [Ablauf](../gameplay/heime.md#ablauf) | ☐ | |
| O5 | B auf dem Grundstück: Seiten Bauen, Räume, Ausbau, Baupläne, Material | Alle fünf Seiten funktionieren, Suche findet Elemente | [Ablauf](../gameplay/heime.md#ablauf) | ☐ | |
| O6 | Boden, Wand, Tür, Dach, Treppe und Möbel setzen, R, Bild auf/ab | Einrasten im Raster, Möbel frei, Geschoss wechselt | [Bauregeln](../gameplay/heime.md#bauregeln) | ☐ | |
| O7 | Wand ohne Boden, Dach ohne Wand | Wird abgelehnt | [Bauregeln](../gameplay/heime.md#bauregeln) | ☐ | |
| O8 | Teil abbauen | Material zu 100 % im Lager des Heims | [Rechte](../gameplay/heime.md#wer-darf-was) | ☐ | |
| O9 | Ausbau: Obergeschoss, Keller, Estrich | In dieser Reihenfolge, Kosten werden abgezogen | [Ablauf](../gameplay/heime.md#ablauf) | ☐ | |
| O10 | Fertigen Bauplan «Kleine Hütte» setzen | Haus steht auf einen Schlag und ist begehbar | [Ablauf](../gameplay/heime.md#ablauf) | ☐ | |
| O11 | Einen Raum fertig einrichten (z. B. Schlafraum: 3 Betten, 1 Lampe) | «Neuer Raum fertig», einmalig XP, 16 Raumarten möglich | [Räume](../gameplay/heime.md#räume) | ☐ | |
| O12 | Im Heim benutzen: **Sofa, Bett** | Hinsetzen, Ausruhen | [Räume](../gameplay/heime.md#räume) | ☐ | |
| O13 | Im Heim benutzen: **Lampe** | Licht an und aus | [Räume](../gameplay/heime.md#räume) | ☐ | |
| O14 | Im Heim benutzen: **Kleiderschrank, Kostümständer oder Spiegel** | Fenster «Aussehen» | [Räume](../gameplay/heime.md#räume) | ☐ | |
| O15 | Im Heim benutzen: **Bücherregal, Bilderbuch** | Bilderbücher mit 4 Seiten | [Räume](../gameplay/heime.md#räume) | ☐ | |
| O16 | Im Heim benutzen: **Werkbank, Kochstelle, Nähtisch, Backofen** | Passende Rezepte | [Räume](../gameplay/heime.md#räume) | ☐ | |
| O17 | Im Heim benutzen: **Sitzungstisch** | Lager planen | [Räume](../gameplay/heime.md#räume) | ☐ | |
| O18 | Im Heim benutzen: **Knotentisch** | Knoten üben | [Räume](../gameplay/heime.md#räume) | ☐ | |
| O19 | Im Heim benutzen: **Lagerregal** | Materiallager der Abteilung | [Räume](../gameplay/heime.md#räume) | ☐ | |
| O20 | Im Heim benutzen: **Truhe** | Persönliche Truhe | [Räume](../gameplay/heime.md#räume) | ☐ | |
| O21 | Im Heim benutzen: **Leiter, Tür** | Klettern, Tür geht von selbst auf | [Räume](../gameplay/heime.md#räume) | ☐ | |
| O22 | «Umziehen» an einen anderen Ort | Alles kommt mit, alter Platz wird frei | [Ablauf](../gameplay/heime.md#ablauf) | ☐ | |
| O23 | Leeres Eigenheim aufgeben | Grundstück ist weg, neues möglich | [Rechte](../gameplay/heime.md#wer-darf-was) | ☐ | |
| O24 | Pfadiheim abstecken (Abteilung nötig, 10 Holz, 4 Seil) | 28 × 28 m, Schild mit Namen der Abteilung, Bezahlung auch aus dem Materiallager | [Rechte](../gameplay/heime.md#wer-darf-was) | ☐ | |
| O25 | Eigenheim fern von jedem Dorf und im Tannental abstecken | Geht beides; ohne Strasse in der Nähe entsteht kein Weg | [Wo es nicht geht](../gameplay/heime.md#wo-es-nicht-geht) | ☐ | |
| O26 | Neben Eule, Falkennest, Häusern von Lindwil und auf einem Laufweg versuchen | Ablehnung mit passendem Grund | [Wo es nicht geht](../gameplay/heime.md#wo-es-nicht-geht) | ☐ | |
| O27 | Auf dem eigenen Grundstück B → «Andere Bauten» → Sitzbank | Steht im Garten, lässt sich wieder abbauen | [Wer darf was](../gameplay/heime.md#wer-darf-was) | ☐ | |
| O28 | Sitzbank auf ein fremdes Grundstück oder das Pfadiheim einer fremden Abteilung setzen (zu zweit) | Rot: «Dieses Grundstück gehört jemand anderem.» | [Wer darf was](../gameplay/heime.md#wer-darf-was) | ☐ | |

## P. Lager

Tafel «Lager planen» beim Pfadiheim. Einmal ganz durchspielen.

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| P1 | «Dieses Lager planen» | Fünf Reiter: Programm, Kalender, Ämtli, Budget, Lagerplaner | [Lagerfenster](../gameplay/lager.md#5-lagerfenster-mit-reitern-block-e) | ☐ | |
| P2 | Programm: «Vorschlag übernehmen», einzelne Blöcke ändern | Mindestens 3 Blöcke auf 2 Tage nötig, Kalender zeigt dasselbe | [7 Schritte](../gameplay/lager.md#2-die-7-schritte-prüfung-m5-testsintegrationtest_campgd) | ☐ | |
| P3 | Materialliste ansehen und auffüllen | Rot und grün stimmen; ohne Material kein Start | [7 Schritte](../gameplay/lager.md#2-die-7-schritte-prüfung-m5-testsintegrationtest_campgd) | ☐ | |
| P4 | Ämtli verteilen | Höchstens 2 pro Person, selbst mindestens 1 | [Ämtli und Budget](../gameplay/lager.md#6-ämtli-lagerbudget-und-eigene-vorlagen-block-e-e-037) | ☐ | |
| P5 | Budget: Beitrag ändern | Muss aufgehen; kleiner Überschuss ist «fair» | [Ämtli und Budget](../gameplay/lager.md#6-ämtli-lagerbudget-und-eigene-vorlagen-block-e-e-037) | ☐ | |
| P6 | «Lager starten» | Aufgabe «Ein Platz für das Lager»; nach dem Setzen stehen Zelte, Küche, Luca und Ayla dort | [7 Schritte](../gameplay/lager.md#2-die-7-schritte-prüfung-m5-testsintegrationtest_campgd) | ☐ | |

### Programmpunkte und Ämtli

| Nr. | Aufgabe | Schritte | Belohnung | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|
| P7 | **Geländespiel** | 1. Finde den Posten in der Umgebung (Karte!)<br>2. Hol das Zeichen beim Posten<br>3. Bring es zur Lagerfahne | 60 XP | [Aktivitäten](../gameplay/lager.md#3-lagervorlage-im-ecamp-format) | ☐ | |
| P8 | **Knotenkurs** | 1. Knüpf zwei Knoten an der Knotentafel<br>2. Zeig Luca deine Knoten | 50 XP | [Aktivitäten](../gameplay/lager.md#3-lagervorlage-im-ecamp-format) | ☐ | |
| P9 | **Kochen** | 1. Koch an der Kochstelle<br>2. Ruf Ayla zum Essen | 50 XP | [Aktivitäten](../gameplay/lager.md#3-lagervorlage-im-ecamp-format) | ☐ | |
| P10 | **Lagerbau** | 1. Bau in deinem Lager eine Sitzbank<br>2. Zeig Luca die Bank | 70 XP | [Aktivitäten](../gameplay/lager.md#3-lagervorlage-im-ecamp-format) | ☐ | |
| P11 | **Nachtwanderung** | 1. Wandere zur Aussicht in der Nähe des Lagers<br>2. Erzähl Ayla, was du gesehen hast | 60 XP | [Aktivitäten](../gameplay/lager.md#3-lagervorlage-im-ecamp-format) | ☐ | |
| P12 | **Zeltbau** | 1. Stell in deinem Lager ein Zweierzelt auf<br>2. Zeig Ayla dein Zelt | 70 XP | [Aktivitäten](../gameplay/lager.md#3-lagervorlage-im-ecamp-format) | ☐ | |
| P13 | **Ämtli Feuer** | 1. Leg Feuerholz bei der Kochstelle bereit<br>2. Sag Luca, dass genug Holz da ist | 25 XP | [Ämtli und Budget](../gameplay/lager.md#6-ämtli-lagerbudget-und-eigene-vorlagen-block-e-e-037) | ☐ | |
| P14 | **Ämtli Küche** | 1. Wasch das Lagergeschirr ab<br>2. Sag Ayla, dass die Küche sauber ist | 25 XP | [Ämtli und Budget](../gameplay/lager.md#6-ämtli-lagerbudget-und-eigene-vorlagen-block-e-e-037) | ☐ | |
| P15 | **Ämtli Material** | 1. Ordne das Materialzelt<br>2. Melde Luca, was fehlt | 25 XP | [Ämtli und Budget](../gameplay/lager.md#6-ämtli-lagerbudget-und-eigene-vorlagen-block-e-e-037) | ☐ | |
| P16 | **Ämtli Sanität** | 1. Prüf die Sanitätskiste<br>2. Zeig Ayla, wo das Pflaster ist | 25 XP | [Ämtli und Budget](../gameplay/lager.md#6-ämtli-lagerbudget-und-eigene-vorlagen-block-e-e-037) | ☐ | |
| P17 | **Lager abbauen** | 1. Bau deine Lagerbauten ab<br>2. Hilf der Falkennest, ihre Zelte abzubauen<br>3. Räum den Lagerplatz auf<br>4. Verabschiede dich von Luca | 40 XP | [Lager](../gameplay/bauen.md#14-das-lager-und-das-bauen) | ☐ | |

### Abschluss

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| P18 | Mitten im Lager beenden und neu starten | Lager läuft an derselben Stelle weiter | [7 Schritte](../gameplay/lager.md#2-die-7-schritte-prüfung-m5-testsintegrationtest_campgd) | ☐ | |
| P19 | Lager abschliessen, solange noch etwas steht | Geht nicht; erst nach vollständigem Abbau | [Lager](../gameplay/bauen.md#14-das-lager-und-das-bauen) | ☐ | |
| P20 | Lager ganz abschliessen | Belohnung, Abzeichen «Erstes Lager» und «Die verschollene Expedition», Eintrag in der Lagerchronik | [7 Schritte](../gameplay/lager.md#2-die-7-schritte-prüfung-m5-testsintegrationtest_campgd) | ☐ | |
| P21 | «Als Vorlage für Solo speichern» | Erscheint unter «Eigene Vorlagen» | [Ämtli und Budget](../gameplay/lager.md#6-ämtli-lagerbudget-und-eigene-vorlagen-block-e-e-037) | ☐ | |
| P22 | Lagerplaner mit Docker (freiwillig): «Im Lagerplaner speichern» | Punkt ● statt ○, Lager erscheint in der Liste | [eCamp](../architecture/ecamp-integration.md#113-was-im-spiel-davon-ankommt-spielerisch) | ☐ | |

## Q. Abteilung

Ab Kapitel 2. Gründen geht allein, der Rest braucht eine zweite Person.

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| Q1 | G vor Kapitel 2 | Gründen ist noch nicht möglich, mit Hinweis | [Abteilungen](../gameplay/abteilungen.md#im-spiel) | ☐ | |
| Q2 | Gründen: Name, Logo, Krawattenfarben, Schwerpunkt, Beschreibung | Abteilung erscheint im Verzeichnis, Figur trägt das Halstuch in der Farbe | [Abteilungen](../gameplay/abteilungen.md#im-spiel) | ☐ | |
| Q3 | Name mit gesperrtem Wort oder Telefonnummer | Wird abgelehnt | [Abteilungen](../gameplay/abteilungen.md#im-spiel) | ☐ | |
| Q4 | Lagerplatz am Schild wählen (Fuchs, Dachs, Reh, Luchs) | Wimpel weht, Schild zeigt den Namen | [Abteilungen](../gameplay/abteilungen.md#im-spiel) | ☐ | |
| Q5 | Auf dem Abteilungsplatz bauen | Bau gehört der Abteilung | [Abteilungen](../gameplay/abteilungen.md#im-spiel) | ☐ | |
| Q6 | Materiallager: einlagern, entnehmen | Protokolleintrag; Tageslimit 10 für Mitglieder | [Abteilungen](../gameplay/abteilungen.md#im-spiel) | ☐ | |
| Q7 | Zweite Person tritt bei (offen und auf Anfrage) | Direkt bzw. nach Annahme durch die Leitung | [Abteilungen](../gameplay/abteilungen.md#im-spiel) | ☐ | |
| Q8 | Rollen vergeben | Rechte ändern sich entsprechend | [Abteilungen](../gameplay/abteilungen.md#im-spiel) | ☐ | |
| Q9 | Chronik ansehen | Gründung, Platz, Lager und Bauten stehen drin | [Abteilungen](../gameplay/abteilungen.md#im-spiel) | ☐ | |
| Q10 | Austreten | Material bleibt bei der Abteilung | [Abteilungen](../gameplay/abteilungen.md#im-spiel) | ☐ | |
| Q11 | Wahl bei inaktiver Leitung | Braucht 30 Tage Abwesenheit, von Hand kaum prüfbar | [Inaktivität](../gameplay/abteilungen.md#regeln-bei-inaktivität-aktiv--in-den-letzten-30-tagen-eingeloggt) | ☐ | |

## R. Mehrspieler, Gruppe und Chat

Mit zwei Fenstern prüfen (siehe Vorbereitung). Freien Chat gibt es erst nach Aufgabe 1.2.

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| R1 | «Spiel für andere öffnen», mit zweitem Fenster beitreten | Beide sehen sich mit Namen, Aussehen und Bewegung | [Netzwerk](../multiplayer/netzwerk.md#wie-startet-man-ein-gemeinsames-spiel) | ☐ | |
| R2 | Falsche Adresse | Verständliche Fehlermeldung im Startmenü | [Netzwerk](../multiplayer/netzwerk.md#wie-startet-man-ein-gemeinsames-spiel) | ☐ | |
| R3 | Host beendet das Spiel | Gast landet im Startmenü mit Grund | [Netzwerk](../multiplayer/netzwerk.md#wie-startet-man-ein-gemeinsames-spiel) | ☐ | |
| R4 | Ungültiger Name (zu kurz, Telefonnummer) | Figur heisst «Pfadi …» | [Netzwerk](../multiplayer/netzwerk.md#wie-startet-man-ein-gemeinsames-spiel) | ☐ | |
| R5 | Baum fällen, Sitzbank bauen | Die andere Person sieht es | [Netzwerk](../multiplayer/netzwerk.md#wie-startet-man-ein-gemeinsames-spiel) | ☐ | |
| R6 | K: einladen, annehmen, ablehnen, verlassen | Gruppe stimmt bei beiden, höchstens 6 | [Gruppen](../gameplay/gruppenquests.md#im-spiel) | ☐ | |
| R7 | Seilbrücke zu zweit | Eine hält (60 s), eine knüpft; beide bekommen den Schritt und +10 % XP | [Gruppen](../gameplay/gruppenquests.md#im-spiel) | ☐ | |
| R8 | Seilbrücke allein mit Luca oder Ayla | Begleitung geht ans Ostufer; zweites «Mastwurf knüpfen» baut die Brücke | [Gruppen](../gameplay/gruppenquests.md#im-spiel) | ☐ | |
| R9 | Luca oder Ayla mitnehmen und zurückschicken | Folgen, gehen zurück an ihren Platz | [Gruppen](../gameplay/gruppenquests.md#im-spiel) | ☐ | |
| R10 | An einer Baustelle mithelfen: «nur ich», «meine Abteilung», «alle» | Nur Berechtigte können helfen, Anteile stimmen | [Mithelfen](../gameplay/gemeinsames-bauen.md#im-spiel) | ☐ | |
| R11 | Enter: Umgebung, Gruppe, Abteilung | Richtige Empfänger; Sprechblase in der Umgebung (30 m) | [Chat](../gameplay/chat-und-moderation.md#im-spiel) | ☐ | |
| R12 | Alle Schnellsätze und 6 Emotes | Satz bzw. Bewegung bei beiden sichtbar, auch vor 1.2 | [Chat](../gameplay/chat-und-moderation.md#im-spiel) | ☐ | |
| R13 | Gesperrtes Wort; danach erfundene Telefonnummer oder Link | Sternchen; Nachricht mit Daten wird gar nicht verschickt | [Chat](../gameplay/chat-und-moderation.md#im-spiel) | ☐ | |
| R14 | 6 Nachrichten schnell, dieselbe zweimal | Bremse mit Hinweis; «×2» | [Chat](../gameplay/chat-und-moderation.md#im-spiel) | ☐ | |
| R15 | ⚙: Kanal ausblenden, «Nur Schnellchat» | Wirkt sofort | [Chat](../gameplay/chat-und-moderation.md#im-spiel) | ☐ | |
| R16 | Stumm, Blockieren, Melden | Nachrichten weg; Blockierte sehen sich nicht; Meldung wird bestätigt | [Chat](../gameplay/chat-und-moderation.md#im-spiel) | ☐ | |

## S. Abzeichen und Fortschritt

| Nr. | Abzeichen | Bedingung | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|---|
| S1 | **Ankunft** | Die erste Aufgabe im Tannental erledigt. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S2 | **Pfadiname** | Deinen Pfadinamen erhalten. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S3 | **Zuverlässig** | 10 Aufgaben erledigt. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S4 | **Wegfinder/in** | Pfadi-Rang 5 erreicht. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S5 | **Naturkenntnisse Bronze** | Naturkenntnisse auf Stufe 4. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S6 | **Handwerk Bronze** | Handwerk auf Stufe 4. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S7 | **Baukunst Bronze** | Baukunst auf Stufe 4. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S8 | **Orientierung Bronze** | Orientierung auf Stufe 4. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S9 | **Hilfsbereit** | 10 gute Taten. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S10 | **Allzeit bereit** | 50 gute Taten. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S11 | **Weitblick** | Den Aussichtspunkt auf dem Falkenhügel erreicht. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S12 | **Fleissige Hände** | 100 Dinge in der Natur gesammelt. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S13 | **Erstes Lager** | Ein Lager vom Planen bis zum Abbauen erlebt. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S14 | **Baumeister/in** | 5 Bauten errichtet. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S15 | **Mit angepackt** | An einem Gemeinschaftsbau mitgeholfen. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S16 | **Knotenkönig/in** | Alle 9 Knoten geknüpft. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S17 | **Geschickt** | 10 Gegenstände hergestellt. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S18 | **Erster Lohn** | Eine Job-Schicht abgeschlossen. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S19 | **Im Regen getanzt** | Bei Regen gesprungen – einfach so. | Vorher «???» im Pass (20 Sprünge) | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S20 | **Die verschollene Expedition** | Lagerabzeichen: Wochenendlager Falkennest abgeschlossen. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S21 | **Entdecker** | Drei besondere Orte im Tannental entdeckt. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S22 | **Tannental-Kenner** | Alle Entdeckungsorte im Tannental gefunden – vom Storchennest bis zum Gipfelbuch. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S23 | **Fischbuch** | Alle fünf Fischarten gefangen. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S24 | **Ruhige Hand** | Beim Bogenschiessen 36 Punkte in einer Runde. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |
| S25 | **Lagerfeuerlieder** | Alle Lieder am Feuer gespielt. | Meldung, Bild im Pass | [Abzeichen](../gameplay/alltagssysteme.md#1-fortschritt-pfadi-rang-fähigkeiten-abzeichen-batzen) | ☐ | |

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| S26 | Pfadi-Pass: Album jeder Stufe öffnen (Wolf, Pfadi, Pio, Rover) | Je 3 Etappen, dazu 24 bzw. 25 Spezabzeichen; Klick zeigt die Aufgaben | [Stufen](../gameplay/abzeichen.md) | ☐ | |
| S27 | Wissensfrage richtig und falsch beantworten | Richtig zählt, falsch kostet nichts | [Stufen](../gameplay/abzeichen.md#wie-es-funktioniert) | ☐ | |
| S28 | Ein Spezabzeichen fertig machen | Abzeichen im Album, Zähler stimmen | [Stufen](../gameplay/abzeichen.md#wie-es-funktioniert) | ☐ | |
| S29 | Fähigkeit aufsteigen lassen | Meldung nennt die neue Freischaltung | [Freischaltungen](../gameplay/alltagssysteme.md#freischaltungen-e-076) | ☐ | |

## T. Speichern

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| T1 | Beenden und «Weiterspielen» | Ort, Rucksack, Aufgaben, Batzen, Gebäude, Uhrzeit und Truhe wie vorher | [Persistenz](../architecture/persistenz.md#8-umsetzung-stand-2026-12-19-block-b-woche-8-vorgezogen) | ☐ | |
| T2 | Etwas bauen, dann das Programm im Task-Manager beenden, neu starten | Bau und Rucksack stimmen, nichts doppelt; höchstens 60 s Bewegung verloren | [Persistenz](../architecture/persistenz.md#8-umsetzung-stand-2026-12-19-block-b-woche-8-vorgezogen) | ☐ | |
| T3 | Gefällte Bäume nach dem Neustart | Strunk oder junger Baum steht noch da | [Abbauen](../gameplay/ressourcen-abbauen.md#so-funktioniert-es) | ☐ | |

## Bekannte Lücken: kein Fehler

Das fehlt noch oder ist bewusst so. Bitte nicht als ❌ notieren.

| Thema | Stand |
|---|---|
| Brot, Guetzli und Zopf selbst backen | Der Backofen steht nur im eigenen Heim |
| Fähigkeiten Kreativität, Team, Erste Hilfe, Überleben, Organisation | Schalten noch nichts frei |
| Baumenü | Zeigt auch Bauten, die am Ort nicht erlaubt sind |
| Laternen im Mehrspieler | Zustand wird nicht geteilt |
| Tiere im Mehrspieler | Stehen bei jeder Person an einem anderen Ort |
| Begleiter | Gehen gerade auf das Ziel zu, ohne Hindernisse zu umgehen |
| Spielgruppe, Begleitung, Seilbrücke | Sind nach einem Neustart weg |
| Schnellreise, Schenken und Tauschen, Hintergrundmusik | Noch nicht im Spiel |

## Gefundene Fehler

| Nr. im Plan | Was passiert | Wie nachstellen | Wichtigkeit |
|---|---|---|---|
| | | | |

## U. Neu nach Spieltest 1

Doku zu U1 bis U9: [Ausbildung und Kurse](../gameplay/ausbildung-und-kurse.md).

| Nr. | Was tun | Erwartet | OK | Bemerkung |
|---|---|---|---|---|
| U1 | Neues Spiel, Einleitung ansehen | Danach Anleitung mit fünf Karten; auch im Pausenmenü | ☐ | |
| U2 | Vor Abschluss von 1.6 auf einer Strasse aus dem Tal gehen | Absperrung mit Tafel, Hinweis, man kommt nicht weiter | ☐ | |
| U3 | 1.6 Bereit fürs Abenteuer | Samariterknoten, Kurs, Eule; 80 XP, 20 Batzen | ☐ | |
| U4 | Danach dieselbe Strasse | Absperrung weg, Kapitel 1 abgeschlossen, «Hinaus ins Land» läuft | ☐ | |
| U5 | «Hinaus ins Land» spielen | Dorf, Vereinstafel, Kurs | ☐ | |
| U6 | Je ein Dorf, einen Weiler und ein Alpdorf ansehen | Feuerstelle, Übungsposten, Vereins- und Knotentafel, nichts steht im Weg | ☐ | |
| U7 | Alle 23 Kurse durchgehen | Texte stimmen, Zeichnungen passen, drei Abzeichen | ☐ | |
| U8 | Morsetaste mit Maus und Leertaste | Kurz = Punkt, halten = Strich, Fehler beginnt neu | ☐ | |
| U8b | Kurs «Morsen: die ersten Zeichen», A und N senden | Merkhilfe erklärt die Silben, das O in a-T**O**M und N**O**-ra ist fett | ☐ | |
| U8c | Morsekurs beim Üben, «Morsekarte zeigen», «Drucken (A6)», mit 100 % drucken | Browser öffnet sich, Karte misst 148 × 105 mm und ist gut lesbar | ☐ | |
| U8d | Morsekurs im Modus «Prüfung», nur mit der ausgedruckten Karte | Keine Karte und keine Hinweise im Spiel, am Schluss Fehlversuche und ★ in der Liste | ☐ | |
| U8e | «Morsen: empfangen» und «Morsen: Zahlen» üben: «Abspielen» drücken, selbst morsen | Lampe, Ton und Weg auf der Karte laufen gleichzeitig, beim Morsen leuchtet der Weg schon beim Drücken, Tempo angenehm, Ton nicht zu laut und ohne Knacken | ☐ | |
| U8f | «Morsen: ganze Wörter» und «Morsen mit Flaggen» üben, Zeichen und Figuren anklicken | Die Karte zeigt den Weg bis zum angeklickten Zeichen | ☐ | |
| U9 | Aufgaben der Leute im Dorf (Kurse, Höck) | Annehmbar, wiederholbar, je 40 XP | ☐ | |
| U10 | V und H drücken | V: Mauszeiger frei, Figur steht; H: Minikarte weg und wieder da | ☐ | |
| U11 | Im Rucksack und an der Werkbank über einen Rohstoff fahren | Es steht, woher er kommt | ☐ | |
| U12 | Glocke putzen, Äste wegräumen, danach nochmals hingehen | Sichtbar sauber oder weg, kein [E], bis es die Aufgabe wieder gibt | ☐ | |
| U13 | Alle 15 Knoten und 5 Bünde mit einem Seil nachknüpfen | Anleitung stimmt mit dem echten Knoten überein | ☐ | |
| U14 | Pfadi-Pass, Wolf- und Pfadistufe | Echte Abzeichen, Zweisternwolf mit dem Original vergleichen | ☐ | |

## V. Frei bauen und lagern

Doku: [Bauen](../gameplay/bauen.md).

| Nr. | Was tun | Erwartet | OK | Bemerkung |
|---|---|---|---|---|
| V1 | Sitzbank an fünf beliebigen Orten bauen, auch weit draussen | Geht überall, wo die Vorschau grün ist | ☐ | |
| V2 | Vorschau auf Weg, Hang, Ufer, neben eine Tafel und in die Dorfmitte halten | Rot, und der Hinweis sagt, warum | ☐ | |
| V3 | Lager starten und an drei verschiedenen Orten aufstellen (je ein Lager oder umziehen) | Zelte, Tisch und Figuren stehen sauber auf dem Boden | ☐ | |
| V4 | Lagerplatz in den Wald halten | Hinweis nennt die Zahl der Bäume; nach dem Fällen geht es | ☐ | |
| V5 | Geländespiel und Nachtwanderung an einem steilen Ort | Posten und Aussicht sind zu Fuss erreichbar | ☐ | |
| V6 | Baumenü mit Haken «Für … bauen» | Bau gehört der Abteilung, andere Mitglieder können helfen | ☐ | |
| V7 | Zu zweit: ins Lager der anderen Person gehen | Man sieht alles, kann aber nichts benutzen, bauen oder abbauen | ☐ | |

## W. Reiten und Ställe

Doku: [Reiten](../gameplay/reiten.md).

| Nr. | Was tun | Erwartet | OK | Bemerkung |
|---|---|---|---|---|
| W1 | Reitstall in Lindwil besuchen (westlich vom Dorfplatz, hinter der Gasse) | Weide, Boxen, Stallmeister; ansprechen öffnet das Fenster | ☐ | |
| W2 | Je ein Dorf, einen Weiler und ein Alpdorf ansehen | Stall am Dorfrand, eben, nichts steckt ineinander | ☐ | |
| W3 | Pferd mieten und in allen vier Gangarten reiten | Tempo, Bewegung und Hufschlag passen zusammen, Hufe rutschen nicht | ☐ | |
| W4 | Über einen Zaun oder Stamm springen, bergauf und durch einen Bach reiten | Flüssig, die Figur bleibt im Sattel | ☐ | |
| W5 | Pferd kaufen, Sattel und Trense kaufen und anlegen | Vorher nur Schritt, danach Galopp | ☐ | |
| W6 | Lange reiten, dann füttern, putzen, Hufe auskratzen | Balken sinken beim Reiten, Pferd wird sichtbar schmutzig und wieder sauber | ☐ | |
| W7 | Jede Abteilung der Sattelkammer ansehen | Bilder und Vorschau stimmen, Zubehör liegt sauber am Pferd | ☐ | |
| W8 | Reitbeteiligung werden, an einem falschen und einem richtigen Tag aufsteigen | Falscher Tag: Hinweis mit dem nächsten Reittag. Richtiger Tag: Beitrag | ☐ | |
| W9 | Eigenes Pferd ausschreiben und einen Tag warten | Jemand aus dem Dorf meldet sich und zahlt an den Reittagen | ☐ | |
| W10 | Absteigen, weggehen, mit F rufen | Das Pferd kommt; zu weit weg sagt ein Hinweis, warum nicht | ☐ | |
| W11 | Zu zweit reiten, Inserat der anderen Person annehmen | Man sieht Pferd, Zubehör und Bewegung der anderen Person | ☐ | |
| W12 | Speichern, beenden, laden | Pferd, Name, Zubehör und Beteiligung sind noch da | ☐ | |

## X. Kanu, Fotos, Bedienungshilfen und Abteilungen

| Nr. | Was tun | Erwartet | Doku | OK | Bemerkung |
|---|---|---|---|---|---|
| X1 | Spiegelsee suchen: vom Hochsitz dem Weg nach Westen folgen | Steg, Kanu-Verleih und Badeplatz; der Ort zählt als Entdeckung | [Kanu](../gameplay/kanu.md) | ☐ | |
| X2 | Kanu mieten, paddeln, beim Steg aussteigen | 10 Batzen; W/S vor und zurück, A/D drehen; am Steg ist das Kanu zurückgegeben | [Kanu](../gameplay/kanu.md) | ☐ | |
| X3 | Alle sechs Bojen der Reihe nach abfahren | Nächste Boje orange mit Fahne; Zeit läuft; nach der ersten Runde 30 XP und eigene Bestzeit | [Kanu](../gameplay/kanu.md) | ☐ | |
| X4 | Zu zweit: zweite Person schwimmt ans Kanu und drückt E | Sitzt vorne, zusammen schneller; bei beiden ruckelt nichts | [Kanu](../gameplay/kanu.md) | ☐ | |
| X5 | Schilf, Tannzapfen, Heublumen, Bergkristall und Harz suchen | Schilf an Seen, Zapfen im Wald, Heublumen auf der Alp Sonnenegg, Kristall in der Tannbachschlucht, Harz im Nebeltal | [Sammeln](../gameplay/sammeln-quests-crafting-bauen.md) | ☐ | |
| X6 | Die Rezepte dazu herstellen: Schilfmatte, Zapfenkranz, Heublumentee, Kristallanhänger, Harzfackeln | Jedes gelingt; Bild und Text passen | [Sammeln](../gameplay/sammeln-quests-crafting-bauen.md) | ☐ | |
| X7 | Mit O die Kamera nehmen, zoomen, Figur mit E verstecken, Bild machen | Bild liegt im Fotoalbum; keine Anzeige und kein gelber Rand auf dem Bild | [Fotografieren](../gameplay/fotografieren.md) | ☐ | |
| X8 | Verschiedene Tiere fotografieren, Naturkunde-Album öffnen | Neues Tier: 10 XP und ein Text dazu; ein verdecktes oder winziges Tier zählt nicht | [Fotografieren](../gameplay/fotografieren.md) | ☐ | |
| X9 | Bei Förster Rüegg «Mit der Kamera auf der Pirsch» und «Ein Reh in der Dämmerung» | Beide lassen sich abschliessen | [Fotografieren](../gameplay/fotografieren.md) | ☐ | |
| X10 | Esc → Bedienungshilfen: Schrift auf 150 %, alle Fenster öffnen | Alles lesbar; was nicht passt, lässt sich rollen; nach einem Neustart noch so | [Bedienungshilfen](../gameplay/bedienungshilfen.md) | ☐ | |
| X11 | «Entspannte Minispiele» einschalten: angeln, Lied, Bogen, Feuer | Spürbar langsamer und gutmütiger, gleiche Belohnung | [Bedienungshilfen](../gameplay/bedienungshilfen.md) | ☐ | |
| X12 | «Haltetasten umschalten» einschalten: rennen, Baum fällen, tauchen, angeln | Einmal drücken ein, nochmals aus; beim Stehenbleiben hört das Rennen auf | [Bedienungshilfen](../gameplay/bedienungshilfen.md) | ☐ | |
| X13 | Esc → Rückmeldung geben, einmal normal und einmal mit einer Telefonnummer | Erstes wird verdankt und steht in `feedback.jsonl` im Speicherordner, zweites abgelehnt | [Bedienungshilfen](../gameplay/bedienungshilfen.md) | ☐ | |
| X14 | Abteilung: Kleingruppe gründen, Leitung und Ziel wählen | Fortschritt aller Mitglieder zählt zusammen | [Abteilungen](../gameplay/abteilungen.md) | ☐ | |
| X15 | Abteilung: Termin eintragen, andere Person klickt «Ich bin dabei» | Alle Mitglieder sehen den Termin; 15 Minuten vorher erinnert das Spiel | [Abteilungen](../gameplay/abteilungen.md) | ☐ | |
| X16 | Abteilung: Abstimmung über einen Bau, danach bauen | Bei Ja darf ein Mitglied einmal bauen | [Abteilungen](../gameplay/abteilungen.md) | ☐ | |
| X17 | Abteilung: Geld ausgeben, das eine zweite Zustimmung braucht | Erst nach der zweiten Person geht das Geld weg | [Abteilungen](../gameplay/abteilungen.md) | ☐ | |
| X18 | Mehrspieler: ohne, mit falschem und mit richtigem Einladungscode beitreten | Nur mit dem richtigen; beim zweiten Mal braucht es keinen Code mehr | [Netzwerk](../multiplayer/netzwerk.md) | ☐ | |
| X19 | Eule, Imhof, Mia, Jonas, Noa und Rover von der Seite ansehen | Keine Hautstreifen im Haar, kein oranger Kragen | [Aussehen](../gameplay/aussehen.md) | ☐ | |
| X20 | Bildrate (Grafik-Einstellungen) im Dorf, im Wald und am See notieren, wenn sonst nichts läuft | «Hoch» 60 oder mehr; Schatten der Bäume springen beim Gehen nicht auffällig | [Grafikprofile](../architecture/grafikprofile.md) | ☐ | |
