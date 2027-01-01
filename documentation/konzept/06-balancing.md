# Kapitel 7: Balancing für Solo-Spieler und Multiplayer

Alle Zahlen in diesem Kapitel sind **Startwerte**. Sie werden später in **einer zentralen Datei**
(`data/balancing/balancing.tres`) stehen und müssen in Tests angepasst werden.

## 7.1 Grundmass: Erfahrung pro Minute

Damit alle Aktivitäten sich «ungefähr entsprechend dem Zeitaufwand lohnen», wird alles an einem Zielwert
gemessen: **ca. 4–5 XP pro aktiver Spielminute.**

| Belohnungsprofil | Dauer | XP | XP/Min. | Batzen (wenn Quest bezahlt) |
|---|---|---|---|---|
| `short` – kurz | 5–8 Min. | 30 | ≈ 4,6 | 10 |
| `medium` – mittel | 10–15 Min. | 60 | ≈ 4,8 | 20 |
| `long` – gross | 20–30 Min. | 100 | ≈ 4,0 | 35 |
| `epic` – Story-Kapitel/Lager | 45–90 Min. | 250–400 | ≈ 4,5 | 50–100 |

Grössere Aufgaben haben leicht weniger XP/Min., aber dafür **Zusatzbelohnungen** (Baupläne, Kosmetik,
Abzeichen), damit sie sich trotzdem mehr lohnen als fünf kleine Aufgaben.

**Kontrolle:** Jede Quest hat `estimated_minutes`. Ein Testskript berechnet XP/Min. aller Quests und meldet
Ausreisser ausserhalb von 3,5–5,5 XP/Min. Nach Spieltests werden die echten Spielzeiten eingetragen.

## 7.2 Wiederholung der leichtesten Quest verhindern

Wiederholbare Aufgaben (Jobs, gute Taten, Minispiele, wiederholbare Nebenquests) folgen dieser Regel pro
Aufgabe und **Kalenderwoche** (Montag 04:00 Neustart):

| Abschluss in derselben Woche | XP | Batzen |
|---|---|---|
| 1. und 2. Mal | 100 % | 100 % |
| 3. Mal | 75 % | 100 % |
| ab 4. Mal | 50 % | 100 % |

Zusätzlich: **Entdeckerbonus +50 % XP** beim allerersten Abschluss jeder Quest/Aktivität.

Wirkung: Abwechslung ist immer am effizientesten. Wer trotzdem gerne angelt, darf das unbegrenzt tun –
er wird nur nicht schneller als andere. Batzen bleiben unverändert, weil Batzen nur für Kosmetik und Bauen
gebraucht werden und es keinen Spielermarkt gibt (keine Inflationsgefahr).

## 7.3 Solo vs. Multiplayer

### Grundsätze (verbindlich)

1. **Jeder Fortschritt ist solo erreichbar.** Kein Bauplan, keine Fähigkeitsstufe und kein Story-Kapitel
   setzt andere Spieler voraus.
2. **Gemeinsam lohnt sich – moderat.** Gruppen bekommen einen kleinen Teamwork-Bonus und vor allem
   *soziale und kosmetische* Belohnungen.
3. **Gruppen dürfen nicht doppelt profitieren** (schneller fertig **und** voller Lohn für alle).

### Regeln für Gruppenquests

| Regel | Wert |
|---|---|
| Teamwork-Bonus XP, 2 Spieler | +10 % |
| Teamwork-Bonus XP, 3 Spieler | +15 % |
| Teamwork-Bonus XP, ab 4 Spielern | +20 % (Maximum) |
| Sammel- und Arbeitsmengen in Gruppenquests | skalieren **linear** mit der Gruppengrösse (pro Kopf gleich viel Arbeit wie solo) |
| Questziele mit Einzelaktionen (z. B. NPC ansprechen) | zählen für alle Gruppenmitglieder in der Nähe |
| Belohnung bei Gemeinschafts- und Bauprojekten | nach **eigenem Beitrag**, plus gleich grosser Abschlussbonus für alle mit mind. 5 % Beitrag |

**Ergebnis:** Gruppen sind höchstens ca. 20 % effizienter als Solo-Spieler – und dieser Vorteil wird im
Alltag durch Absprachen und Warten meist ausgeglichen. Der eigentliche Mehrwert ist das gemeinsame Erlebnis.

### Koop-Missionen für Solo-Spieler
Missionen, die zwei Personen brauchen (Baumstamm tragen, Seilbrücke sichern), haben eine **Solo-Variante mit
NPC-Begleitung** (Luca, Ayla, später Abteilungs-NPCs). Die NPCs sind hilfreich, aber etwas langsamer.
Solo-Variante = gleiche Basis-XP, kein Teamwork-Bonus.

### Teamfähigkeit als Fähigkeit – auch solo lernbar
Teamfähigkeit steigt durch: Gruppenquests, Mithelfen bei fremden Bauten, Koop mit NPC-Begleitern,
NPC-Leitungsmissionen, Schenken an andere, Mentoring. Solo-Spieler erreichen Stufe 10 also auch – über
NPC-Inhalte, nur auf anderem Weg.

### Mentoring statt Elitismus
- Spieler mit hoher Erfahrung, die mit Anfängern (Pfadi-Rang < 5) zusammenspielen, bekommen
  **+10 % Mentoring-Bonus** und zählen auf das Abzeichen «Gotte/Götti».

