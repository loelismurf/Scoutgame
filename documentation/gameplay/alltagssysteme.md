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
| `stats` | **Zähler** für Abzeichen, z. B. `quests_completed`, `gathered`, `good_deeds` |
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
