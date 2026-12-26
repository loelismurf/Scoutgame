# Kanu und Spiegelsee

Auf dem Birkensee und dem Spiegelsee kann man allein oder zu zweit Kanu fahren. Entscheid: E-105.

## So spielt es sich

- **Mieten:** Beim Schild «Kanu-Verleih» E drücken (10 Batzen). Man sitzt sofort im Kanu.
- **Paddeln:** W und S vor und zurück, A und D drehen. Ohne Paddeln bremst das Wasser. Am Ufer ist Schluss.
- **Zu zweit:** Schwimmt oder steht jemand neben dem Kanu, steigt die Person mit E vorne ein. Zusammen geht es ein Drittel schneller.
  Steigt hinten jemand aus, übernimmt die andere Person das Steuer.
- **Aussteigen:** E. Beim Steg geht das Kanu zurück, sonst bleibt es liegen. Nur wer es gemietet hat, kann es leer wieder besteigen.
  Nach 10 Minuten treibt ein leeres Kanu zum Verleih zurück.
- **Rundkurs:** Sechs Bojen der Reihe nach, am Schluss wieder Boje 1. Die nächste Boje ist orange **und** trägt eine Fahne. Die erste Runde
  gibt 30 XP. Die eigene Bestzeit wird gemerkt, eine Rangliste gibt es nicht.
- Aufgabe dazu: «Rund um die Bojen» beim Bootsverleiher. Gruppenziel: «Paddelclub».

**Spiegelsee:** am Fuss des Grauhorns, vom Hochsitz aus dem Weg nach Westen folgen. Mit Steg, Verleih und Badeplatz. Er zählt als Entdeckungsort.

## Aufbau

| Datei | Aufgabe |
|---|---|
| `scripts/boats/boat_service.gd` | Server: mieten, einsteigen, zurückgeben, Rundkurs → `Server.boats` |
| `scripts/boats/boat_dock.gd` | Verleih am Ufer mit Startplatz, Ausstieg und Bojen (Knoten `KanuBirkensee`, `KanuSpiegelsee` in `tannental.tscn`) |
| `scripts/boats/boat_control.gd` | Lenkt das Kanu unter der eigenen Figur |
| `scripts/boats/boat_world.gd`, `canoe.gd`, `paddler_figure.gd` | Zeigen Kanus, setzen Figuren hinein, bewegen das Paddel |
| `scripts/ui/boat_display.gd` | Anzeige mit Boje und Zeit |

Die Figur bewegt wie beim Reiten das eigene Programm, der Server prüft das Tempo. Mieten stehen in keinem Spielstand: Nach dem Laden steht
oder schwimmt man dort, wo man war.

## Werte ändern (`data/balancing/boats.tres`)

Preis (`rent_price`), Tempo (`speed`, `pair_factor`), Wendigkeit (`turn_deg`), Bojen-Abstand (`buoy_radius`), Belohnung (`first_lap_xp`).

Tests: `tests/integration/test_boats.gd`. Bilder: `tests/visual_tour.tscn -- --nur=see`.
