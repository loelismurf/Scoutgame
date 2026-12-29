# Bauernhof

Auf der Alp Sonnenegg gibt es Tiere zum Streicheln, Milch, Eier und Wolle, vier Aufgaben, einen Job und zwei Tagesaufgaben.
Entscheid: E-063. Wie sich Tiere bewegen, steht in [Tiere](tiere.md).

## Was man tun kann

| Stelle | Ergibt | Schläge | wächst nach in |
|---|---|---|---|
| Hühnernest (3 ×) | 2 Eier | 1 | 4 min |
| Kuh melken | 2 Milch | 5 | 5 min |
| Ziege melken | 1 Milch | 3 | 4 min |
| Schaf scheren (2 ×) | 2 Wolle | 5 | 7 min |

Zum Melken setzt sich die Figur auf den Schemel, zum Scheren stellt sie sich mit der Schermaschine neben das Schaf. Danach geht sie von selbst zurück an ihren
Platz. Das geschorene Schaf ist schmal und ohne Locken; die Wolle wächst in den 7 Minuten sichtbar nach (E-139).

Milch gibt Energie. Milch, Eier und Wolle braucht man auch in [Rezepten](sammeln-quests-crafting-bauen.md) an Feuerstelle, Backofen und Nähtisch. Weitere Stellen (Misthaufen, Heu, Schweinetrog, Pferd Nero) gehören zu den Aufgaben.

| Aufgabe | Bei wem | Ablauf | Voraussetzung |
|---|---|---|---|
| Ein Morgen im Stall (`side_stallhilfe`) | Bauer Zbinden | ausmisten, Schweine füttern, Kuh melken, Milch bringen | – |
| Das ausgerissene Ferkel (`side_ferkel`) | Nino | Ferkel suchen, locken, ins Gehege bringen | – |
| Warme Wolle für Vreni (`side_wolle`) | Bäuerin Zbinden | 4 Wolle scheren, zu Vreni nach Lindwil bringen | Ein Morgen im Stall |
| Nero macht sich schön (`side_nero`) | Bauer Zbinden | Heu holen, Nero füttern und putzen | Ein Morgen im Stall |
| Stalldienst (`job_stalldienst`, Job) | Bauer Zbinden | Schicht von 5 bis 20 Uhr, Lohn 40 / 50 / 60 Batzen je Stufe | – |
| Tagesaufgaben | – | `gt_eier_gisler`, `gt_milch_linde` | – |

**Streicheln:** Zahme Tiere haben den Hinweis «Streicheln» und antworten («Muh!»). Das ist nur Anzeige, der Server erfährt nichts davon.

**Dörfer im offenen Land** haben je zwei bis drei verschiedene Weiden und ein Haustier.

## Werte ändern

| Ich möchte … | Wo |
|---|---|
| mehr Ertrag, schnelleres Nachwachsen | `data/gathering/{huehnernest,kuh_melken,ziege_melken,schaf_scheren}.tres` |
| andere Preise oder Energie | `data/items/{milch,ei,wolle}.tres` |
| Lohn und Stufen des Stalldiensts | `data/jobs/stalldienst.tres` |
| was ein Tier beim Streicheln sagt | `pet_text` in `data/animals/*.tres` |
| welche Tiere in den Dörfern leben | `village_animals`, `alpine_animals`, `village_pets`, `herds_per_village`, `herd_size` in `data/world/wildland.tres` (bleibend in `make_world.py`) |

Eine Arbeitsstelle, die nur während einer Aufgabe zu sehen ist (wie das Ferkel), hat `only_when_needed = true` am `TaskSpot`.

Test: `tests/integration/test_farm.gd` spielt alle Aufgaben in der echten Welt durch.
