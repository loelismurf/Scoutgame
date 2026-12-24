# Endlose Geschichte und Entdeckungsorte

Stand: Ausbau zur Alpha. Entscheidung: [E-039](../architecture/entscheidungen.md). Vorher kommt die
[Hauptgeschichte](hauptgeschichte.md) aus Dateien (Kapitel 1–3, später 4–7).

## 1. Was die Spielenden erleben

- **Die Geschichte hört nie auf.** Nach der letzten Hauptaufgabe aus Dateien erzählt der *Geschichtenweber*
  weiter: Eine Figur aus dem Dorf (Tante Vreni, Rüegg, Imhof, Gisler oder die Eule) hat etwas Seltsames
  gefunden – ein *Fundstück* – und daraus wird eine Geschichte in **3 Episoden** (Auftakt, Mitte, Finale).
  Jede Episode führt an einen **neuen Ort** in der Welt. Nach dem Finale beginnt sofort die nächste
  Geschichte, mit neuem Thema, neuer Figur, neuen Orten. Ohne Ende.
- **Neue Orte in der offenen Welt.** Ab dem Ende von Kapitel 1 liegen immer **3 unentdeckte Orte** im Tal
  (alte Mauer, verlassenes Biwak, Quelle, Weggabelung, Feuerstelle, Steinmannli). Ein **roter Wimpel an einer
  Stange** zeigt sie von weitem. Wer hingeht, *entdeckt* den Ort: Seine Aufgabe beginnt («Neuer Ort entdeckt:
  …»). Ist sie erledigt, verschwindet der Ort, und anderswo entsteht ein neuer («Man erzählt sich von …»).
- An manchen Orten steht eine **wandernde Figur** (Wanderin Ursina, Hirt Mattia, Kartografin Flurina …).
  Ihr Aussehen steht in `wanderer_models` (`data/story/endless/weaver.tres`), in der gleichen Reihenfolge wie die Namen.
  In einer Geschichte trifft man immer wieder dieselbe – das hält die Episoden zusammen.
- Texte nennen Ort und Richtung: «die alte Mauer am Krähenfels, etwa 300 m östlich vom Pfadiheim» – so hilft
  Karte und Kompass. Ziele zeigen wie gewohnt «▼» mit Entfernung; unentdeckte Orte haben in der Welt **keine**
  Markierung (man soll sie finden).
- **Karte (M):** Jeder Ort ist ein kleiner Wimpel. Unentdeckte zeigen nur «?» – man weiss ungefähr, wo etwas
  ist, aber nicht was. Entdeckte Orte und Orte laufender Episoden stehen mit Namen da.
- **Tagebuch (J):** Unter den laufenden Aufgaben steht «Erlebte Geschichten» mit der Zahl abgeschlossener
  Geschichten und entdeckter Orte und den Titeln der letzten Geschichten (neueste zuerst, wie viele:
  `chronicle_size` in `weaver.tres`).
- Kein Druck, nichts verfällt: Orte bleiben liegen, bis man kommt (Designregel «kein Verfall bei Abwesenheit»).

## 2. Wie es funktioniert

```
Spielstand (StoryThread)          Geschichtenweber (StoryWeaver)            Welt (StorySites)
seed, episode, offene Orte  ──►   Quest-ID «gen_ep_48213_7»  ──►  Quest    ──►  Ort mit Kulisse, Wimpel,
                                   (Thema, Handlung, Ort, Figuren, Texte)        Arbeitsstelle, Figur
```

**Die Quest-ID enthält alles.** `gen_ep_<startwert>_<nummer>` ist Episode *nummer*, `gen_ds_<startwert>_<nummer>`
der Entdeckungsort *nummer*. Aus diesen zwei Zahlen zieht der Weber mit einem festen Zufallsgenerator alles
Weitere. Gleiche ID → auf jedem Rechner dieselbe Quest, derselbe Ort, dieselben Texte. Darum:

- **Mehrspieler ohne Zusatzarbeit:** Der Server schickt nur seine Zahlen (wie bisher den Spielerzustand); der
  Mitspieler rechnet die Quest und den Ort selbst aus.
- **Kleiner Spielstand:** Gespeichert werden nur Startwert, Episodennummer, offene Orte und die Titel der
  letzten 30 Geschichten (`PlayerState.story_thread`). Erfundene Quests kommen nicht in die Liste der erledigten
  Quests, sonst würde sie endlos wachsen.
