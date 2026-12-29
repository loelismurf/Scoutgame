# Bauen: heute und Zielbild

Stand: 2026-12-29. Entscheidungen: [E-046, E-096 und E-155](../architecture/entscheidungen.md).

- **Teil 1** beschreibt, was im Spiel **ist**.
- **Teil 2** beschreibt, was **werden soll**: Eigenheim, Vereinsheim und Lager, dazu Dörfer, die von
  selbst entstehen. Die Dörfer (E-057) sowie Eigenheim und Vereinsheim (E-066) sind programmiert, beschrieben in
  [Pfadiheime und Eigenheime](heime.md). Wo dieser Teil davon abweicht, gilt `heime.md`: Statt drei fester Stufen baut man
  frei aus Elementen auf bis zu vier Geschossen, und die Häuser sind begehbar. Das Lager (2.7) steht frei im Land, siehe 1.4.
- **Teil 3** nennt die Umsetzungsschritte und die offenen Fragen.

---

# Teil 1 – So funktioniert das Bauen heute

## 1.1 Kurz gesagt

Gebaut wird **nur auf eigenem Grund** (E-155): auf dem eigenen Grundstück und auf dem Gelände der Abteilung, bei der man Mitglied ist.
Das Grundstück selbst steckt man fast überall im Land ab. Die Vorschau zeigt grün oder rot und sagt, warum es an
einer Stelle nicht geht. Der Server prüft mit denselben Regeln:

| Nicht erlaubt | Wert zum Verändern (`data/balancing/rules.tres`) |
|---|---|
| Auf Wegen, Strassen und gepflasterten Plätzen | `path_gap` |
| Im See, am Bach, an der Schlucht | `water_gap` |
| Wo es zu steil ist (grosse Bauten dürfen etwas mehr Höhenunterschied unter sich haben) | `max_tilt_base`, `max_tilt_per_meter` |
| Direkt bei Figuren, Tafeln, Sammelstellen und auf der Festwiese der Geschichte | `object_gap` |
| In der Dorfmitte und wo ein Dorf noch Häuser plant | `village_center_gap` |
| Auf fremden Grundstücken und Abteilungsplätzen, im Lager von jemand anderem, auf anderen Bauten und Bäumen | – |

- **Wo man darf:** auf dem eigenen Eigenheim-Grundstück, beim Pfadiheim der eigenen Abteilung und auf ihrem Platz. Auf dem Grundstück:
  Taste B, dann «Andere Bauten». Der Bau gehört dann zum Heim, und wer dort bauen darf, darf ihn auch abbauen. Vor einem Umzug räumt man sie weg.
- **Ausnahmen:** Lagerbauten stehen im eigenen Lager, das Baumhaus an seinem Baumhaus-Baum. Grundstücke und Lager steckt man überall im Land ab
  ([Heime](heime.md)).
- **Bestehende Bauten** auf freiem Land bleiben stehen. Man kann sie benutzen und abbauen.
- **Obergrenze:** 30 Bauten pro Person und 30 pro Abteilung (`max_buildings`). Heime und Lagerbauten zählen nicht.
- **Abteilungsplätze:** Die vier Plätze auf der Abteilungswiese bleiben als Fahnenplätze. Was dort steht, gehört immer der Abteilung.

## 1.2 Was man bauen kann

