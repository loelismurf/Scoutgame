# Alltagssysteme (Block C)

Wie Fortschritt, Geld, Arbeit, Bedürfnisse, Zeit und Wetter im Spiel umgesetzt sind.
Konzept: [Kapitel 8](../konzept/07-belohnung-fortschritt-ressourcen.md) und
[Kapitel 4](../konzept/03-spielsysteme.md).

## 1. Fortschritt: Pfadi-Rang, Fähigkeiten, Abzeichen, Batzen

### Wie es funktioniert

Jeder Spieler hat im Server-Zustand (`PlayerState.progression`, Klasse
[`Progression`](../../scripts/progression/progression.gd)) diese Werte:

| Wert | Bedeutung |
|---|---|
| `xp_total` | Gesamte Erfahrung – daraus wird der **Pfadi-Rang** berechnet (nicht gespeichert, immer neu gerechnet) |
| `skill_xp` | Erfahrung pro **Fähigkeit** – daraus die Stufe 1–10 |
| `batzen` | Spielgeld |
| `stats` | **Zähler** für Abzeichen, z. B. `quests_completed`, `gathered`, `good_deeds`, `discoveries` (Entdeckungsorte, [Welt und Zonen](../architecture/welt-und-zonen.md#entdeckungsorte-und-sammelstellen-in-der-ganzen-welt)) |
| `badges` | IDs der verdienten **Abzeichen** |

Der Server vergibt Fortschritt nur über vier Funktionen in `scripts/multiplayer/server.gd`:

- `grant_xp(player_id, menge, fähigkeiten)` – dieselbe XP zählt zum Rang *und* (aufgeteilt) zu den Fähigkeiten.
- `grant_batzen(player_id, menge)`
- `count_stat(player_id, zähler, menge)` – Zähler erhöhen («noch eine gute Tat»).
- `raise_stat(player_id, zähler, wert)` – Zähler auf mindestens einen Wert setzen («Kapitel 2 erreicht»).

Nach jeder dieser Funktionen prüft der Server alle Abzeichen. Ist ein Zähler gross genug, gibt es das
Abzeichen und eine Meldung. Fähigkeiten-Aufstiege melden die neue Freischaltung («Baukunst Stufe 4 – neu: Waldhütte»).

Automatisch gezählt werden schon: `quests_completed`, `quest:<id>`, `gathered`, `crafted`, `built`,
`location:<ort>`, `rank`, `skill:<id>`, `batzen_earned`.

Anzeige: **Pfadi-Pass** (Taste **P** oder im Pausenmenü) – Rang mit Titel, Fortschrittsbalken, Batzen,
alle Fähigkeiten mit Stufe (Maus darüber: nächste Freischaltung) und das Abzeichen-Album.
Geheime Abzeichen zeigen «???», bis man sie hat.

### Werte zum Verändern

| Datei | Was |
|---|---|
| `data/balancing/progression.tres` | Rang-Formel (`rank_xp_base` 100, `rank_xp_step` 75, `rank_xp_max` 2000), Titel alle 5 Ränge, Fähigkeits-Formel (60 + 40 × Stufe), Höchststufe 10, Startgeld 20 Batzen |
| `data/skills/*.tres` | Die 10 Fähigkeiten: Name, Beschreibung, Freischaltungen (Stufe → Text) |
| `data/badges/*.tres` | Die Abzeichen: Zähler (`stat`), Ziel (`amount`), Kategorie, geheim ja/nein |
| `data/quests/**/*.tres` | Pro Quest: `reward_xp`, `reward_skills` (1–3 IDs), `reward_batzen` |

**Neues Abzeichen** = neue Datei in `data/badges/` mit einem vorhandenen Zähler – kein Code nötig.

### Fairness-Regeln (fest)

- Ränge und Fähigkeiten geben **keine** Prozentboni – nur neue Inhalte und Kosmetik.
- Batzen können nicht unter 0 fallen; es gibt keine Gebühren auf Besitz und nichts verfällt.
- Kein Handel mit Batzen zwischen Spielern (Konzept 8.6).

### Tests

`tests/unit/test_progression.gd` (Formeln, Aufteilung, Batzen, Abzeichen, Speichern),
`tests/unit/test_game_data.gd` (Datenprüfung), `tests/integration/test_quest_playthrough.gd`
(Belohnungen der drei Quests im echten Spiel).

## 2. Energie (Bedürfnis-System, E-008)

Jeder Spieler hat `PlayerState.needs` (Klasse [`Needs`](../../scripts/needs/needs.gd)); im Moment gibt es nur
das Bedürfnis **Energie** (`data/needs/energy.tres`).

- Energie sinkt nur bei Tätigkeiten: Sammeln, Herstellen, Bauen und Arbeitsschritte (Job, gute Tat).
  **Nie mit der Zeit, nie offline.**
- Unter `low_threshold` (20): Hinweis «Zeit für eine Pause!» und etwas langsameres Gehen/Rennen
  (`low_speed_factor` 0,85). Kein Tod, keine Ohnmacht, kein Verlust.
- Auffüllen: **Rasten** auf einer Bank oder dem Baumstamm an der Feuerschale (`rest_amount` 15) oder
  **Essen** aus dem Rucksack (Knöpfe unten im Rucksack-Fenster, Wert `energy` beim Gegenstand).
- Anzeige: oben rechts (Balken, wird orange bei wenig Energie).

| Wert | Datei |
|---|---|
| Kosten pro Tätigkeit (`activity_costs`), Schwelle, Rast, Tempo-Faktor | `data/needs/energy.tres` |
| Energie pro Essen | `data/items/*.tres` → `energy` |

Neues Bedürfnis (z. B. Hunger): neue Datei in `data/needs/` – Abzug und Anzeige laufen automatisch mit.
Eigene Wirkungen (ausser Tempo) brauchen eine kleine Funktion in `Needs`.

## 3. Läden

Zwei Läden in Lindwil: **Dorfladen Imhof** (Äpfel, Kekse, Nägel, Seil, Stoff, Farbe, Kompass, Säge; kauft Werkzeuge und
Material an) und **Bäckerei Gisler** (Brot, Zopf, Kekse; kauft Essen an). Im Dialog mit der Figur hinter der
Theke erscheint «Laden ansehen».

| Wert | Datei |
|---|---|
| Sortiment, angekaufte Kategorien, zuständige Figur | `data/shops/*.tres` |
| Kauf- und Verkaufspreis | `data/items/*.tres` → `buy_price`, `sell_price` (0 = nicht kauf-/verkaufbar) |

Der Server prüft: richtiger Laden, man steht bei der Figur, genug Batzen, Platz im Rucksack, Menge > 0.

## 4. Jobs (E-024)

Eine Schicht ist eine wiederholbare Quest mit Arbeitsschritten an **Arbeitsstellen** (`TaskSpot`,
Szenen `scenes/interactables/task_*.tscn`). Lohn nach Job-Stufe statt Quest-Batzen.
Passt beim Benutzen gerade kein Ziel, sagt der Server warum («Zuerst: …», «Hier hast du schon alles erledigt.»,
«Werkzeug benötigt: …», Aufgabe fehlt – Übersicht in [sammeln-quests-crafting-bauen.md](sammeln-quests-crafting-bauen.md));
gibt ein Ziel einen Gegenstand (`grant_item`, z. B. Lagerbuch aus der Estrich-Kiste), erscheint
«+1 × …» in den Meldungen.

| Job | Chef/in | Ablauf | Öffnungszeit |
|---|---|---|---|
| Bäckerei Gisler | Bäcker Gisler | 2 × Teigtisch → Ofen → Brotkorb, abmelden | 5–14 Uhr |
| Wegpflege | Förster Rüegg | 4 Asthaufen am Waldweg wegräumen (braucht eine Säge, 15 Batzen im Dorfladen), melden | 7–19 Uhr |

| Wert | Datei |
|---|---|
| Stufen (`level_thresholds` 0/3/8 Schichten), Lohn (`wages` 40/50/60), Stufennamen, Öffnungszeiten | `data/jobs/*.tres` |
| Schritte, Texte, XP, Fähigkeiten | `data/quests/job/*.tres` |

Ausserhalb der Öffnungszeit sagt die Figur, wann es Schichten gibt. Jobs zeigen kein «!» über der Figur.

## 5. Gute-Tat-Brett (Konzept 6.5, E-024)

Zwei Bretter (beim Pfadiheim und auf dem Dorfplatz) zeigen dieselben, persönlichen Zettel jedes Spielers.

- Erster Besuch: 3 Zettel. Jeder neue Echttag (ab 04:00 Ortszeit des Servers): +3, höchstens 6.
  Nicht erledigte Zettel bleiben hängen. Keine Serien, kein «Tag verpasst».
- Zettel mit Bedingung (z. B. «nur bei Regen») hängen mit, sind aber erst dann anzunehmen; das Brett nennt sie
  unter «Erst später».
- Eine gute Tat bringt `batzen_per_deed` (5 Batzen – Helfen ist kein Job), XP und zählt für die Abzeichen
  «Hilfsbereit» (10) und «Allzeit bereit» (50).
- Wiederholungen derselben Aufgabe in einer Woche bringen weniger XP (Konzept 7.2: 100/100/75/50 %),
  beim allerersten Mal +50 % Entdeckerbonus. Gilt auch für Jobs.

| Wert | Datei |
|---|---|
| Anzahl Zettel (Start, pro Tag, höchstens), Batzen pro Tat | `data/balancing/good_deeds.tres` |
| Aufgaben-Pool (7 Stück) | `data/quests/daily/*.tres` (Kategorie `daily`, `repeatable`) |
| Wiederholungs-Faktoren, Entdeckerbonus | `data/balancing/progression.tres` |

**Neue gute Tat:** Datei in `data/quests/daily/` mit vorhandenen Zieltypen; braucht sie eine neue Stelle in der
Welt, eine `TaskSpot`-Szene mit passender `interaction_id` in `scenes/world/tannental.tscn` setzen.

### Tests

`tests/integration/test_daily_life.gd` (Energie, Rasten, Essen, Laden, Bäckerei-Schicht, Brett, ungültige
Netzwerk-Anfragen), `tests/unit/test_daily_rules.gd` (Brett-Regeln, Job-Stufen, Wiederholungs-Abschwächung),
`tests/integration/test_quest_conditions.gd` (Quests nur zu bestimmten Zeiten).

## 6. Spielzeit und Wetter (Konzept 3.3)

- **Uhr:** Node `World/Clock` ([`WorldClock`](../../scripts/world/world_clock.gd)). Ein Spieltag dauert
  48 Echtminuten (06–22 Uhr Tag = 32 Min., Nacht 16 Min.), eine Woche 7 Spieltage, Tag 0 ist ein Montag.
  Der Server zählt, schickt die Zeit beim Beitreten und alle 10 s an die Mitspieler. Die Uhrzeit wird mit der
  Welt gespeichert – ist das Spiel aus, steht die Uhr.
- **Wetter:** Pro Spieltag eine Wetterart aus `data/weather/` (Sonnig, Leicht bewölkt, Bewölkt, Regen, Nebel,
  Gewitter), gewichteter Zufall aus Tagesnummer + `weather_seed`. Alle rechnen dasselbe aus – kein Übertragen
  nötig ([`WeatherTable`](../../scripts/world/weather_table.gd)).
- **Darstellung:** Node `World/Sky` ([`SkyController`](../../scripts/world/sky_controller.gd)) stellt
  Sonnenstand, Licht- und Himmelsfarben (Morgen- und Abendrot), Mondlicht, Nebel, Regen und Blitze ein.
  Nachts bleibt genug Umgebungslicht, um den Weg zu sehen.
- **Spielwirkung:** Job-Öffnungszeiten hängen an der Uhr; im Regen zählt Springen für das geheime Abzeichen
  «Im Regen getanzt»; Quests können an Wochentag, Tageszeit und Wetter gebunden sein (siehe unten).
- Anzeige oben rechts: «Mittwoch 14:05 · Sonnig».

| Wert | Datei |
|---|---|
| Länge eines Spieltags, Startzeit, Wochentage, Sonnenauf-/untergang, Wetter-Seed, Abgleich-Intervall | `data/balancing/time.tres` |
| Häufigkeit und Wirkung jeder Wetterart (Nebel, Licht, Wolken, Regen, Blitze) | `data/weather/*.tres` |
| Sonnen-, Mond- und Himmelsfarben, Sonnenhöhe, Nachthelligkeit, Anzahl Regentropfen | `data/balancing/sky.tres` |

Bildertour: Bilder `26_abendrot_lindwil` bis `29_nebel_fuchsenwald`.

### Quests nur zu bestimmten Zeiten

Jede Quest kann in ihrer Datei (Gruppe «Nur zu bestimmten Zeiten» im Inspektor) festlegen, wann man sie
**annehmen** kann (Konzept 5 «Vorbedingungen»):

| Feld | Bedeutung | Beispiel |
|---|---|---|
| `only_weekdays` | Wochentage, 0 = Montag … 6 = Sonntag; leer = jeden Tag | `[2]` = Mittwoch |
| `only_from_hour` / `only_to_hour` | Spielstunden von … bis; gleich = ganzer Tag; über Mitternacht geht | `22` bis `6` = nachts |
| `only_weathers` | Wetter-IDs aus `data/weather/`; leer = jedes Wetter | `["nebel"]` |

- Die Figur bietet die Quest nur an, wenn alles passt, und zeigt nur dann «!» (neu berechnet zu jeder
  Spielstunde und bei Wetterwechsel). Sonst hängt sie an ihren Text einen Hinweis an:
  «(«Markttag in Lindwil» gibt es nur am Mittwoch – komm dann wieder.)»
- Der **Server** prüft beim Annehmen nochmals (`Server.is_quest_available_now`).
- Wer die Quest angenommen hat, behält sie – auch wenn der Markttag vorbei ist oder der Nebel sich lichtet
  (kein Verfall). Die Bedingungen gelten nur fürs Annehmen.
- Die Hauptgeschichte nutzt keine Bedingungen (sie soll nie auf Wetter warten; ein Test prüft das).

| Quest | Bedingung | Datei |
|---|---|---|
| Markttag in Lindwil (Frau Imhof, wiederholbar) | Mittwoch | `data/quests/side/side_markttag.tres` |
| Nachtwanderung zum Birkensee (Eule) | 22–6 Uhr | `data/quests/scout/scout_nachtwanderung.tres` |
| Nebel-Orientierungslauf zum Fuchsenhubel (Eule, Kompass ohne Markierung) | Nebel | `data/quests/scout/scout_nebellauf.tres` |

Nebel kommt an etwa einem von zwölf Spieltagen (Gewicht in `data/weather/nebel.tres`) – der Nebellauf ist
bewusst etwas Besonderes.