- **Abwechslung ohne Wiederholung:** Themen, auslösende Figuren und Handlungen werden wie Karten aus einem
  gemischten Stapel gezogen – erst wenn alle dran waren, wird neu gemischt.

| Teil | Datei | Aufgabe |
|---|---|---|
| Geschichtenweber | `scripts/story/endless/story_weaver.gd` | Erfindet Quests und Orte aus der ID (reine Rechnung) |
| Faden im Spielstand | `scripts/story/endless/story_thread.gd` | Startwert, Episode, offene Orte, Chronik |
| Ablauf auf dem Server | `scripts/story/endless/endless_story.gd` (`Server.endless`) | Episode starten, Orte auffüllen, Entdecken |
| Orte in der Welt | `scripts/story/endless/story_sites.gd` (Knoten `World/StorySites`) | Baut Orte auf und ab |
| Aussehen der Orte | `scenes/story/sites/site_*.tscn`, Wimpel `site_beacon.tscn` | Im Editor frei gestaltbar |

**Wo liegen die Orte?** Der Weber sucht im Umkreis von 90–370 m um das Pfadiheim einen Platz, der flach ist
(höchstens 16°), auf dem kein Baum wächst, der nicht im See oder am Bach liegt, nicht auf einem Weg und nicht
bei Häusern. 370 m ist so gewählt, dass jeder Ort auf der Karte liegt (Ausschnitt ±400 m in
`data/map/tannental_map.tres`; ein Test prüft das). Entdeckungsorte verteilen sich rundherum (goldener Winkel), damit sie nicht alle auf einer Seite
liegen. Alles aus den Daten der Welt (`TerrainSampler`), darum überall gleich.

**Server-autoritativ:** Nur der Server startet Episoden, entdeckt Orte und zählt weiter. Orte anderer Spieler
baut der Server auch auf (er muss Anfragen prüfen), beim Gastgeber sind sie aber unsichtbar und nicht benutzbar.

## 3. Was man in `data/` verändern kann (ohne Code)

Alles liegt in `data/story/endless/`. Die Startdaten wurden einmalig mit
`tools/data/make_endless_story_data.py` erzeugt; danach im Godot-Editor pflegen (das Skript überschreibt sonst).

| Datei | Inhalt |
|---|---|
| `weaver.tres` | Ab wann es losgeht (`discoveries_unlock_quest`), wie viele Orte gleichzeitig (`discovery_count`), Episoden pro Geschichte, auslösende Figuren, Namen und Sätze der Wandernden, Flurnamen, Platzierung (Abstände, Steigung), Belohnungen (XP, Batzen, Finale-Gegenstände) |
| | Auslösende Figuren: Vreni, Rüegg, Imhof, Gisler, Eule und neu Bauer Zbinden |
| `themes/*.tres` | Ein Thema = worum sich eine Geschichte dreht: Titel, Fundstücke, Anfang, Überleitung, Finale, Fähigkeiten |
| `plots/*.tres` | Ein Handlungsbaustein = Ablauf einer Episode oder eines Entdeckungsortes: Rollen, Titel, Texte, Schritte |
| `sites/*.tres` | Eine Ortsart: Namen, Szene, Hinweis an der Arbeitsstelle |

**Neues Thema:** Datei in `themes/` kopieren, `id` ändern, Texte schreiben – fertig. Ebenso für Handlungen und
Ortsarten. Danach `python tools/i18n/extract_texts.py` (Übersetzungstabelle) und die Tests laufen lassen.

### Schritte eines Handlungsbausteins

| `kind` | wird zu | Beispiel |
|---|---|---|
| `talk_giver` | mit der auslösenden Figur sprechen | «Erzähl Tante Vreni, was du gefunden hast» |
| `talk_wanderer` | mit der wandernden Figur am Ort sprechen | «Frag Hirt Mattia, was hier los war» |
| `go_to_site` | den neuen Ort erreichen | «Geh zur alten Mauer am Krähenfels, etwa 300 m östlich …» |
| `interact_site` | die Arbeitsstelle am Ort benutzen | «Untersuche, was dort liegt» |
| `collect` | Gegenstände im Rucksack haben | «Sammle 4 Holz für die Reparatur» |
| `bring_giver` / `bring_wanderer` | sammeln und abgeben | «Sammle 3 Beeren für Ursina» → «Bring 3 × Beeren zu Ursina» |

