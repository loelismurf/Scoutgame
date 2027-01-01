# Testwelt: etwas direkt ausprobieren

Die Testwelt (E-164) ist ein Spiel, in dem alles offen ist. So testet man zum Beispiel die Gitarre mit Griffen, ohne vorher fünf Lieder zu 90 % zu spielen
und das Rondo zu suchen. **Der echte Spielstand bleibt unberührt:** In der Testwelt wird nichts gespeichert, jeder Start beginnt frisch.

## Starten

- **Im Spiel:** Startmenü → «Testwelt».
- **Ohne Menü:**
  ```powershell
  & "D:\Programme\Godot\Godot_v4.8-stable_win64.exe" --path . -- --testwelt
  ```
- **Gleich am richtigen Ort,** mit dem Kurznamen einer Vorbereitung:
  ```powershell
  & "D:\Programme\Godot\Godot_v4.8-stable_win64.exe" --path . -- --testwelt=gitarre
  ```

Den Knopf und das Argument gibt es nur im Editor und in Test-Exporten, nicht im fertigen Spiel.

## Was offen ist

- Kapitel 1 gilt als erledigt: keine Einleitung, Karte und Reisebefehle gehen, die Strassen aus dem Tal sind offen. Kapitel 2 läuft.
- Alle Fähigkeiten sind auf der höchsten Stufe, und es hat genug Batzen.

Nicht offen sind Lieder, die es nur mit dem gedruckten Rondo gibt (E-161), zum Beispiel «Eine Seefahrt». Dafür zählt auch hier die Antwort im Profil:
Einstellungen → «Liederbuch Rondo».

## Das Testfenster (F10)

Es öffnet sich nach dem Laden von selbst, später mit **F10** oder über das Pausenmenü.

- **Vorbereitungen:** Ein Klick gibt alles Nötige, stellt die Figur an den richtigen Ort und öffnet das passende Fenster.

  | Knopf | Kurzname | Danach |
  |---|---|---|
  | Gitarre | `gitarre` | am Feuer beim Falkennest, Gitarre und Rondo im Rucksack, Liederfenster offen |
  | Angeln | `angeln` | mit Rute auf dem Steg am Birkensee |
  | Bogenschiessen | `bogen` | am Schiessstand, Zielen läuft |
  | Reiten | `reiten` | beim Stallmeister in Lindwil, Stallfenster offen |
  | Kanu | `kanu` | im gemieteten Kanu auf dem Birkensee |
  | Werkbank | `werkbank` | an der Werkbank mit Material |
  | Eigenheim bauen | `bauen` | auf einer freien Wiese mit Baumaterial |
  | Fangtest: Kiwi | `hase` | auf der Wiese nördlich von Lindwil, die Runde zählt herunter → [Fangtest](../gameplay/fangtest.md) |
  | Fangtest: Zöllner | `zoellner` | am Waldrand mit dem Bündel, die Runde zählt herunter |
  | Streiche | `streiche` | vor einer Haustür in Lindwil mit 24 Tannzapfen → [Streiche](../gameplay/streiche.md) |

- **Gegenstände:** Ein Klick legt einen Gegenstand in den Rucksack. Dazu gibt es Batzen, und man kann den Rucksack leeren.

Aussehen und Einstellungen gehören zum Computer, nicht zum Spielstand: Was man daran in der Testwelt ändert, gilt auch im echten Spiel.

## Eigene Vorbereitung

1. In `data/testing/setups/` eine Datei kopieren, z. B. `gitarre.tres` → `knoten.tres`.
2. Im Godot-Editor die Felder anpassen: `id` (gleich wie der Dateiname), `display_name`, `hint`, `items`, `anchor` (Objekt in der Welt), `offset`,
   `yaw_degrees` und `use_path` (das Interactable, das die Figur gleich benutzt). Mit `round_data` beginnt stattdessen eine Runde des Fangtests. Tasten im `hint` als `{key:…}` schreiben, z. B. `{key:toggle_build_menu}`.

Der Knopf erscheint von selbst. Werte für den Start (Batzen, Stufe, Menge pro Klick) stehen in `data/testing/test_world.tres`.

## So funktioniert es

- `scripts/debug/test_world.gd` (`TestWorld`): `start()` schaltet das Speichern aus, `prepare()` schliesst alles auf, `run()` führt eine Vorbereitung aus,
  `stop()` gibt im Startmenü den echten Spielstand wieder frei. Ausserhalb der Testwelt tun diese Funktionen nichts.
- `scripts/debug/test_panel.gd` (`TestPanel`): das Fenster. Das HUD baut es nur in der Testwelt ein.
- Tests: `tests/integration/test_test_world.gd`; `tests/leave_probe.gd` prüft, dass aus der Testwelt nichts in den echten Spielstand kommt.
