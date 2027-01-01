# Kapitel 3: Geschichte und Setting der Spielwelt

## 3.1 Das Tannental – Überblick

Das **Tannental** ist ein fiktives Tal in den Schweizer Voralpen. Es erinnert an Emmental, Toggenburg und
Berner Oberland, kopiert aber keinen echten Ort. Alle Orts- und Personennamen sind erfunden.

**Grundstimmung:** Spätsommer-Idylle mit einer Spur Melancholie – vieles ist etwas vergessen, verwachsen,
verlassen. Die Spieler bringen Leben zurück. Je weiter das Spiel fortschreitet, desto lebendiger wird das Tal.
Diese sichtbare Veränderung ist das wichtigste erzählerische Mittel.

### Karte (schematisch)

```
                        ▲ ▲  Gratspitz (2'340 m)
                     ▲ ▲ ▲ ▲     Aussichtspunkt «Adlerkanzel»
              Alp Sonnenegg  ▲▲
              (Bauernhof, Tiere)        ░░░ Nebeltal (abgelegen,
                    │                   ░░░  Ruinen, Höhle) – später
          ~~~~~~~~~ │ ~~~~                    ▲
   Fuchsenwald   Wanderweg   ║Schlucht║ ← kaputte Hängebrücke
   ♣♣♣♣♣♣♣♣        │         ║        ║
   ♣ Pfadiheim ♣    │    Lagerwiese Birkenried
   ♣ «Falkennest»♣──┼────────●──────────
   ♣♣♣♣♣♣♣♣♣♣    LINDWIL (Dorf)          ~~~~~~~~~~~~~~
                   Dorfplatz, Laden,       ~ Spiegelsee ~  Badeplatz,
                   Bäckerei, Bahnhof ─────~~~~~~~~~~~~~~   Bootssteg
                        │
                   ═══ Bahnlinie ═══►  Brunnstadt (Stadt, später)
```

## 3.2 Die Gebiete

| Gebiet | Charakter | Spielerische Funktion | Ab Version (Slice = Vertical Slice, Alpha = MVP) |
|---|---|---|---|
| **Lindwil** (Dorf) | Holzhäuser, Brunnen, Dorfplatz, Laden, Bäckerei, Gemeindehaus, Bahnhof | Nebenmissionen, Jobs, Händler, Tagesaufgaben, sozialer Treffpunkt | Slice |
| **Fuchsenwald** | Mischwald, Bach, Lichtungen, Fuchsbau, alter Hochsitz | Naturkunde, Spuren lesen, Sammeln, Orientierung, versteckte Orte | Slice |
| **Pfadiheim «Falkennest»** | Altes Holzhaus am Waldrand, verwildert | Zentraler Treffpunkt, Hauptgeschichte, Abteilungssitz | Slice |
| **Lagerwiese Birkenried** | Flache Wiese mit Bach und Feuerstelle | Gemeinsame Lager, Lagerbauten | Slice |
| **Spiegelsee** | Bergsee mit Badeplatz, Steg, Bootsverleih | Angeln, Schwimmen, Kanu, Entspannen | Alpha |
| **Alp Sonnenegg** | Bauernhof, Kühe, Ziegen, Käserei | Tierpflege, Jobs, Lieferungen | Alpha |
| **Gratspitz & Wanderwege** | Bergpfade, Aussichtspunkte, Steinmänner | Wandern, Klettern, Orientierungsläufe | Alpha |
| **Schlucht mit Hängebrücke** | Tiefe Schlucht, zerstörte Brücke | Grosses Gemeinschaftsprojekt, öffnet Weg nach Osten | Alpha |
| **Brunnstadt** | Kleine Stadt mit Altstadt, Markt, Bahnhof | Mehr NPCs, grössere Händler, Stadt-Quests | Ausbau |
| **Nebeltal** | Abgelegenes Tal, Ruine «Hohenfels», Tropfsteinhöhle | Besondere Abenteuer, Story-Finale | Ausbau |

**Bauen:** Gebaut wird überall, wo Platz ist: nicht auf Wegen, im Wasser, am Steilhang oder in der Dorfmitte. Auch das **Lager** steht,
wo man will. **Eigenheim** und **Vereinsheim** gehören an eine freie Stelle in einem Dorf (ist es voll, entsteht automatisch ein neues),
Baumhäuser an Baumhaus-Bäume. Eine Obergrenze pro Person hält die Landschaft frei. Details: [Bauen](../gameplay/bauen.md), E-046, E-096.

## 3.3 Die lebendige Welt

### Zeit, Wochentage und Wetter

- **Ein Spieltag dauert 48 Echtminuten** (32 Min. Tag, 16 Min. Nacht). Die Nacht ist bewusst kürzer,
  damit sie besonders bleibt, aber nicht nervt.