| Bau | Kosten | Grundfläche | Wo | Besonderes |
|---|---|---|---|---|
| Sitzbank | 6 Holz, 2 Bretter | 1,8 × 0,7 m | eigener Grund | sofort fertig |
| Feuerstelle | 10 Steine, 4 Holz | 1,6 × 1,6 m | eigener Grund | sofort fertig, zum Kochen |
| Nähtisch | 4 Holz, 4 Bretter, 2 Nägel | 1,6 × 0,9 m | Heim | sofort fertig, für Blachen, Decken und Wimpel |
| Waldhütte | 60 Holz, 20 Bretter, 10 Seile, 6 Steine | 5,4 × 5,4 m | eigener Grund | 4 Etappen, Baukunst Stufe 4 |
| Baumhaus | 80 Holz, 40 Bretter, 20 Seile, 10 Nägel | 4,4 × 4,4 m | Baumhaus-Baum | 4 Etappen, Baukunst Stufe 6 |
| Aussichtsturm | 120 Holz, 60 Bretter, 30 Seile, 20 Steine | 5,2 × 5,2 m | eigener Grund | 5 Etappen, Baukunst Stufe 8 |
| Lagerplatz | nichts | 22 × 22 m | überall | Hier steht dein Lager, nur während eines Lagers (1.4) |
| Zweierzelt | 2 Blachen, 4 Zeltpflöcke | 2,1 × 2,4 m | Lager | sofort fertig |
| Gruppenzelt | 4 Blachen, 8 Zeltpflöcke, 1 Seil | 7 × 7 m | Lager | sofort fertig |
| Lagertor | 8 Holz, 2 Seile | 4,4 × 0,6 m | Lager | sofort fertig |
| Fahnenmast | 4 Holz, 1 Seil, 1 Wimpel | 0,8 × 0,8 m | Lager | sofort fertig |
| Wimpelkette | 2 Holz, 1 Seil, 2 Wimpel | 5,3 × 0,4 m | Lager | sofort fertig |
| Lagertisch | 4 Bretter, 4 Nägel | 2 × 1,8 m | Lager | sofort fertig |
| Eigenheim (Grundstück) | 6 Holz, 2 Seile | 24 × 24 m | überall | danach Teil für Teil ([Heime](heime.md)) |
| Pfadiheim (Grundstück) | 60 Holz, 40 Bretter, 40 Steine, 20 Nägel, 12 Seile, 400 Batzen | 36 × 36 m | überall | nur mit Abteilung, aus der Vereinskasse ([Heime](heime.md)) |
| Hängebrücke | 10 Holz, 14 Bretter, 6 Seile, 8 Steine, 6 Nägel | 22 × 3 m | feste Stelle an der Schlucht | 3 Etappen, Bau des ganzen Tals, nicht im Baumenü |

Bauten mit Etappen baut man allein oder zusammen: [Gemeinsames Bauen](gemeinsames-bauen.md). «Lager» heisst: nur im
Umkreis des eigenen Lagerplatzes, solange das Lager läuft (siehe 1.4). «Heim» heisst: auf dem eigenen Grundstück, beim Pfadiheim der eigenen
Abteilung oder auf ihrem Platz.

**Das Baumenü richtet sich nach dem Ort (E-125):** Beim Lager stehen die Lagerbauten zuvorderst, beim Heim der Nähtisch (und das Heim-Fenster mit
allen Möbeln), im Freien nur die Grundstücke und das Baumhaus. Regeln: `scripts/building/build_place.gd`.

Ob ein Bau auf jeden eigenen Grund, zum Lager oder zum Heim gehört, legt `allowed_in` in `data/buildings/*.tres` fest. Die Hängebrücke steht nicht im Baumenü.

## 1.3 Ablauf

```
B → Baumenü → Bauplan wählen
  → Vorschau (BuildPlacer): Raster 0,25 m, Drehung in 15°-Schritten (R), grün oder rot
  → Klick → Client.build → Server.request_build
      → prüft der Reihe nach:
          1. höchstens 10 m entfernt
          2. Gelände passt, niemand wird gestört, Platz frei      (BuildRules.check_placement)
          3. nötige Fähigkeitsstufe
          4. für die Abteilung: Mitglied mit Rollenrecht can_build, Obergrenze
          5. Material im Rucksack
      → Material weg, Gebäude steht, wird gespeichert und an alle geschickt
```

**Abbauen (X):** Das ganze Material kommt in den Rucksack zurück.

- Eigene Bauten: der Besitzer.
- Abteilungsbauten: nur die Abteilungsleitung (`can_dismantle`).
- Bauprojekte: nur, wenn niemand sonst mitgebaut hat.

**Bauen für die Abteilung:** Alle Rollen ausser «Mitglied» dürfen etwas platzieren (`can_build` in
`data/guilds/roles/`). Mitglieder helfen an Baustellen mit.

