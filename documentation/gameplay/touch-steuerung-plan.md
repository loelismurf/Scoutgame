# Plan: Touch-Steuerung (Stand 2026-12-29)

**Status: angenommen (E-159), Schritte T1 bis T6 sind gebaut** → [Touch-Steuerung](touch-steuerung.md). Auf einem Samsung S23 läuft es, aber an der Leistungsgrenze ([Messungen](../tutorials/android-app.md#messungen)). Darum gibt es das Profil [«Handy»](../architecture/grafikprofile.md#profil-handy-e-160) mit 30 Bildern pro Sekunde (E-160). Offen ist T7: dieses Profil auf dem S23 messen und Kapitel 1 mit den Fingern durchspielen.

Ziel: Das ganze Spiel lässt sich auf Handy und Tablet im Querformat mit den Fingern spielen. Am PC ändert sich nichts.

## 1. Grundidee

**Die Touch-Knöpfe lösen dieselben Eingabe-Aktionen aus wie Tasten und Gamepad.** Ein Tipp auf «Springen» schickt `jump`, der Stick schickt
`move_forward` und so weiter. Figur, Pferd, Kanu, Angeln und Bauen fragen heute schon nur Aktionen ab. Sie müssen von Touch nichts wissen.

```
CanvasLayer «TouchControls»   (eigene Ebene, damit sie auch im Fotomodus sichtbar bleibt)
  ├ Wischfläche               ganz hinten: Wischen = Kamera, zwei Finger = Zoom
  ├ Stick links               Godots eingebauter VirtualJoystick → move_*
  └ Knöpfe rechts und oben    je nach Situation andere (Abschnitt 3)
```

### In Godot 4.8 gemessen

Kleines Wegwerf-Projekt mit künstlichen Berührungen, ohne Bildschirm. Ein echtes Handy ist damit nicht geprüft.

| Frage | Ergebnis | Folge für den Plan |
|---|---|---|
| Gibt es einen fertigen Stick? | Ja, `VirtualJoystick` mit Aktionen und Zwischenwerten | Kein Plugin nötig, langsam gehen geht auch |
| Stick, Wischen und Knopf mit drei Fingern gleichzeitig? | Ja, normale Knöpfe reagieren auch auf den zweiten und dritten Finger | Normale `Button` genügen |
| Was löst ein Finger auf freier Fläche aus? | Zusätzlich einen unechten **Mausklick** (`emulate_mouse_from_touch`) | Ohne Gegenmassnahme würde jedes Umsehen bauen oder ein Foto machen |
| Hält die Wischfläche diese Klicks auf? | Ja, in der Welt kommt nichts mehr an | Eine Stelle genügt, `BuildPlacer` und `HomePlacer` bleiben, wie sie sind |
| Kommt `InputEventAction` bei `_unhandled_input` an? | Ja, auch das Halten stimmt | Knöpfe schicken `InputEventAction`; `Input.action_press` allein würde nicht reichen |

Die unechten Mausklicks bleiben eingeschaltet, denn damit funktionieren alle Fenster, die Karte und die Knotentafel mit einem Finger.

## 2. Aufteilung auf dem Bildschirm

```
┌──────────────────────────────────────────────────────────────────┐
│ Aufgaben            Kompass / Meldungen      Minikarte   [Menü]  │
│                                              Uhrzeit, Batzen     │
│                                                                  │
│                      (wischen = Kamera)              [Lampe]     │
│                                                [Tauchen]         │
│    ( Stick )                               [Springen] [BENUTZEN] │
│                     Hinweis: «Tafel lesen»                       │
└──────────────────────────────────────────────────────────────────┘
```

Drei Anzeigen liegen heute dort, wo die Daumen hinmüssen, und ziehen bei Touch um:

| Anzeige | Heute | Bei Touch |
|---|---|---|
| Minikarte (200 Punkte) | unten rechts | **oben rechts**, kleiner; Antippen öffnet wie heute die Karte (Entscheid Entwickler, erledigt in T1) |
| Chat | unten links, 544 × 282 Punkte | nur letzte Zeilen oben links; ein Knopf öffnet ihn, das Eingabefeld liegt **über** der Bildschirmtastatur |
| Tastenhinweise | unten links | oben in der Mitte |

**Grössen:** Ein 6,1-Zoll-Handy quer ist rund 65 mm hoch, das sind bei unseren 720 Punkten etwa 11 Punkte pro Millimeter.

- **Knöpfe:** mindestens 84 Punkte (48 dp, übliches Mindestmass), Benutzen und Springen 110 bis 130. Das «i» auf den Bildern im Baumenü hat heute 30, also nicht einmal 3 mm.
- **Schrift:** 18 Punkte sind auf dem Handy nur 1,6 mm. Darum beginnt Touch auf kleinen Bildschirmen mit Schriftgrösse 130 % (gibt es schon, E-108).
- **Rand:** Knöpfe halten Abstand zu Kamera-Aussparung und runden Ecken (`DisplayServer.get_display_safe_area`).

## 3. Welche Knöpfe wann

Es sind immer nur die Knöpfe da, die gerade etwas bewirken.

| Situation | Stick | Knöpfe |
|---|---|---|
| Zu Fuss | gehen, ganz nach aussen = rennen | Benutzen (mit Text, z. B. «Tafel lesen»), Springen; bei Bedarf Lampe, Pferd rufen, Abbauen |
| Wasser | schwimmen | Auftauchen, Abtauchen (halten) |
| Reiten | lenken | Schneller, Langsamer, Springen, Absteigen |
| Kanu | paddeln | Aussteigen |
| Angeln, Beil, Säge | weggehen = aufhören | ein grosser Knopf (tippen oder halten), Werkzeug wechseln |
| Bauen und Heim | gehen | Aufstellen, Drehen, Fertig; im Heim Geschoss höher und tiefer |
| Fotomodus | Kamera verschieben | Auslöser, höher, tiefer, Figur zeigen, Fertig; zwei Finger = Zoom |
| Karte offen | weitergehen | Schliessen; in der Karte ein Finger = verschieben, zwei = Zoom |
| Fenster offen, Einleitung | – | keine; antippen überspringt die Einleitung wie heute |

**Menü-Knopf** oben rechts: klappt Rucksack, Tagebuch, Karte, Bauen, Abteilung, Gruppe, Chat, Kamera, «Nächstes Dorf» und Pausenmenü auf.
**Anfragen** (`AskCard`) bekommen zwei Knöpfe «Ja» und «Nein». «Umsehen» (V), F1 und Vollbild entfallen: Wischen geht immer.
**Zurück-Taste von Android** wirkt wie Esc. Heute würde sie das Spiel sofort beenden (`quit_on_go_back`).

## 4. Was in den Fenstern angepasst werden muss

| Stelle | Problem mit dem Finger | Lösung |
|---|---|---|
| Baumenü, Herstellen, Heim (`TilePanel`, `HomePanel`) | Angaben erscheinen beim Darüberfahren; ein Tipp stellt sofort her und verbraucht Material | Erster Tipp wählt aus und zeigt alles, ein Knopf «Herstellen» / «Bauen» bestätigt |
| 37 Stellen mit Kurzhilfe (`tooltip_text`) | Erscheint nur mit der Maus | Durchgehen: Wichtiges fest anzeigen, der Rest darf fehlen |
| Karte (`MapPanel`) | Zoom nur mit Mausrad oder Taste | Zwei-Finger-Zoom und Knöpfe + / − |
| Bogen (`ArcheryPanel`) | Funktioniert (halten, loslassen), aber der Finger verdeckt die Scheibe | Relativ zielen: wischen verschiebt das Visier, eigener Knopf spannt |
| Musik (`SongPanel`) | Saiten sind antippbar | Höhe der Saiten prüfen |
| Knoten (`KnotBoard`), Zuordnen (`AssignBoard`), Morsen | Antippen und Halten geht schon | Grösse der Punkte prüfen |
| Textfelder in 9 Dateien (Chat, Name, Abteilung …) | Bildschirmtastatur verdeckt die untere Hälfte | Fenster rückt hoch (`virtual_keyboard_get_height`) |
| Texte mit «Klick», «Rechtsklick», «Mausrad», «Taste» | Stimmen auf dem Handy nicht | siehe unten |

**Texte:** Tastennamen kommen heute aus `InputNames` (18 Skripte) und aus `{key:…}` in Aufgaben und Anleitung. `InputNames` nennt bei Touch
stattdessen den Knopf, z. B. «Karte». So stimmen die meisten Texte ohne Änderung. Rund ein Dutzend Texte mit fest geschriebenem «Klick» oder
«Mausrad» (Bauen, Heim, Foto, Bogen, Musik, Karte, Umsehen) brauchen eine eigene Fassung, auch in `localization/texte.csv`.
`main_1_weg.tres` nennt die Taste «M» fest; das stimmt schon heute nach dem Umbelegen nicht und wird gleich mitbehoben.

## 5. Umschalten und Einstellungen

- **Automatisch:** Wer den Bildschirm berührt, sieht die Touch-Knöpfe. Sobald eine Taste oder das Gamepad benutzt wird, verschwinden sie.
- **Fenster «Steuerung»:** neuer Teil «Touch» mit Ein / Aus / Automatisch, Knopfgrösse, Durchsichtigkeit, Drehtempo und Seiten tauschen (für
  Linkshändige). Auf dem Handy fehlt dort die Liste der Tasten.
- «Haltetasten umschalten» und «Entspannte Minispiele» gelten unverändert auch für Touch.

## 6. Dateien

| Datei | Neu? | Aufgabe |
|---|---|---|
| `scripts/ui/touch/touch_controls.gd` | neu | Ebene, zeigt die passenden Knöpfe zur Situation |
| `scripts/ui/touch/touch_button.gd` | neu | Knopf, der eine Aktion drückt und loslässt |
| `scripts/ui/touch/look_area.gd` | neu | Wischfläche: Kamera und Zwei-Finger-Zoom |
| `scripts/settings/input_mode.gd` | neu | Merkt, womit gerade gespielt wird (Tasten, Gamepad, Touch) |
| `data/balancing/touch.tres` mit `TouchConfig` | neu | Grössen, Abstände, Drehtempo, ab wann gerannt wird |
| `scripts/player/camera_rig.gd` | ändern | Drehen und Zoomen von aussen erlauben; bei Touch die Maus nicht einfangen |
| `scripts/ui/hud.gd`, `minimap.gd`, `chat_box.gd`, `key_hints.gd` | ändern | Andere Plätze bei Touch |
| `scripts/utils/input_names.gd` | ändern | Namen der Touch-Knöpfe |
| `scripts/photo/photo_mode.gd`, `scripts/ui/tile_panel.gd`, `home_panel.gd`, `map_panel.gd`, `archery_panel.gd`, `ask_card.gd` | ändern | Abschnitt 4 |
| `scripts/ui/controls_panel.gd`, `scripts/settings/controls.gd` | ändern | Einstellungen |

Server, Netzwerk und Spielstände bleiben unberührt.

## 7. Schritte

Jeder Schritt ist einzeln spielbar und bekommt Test, Commit und Erklärung.

| Nr. | Schritt | Fertig, wenn | Aufwand |
|---|---|---|---|
| T1 ✓ | **Gehen und umsehen:** Ebene, Stick, Wischfläche, Benutzen, Springen, Menü, automatisches Umschalten, Minikarte oben rechts | Man kommt vom Bahnhof ins Dorf und spricht mit jemandem; Umsehen baut nichts und macht kein Foto | mittel |
| T2 ✓ | **Menü und Platz:** Menü-Knopf klappt alle Fenster auf, Ja / Nein, Zurück-Taste, Chat und Hinweise ziehen um | Jedes Fenster geht auf und zu, nichts liegt unter den Daumen | mittel |
| T3 ✓ | **Situationen:** Wasser, Reiten, Kanu, Angeln, Beil und Säge, Lampe | Jede Zeile aus Abschnitt 3 ausser Bauen und Foto geht ohne Tastatur | mittel |
| T4 ✓ | **Bauen und Foto:** Bauvorschau, Heim, Fotomodus, Auswählen vor dem Herstellen | Ein Zelt und ein Heim-Bauteil stehen, ein Foto liegt im Album, kein Tipp verbraucht ungewollt Material | gross |
| T5 ✓ | **Karte und Minispiele:** Zwei-Finger-Zoom, Bogen, Grössen bei Knoten und Musik, Bildschirmtastatur | Alle Minispiele lassen sich abschliessen | mittel |
| T6 ✓ | **Texte und Einstellungen:** Knopfnamen, feste Texte, Anleitung, Fenster «Steuerung», Übersetzungen | Mit Touch steht nirgends mehr eine Taste oder «Mausrad» | mittel |
| T7 | **Auf echten Geräten prüfen** (braucht den Android-Export) | Kapitel 1 auf Handy und Tablet durchgespielt | offen |

T1 zuerst: Dort zeigt sich, ob sich die Steuerung gut anfühlt. Erst danach lohnt sich der Rest.

## 8. Testen ohne Handy

- **GUT:** künstliche Berührungen wie in der Messung oben. Pflicht: drei Finger gleichzeitig, Finger rutscht vom Knopf (Aktion darf nicht hängen
  bleiben), Fenster geht auf, während der Stick gehalten wird, Umsehen löst weder Bauen noch Foto aus.
- **Von Hand am PC:** `emulate_touch_from_mouse` nur für den Test einschalten; das ist immer nur ein Finger. Mehrere Finger gehen auf einem Laptop mit Touchscreen.
- **Bilder:** `tests/visual_tour.tscn` zusätzlich im Handyformat 19,5 : 9 und mit Schrift 130 %.
- **Nicht am PC prüfbar:** Gefühl, Daumenreichweite, Bildschirmtastatur, Zurück-Taste und Leistung. Dafür gibt es T7.

## 9. Risiken

| Risiko | Gegenmassnahme |
|---|---|
| Die Steuerung ist fertig, aber das Spiel läuft auf Handys zu langsam (Risiko 19, nie gemessen) | Nach T1 einmal auf einem echten Gerät die Bildrate messen, bevor T2 bis T6 gebaut werden. Das braucht einen Test-Export |
| Fenster sind mit grosser Schrift zu hoch für das Handy | Rollen geht schon; Fenster im Handyformat durchgehen (T2) |
| Eine Aktion bleibt nach dem Loslassen gedrückt | Beim Ausblenden, Öffnen eines Fensters und Verlassen der App alles loslassen |
| Neue Funktionen vergessen Touch | Ein Test prüft, dass jede Aktion aus `Controls.ACTIONS` einen Touch-Knopf hat oder bewusst ausgenommen ist |

## 10. Entscheide des Entwicklers (2026-12-29)

Alle vier wie empfohlen, dazu die Minikarte oben rechts: [E-159](../architecture/entscheidungen.md).

| Frage | Entscheid | Verworfen |
|---|---|---|
| Handy und Tablet, oder nur Tablet? | **Beides**, Grössen nach dem Handy gerichtet | Nur Tablet: weniger Arbeit in T2 und T5, aber die meisten ab 12 haben ein Handy |
| Wie rennt man? | **Stick ganz nach aussen** | Eigener Knopf: ein Knopf mehr unter dem rechten Daumen |
| Gilt «zuerst auswählen, dann herstellen» auch am PC? | **Nein**, am PC bleibt der direkte Klick | Überall gleich: einheitlich, am PC aber ein Klick mehr |
| Bildrate schon nach T1 auf einem Gerät messen? | **Ja**, sonst baut man vielleicht umsonst | Alles bauen und am Schluss messen |

Laut [MVP](../konzept/10-mvp.md) käme Android erst in Phase 5+; die Touch-Steuerung ist damit vorgezogen.
