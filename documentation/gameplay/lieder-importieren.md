# Lieder und Griffe ins Spiel bringen

Lieder stehen als einfache Textdateien in `tools/songs/lieder/`, Griffe in `tools/songs/griffe.txt`. Ein Werkzeug prüft sie und schreibt
daraus die Dateien fürs Spiel. So lässt sich ein Rondo Seite für Seite übernehmen, ohne im Code etwas zu ändern.

## Von der gescannten Seite zum Lied

1. **Scannen:** gerade, gut beleuchtet, mindestens 300 dpi, ein Bild pro Seite (PNG, JPG oder PDF). Dateiname mit Seitenzahl,
   z. B. `rondo_042.png`. Ablegen in `tools/songs/scans/` (nur auf deinem Computer: Der Ordner ist in `.gitignore`).
2. **Abschreiben:** Claude liest die Scans und schreibt je Lied eine Textdatei. Du kontrollierst Text und Griffe.
3. **Takt ergänzen:** Tempo, Taktart und Zupfmuster stehen in vielen Liederbüchern nicht. Schreib sie auf die Seite oder sag sie dazu.
   Eine Aufnahme hilft, wenn eine Melodie ohne Noten dasteht.
4. **Prüfen und schreiben:**

```powershell
python tools/songs/import_songs.py --check
```

```powershell
python tools/songs/import_songs.py
```

5. Anhören und ausprobieren im **Liederstudio**. Es öffnet das Spiel direkt am Feuer, «Vorspielen» spielt das Lied fehlerlos vor.
   Gespeichert wird dabei nichts. Als Name gilt die `id` des Lieds:

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --path . res://tests/song_studio.tscn -- --lied=eine_seefahrt
```

6. Im Spiel ans Feuer sitzen und spielen. Das Lied steht im Rondo.

## So sieht eine Liederdatei aus

`tools/songs/lieder/sternenlager.txt`, gekürzt:

```
{id: sternenlager}
{title: Sternenlager}
{description: Das Lied für die letzte Nacht im Lager.}
{tempo: 92}
{beats: 4}
{pattern: B 3 2 3}
{source: Für dieses Spiel geschrieben}
{rights: eigenes Werk}
{melody: G3 A3 H3:2 D4 H3 A3:2}
[G]Sterne stehn [D]überm Zelt,
[Em]leise wird die [C]Welt.
```

| Angabe | Bedeutung |
|--------|-----------|
| `id` | gleich wie der Dateiname, kleine Buchstaben. Nie mehr ändern, Spielstände verweisen darauf |
| `title`, `description` | Name in der Liste, ein Satz dazu |
| `book` | `rondo` (ohne Angabe) oder `grundlieder` (können alle von Anfang an spielen) |
| `page`, `order` | Seite im Rondo, bestimmt die Reihenfolge; `order` setzt sie von Hand |
| `tempo`, `beats` | Schläge pro Minute, Schläge pro Takt (ohne Angabe 4) |
| `pattern` | Muster für einen Takt: `S` alle Saiten, `B` Bass-Saite des Griffs, `1`–`6` eine Saite (1 = hohe e-Saite), `-` Pause |
| `melody` | Töne für den einfachen Modus: `G3` ein Schlag, `H3:2` zwei Schläge, `-` Pause; Umfang G2 bis E5. Ohne Melodie gibt es das Lied nur mit Griffen |
| `names` | `englisch`, wenn im Buch B statt H steht |
| `license` | Pflicht für Lieder im Rondo: `buch` = nur wer im Profil sagt, dass ihm das gedruckte Rondo gehört; `frei` = alle. Grundlieder sind immer frei |
| `modes` | `beide` (ohne Angabe) oder `griffe` = das Lied gibt es nur bei «Mit Griffen», die Melodie klingt dort leise zu jedem getroffenen Anschlag |
| `source`, `rights` | Quelle und warum wir das Lied verwenden dürfen. Ohne diese zwei Angaben schreibt das Werkzeug nichts |
| `xp` | Erfahrung (ohne Angabe 20) |

- Ein Griff in eckigen Klammern dauert einen ganzen Takt. Kürzer oder länger: `[C:2]` = zwei Schläge.
- Kleine Buchstaben sind Moll, wie in vielen Liederbüchern: `[a]` = `[Am]`. Von `[G/H]` wird G gespielt.
- Höchstens acht verschiedene Griffe pro Lied, für jeden gibt es eine Taste.
- Fehlt ein Griff, sagt es das Werkzeug. In `griffe.txt` kommt er auf eine Zeile: `Am x02210` (tiefe E-Saite zuerst, `x` = klingt nicht).
  Das Werkzeug rechnet nach, ob die Töne zum Griff passen.
- Ist etwas falsch, nennt es Datei und Fehler und schreibt gar nichts.

## Rechte

Viele Lieder in einem gedruckten Liederbuch sind geschützt: Text, Melodie und oft auch der Satz. Fürs eigene Üben ist das kein Problem, für ein
Spiel, das andere herunterladen, braucht es eine Erlaubnis der Verlage oder der SUISA. Frei sind Lieder, deren Urheberinnen und Urheber
seit mehr als 70 Jahren tot sind, und eigene Lieder.

`license: buch` sperrt ein Lied für alle, die das gedruckte Rondo nicht besitzen. Das ersetzt die Erlaubnis nicht: Das Lied steckt trotzdem in
jeder Kopie des Spiels, und wer ein Buch kauft, erwirbt damit kein Recht, dass andere die Lieder darin weitergeben. Vor einer Veröffentlichung beim Verlag des Rondos
und bei der SUISA nachfragen, ob diese Lösung genügt.

Steht bei `rights` «offen», erinnert das Werkzeug bei jedem Lauf daran.
Auch «Rondo» als Name des Buchs gehört auf diese Liste, falls es ein gedrucktes Buch dieses Namens gibt.