## 1.4 Das Lager und das Bauen

**Den Platz wählst du selbst.** Ein Lager beginnt mit der Aufgabe «Ein Platz für das Lager»: irgendwo im Land eine Stelle suchen, im
Baumenü «Lagerplatz» wählen, setzen. Er braucht 22 × 22 m ohne Bäume und darf leicht geneigt sein. Stehen Bäume im Weg, sagt der
Hinweis, wie viele. Erst danach beginnen Programm und Ämtli.

- **Was dort steht** (`CampSite`): Zelte, Lagertor, Fahne, Küche, Knotentafel, Luca und Ayla. Alle sehen das Lager, benutzen kann es nur,
  wem es gehört. Der Posten fürs Geländespiel und die Aussicht für die Nachtwanderung liegen in der Umgebung.
- **Eigene Lagerbauten** stehen frei im Umkreis von 40 m, höchstens 14: Zweierzelt, Gruppenzelt, Lagertor, Fahnenmast, Wimpelkette,
  Lagertisch, Sitzbank und Feuerstelle.
- **Umziehen** geht, solange noch keine eigenen Lagerbauten stehen: «Lagerplatz» nochmals setzen.
- **Pause:** Geht die Person, wird eingepackt. Kommt sie wieder, steht alles am selben Ort. Hat dort inzwischen jemand gebaut, rückt das
  Lager auf den nächsten freien Fleck.
- **Schluss:** Nach dem letzten Programmpunkt geht nur noch Abbauen. Das Lager endet erst, wenn alles weg ist. Das Material kommt zurück,
  und was nicht in den Rucksack passt, wartet bei Luca.

Werte: `data/buildings/*.tres` (`costs`, `allowed_in`), `data/camps/camp_rules.tres` (`stake_reach`, `max_height_difference`, `build_reach`,
`max_builds`, `depot_npc`). Technik: `scripts/camp/camp_ground.gd`, `scripts/camp/camp_site.gd`, Entscheide E-069 und E-096.

## 1.5 Technik

| Teil | Datei |
|---|---|
| Bauplan (Daten) | `scripts/data_types/building_data.gd`, `data/buildings/*.tres` |
| Platz einer Abteilung (Quader, `size`, `plot_id`) | `scripts/building/build_zone.gd` |
| Regeln für Vorschau und Server | `scripts/building/build_rules.gd` |
| Vorschau | `scripts/building/build_placer.gd` |
| Baumenü (Kacheln mit Bild) | `scripts/ui/build_menu_panel.gd`, Grundform `tile_panel.gd` (E-141) |
| Bilder der Bauten | `assets/icons/buildings/<id>.png`, Feld `icon` im Bauplan |
| Bauen und Abbauen (Server) | `scripts/multiplayer/server.gd` → `request_build`, `request_dismantle` |
| Rechte | `scripts/save/permissions.gd` |
| Baustellen mit Etappen | `scripts/building/project_service.gd`, `build_project.gd` |
| Abteilungsplatz | `scripts/guilds/guild_plot.gd`, `scenes/guilds/guild_plot.tscn` |
| Zonen in der Welt | `scenes/world/tannental.tscn` |

**Baumenü:** Jede Baute ist eine Kachel mit Bild. Fährt man mit der Maus darüber oder wählt sie mit dem Gamepad, zeigt das Infofeld
Name, Beschreibung und Material mit dem eigenen Vorrat. Auf dem Touchscreen öffnet der kleine Knopf «i» dasselbe Feld, ohne zu bauen (E-060).
Neues Bild: `godot --path . -s tools/icons/render_building_icons.gd` fotografiert die Modelle, bei Grundstücken das Haus aus dem Bauplan.

Gespeichert wird pro Gebäude in `world.json`: `object_id`, `building_id`, `owner`, `access`, `position`,
`rotation_y`, `project`. Ein Gebäude merkt sich also den Besitzer, aber **nicht, zu welchem Zweck es gebaut
wurde** und bei Abteilungsbauten auch nicht, wer es aufgestellt hat.

