# Bedienungshilfen und Rückmeldung

Entscheidung: [E-108](../architecture/entscheidungen.md). Die Bedienungshilfen stehen unter «Einstellungen», im Pausenmenü (Esc) und im Startmenü. Die Rückmeldung steht direkt im Pausenmenü.

## Bedienungshilfen

| Einstellung | Wirkung |
|---|---|
| Grösse von Schrift und Fenstern | 100, 115, 130 oder 150 %. Passt ein Fenster nicht mehr, kann man darin rollen |
| Entspannte Minispiele | Angeln, Lieder, Bogen, Feuer, Fällen und Sägen laufen langsamer und verzeihen mehr; die Belohnung bleibt gleich |
| Haltetasten umschalten | Rennen, Abtauchen, Arbeiten, Bogen spannen, Schnur einholen und Pusten: einmal drücken ein, nochmals drücken aus |

Rennen schaltet sich aus, sobald die Figur stehen bleibt. Ein offenes Fenster schaltet alles aus.
Tasten frei belegen und das Maustempo ändern: Fenster «Steuerung».

Farbe ist nie das einzige Zeichen: Neue Aufgaben haben ein «!», Ziele ein «▼», Mitspieler sind auf der Minikarte Rauten und die Leute
aus dem Tal Punkte, der gute Bereich beim Angeln hat Randstriche.

- Code: `scripts/settings/accessibility.gd` (Autoload `Accessibility`), Fenster `scripts/ui/accessibility_panel.gd`
- Werte: `data/balancing/accessibility.tres` (Grössen zur Auswahl, wie stark «Entspannt» hilft)
- Eigene Einstellung: `user://settings.cfg`, Abschnitt `[accessibility]`

Wer im Code eine Taste abfragt, die man lange hält, nimmt `Accessibility.is_held(&"…")` statt `Input.is_action_pressed("…")`.

## Rückmeldung

Art wählen, Text schreiben, abschicken. Der Server hängt eine Zeile an `feedback.jsonl` in seinem Speicherordner an (Standard
`user://server_data/`): Datum, Version, Art, Text, Grafikprofil, Bildrate, Gebiet. Name und Konto stehen nicht dabei. Texte mit
Telefonnummern, E-Mail-Adressen oder Links lehnt der Server ab.

Im Solo-Spiel liegt die Datei auf dem Computer der Testperson. Nach einem Spieltest also die Datei einsammeln.

- Code: `scripts/feedback/feedback_service.gd`, Fenster `scripts/ui/feedback_panel.gd`
- Werte: `data/balancing/feedback.tres` (Arten, Länge, Pause zwischen zwei Rückmeldungen, grösste Datei)

Test: `tests/integration/test_accessibility.gd`, Bilder: `tests/visual_tour.tscn -- --nur=hilfen`
