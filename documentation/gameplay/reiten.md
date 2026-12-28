# Reiten, Pferde und Ställe

Jedes Dorf hat einen Reitstall. Dort kauft oder mietet man ein Pferd, wird Reitbeteiligung oder holt sein eigenes ab.
Entscheid: [E-099](../architecture/entscheidungen.md). Prüfen von Hand: [Prüfplan, Teil W](../spieltests/pruefplan.md#w-reiten-und-ställe).

## 1. Drei Wege zum Pferd

| Weg | Was es heisst | Kosten |
|---|---|---|
| Kaufen | Das Pferd gehört dir für immer. Du fütterst, putzt und sattelst es selbst. Ein Halfter ist dabei | 300 bis 760 Batzen, je nach Rasse (`price`) |
| Mieten | Fertig gesattelt für 24 Spielstunden | 12 Batzen |
| Reitbeteiligung | Du reitest und pflegst ein fremdes Pferd an festen Wochentagen und beteiligst dich an seinen Kosten | Beitrag pro Reittag |

**Reitbeteiligung im echten Leben:** Jemand teilt sich mit der Besitzerin oder dem Besitzer die Kosten eines Pferdes und darf es dafür regelmässig
reiten. Meist gehört Pflege dazu. Tage, Pflichten, Beitrag und Kündigung hält man in einem Vertrag fest
([Verivox](https://www.verivox.de/tierhalterhaftpflicht/themen/reitbeteiligung/),
[Vertragsmuster](https://www.wonder.legal/de/modele/reitbeteiligungsvertrag)). Das Spiel bildet das so ab:

- Geritten wird nur an den abgemachten Tagen. Der Beitrag wird beim ersten Aufsteigen des Tages fällig; wer nicht reitet, zahlt nichts.
- Wer das Pferd an diesem Tag vorher ganz pflegt, zahlt die Hälfte.
- Beide Seiten können jederzeit aufhören.
- **Eigenes Pferd ausschreiben:** Im Stall 2 bis 5 Wochentage und einen Beitrag wählen. Das Inserat sehen alle Mitspielenden in jedem Stall.
  Macht niemand mit, meldet sich nach 12 Spielstunden jemand aus dem Dorf – falls der Beitrag höchstens 6 Batzen ist. Diese Person zahlt an
  jedem Reittag und versorgt das Pferd.

## 2. Reiten

| Taste | Wirkung |
|---|---|
| E | Aufsteigen und absteigen |
| W / S | Vorwärts, bremsen und im Stehen rückwärts |
| A / D | Wenden: je schneller, desto weiter der Bogen |
| Shift / C | Eine Gangart schneller / langsamer |
| Leertaste | Springen, ab flottem Trab |
| F | Pferd rufen; neben dem eigenen Pferd: pflegen und satteln |

- **Gangarten:** Schritt (Viertakt), Trab (Zweitakt), Galopp (Dreitakt) und Renngalopp, jede mit eigener Bewegung und eigenem Hufschlag. Die Figur sitzt
  im Schritt ruhig, trabt leicht, schwingt im Galopp mit und geht im Renngalopp in den leichten Sitz. Füsse bleiben im Bügel, Hände am Zügel.
- **Ausdauer:** Galopp und Sprünge brauchen Kraft. Ist sie leer, trabt das Pferd und erholt sich.
- **Ausrüstung:** Nur mit Halfter geht es im Schritt, ohne Sattel höchstens im Trab.
- Einen Helm tragen alle: den eigenen oder einen geliehenen.
- Auf den Pfiff kommt das Pferd, wenn es oder ein Stall höchstens 400 m weit weg ist.

## 3. Pflege

Futter, Fell und Hufe nehmen **nur durch gerittene Meter** ab, nie durch Zeit. Wer eine Woche nicht spielt, findet das Pferd wie verlassen.
Füttern kostet 2 Batzen, Putzen und Hufe auskratzen nichts. Unter 15 % Futter oder Hufpflege galoppiert es nicht mehr.
Pflege und Ausritte schaffen Vertrauen, und Vertrauen gibt mehr Ausdauer. Ein schmutziges Pferd sieht man auch.

**Fremde Pferde streichelt man nicht einfach so.** Wer es bei einem Pferd versucht, das weder einem selbst gehört noch gemietet ist, liest zuerst eine Warnung.
Erlaubnis gibt es im Fenster des Stalls («Darf ich die Pferde streicheln?»). Sie gilt bis zum Ende des Spieltags für alle Pferde im Umkreis von 600 m, vom Stall in Lindwil also bis zur Alp.
Der Hinweis steht in `scripts/horses/horse_manners.gd`. Welche Tiere eine Erlaubnis brauchen, sagt `needs_permission` in `data/animals/*.tres`.

## 4. Rassen und Sattelkammer

Acht Rassen (`data/horses/`): Freiberger, Haflinger, Islandpferd, Tinker, Connemara-Pony, Araber, Friese und Schweizer Warmblut.
Sie unterscheiden sich in Tempo, Ausdauer, Wendigkeit, Sprungkraft, Grösse und Fell.

64 Stücke Zubehör (`data/tack/`) in neun Abteilungen: Sättel, Sattelunterlagen, Zäume und Halfter, Beinschutz, Decken, Riemenzeug, Taschen,
Reitkleidung, Putzzeug und Futter. Alles ist am Pferd sichtbar oder wirkt, sobald man es besitzt. Man kauft es einmal für alle eigenen Pferde. Mit
Satteltaschen ist die eigene Truhe beim Pferd dabei. Kaufen geht nur mit Batzen aus dem Spiel, nie mit echtem Geld.

## 5. Was sich in `data/` verändern lässt

| Datei | Werte |
|---|---|
| `data/balancing/riding.tres` | Tempo und Namen der Gangarten, Wendekreis, Sprung, Ausdauer, Verbrauch pro Meter, Miete, Beiträge, Zahl der Pferde pro Stall, Namen, Kamera, Umkreis der Erlaubnis zum Streicheln (`petting_reach`) |
| `data/horses/*.tres` | Preis, Fähigkeiten und Aussehen einer Rasse. Neue Rasse = neue Datei |
| `data/tack/*.tres` | Preis, Platz am Pferd, Wirkung, Farben und Netze. Neue Farbe eines Stücks = Datei kopieren, `id` und Farben ändern |

Werte, die dem Standard entsprechen, schreibt Godot nicht in die Datei. Am einfachsten öffnet man `riding.tres` im Godot-Inspektor: Dort stehen
alle, mit Erklärung. Die Standardwerte liegen in `scripts/data_types/riding_config.gd`.

`gait_strides` ist der Weg pro Durchlauf der Bewegung. Er muss zum Modell passen, sonst rutschen die Hufe.

## 6. Aufbau im Code

| Datei | Aufgabe |
|---|---|
| `scripts/horses/horse_service.gd` | Server: alle Regeln und Anfragen (`Server.horses`) |
| `scripts/horses/horse_record.gd` | Ein Pferd mit Pflege, Zubehör, Inserat; rechnet aus, wie gut es läuft |
| `scripts/horses/horse_stock.gd` | Angebot eines Stalls, aus seiner Kennung berechnet, darum überall gleich |
| `scripts/horses/riding_control.gd` | Lenkung der eigenen Figur |
| `scripts/horses/rider_figure.gd`, `rider_pose.gd` | Figur im Sattel, Füsse und Hände |
| `scripts/horses/horse_visual.gd` | Aussehen mit Zubehör und Gangarten |
| `scripts/horses/horse_world.gd`, `waiting_horse.gd` | Pferde, die draussen sind |
| `scripts/horses/horse_stable.gd`, `scenes/horses/horse_stable.tscn` | Der Stall. Lindwil: fest in der Welt, sonst über `WildPlanner` und `Settlement` |
| `scripts/ui/stable_panel.gd`, `riding_display.gd` | Fenster des Stalls und Anzeige beim Reiten |

Der Client schickt nur Wünsche (`Client.horse("mount", [id])`). Der Server prüft Besitz, Ort, Reittag, Geld und Tempo.

## 7. Modelle und Bilder neu bauen

```powershell
python tools/blender/build_models.py horse --import
```

- `tools/blender/horse/horse_body.py`: Körper aus Muskeln und Knochen, Mähne und Schweif aus Strähnen. `make_horse_tack.py`: Zubehör, passend zum Körper.
- `tools/blender/lib/animal_moves.py`: Trab, Galopp und Sprung. Das Fell färbt der Shader `assets/materials/horse_coat.gdshader`.
- Bilder für das Fenster: `godot --path . res://tools/icons/render_horse_icons.tscn`, danach importieren.
- Ansehen: `tests/art/horse_sheet.tscn` (Rassen, Zubehör, Gangarten, Reiter) und die Bildertour mit `--nur=reiten`.

## 8. Grenzen

- Pferde draussen gelten nur für das laufende Spiel: Nach dem Beenden stehen sie wieder im Stall.
- Zu zweit auf einem Pferd reiten, Kutschen und Turniere gibt es nicht.