Veränderbare Werte: Kosten, Grundfläche und Stufe in `data/buildings/`, `max_build_distance` und
`dismantle_refund_ratio` in `data/balancing/rules.tres`. Lage und Grösse der Zonen stehen in der Welt-Szene.

## 1.6 Grenzen und Lücken

1. **Keine persönliche Fläche.** Das [Konzept](../konzept/03-spielsysteme.md) sieht eine persönliche Parzelle
   vor, sie fehlt.
2. **Obergrenze pro Spieler: behoben (E-069).** Vorher: Eine einzelne Person kann die öffentlichen Zonen vollstellen. Andere können
   ihre Bauten nicht entfernen. Die Quests «Eine Bank vor dem Haus» und «Eine eigene Feuerstelle» brauchen aber
   freien Platz.
3. **Lagerbauten bleiben stehen:** behoben (E-069, siehe 1.4).
4. **Abteilungsplätze sind klein:** behoben, Abteilungen bauen beim Pfadiheim (36 × 36 m).
5. **Material von Abteilungsbauten** landet beim Abbauen im Rucksack der Abteilungsleitung, nicht im
   Materiallager.
6. **Freigabe «alle» erlaubt auch das Abbauen:** behoben (E-069). Vorher: `Permissions.can_modify` lässt bei `access = all` jeden
   abbauen. Gemeint ist die Freigabe laut Kommentar in derselben Datei nur fürs Mithelfen. Möglich ist das
   heute bei einer Baustelle, an der sonst noch niemand etwas beigetragen hat.
7. **Unebener Boden:** behoben (E-096). Vorschau und Server prüfen das Gefälle gleich.

---

# Teil 2 – Zielbild: drei Orte zum Bauen

## 2.1 Überblick

| | **Eigenheim** | **Vereinsheim** | **Lager / Camp** |
|---|---|---|---|
| Wem gehört es | einem Spieler | der Abteilung (Verein) | dem Lager |
| Wo | frei wählbare Stelle in einem Dorf | frei wählbare Stelle in einem Dorf | frei wählbare Stelle im ganzen Land |
| Wie viele | eines pro Spieler | eines pro Abteilung | eines pro laufendes Lager |
| Grundstück | 24 × 24 m | 36 × 36 m | 22 × 22 m, Lagerbauten rundherum |
| Ausbau | 3 Stufen: Zelt, kleines Haus, grosses Haus | dieselben 3 Stufen, grösser | Zelte, Küche, Lagertor, Fahnenmast … |
| Wer baut | der Besitzer, Helfende nach Freigabe | **alle Mitglieder dürfen alles** | die Teilnehmenden |
| Wie lange | dauerhaft | dauerhaft | **nur bis zum Lagerabschluss, dann Abbau** |

Für alle drei gelten dieselben Grundsätze:

- Der Server entscheidet, die Vorschau zeigt dieselbe Prüfung.
- Abbauen gibt 100 % des Materials zurück, nichts verfällt bei Abwesenheit.
- Keine Miete, kein Kauf mit echtem Geld. Bauten geben keine Spielvorteile gegenüber anderen.
- Zwischen den Dörfern bleibt Natur.

## 2.2 Dörfer, die von selbst entstehen