- **Eine Spielwoche hat 7 Spieltage** (≈ 5,6 Echtstunden). So erleben auch Gelegenheitsspieler
  verschiedene Wochentage.
- **Wochentage haben Bedeutung** (Schweizer Alltag als Spielmechanik):

| Tag | Besonderheit |
|---|---|
| Montag | Wöchentliche Lieferungen im Dorfladen – neue Waren |
| Mittwoch | **Markttag** in Lindwil – zusätzliche Händler, Marktjobs |
| Freitag | Abends Volleyball am See, Dorfbeiz hat lange offen |
| Samstag | **Pfadi-Nachmittag** – Abteilungsaktivitäten geben Bonus, NPC-Wölfe kommen ins Heim |
| Sonntag | Läden geschlossen, Wanderer unterwegs, ruhige Stimmung, Sonntagsbrunch auf der Alp |

- **Wetter:** Sonne, bewölkt, Regen, Gewitter (selten), Nebel, später Schnee. Wetter wird pro Spieltag
  vom Server bestimmt (gewichteter Zufall je Jahreszeit). Einige Quests erscheinen nur bei bestimmtem Wetter
  (Pilze nach Regen, Regenbogenfoto, Nebel-Orientierungslauf).
- **Jahreszeiten:** In der Alpha fix Spätsommer. Später folgen sie dem echten Kalender, damit es am 1. August nicht schneit (E-173).
  Die Feste dazu stehen in [Kapitel 13](12-action-und-events.md#137-die-drei-feste).

### NPC-Tagesabläufe

Jeder wichtige NPC hat einen einfachen **Tagesplan** (Datentabelle: Uhrzeit → Ort → Tätigkeit).
Beispiel Bäcker Gisler: 05:00 Backstube, 08:00 Laden, 12:00 Mittag auf der Bank am Brunnen,
14:00 Laden, 18:00 Dorfbeiz, 21:00 zuhause.

- NPCs grüssen sich, unterhalten sich (kurze Sprechblasen, keine echten Dialoge) und reagieren auf Wetter
  (Schirm, Unterstand).
- **Reaktionen auf Weltveränderungen:** Wenn die Hängebrücke steht, besucht die Bäuerin vom Ostufer den Markt.
  Wenn das Pfadiheim renoviert ist, schicken Eltern ihre Kinder (NPC-Wölfe) am Samstag hin.
- Technisch: Nur NPCs in der Nähe von Spielern laufen mit voller KI. Ferne NPCs «springen» gemäss Tagesplan
  an ihren Ort (siehe Technik-Kapitel).

### Tiere

Kühe und Ziegen auf der Alp, Rehe und Füchse im Wald (scheu, dämmerungsaktiv), Enten am See,
Vögel als Partikel/Schwärme, Glühwürmchen in Sommernächten, Hund «Bläss» im Dorf. Tiere sind
Beobachtungsziele (Naturkunde-Album, Fotografie) und Quest-Teil (entlaufene Ziege).

---

## 3.4 Die Geschichte

### Ausgangslage

Vor 30 Jahren war das Pfadiheim **«Falkennest»** das Herz des Tannentals. Jedes Jahrzehnt feierte das ganze
Tal das **«Sternenlager»** – ein Lager, an dem alle zusammen auf der Lagerwiese übernachteten und am letzten
Abend eine Laterne über den Gratspitz trugen.

Dann zerstörte ein schweres Unwetter die Hängebrücke über die Schlucht und den alten Weg ins Nebeltal.
Viele Familien zogen weg, die Abteilung schlief ein, das Heim verwilderte. Die Tradition geriet in Vergessenheit.

### Der Einstieg

Der Spieler kommt für einen Sommer zu seiner Grosstante nach Lindwil (Herkunft und Aussehen frei wählbar).
Beim Aufräumen ihres Estrichs findet er das **alte Lagerbuch** von **Margrit «Eule» Brunner**, der letzten
Abteilungsleiterin. Darin: Fotos, Lagerlieder, Knotenskizzen – und eine handgezeichnete Karte mit
rätselhaften Markierungen.

Eule lebt noch, inzwischen hochbetagt, im Altersheim von Lindwil. Sie wird zur **Mentorin**: Sie erzählt
Geschichten, gibt Hinweise und vergibt am letzten Abend des ersten Lagers den **Pfadinamen** des Spielers
(aus einer Liste wählbar oder aus Eigenschaften vorgeschlagen, z. B. «Luchs», «Funke», «Kompass»).

### Die Hauptgeschichte in Kapiteln

| Kapitel | Titel | Inhalt | Ergebnis in der Welt |
|---|---|---|---|
| 1 | **Das Lagerbuch** | Ankommen, Eule kennenlernen, das Heim finden und betreten, Feuer, Krawatte | Heim ist wieder offen (erster Raum benutzbar) |
| 2 | **Ein Dach über dem Kopf** | Heim notdürftig reparieren, erste Bauten, Dorf um Hilfe bitten | Heim hat Dach, Feuerstelle, Werkbank |
| 3 | **Die Karte spricht** | Markierungen im Lagerbuch entschlüsseln: Kompass, Koordinaten, Landmarken | Drei «Wegzeichen» im Fuchsenwald gefunden, sie führen über die Alp zur Brückenruine |
| 4 | **Wölfe am Samstag** | NPC-Kinder aus dem Dorf wollen Pfadi machen – erste Leitungsaufgabe | NPC-Wolfsrudel trifft sich jeden Samstag |
| 5 | **Über die Schlucht** | Brücke neu bauen (Gemeinschaftsprojekt, solo mit NPC-Hilfe möglich) | Brücke steht, Ostufer erreichbar |
| 6 | **Der vergessene Pfad** | Alten Weg ins Nebeltal freilegen, Rätsel in der Ruine | Nebeltal geöffnet |
| 7 | **Das Sternenlager** | Grosses Talfest und Lager organisieren, Laterne über den Grat tragen | Tradition lebt wieder; Endgame-Inhalte öffnen sich |

Kapitel 1–3 entstehen im Vertical Slice, Kapitel 4–5 in der Alpha (= MVP), Kapitel 6–7 im Ausbau.

### Die Geschichte endet nie

Nach dem letzten geschriebenen Kapitel geht die Geschichte weiter (E-039): Ein *Geschichtenweber* setzt aus
Bausteinen immer neue Geschichten in drei Episoden zusammen – Thema, Fundstück, Figur aus dem Dorf, wandernde
Figur und neue Orte im Tal. Schon ab Kapitel 1 liegen ausserdem immer einige unentdeckte Orte in der Welt, die
man beim Herumstreifen findet und die eigene Aufgaben haben. Nicht alles ist Zufall, aber es fühlt sich so an:
Die Bausteine sind von Hand geschrieben, nur ihre Kombination ist neu. Details:
[Endlose Geschichte](../gameplay/endlose-geschichte.md).

### Nebenfiguren (Auswahl)

| Figur | Rolle | Charakter |
|---|---|---|
| **Margrit «Eule» Brunner** | Ehemalige Abteilungsleiterin, Mentorin | Weise, schelmisch, vergesslich bei Namen, nie bei Knoten |
| **Frau Imhof** | Ältere Dame im Dorf | Freundlich, etwas einsam, hat Geschichten zu jedem Haus |
| **Bäcker Gisler** | Bäckerei, Arbeitgeber | Früh auf, grummelig, grosses Herz |
| **Förster Rüegg** | Förster, Hüter des Waldes | Streng beim Naturschutz, Lehrer für Spuren und Bäume |
| **Familie Zbinden** | Bauernfamilie auf der Alp Sonnenegg | Brauchen immer Hilfe, geben Tiere in Pflege |
| **Herr Gubler** | Hotelier, will auf der Lagerwiese einen Parkplatz | Kein Bösewicht: Er sorgt sich um das Dorf. Wird im Laufe der Geschichte überzeugt, statt besiegt |
| **Luca & Ayla** | NPC-Jugendliche, eigene Pfadi-Ambitionen | Begleiter für Koop-Missionen, wenn man solo spielt |

**Erzählprinzip:** Es gibt keine Feinde, nur Probleme und Menschen mit unterschiedlichen Interessen.
Konflikte werden durch Zuhören, Kompromisse und Zusammenarbeit gelöst – ein Kernwert der Pfadibewegung.

### Geschichte und Multiplayer

Die Hauptgeschichte ist **persönlich**: Jeder Spieler erlebt sie selbst. Das führt zu einem klassischen
Problem: Spieler A hat das Heim schon renoviert, Spieler B steht noch vor der Ruine – beide in derselben Welt.

**Lösung (bewusst einfach gehalten):**
- Story-Momente, die einen Ort stark verändern, spielen in einer **Story-Instanz**: einer eigenen Kopie
  des Ortes (z. B. «das verwilderte Falkennest»), in die man Freunde einladen kann.
- Die **öffentliche Welt** zeigt immer den Gemeinschaftszustand: Das öffentliche Falkennest ist der belebte
  Treffpunkt aller Spieler. Story-Kapitel 1–2 erzählen, wie es *für dich* dazu wurde.
- **Gemeinschaftsprojekte** (z. B. die Brücke) verändern die öffentliche Welt dauerhaft. Wer die
  Brücken-Quest erst später spielt, findet die Brücke gebaut vor und erhält eine alternative
  Quest-Variante («Die Brücke einweihen»), die ebenso viel Erfahrung bringt.

Das ist deutlich einfacher zu programmieren und zu testen als ein «Phasing»-System, bei dem jeder Spieler
dieselbe Welt in einem anderen Zustand sieht.
