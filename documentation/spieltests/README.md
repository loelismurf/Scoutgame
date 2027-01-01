# Spielspass-Tests – Ablauf

Grundlage: [Entwicklungsplan 10.7](../konzept/09-entwicklungsplan.md). Jeder Test bekommt eine eigene Datei
`JJJJ-MM-TT.md` in diesem Ordner (Vorlage: [vorlage.md](vorlage.md)).

## Spielspass-Test 1 (Ende Block A, Meilenstein M2)

**Frage:** Macht der Kern – sammeln, Aufgaben erledigen, herstellen, bauen – Spass?
**Erfolgskriterium:** Mindestens 3 von 5 Personen wollen weiterspielen, und niemand bleibt länger als
2 Minuten ratlos stecken. Sonst wird Block A überarbeitet, bevor Block B beginnt.

### Vorbereitung (einmal)

- [ ] 5 Testpersonen, die das Spiel nicht kennen; mindestens 2 ohne Pfadi-Hintergrund.
      Bei Minderjährigen: Einverständnis der Eltern einholen; es werden keine Namen notiert (Person A–E).
- [ ] Testrechner: Godot 4.8 und das Projekt (aktueller Stand von `main`), Maus und Tastatur, optional Gamepad.
- [ ] Vorher selbst einmal durchspielen: alle drei Quests müssen funktionieren
      (automatisch geprüft: `tests/integration/test_quest_playthrough.gd`).
- [ ] Pro Person eine Kopie von `vorlage.md` ausdrucken oder offen haben.

### Spiel im Spieltest-Modus starten

Im Projektordner (PowerShell):

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64.exe" --path . -- --spieltest
```

Der Spieltest-Modus (`scripts/debug/playtest_session.gd`) schreibt ein Protokoll mit Zeitstempeln nach
`%APPDATA%\Godot\app_userdata\Scoutgame – Abenteuer im Tannental\spieltests\`:

- alle Meldungen («+2 Holz», «Zu weit weg …», «Kein Platz im Rucksack»), Gespräche, neue Quest-Ziele,
  geöffnete Fenster, Baumodus,
- alle 30 Sekunden die Position der Figur,
- **«!!»-Zeilen**, wenn 2 Minuten lang nichts passiert ist – genau das Erfolgskriterium «ratlos».

Für jede Person das Spiel neu starten: Jede bekommt eine eigene Protokolldatei und einen eigenen, frischen
Spielstand (`server_data_spieltest/`) – der Fortschritt der vorherigen Person ist also nicht dabei.
Es werden keine persönlichen Daten erfasst; die Datei bleibt auf dem Testrechner.

**Fangtest (E-173):** Mit `-- --testwelt=hase --spieltest` beginnt gleich die Runde mit Kiwi, mit `zoellner` die andere. Das Protokoll nennt jede begonnene Runde.
Die Frage dazu: Beginnen mindestens 3 von 5 Personen von sich aus eine zweite? → [Fangtest](../gameplay/fangtest.md#mit-testpersonen)

**Taste für die Spielleitung:** **F9** lässt alle Sammelpunkte sofort nachwachsen (nur im Spieltest-Modus).

### Ablauf pro Person (ca. 35 Minuten)

1. **Begrüssung (2 Min.):** «Wir testen das Spiel, nicht dich. Sag laut, was du denkst. Ich darf dir
   nichts erklären.» Keine Steuerung erklären – die Hilfe steht unten im Bild.
2. **Freies Spielen (20 Min.):** Spiel starten, zuschauen und schweigen. Auf dem Bogen notieren:
   Wo bleibt die Person hängen? Was macht sie freiwillig mehrmals? Wann schaut sie weg oder wird unruhig?
   Nur eingreifen, wenn sie länger als 3 Minuten feststeckt (und notieren, wo).
3. **Wiederholungstest (ca. 10 Min.):** «Sammle Holz und baue eine Sitzbank – bitte 10-mal hintereinander.»
   Mit F9 die Sammelpunkte nachfüllen, wenn sie leer sind. Notieren, ab welcher Wiederholung es
   langweilig wird (Seufzen, Tempo sinkt, Frage «wie oft noch?»). Abbrechen ist erlaubt und ein Ergebnis.
4. **Drei Fragen (3 Min.):** Was hat am meisten Spass gemacht? Was war mühsam?
   Würdest du morgen weiterspielen? (Ja / Vielleicht / Nein)
5. Protokolldatei des Spieltest-Modus umbenennen in `person-a.txt` usw. und neben den Bogen legen.

### Auswertung

- Ergebnisse in `JJJJ-MM-TT.md` zusammenfassen (Vorlage unten in [vorlage.md](vorlage.md)).
- «!!»-Zeilen aus allen Protokollen sammeln: Wo und bei welchem Quest-Ziel blieben die Leute hängen?
- Pro Problem eine Massnahme ableiten und in [entwicklung.md](../../entwicklung.md) unter Woche 5 eintragen.
- Die Protokolldateien nicht ins Repository einchecken (enthalten nur Spielereignisse, aber sie sind
  Rohdaten); die Zusammenfassung schon.

## Spielspass-Test 2 (Ende Block D, Meilenstein M6)

**Frage:** Macht das gemeinsame Spielen Spass – Gruppe, Seilbrücke, Waldhütte, Abteilung, Chat?
**Erfolgskriterium (Vorschlag):** Mindestens 4 von 6 Personen wollen weiterspielen; jede Gruppe schafft die
Seilbrücke ohne Erklärung; im Chat fällt nichts durch die Filter, was nicht durchfallen sollte.
Vorher muss der [Lasttest](lasttest.md) bestanden sein.

### Vorbereitung

- [ ] 4–6 neue Testpersonen (nicht vom Test 1), gleiche Regeln wie oben (keine Namen, Einverständnis).
- [ ] Ein Rechner als Server (`-- --host` oder `-- --server`), die anderen treten bei (`-- --join=Adresse`).
      Alle Startschalter stehen oben in `scripts/ui/start_menu.gd`; ein Beispiel mit zwei Fenstern ist
      `tests/network/two_instances.ps1 -Gui`. Im Startmenü geht es auch ohne Befehle.
- [ ] Damit es schneller zu den Gemeinschafts-Inhalten geht, darf der Server einen vorbereiteten Spielstand
      haben (Kapitel 1 erledigt, ein paar Seile und Holz im Rucksack).

### Ablauf (ca. 60 Minuten)

1. **Begrüssung (5 Min.):** wie oben. Hinweis: Taste K für die Spielgruppe, Enter für den Chat.
2. **Zu zweit (15 Min.):** Paare bilden, Luca gibt die «Seilbrücke am Tannbach». Notieren: Findet das Paar
   heraus, wer halten und wer knüpfen muss? Wie wird abgesprochen (Chat, Schnellchat, laut)?
3. **Alle zusammen (25 Min.):** eine Abteilung gründen, die Waldhütte auf dem Lagerplatz oder am Waldrand
   gemeinsam bauen. Notieren: Wer übernimmt was? Wird die Beitragsliste angeschaut? Gibt es Streit um Material?
4. **Solo-Gegenprobe (5 Min.):** Eine Person macht die Seilbrücke allein mit Luca oder Ayla – fühlt es sich
   fair an?
5. **Fragen (10 Min.):** Was hat zusammen am meisten Spass gemacht? Wo hat das Zusammenspiel gestockt?
   Würdest du mit Freunden weiterspielen? Hat dich etwas im Chat gestört?
