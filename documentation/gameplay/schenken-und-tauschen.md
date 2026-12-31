# Schenken und Tauschen

Zwei Personen, die nahe beieinander stehen, können sich Gegenstände schenken oder tauschen. Entscheidung: E-166.

## Im Spiel

Gruppenfenster (Taste K, mit Touch «Menü → Gruppe»), Abschnitt «In der Nähe»:

- **Schenken:** etwas aus dem Rucksack wählen. Die andere Person bekommt eine Karte und sagt Ja oder Nein. Erst bei Ja wechselt das Geschenk
  die Hand.
- **Tauschen:** Sagt die andere Person zu, geht bei beiden dasselbe Fenster auf. Jede legt hin, was sie geben will, und drückt «Einverstanden».
  Getauscht wird, wenn beide einverstanden sind. **Jede Änderung löscht beide Zusagen.** Fenster zu oder weggehen beendet den Tausch.
- **Batzen** kann man weder schenken noch tauschen. Es gibt keinen Markt.
- **Was nur dir gehört**, taucht im Fenster nicht auf: Lagerbuch, alte Karte, Eules Halstuch, Sternenlaterne, Krawatte und Rondo.
  Auch Materiallager, Gruppenkiste und der Vorrat im Heim nehmen diese Dinge nicht an, sonst könnte sie dort jemand anderes herausnehmen.
- Hat jemand keinen Platz im Rucksack, passiert nichts, und beide erfahren es.
- Wer jemandem **zum ersten Mal** etwas schenkt, bekommt etwas Erfahrung in Teamfähigkeit. Pro Person einmal, damit niemand Holz im Kreis
  herumreicht.
- Blockierte Personen können weder schenken noch tauschen.

## Veränderbare Werte

| Datei | Was |
|---|---|
| `data/balancing/trade.tres` | Abstand, wie viele verschiedene Dinge auf einmal, Erfahrung fürs erste Geschenk |
| `data/balancing/asks.tres` | Zeit zum Antworten, Pause zwischen zwei Anfragen |
| `data/items/*.tres` | `is_personal`: kann man nicht weggeben |

## Technik

| Teil | Datei |
|---|---|
| Regeln (nur der Server) | `scripts/coop/trade_service.gd` → `Server.trades` |
| Ja oder Nein | `scripts/coop/ask_service.gd`, Karte `scripts/ui/ask_card.gd` |
| Fenster | `scripts/ui/trade_panel.gd`, geöffnet vom HUD |
| Anfragen | `Client.trade("gift" / "invite" / "offer" / "confirm" / "cancel", […])` |
| Tests | `tests/integration/test_trade.gd` |

**So wird getauscht:** Was auf dem Tisch liegt, bleibt bis zum Schluss im eigenen Rucksack. Beim zweiten «Einverstanden» prüft der Server in einem
Schritt, ob beide noch alles haben und ob alles Platz hat (ausprobiert mit Kopien der Rucksäcke), und ändert dann beide. `SaveSession` schreibt beide
Rucksäcke in dieselbe Buchung des Journals ([Persistenz](../architecture/persistenz.md#4-transaktionen-tausch-kauf-spende)): Nach einem Absturz hat der
Tausch genau einmal oder gar nicht stattgefunden.

**Kein Wegnehmen im letzten Moment:** Bestätigt wird immer eine bestimmte Fassung (`revision`). Hat sich seither etwas geändert, gilt der Klick nicht.
