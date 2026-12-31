# Gruppenquests, Koop-Mission und NPC-Begleiter

Konzept: [Balancing 6](../konzept/06-balancing.md) (Regeln für Gruppenquests, Solo-Variante),
[Quest-System](../konzept/05-quest-system.md) (Feld `group`, Seilbrücke). Entscheidung: E-030.

## Im Spiel

- **Spielgruppe (Taste K):** Mitspielende in der Nähe (30 m) einladen; Eingeladene nehmen im selben Fenster
  an oder lehnen ab. Gruppen gelten nur für die Spielsitzung, höchstens 6 Personen; wer geht, ist draussen.
  Wer schon in einer Gruppe ist und eine andere Einladung annimmt, wechselt; ist die andere Gruppe inzwischen voll, bleibt man in der eigenen.
- **Gruppenquests:** Hat eine Quest `group_mode` «group_optional» oder «group_needed», zählen Einzelaktionen
  (eine Figur ansprechen, etwas benutzen) für alle Gruppenmitglieder in der Nähe. Beim Abschluss gibt es
  einen **Teamwork-Bonus** auf die XP: 2 Anwesende +10 %, 3 +15 %, ab 4 +20 %. Solo-Quests bleiben,
  wie sie sind.
- **NPC-Begleiter:** Luca und Ayla kommen mit («…, kommst du mit?» im Gespräch). Sie folgen etwas langsamer
  und stehen dann nicht an ihrem Platz. Zurückschicken im Gespräch oder im Gruppenfenster.
- **Koop-Mission «Seilbrücke am Tannbach»** (Quest von Luca, nach der Knotenkunde): Am Tannbach östlich der
  Lagerwiese stehen zwei Pfostenpaare.
  1. Ostufer: «Seil halten» – gilt 60 Sekunden.
  2. Westufer: «Mastwurf knüpfen» – braucht 4 Seile, 6 Holz und den gelernten Mastwurf.
  3. Allein: Mit Luca oder Ayla als Begleitung schickt «Mastwurf knüpfen» sie zuerst ans Ostufer; ist sie
     dort, noch einmal knüpfen.
  4. Die Brücke steht 20 Minuten und wird dann wieder abgebaut («Leave no trace»). Knüpfende und
     Haltende bekommen den Questschritt; nahe Gruppenmitglieder ebenfalls.

## Technik

| Teil | Datei |
|---|---|
| Gruppen (Server, nicht gespeichert) | `scripts/coop/group_service.gd` → `Server.groups` |
| Geteilte Aktionen, Teamwork-Bonus | `Server.share_with_group`, `Server._grant_rewards`; `QuestEvent.group_only`, `QuestData.group_mode` |
| Begleiter | `scripts/coop/companion_manager.gd` (Knoten «Companions» in der Welt) |
| Seilbrücke | `scripts/coop/rope_bridge.gd`, `scenes/coop/rope_bridge.tscn` (Knoten «RopeBridgeTannbach») |
| Fenster | `scripts/ui/group_panel.gd`; Knöpfe im Gesprächsfenster (`TalkResult.companion`) |
| Anfragen | `Client.group("invite"/"answer"/"leave", […])`, `Client.companion("come"/"dismiss", npc_id)`, `Client.coop(brücke, "hold"/"tie")` |
| Quest | `data/quests/side/side_seilbruecke.tres` |
| Test | `tests/integration/test_coop.gd` |

Gruppen, Begleitungen und die Übungsbrücke sind bewusst **nicht gespeichert**: Nach einem Neustart ist
alles wieder am Anfang. Zählbar bleibt der Fortschritt in Quests und die Statistik `coop_missions`.

## Veränderbare Werte (`data/`)

| Datei | Was |
|---|---|
| `data/balancing/groups.tres` | Gruppengrösse, Einladungs- und Teilradius, Teamwork-Bonus-Tabelle, Gehgeschwindigkeit und Abstand der Begleiter, Material und Knoten der Seilbrücke, Haltezeit, Standzeit |
| `data/npcs/*.tres` | `can_accompany`, `accompany_text`, `dismiss_text` |
| `data/quests/**` | `group_mode` jeder Quest |

## Noch nicht drin

- Gruppenmarkierungen (Teamfähigkeit 3), geteilte Einkaufslisten, Abteilungs-NPCs als Begleiter.
- Belastungsprobe mit dem Knoten-Minispiel direkt an der Brücke (heute zählt der gelernte Knoten).
- Begleiter gehen gerade auf ihr Ziel zu (kein Wegfinden um Hindernisse).