> **Stand 2026-12-24 (E-057):** Das Spiel erzeugt im offenen Land 92 Dörfer, die mit den Spieltagen gegründet werden und wachsen
> ([Welt und Zonen](../architecture/welt-und-zonen.md#offenes-land-und-dörfer)). Noch offen ist der Teil unten, der die
> **Spieler** betrifft. Dörfer müssen nicht mehr nachgegründet werden: Heime stehen frei, wo das Gelände passt (E-097, E-106, [Heime](heime.md)).

Lindwil ist das erste Dorf. Wird es voll, **gründet der Server automatisch ein neues Dorf** in der offenen Welt.

**Ablauf**

1. Jedes Dorf hat eine **maximale Grösse**. Ist sie erreicht, kann dort kein Haus oder Vereinsheim mehr gebaut werden.
2. Der Server sorgt dafür, dass immer mindestens ein Dorf freie Plätze für Häuser und für Vereinsheime hat. Fehlt
   eines, sucht er die beste freie Stelle: flach genug, nicht im Wasser, genug Abstand zu anderen Dörfern und
   möglichst nah an einem bestehenden Weg.
3. Das neue Dorf startet klein: Dorfplatz mit Brunnen, Wegweiser, ein Name aus einer Liste und ein Weg zum
   bestehenden Wegnetz. Es wächst mit den Häusern der Spieler und erscheint auf der Karte.
4. Ein gegründetes Dorf bleibt für immer. Es wird gespeichert und nicht neu berechnet.

**Startwerte**

| Wert | Lindwil | neue Dörfer |
|---|---|---|
| Häuser | 20 | 12 |
| Vereinsheime | 2 | 2 |
| Radius | 90 m | 75 m |
| Abstand zwischen zwei Dorfmitten | – | mindestens 260 m |

**Wie viel Platz gibt es?** Gemessen am 2026-12-21 mit den echten Geländedaten. Gesperrt waren Wege, Wasser,
bestehende ebene Flächen und alle Spielobjekte, der Boden darf höchstens 2 m Höhenunterschied haben:

- In **Lindwil** haben 26 Häuser Platz, oder 20 Häuser und 2 Vereinsheime.
- In der heutigen Welt (1 × 1 km) finden mit 260 m Abstand **8 weitere Dörfer** Platz. Ohne Rücksicht auf Natur
  dazwischen wären es 18.
- Zusammen ergibt das rund **116 Häuser und 18 Vereinsheime**. Für eine Welt mit 8–12 Spielern gleichzeitig reicht
  das lange.

Die Laufwege der Figuren und die Hauseingänge in Lindwil sind darin noch nicht abgezogen, es werden also etwas
weniger. Ist auch das letzte Dorf voll, muss die Welt grösser werden (`size` in `data/world/tannental.tres`). Das ist
ein eigener Ausbauschritt.

## 2.3 Ein Grundstück bekommen

Gilt gleich für Eigenheim und Vereinsheim.

1. **Stelle wählen.** Irgendwo im Dorf, wo die Fläche Platz hat, ohne vorgegebene Parzellen. Die Vorschau zeigt immer
   das **ganze grosse Grundstück**, auch wenn zuerst nur ein Zelt darauf kommt. So kommt sich später nie etwas in
   die Quere. Rot gibt es mit Grund («zu nah am Weg», «zu steil», «Dorf ist voll»).
2. **Abstecken.** Vier Pfosten und eine Schnur markieren die Fläche. Der Boden wird eingeebnet.
3. **Weg.** Vom Gartentor entsteht automatisch ein Weg zum nächsten Dorfweg. Er weicht Grundstücken, Wasser und
   steilen Stellen aus. Findet sich kein Weg, ist die Stelle rot.
4. **Roden.** Bäume auf dem Grundstück müssen gefällt werden, Büsche und Steine weggeräumt. Das geht wie
   überall ([Ressourcen abbauen](ressourcen-abbauen.md)), ein Baum gibt 4 Holz. Was auf dem neuen Weg steht, verschwindet
   von selbst.
5. **Bauen.** Ist alles frei, kommt Stufe 1.

Bäume fällen darf man **überall** ([E-047](../architecture/entscheidungen.md)). Im Wald wachsen sie nach, auf einem
Grundstück nicht.

**Gesperrt** sind Wege, Dorfplatz, Hauseingänge, Bahnhof, Quest-Orte, Arbeitsstellen und die Laufwege der Figuren.
Die Figuren folgen festen Strecken ([E-043](../architecture/entscheidungen.md)) und würden sonst durch Häuser gehen.

**Umziehen** ist jederzeit möglich, auch in ein anderes Dorf. Stufe, Ausbau und Dekoration kommen mit. Das alte
Grundstück wird frei.

## 2.4 Die drei Stufen

| Stufe | Grösse | Eigenheim | Vereinsheim |
|---|---|---|---|
| **1** | klein | Zelt | Gruppenzelt |
| **2** | mittel | kleines Haus | kleines Heim |
| **3** | gross (Maximum) | grosses Haus mit mehreren Etagen | grosses Heim mit mehreren Etagen |

- Stufe 2 besteht aus dem Rohbau (vier Etappen wie bei der Waldhütte) und **drei Ausbauten**: Veranda, Kamin,
  Gartenzaun mit Tor.
- **Stufe 3 gibt es erst, wenn Stufe 2 voll ausgebaut ist.**
- Beim Wechsel vom Zelt zum Haus kommt das Material des Zelts zurück. Haus 2 wird zu Haus 3 **erweitert**, nichts
  wird abgerissen.
- Dekorieren geht ab Stufe 1: Garten, ab Stufe 2 auch Farben von Fassade, Tür und Dach.

## 2.5 Kosten aus dem Balancing

**Grundlage** ist die Tabelle «Baukosten und Aufwand» im [Konzept 8.5](../konzept/07-belohnung-fortschritt-ressourcen.md).
Aus Waldhütte (96 Teile, 45–60 Min.), Baumhaus (150 Teile, 75–90 Min.) und Aussichtsturm (230 Teile, 2–2,5 Std.)
ergibt sich ein einfaches Mass: **rund 100 Teile Material pro Stunde**, Sammeln und Bauen eingerechnet. Dazu gilt
die Regel, dass kein persönlicher Bau mehr als 2,5 Stunden dauert.

**Eigenheim** (solo)

| Bau | Holz | Bretter | Seil | Stein | Stoff | Nägel | Teile | Aufwand |
|---|---|---|---|---|---|---|---|---|
| **Stufe 1:** Zelt | 6 | – | 4 | – | 4 | – | 14 | ca. 8 Min. |
| **Stufe 2:** kleines Haus | 60 | 20 | 10 | 6 | – | 12 | 108 | ca. 65 Min. |
| Ausbau Veranda | 20 | 10 | – | – | – | 6 | 36 | ca. 22 Min. |
| Ausbau Kamin | 4 | – | – | 20 | – | – | 24 | ca. 15 Min. |
| Ausbau Gartenzaun | 24 | – | 4 | – | – | – | 28 | ca. 17 Min. |
| **Stufe 3:** grosses Haus | 110 | 60 | 20 | 30 | – | 30 | 250 | ca. 2,5 Std. |

Vom Zelt bis zum grossen Haus sind es rund **4,5 Stunden** Bauzeit.

**Vereinsheim** (rund das 2,6-Fache, weil mehrere mithelfen)

| Bau | Holz | Bretter | Seil | Stein | Stoff | Nägel | Teile | Aufwand gesamt | zu fünft |
|---|---|---|---|---|---|---|---|---|---|
| **Stufe 1:** Gruppenzelt | 20 | – | 12 | – | 12 | – | 44 | ca. 25 Min. | 5 Min. |
| **Stufe 2:** kleines Heim | 150 | 50 | 25 | 20 | – | 40 | 285 | ca. 2,9 Std. | 35 Min. |
| Drei Ausbauten zusammen | 96 | 20 | 8 | 40 | – | 12 | 176 | ca. 1,8 Std. | 21 Min. |
| **Stufe 3:** grosses Heim | 300 | 150 | 50 | 80 | – | 80 | 660 | ca. 6,6 Std. | 80 Min. |

Zusammen rund 1'165 Teile, etwa so viel wie die Hängebrücke im Konzept (1'200). Auch allein zu schaffen, dann rund
12 Stunden.

**Ab wann?**

| Stufe | Eigenheim | Vereinsheim |
|---|---|---|
| 1 | nach **Kapitel 1** | Abteilung gegründet (ab Kapitel 1) |
| 2 | Baukunst 4, wie die Waldhütte | keine Fähigkeit nötig |
| 3 | Stufe 2 voll ausgebaut | Stufe 2 voll ausgebaut |

**Geht das nach Kapitel 1 auf?** Ja: 20 Batzen Startgeld und 25 aus den Hauptaufgaben ergeben 45. Stoff für das Zelt
kostet 24. Holz schlägt man selbst, das Seil knüpft man aus Brennnesseln.

**Holz ist kein Engpass mehr:** Seit E-047 kann man Bäume fällen, gerechnet rund 10 Holz pro Minute von Hand und 17 mit
Beil. Die Tabellen oben rechnen noch mit den 6 pro Minute aus dem Konzept. Vor dem Eigenheim werden die Mengen deshalb
mit gemessenen Werten aus dem Spieltest neu festgelegt.

## 2.6 Wer darf was

**Eigenheim:** Nur der Besitzer platziert, baut aus und baut ab. Mithelfen dürfen andere nach Freigabe (nur ich,
meine Abteilung, alle). Auf fremden Grundstücken kann niemand etwas aufstellen. Am Zaun steht der Spielname, kein
Freitext.

**Vereinsheim:** **Alle Mitglieder dürfen alles**, unabhängig von der Rolle: Stelle wählen, ausbauen, dekorieren,
abbauen und umziehen. Damit entfällt beim Bauen das Vier-Augen-Prinzip aus dem Konzept.

Damit ein einzelnes neues Mitglied trotzdem nicht die Arbeit aller zerstören kann, ohne jemandem Rechte zu nehmen:

- Das Heim selbst lässt sich nicht abreissen, nur **umziehen**. Stufe und Ausbauten bleiben immer erhalten.
- Material aus dem Abbau von Dekoration geht ins **Materiallager** der Abteilung, nicht in den eigenen Rucksack.
- Jedes Aufstellen, Abbauen und Umziehen steht im Protokoll der Abteilung.

Wer solo spielt, kann ab Kapitel 1 allein eine Abteilung gründen und kommt so auch zu einem Vereinsheim. Das
öffentliche Pfadiheim **Falkennest** bleibt Treffpunkt der Geschichte und ist keine Baufläche.

## 2.7 Lager / Camp

**Im Spiel**, beschrieben in 1.4. Heute ist ein Lager immer das Lager **eines** Spielers mit NPC-Teilnehmenden. Gemeinsame Lager mehrerer
Spieler sind ein eigener Schritt; dann dürfen alle Teilnehmenden aufstellen und abbauen.

## 2.8 Was mit den früheren Bauzonen passiert ist

Zwei öffentliche Bauzonen und vier Lagerfelder sind weg (E-096). Was dort gebaut wurde, bleibt stehen. Ein Lager, das auf einem alten Feld
lief, steht beim nächsten Laden auf der Zeltwiese im Tannental, das Material seiner Lagerbauten kommt zurück.

---

# Teil 3 – Umsetzung

## 3.1 Technischer Ansatz

Das bestehende System wird **erweitert, nicht ersetzt**. Vorschau, Server-Anfrage, Speichern und Etappen bleiben.

| Baustein | Änderung |
|---|---|
| `BuildingData` | Neues Feld `allowed_in`: wo der Bau erlaubt ist. Das Baumenü zeigt nur, was am aktuellen Ort geht |
| `BuildRules` | Prüfung für Grundstücke: Dorf voll, Wege, Wasser, Sperrflächen, Höhenunterschied, Nachbarn. Gilt für Vorschau **und** Server |
| `Permissions` | Neue Prüfung `can_place` an derselben zentralen Stelle. Freigabe «alle» gilt nur noch fürs Mithelfen (Lücke 6) |
| Rollen in `data/guilds/roles/` | `can_build` und `can_dismantle` für alle Rollen an |
| **Dörfer** (neu, Server) | Liste der Dörfer und Grundstücke, gründet neue Dörfer, vergibt Plätze. Gespeichert in `world.json` |
| **Weltänderungen** (neu) | Ebene Grundstücke und Wege als Zusatz zu `WorldData` (gefällte Bäume gibt es seit E-047 im `HarvestField`). Der Server schickt sie allen, betroffene Zonen werden neu aufgebaut |
| `CampService` | Lagerplatz setzen, Lagerbauten zählen, Abschluss erst bei null, Einpacken und Aufstellen |
| `data/balancing/building.tres` (neu) | Dorfgrössen, Abstände, Grundstücksgrössen, erlaubter Höhenunterschied, Obergrenzen |

**Warum das gut passt:** Das Gelände wird schon heute aus Daten berechnet, auf Server und Clients gleich. Ebene Flächen
und Wege gibt es als Bausteine (`TerrainPad`, `TerrainPath`), und neben Wegen wachsen von selbst keine Bäume. Jeder
Baum hat eine feste Kennung, gefällte Bäume werden bereits gespeichert und übertragen. Unter Gebäuden wächst nichts nach.

**Was neu und schwierig ist:** Heute steht das Gelände beim Start fest. Neu ändert es sich im laufenden Spiel. Dazu
braucht es rechteckige ebene Flächen (heute nur runde) und das Neuladen einzelner Zonen ohne Ruckeln, während Spieler
darauf stehen. Das ist das grösste technische Risiko und wird zuerst mit einem einzigen Grundstück ausprobiert.

## 3.2 Schritte

Jeder Schritt ist für sich spielbar und getestet.

1. **Grundlage:** `kind`, `allowed_in`, `can_place`, Obergrenzen, Baumenü nach Ort. Schliesst die Lücken 2, 5 und 6.
2. **Lager:** Lagerplatz, erste Lagerbauten, Abbau als Pflicht. Schliesst Lücke 3.
3. **Grundstück in Lindwil:** Stelle wählen, einebnen, roden, Weg, Zelt. Hier zeigt sich das technische Risiko.
4. **Eigenheim Stufe 2 und 3:** Etappen, Ausbauten, Umziehen, Dekoration. Dazu die Kosten neu festlegen (siehe 2.5).
5. **Vereinsheim:** dieselbe Mechanik mit grösserem Grundstück und den Rechten aus 2.6.
6. **Neue Dörfer:** automatisch gründen, benennen, ans Wegnetz anschliessen, auf der Karte zeigen.

Neue Dörfer kommen zuletzt, weil Lindwil für die ersten 20 Häuser und 2 Vereinsheime reicht.

## 3.3 Tests, die es braucht

- Zweites Eigenheim wird abgelehnt, Umziehen behält Stufe, Ausbau und Dekoration.
- Volles Dorf lehnt ab, und es gibt immer ein Dorf mit freiem Platz.
- Ein neues Dorf liegt nie im Wasser, auf einem Quest-Ort oder zu nah an einem anderen Dorf und ist am Wegnetz
  angeschlossen.
- Dörfer, Grundstücke, Wege und gefällte Bäume sind nach dem Neustart und bei allen Mitspielern gleich.
- Grundstück auf Weg, Dorfplatz oder Laufweg wird vom **Server** abgelehnt, auch bei einem manipulierten Client.
- Auf einem Grundstück wächst kein gefällter Baum nach.
- Stufe 3 geht erst, wenn alle drei Ausbauten fertig sind.
- Fremde können auf einem Grundstück weder bauen noch abbauen, auch bei Freigabe «alle».
- Jedes Mitglied darf am Vereinsheim bauen und abbauen, das Heim selbst bleibt erhalten.
- Lagerabschluss mit stehenden Bauten geht nicht, danach ist der Platz leer und das Material zurück.
- Pausiertes Lager wird eingepackt und am selben Ort wieder aufgestellt.
- Spielstand von heute lädt ohne Verlust.

## 3.4 Entschieden und offen

**Entschieden am 2026-12-21:** Dörfer entstehen automatisch und haben eine maximale Grösse. Freie Wahl der Stelle, das
Grundstück ist immer so gross wie die grösste Stufe. Drei Stufen ab Zelt, für Eigenheim und Vereinsheim gleich. Alle
Vereinsmitglieder dürfen alles. Kosten aus dem Balancing.

**Noch offen**

| Frage | Empfehlung |
|---|---|
| Was, wenn alle Dörfer voll sind? | Welt vergrössern, wenn es so weit ist. Häuser von lange Abwesenden wegräumen widerspräche der Regel «Gebäude verfallen nie» |
