# Übersetzungen (Texte in CSV)

Stand: Block C. Entscheidung: E-027.

## Grundsatz

- **Quellsprache Deutsch.** Der deutsche Text ist zugleich der Schlüssel (wie bei gettext). Der Code bleibt
  dadurch lesbar: `make_label("Materialliste")` statt `make_label(tr("UI_CAMP_MATERIAL"))`.
- **Alle angezeigten Texte** stehen in `localization/texte.csv` mit den Spalten `keys, de, en, fr, it`.
  Leere Zellen = noch nicht übersetzt → das Spiel zeigt den deutschen Text (Godot lässt leere Zellen weg).
- Godot übersetzt **Labels und Knöpfe automatisch**, wenn ihr Text genau einem Schlüssel entspricht.
- **Zusammengesetzte Texte** stehen im Code als `tr("Gekauft: %d %s für %d Batzen") % [...]` – übersetzt
  wird das Muster, dann werden die Werte eingesetzt. In `static func` heisst es
  `TranslationServer.translate("…")`.

## Ablauf

1. Neuen Text ganz normal auf Deutsch in Code, Szene oder `data/` schreiben (Muster mit `%` in `tr()`).
2. `python tools/i18n/extract_texts.py` ausführen: neue Texte kommen in die Tabelle, alte fallen weg,
   bestehende Übersetzungen bleiben. Sprachen mit mindestens einer Übersetzung trägt das Skript in
   `project.godot` ein.
3. Übersetzen: `localization/texte.csv` in einer Tabellenkalkulation öffnen (UTF-8, Komma), Spalten füllen.
4. Godot importiert die Tabelle beim nächsten Öffnen (`texte.<sprache>.translation`).

Der Test `tests/unit/test_translations.gd` schlägt fehl, wenn ein Text aus `data/` oder ein `tr("…")` im
Code in der Tabelle fehlt – dann Schritt 2 ausführen.

## Was gesammelt wird

| Quelle | Was |
|---|---|
| Code (`scripts/`, `autoload/`) | `tr()`, `.text =`, `make_label`, `set_title`, Meldungen (`_notify`, `_fail`, `failure`), Steuerungstabelle |
| Szenen und Daten (`.tscn`, `.tres`) | `display_name`, `description`, `greeting`, `title`, `offer_text`, `completion_text`, `prompt_text`, `label_text`, Anleitungen der Knoten, Rangtitel, Wochentage … |
| Lagervorlagen (`data/camps/templates/*.json`) | Titel, Motto, Ort, Kategorien, Aktivitäten, Material |

Nicht übersetzt: Entwickler-Meldungen (Konsole, Prüfungen der Grafikregeln, Spieltest-Protokoll), IDs,
Pfadinamen und Ortsnamen auf der Karte (Eigennamen).

## Grenzen (für später)

- Meldungen des Servers werden auf dem Server übersetzt – im Mehrspielerbetrieb also in der Sprache des
  Servers. Für gemischtsprachige Runden müsste der Server Schlüssel + Werte schicken (Block E).
- Namen in zusammengesetzten Texten (z. B. Gegenstandsname in «Gekauft: …») bleiben deutsch, bis die
  Werte vor dem Einsetzen ebenfalls übersetzt werden.
- Eine Sprachwahl im Spiel fehlt noch; Godot nimmt die Sprache des Betriebssystems (Rückfall Deutsch).
