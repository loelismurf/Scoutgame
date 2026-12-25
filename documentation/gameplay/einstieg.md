# Einstieg: die ersten Minuten

Startmenü → Figur gestalten → Ladebild → Einleitung → Anleitung → Bahnhof Lindwil mit Blick aufs Dorf → Tastenhinweise (E-078).

| Teil | Datei | Werte und Texte |
|---|---|---|
| Startmenü mit drei Seiten | `scripts/ui/start_menu.gd` | – |
| «Gestalte deine Figur» | `scripts/ui/character_creator.gd` | `data/looks/`, siehe [Aussehen](aussehen.md) |
| Ladebild mit Balken und Tipps | `scripts/ui/loading_screen.gd` | `data/balancing/loading.tres` |
| Ankunftsort | Node `ArrivalPoint` in `scenes/world/tannental.tscn` | Position und Blickrichtung im Editor verschieben |
| Einleitung mit Kamerafahrten | `scripts/story/arrival_intro.gd` | `data/intro/ankunft.tres` |
| Anleitung in fünf Karten | `scripts/ui/guide_panel.gd` | `data/intro/anleitung.tres`, siehe [Ausbildung](ausbildung-und-kurse.md) |
| Tastenhinweise | `scripts/ui/key_hints.gd` | `data/balancing/key_hints.tres` |
| Test | `tests/integration/test_first_impression.gd` | – |

## So funktioniert es

- **Startmenü:** Der grosse Knopf heisst beim ersten Mal «Abenteuer beginnen», danach «Weiterspielen». Beim ersten Mal
  fragt «Gestalte deine Figur» nach Name, Stufe und Aussehen (E-086), später steht der Name unter «Gemeinsam spielen».
- **Ladebild:** Es liest die Teile der Welt nacheinander und bleibt, bis die Landschaft im Umkreis von `ready_distance` steht. Beim Beitreten
  wartet es auch auf den Server. Ohne Bildschirm (reiner Server, Tests) gibt es kein Ladebild.
- **Einleitung:** Drei Einstellungen mit je einem Satz, jede Taste überspringt sie. Sie läuft nur, solange 1.1 beim ersten Ziel steht und die
  Figur noch am Ankunftsort ist. `Events.cutscene_toggled` hält so lange Figur, Kamera und HUD an; die Welt läuft weiter.
- **Ankunftsort:** gilt für neue Spielstände und neue Mitspieler. Wer schon gespielt hat, steht dort, wo man aufgehört hat.
- **Tastenhinweise:** immer nur einer, bis man die Taste benutzt hat. Was man kennt, steht in `user://profile.json` (`known_hints`).
  Eintrag löschen = Hinweise kommen wieder. **F1** zeigt alle Tasten.
- **Bildrate:** nur auf Wunsch, im Fenster «Grafik».

## Ändern

| Ich möchte … | Wo |
|---|---|
| Sätze oder Kamerafahrt ändern | `data/intro/ankunft.tres`: `text`, `seconds`, `from_…`, `to_…` (y = Meter über dem Boden) |
| einen Tipp ergänzen | `data/balancing/loading.tres`: `tips` |
| schneller ins Spiel | `ready_distance` kleiner (die Ferne entsteht dann vor den Augen) |
| einen Tastenhinweis ergänzen | `data/balancing/key_hints.tres`: neuer `KeyHintData` mit Aktion und Bedingung |