### Kombinationsregel für Boni

| Bonus | Art | Gilt für |
|---|---|---|
| Teamwork-Bonus (+10/+15/+20 %) | Sozialbonus | Alle in der Gruppe |
| Mentoring-Bonus (+10 %) | Sozialbonus | Nur erfahrene Spieler mit Anfängern in der Gruppe |
| Entdeckerbonus (+50 %) | Erstabschluss | Alle, auch Solo – nur beim allerersten Abschluss |
| Wiederholungs-Abschwächung (75 % / 50 %) | Abzug | Alle |

Berechnung, immer in dieser Reihenfolge:

```
XP = Basis-XP × Wiederholungsfaktor × (1 + Entdeckerbonus) × (1 + min(Summe der Sozialboni, 25 %))
```

- Sozialboni werden **addiert** und auf **höchstens +25 %** begrenzt (`max_social_bonus` in
  `data/balancing/balancing.tres`). Eine Gruppe aus Gleichgestellten erreicht höchstens +20 %; nur wer
  zusätzlich Anfänger begleitet, kommt auf +25 %.
- Der Entdeckerbonus gilt für Solo- und Gruppenspieler gleich und verschiebt deshalb nichts zwischen ihnen.
- Batzen sind von allen Boni ausgenommen.
- Anfänger bekommen immer volle Belohnung, auch wenn Erfahrene die Arbeit erledigen (Beitragsuntergrenze
  gilt nur für Gemeinschaftsprojekte).
- Gruppeninhalte setzen **nie** voraus, dass ein Mitglied eine hohe Fähigkeitsstufe hat.

## 7.4 Zeit und Login-Druck

| Mechanik | Regel |
|---|---|
| Tagesaufgaben | Bleiben hängen (max. 6), keine Serien, siehe Quest-Kapitel |
| Wochenneustart | Betrifft nur die Wiederholungs-Abschwächung – nie etwas Verlorenes |
| Energie, Bauten, Tiere, Pflanzen | Verändern sich offline **nicht** |
| Saisonale Inhalte | Kehren jedes Jahr wieder; verpasste Kosmetik kann später im «Archiv» erworben werden |
| Events | Mehrere Termine zu verschiedenen Uhrzeiten; Belohnungen auch über Alternativaufgaben erreichbar. Feste dauern mindestens zwei Wochen und lassen sich nachfeiern |
| Runden gegen die Zeit oder gegen andere | Nur freiwillig. Wer verliert, bekommt dieselben XP und verliert nie Gegenstände oder Batzen (E-173) |
| Abteilungsabstimmungen | Fristen mind. 3 Echttage; Inaktive blockieren nicht |
| Künstliche Wartezeiten | Keine. Crafting und Bauen dauern Sekunden bis Minuten aktiver Arbeit, nie Echtzeit-Stunden |

## 7.5 Anfänger und Fortgeschrittene

**Erste 30 Minuten (Ziel: mindestens 5 Erfolgserlebnisse):** Lagerbuch gefunden, Abzeichen «Ankunft»,
Aussichtspunkt entdeckt, Pfadi-Rang 2 und Orientierung 2, Schnellreise zum Falkennest.

**Erste 75 Minuten:** zusätzlich erstes Werkzeug, Krawatte, eigenes Feuer, Kapitel 1
abgeschlossen, erste eigene Sitzbank. Der genaue Ablauf steht im
[Quest-Kapitel, Abschnitt 6.2](05-quest-system.md#62-a--hauptmissionen).

**Erste 5 Stunden:** Story-Kapitel 1–2, das erste Lager mit Taufe (Pfadiname), eine eigene kleine Baute, 3–4 Minispiele kennengelernt,
Abteilung gefunden oder der NPC-Abteilung beigetreten, erstes Wochenendlager.

**Fortgeschrittene (50+ Std.):** Meisterprüfungen je Fähigkeit (anspruchsvolle Herausforderungen, z. B.
Nebel-OL ohne Wegmarker, Seilbrücke in Bestzeit), Abteilungsphasen, Lagerleitung, Gemeinschaftsprojekte
koordinieren, Sammlungen vervollständigen, eigene Schatzsuchen für andere bauen.

## 7.6 Balancing-Prozess

1. Alle Werte stehen in `data/balancing/` (eine Datei je Bereich: XP, Wirtschaft, Bauen, Abteilungen).
2. Das Spiel protokolliert in Testversionen anonym: Dauer jeder Quest, XP/Stunde, Batzen/Stunde, abgebrochene
   Quests (lokal in eine Datei, keine Übertragung ohne Zustimmung).
3. Nach jedem Spieltest: Auswertung, Werte anpassen, Änderung im Commit begründen.
4. Zielwerte, die geprüft werden:

| Messgrösse | Ziel |
|---|---|
| XP pro Stunde (Durchschnitt) | 220–300 |
| Batzen pro Stunde (mit Jobs / ohne Jobs) | 300–450 / 100–180 |
| Zeit bis erste eigene Waldhütte (solo) | 3–5 Std. Spielzeit (inkl. Story) |
| Zeit bis Fähigkeit Stufe 5 (gezielt) | ca. 3–4 Std. |
| Anteil Spieler, die die erste Stunde abschliessen | > 80 % in Tests |