Rollen: `opening`, `middle`, `finale` (Episoden) und `discovery` (Entdeckungsorte). Regeln (Test
`tests/unit/test_endless_story.gd`): mindestens zwei verschiedene Zieltypen, höchstens ein Sammelschritt,
jede Episode hat `go_to_site`, Entdeckungsorte haben keine Schritte mit der auslösenden Figur, jede Rolle hat
mindestens zwei Bausteine.

### Platzhalter in Texten

| Platzhalter | Beispiel |
|---|---|
| `{giver}` | Tante Vreni |
| `{wanderer}` | Kartografin Flurina |
| `{fund}` / `{Fund}` | die vergilbte Wanderkarte mit einem roten Kreuz |
| `{fund_dativ}` | der vergilbten Wanderkarte mit einem roten Kreuz |
| `{ort}` / `{Ort}` | die alte Mauer am Krähenfels |
| `{zum_ort}` | zur alten Mauer am Krähenfels · zum verlassenen Biwak am Moosbühl |
| `{beim_ort}` / `{Beim_ort}` | bei der alten Mauer am Krähenfels · beim verlassenen Biwak am Moosbühl |
| `{ort_dativ}` | der alten Mauer am Krähenfels |
| `{richtung}` | etwa 300 m östlich vom Pfadiheim |
| `{thema}` | Die Zeitkapsel des Falkennests |
| `{menge}`, `{gegenstand}` | 4, Holz (nur in Schritten mit Gegenständen) |

**Sprachregel:** Fundstücke und Ortsnamen beginnen immer mit «die» oder «das» (weiblich oder sächlich),
Flurnamen sind männlich oder sächlich («am Krähenfels»). Nach «zu», «bei», «von», «mit» … die Dativformen
benutzen. Ein Test prüft 90 Episoden und 40 Orte auf Fehler wie «zu das alte Biwak».

### Neue Ortsart gestalten

Szene in `scenes/story/sites/` kopieren und im Editor umbauen (Bausatz-Teile, Steine, Büsche). Zwei Kinder
müssen bleiben: **`Task`** (eine Arbeitsstelle, z. B. `task_crate.tscn`) und **`WandererSpot`** (Marker3D, dort
steht die Figur). Den Wimpel setzt das Spiel selbst dazu. Mitte der Szene = Mitte des Ortes; Teile werden
einzeln auf den Boden gesetzt.

## 4. Tests

- `tests/unit/test_endless_story.gd` – Bausteine, Datenregeln, gleiche Quest aus gleicher ID, 90 Episoden
  ohne Platzhalter- und Grammatikfehler, gute Plätze, Kartenstapel, Faden im Spielstand.
- `tests/integration/test_endless_story_world.gd` – im echten Spiel: Orte nach Kapitel 1, Entdecken durch
  Hingehen, Ersatzort nach dem Erledigen, vier Episoden über eine Geschichtsgrenze, Speichern/Laden,
  Wimpel auf der Karte («?» vor dem Entdecken, Name danach) und «Erlebte Geschichten» im Tagebuch.
- Bildertour: `… res://tests/visual_tour.tscn -- --nur=geschichte` (Orte von nah und von weit, Karte vor
  und nach dem Entdecken, Tagebuch).
- Tests, die nur einzelne Quests prüfen, schalten die endlose Geschichte mit `Server.endless.enabled = false` aus.

## 5. Grenzen und Ideen für später

- Namen auf der Karte können sich mit Ortsnamen überdecken, wenn ein Wimpel nahe bei einem Dorf liegt.
- Gruppen: Jeder erlebt seine eigene Geschichte; Orte von Gruppenmitgliedern sieht man nicht. Idee: Episoden
  einer Spielgruppe teilen (wie Story-Instanzen).
- Ändern sich die Bausteine (neue Handlung, andere Reihenfolge), kann eine laufende Episode nach einem
  Update anders aussehen – Fortschritt geht nicht verloren, aber der Text kann wechseln.
- Neue Zieltypen (Minispiel, Bauen, Wetter abwarten) lassen sich als weitere `kind` ergänzen.
