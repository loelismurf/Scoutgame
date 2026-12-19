# Drittanbieter-Inhalte und Lizenzen

Jedes fremde Asset, Plugin, jede Schrift und jedes Musikstück wird hier eingetragen, **bevor** es ins
Projekt kopiert wird. Ohne Eintrag kein Commit.

Bevorzugte Lizenzen: CC0, MIT, CC-BY (Namensnennung nötig), OFL (Schriften).
Nicht verwenden: «nur nicht-kommerziell» (CC-BY-NC), unklare Herkunft, KI-Bilder ohne geklärte Rechte,
offizielle Logos/Abzeichen von PBS, WOSM oder WAGGGS.

| Inhalt | Pfad im Projekt | Quelle (URL) | Autor | Lizenz | Namensnennung nötig? | Datum geprüft |
|---|---|---|---|---|---|---|
| Godot Engine | (Engine, nicht im Repo) | https://godotengine.org | Godot-Mitwirkende | MIT | im Spiel-Abspann | – |
| GUT – Godot Unit Test 9.7.1 (Test-Framework, nur Entwicklung) | `addons/gut/` | https://github.com/bitwes/Gut/releases/tag/v9.7.1 | Tom «Butch» Wesley und Mitwirkende | MIT (`addons/gut/LICENSE.md`) | nein (Lizenztext bleibt im Ordner) | 2026-12-19 |
| Schriften im GUT-Testfenster: Anonymous Pro, Courier Prime, Lobster Two | `addons/gut/fonts/` | mit GUT geliefert | Mark Simonson (Anonymous Pro), Alan Dague-Greene (Courier Prime), Pablo Impallari (Lobster Two) | SIL Open Font License 1.1 (`addons/gut/fonts/OFL.txt`) | nein | 2026-12-19 |

**Hinweis zu GUT:** Wird nur im Editor und für Tests benutzt und gehört nicht ins fertige Spiel. Beim Einrichten
der Export-Vorlagen `addons/gut/*` und `tests/*` vom Export ausschliessen.
