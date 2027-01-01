# Der Server: eigene exe und Dauerbetrieb (E-103, E-168)

Für einen Rechner, auf dem nur der Server läuft. Wer selbst mitspielt, nimmt
[`--host`](netzwerk.md#ohne-menü-starten-kommandozeile). Für ein NAS oder einen Linux-Rechner: [Server auf dem NAS mit Docker](nas.md).

## Server-exe

Ein eigenes Programm, das nur den Server startet. Es braucht weder Godot noch dieses Projekt und enthält keine Grafik.

```powershell
.\tools\export\build_server.ps1
```
baut in unter einer Minute den Ordner `builds\server` (145 MB, davon 100 MB Godot selbst). Er gehört als Ganzes zusammen und lässt sich so neben
das Spiel legen oder auf einen anderen Computer kopieren. «Server starten» und «Server beenden» genügen, alles Weitere steht in der `LIESMICH.txt` darin.

- **Stand:** Ein neueres Spiel kommt auf einen älteren Server, solange nur Neues dazugekommen ist. Sonst sagt es beim Beitreten, wer den neusten Stand braucht
  ([Regeln](netzwerk.md)). Was neu ist, gibt es erst, wenn auch der Server neu gebaut ist.
- **Speicherordner:** `%APPDATA%\Scoutgame Server`, auch ohne Angabe. Den Spielstand des Spiels fasst die exe nicht an.
- **Was fehlt:** Bilder, Modelle und Szenen sind durch leere Platzhalter mit derselben Grösse ersetzt (`export_presets.cfg`, Vorlage «Server»:
  alles `strip`, ausser Ordnern mit `keep`). Die Sprachaufnahmen und die Bodentexturen fehlen ganz (`exclude_filter`). Neue Ordner brauchen `keep` nur, wenn Code ihren Inhalt mit festem Typ lädt (`const X: ShaderMaterial`).
- **Listen in Datenklassen:** `@export var x: PackedStringArray` ohne `= []` schreiben. Godot lässt solche Felder sonst beim Bauen des Servers weg, und seine Welt
  wäre eine andere (`tests/unit/test_export_defaults.gd`).
- Beim Bauen meldet Godot `draw_passes` und `texte.csv` als Fehler. Beides ist ohne Folgen.

## Was der reine Server weglässt

Gilt für die exe und für `--headless -- --server` (`LaunchMode.is_pure_server`): kein gezeichneter Boden, kein Gras, keine Tiere, keine Kleider und
Bewegungen, keine Oberfläche, kein Himmel. Es bleiben Höhen, Wände, Stämme, Personen als Körper und alle Regeln. Welche Teile der Hauptszene
fehlen, steht in `Main.SCREEN_ONLY`; dass Bäume und Wände dieselben sind wie im Spiel, prüft `tests/integration/test_pure_server.gd`.

Werte in `data/graphics/server.tres`: `view_distance` (so viel Land lädt er um jede Person) und `fps_limit` (so oft pro Sekunde rechnet er, 30).

## Starten und beenden (Projekt oder exe)

```powershell
.\server\run_server.ps1 -BackupCopy "E:\scoutgame"
```
```powershell
.\server\stop_server.ps1
```

| Angabe | Standard | Bedeutung |
|---|---|---|
| `-SaveDir` | `%APPDATA%\Scoutgame Server` | Speicherordner. Bei `stop_server.ps1` denselben angeben |
| `-Port` | 24680 | UDP-Port |
| `-BackupCopy` | aus | Ordner auf einem **anderen** Gerät (USB-Platte, Netzlaufwerk) |
| `-Open` | aus | Ohne Einladungscode |
| `-NoEcamp` | aus | Ohne Lagerplaner |
| `-Godot` | `D:\Programme\Godot\…` | Pfad zum Programm (nur ohne exe) |

Der Einladungscode erscheint nach einigen Sekunden im Fenster und steht im neusten Protokoll (`logs\server_….txt` im Speicherordner). Strg+C beendet auch, aber ohne letztes
Speichern: Position und Nachwachszeiten der letzten Minute gehen verloren, alles andere steht im Journal.

## Jemand hat sein Passwort vergessen

Der Server kennt kein Passwort, nur eine Prüfsumme davon. Er kann darum keines nachschauen, aber ein neues auswürfeln. Server zuerst beenden, dann:

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . -- --save-dir="$env:APPDATA/Scoutgame Server" --list-accounts
```
```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . -- --save-dir="$env:APPDATA/Scoutgame Server" --reset-password=Fuchs
```

Der zweite Befehl zeigt das neue Passwort. Die Person meldet sich damit an und ändert es im Profil. Alle ihre Geräte sind danach abgemeldet.
Auf dem NAS: siehe `LIESMICH.txt` im [Ordner fürs NAS](nas.md).

## Was von selbst passiert

- **Absturz:** Neustart nach wenigen Sekunden. Nach 5 Abbrüchen kurz nach dem Start hört das Skript auf, dann ist etwas grundsätzlich
  kaputt (`logs\dauerbetrieb.txt` und das neuste Server-Protokoll ansehen).
- **Stillstand:** Meldet sich der Server 5 Minuten nicht, wird er neu gestartet.
- **Zweite Kopie:** Alle 30 Minuten (`mirror_minutes` in `data/balancing/save.tres`) der letzte Stand in `aktuell`, dazu die
  Tagessicherungen. Ist das Gerät nicht da, läuft das Spiel normal weiter, und der nächste Versuch folgt später.
- **Lagerplaner:** Einmal pro Tag die eCamp-Datenbank in `ecamp\ecamp_<Datum>.dump`, sieben Tage lang.

## Nach einem Festplattenschaden

1. Spiel auf dem neuen Rechner einrichten, Speicherordner anlegen, darin `backups\2026-12-26` (heutiges Datum).
2. Den Inhalt von `aktuell` vom zweiten Gerät dort hineinkopieren.
3. Zurückspielen:
```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . -- --save-dir="$env:APPDATA/Scoutgame Server" --restore=2026-12-26
```
Konten und Ausweis des Servers sind dabei, alle kommen mit ihrem Spielstand wieder herein.

Lagerplaner (Dienste müssen laufen):
```powershell
docker compose -f server/docker-compose.yml -p scoutgame cp ecamp_2026-12-26.dump ecamp-db:/tmp/r.dump
```
```powershell
docker compose -f server/docker-compose.yml -p scoutgame exec ecamp-db pg_restore -U ecamp3 -d ecamp3 --clean --if-exists /tmp/r.dump
```

## Mit Windows starten

In der Aufgabenplanung eine Aufgabe «Beim Anmelden» anlegen: Programm `powershell`, Argumente
`-ExecutionPolicy Bypass -File "<Projektordner>\server\run_server.ps1" -BackupCopy "E:\scoutgame"`.

## Technik

| Teil | Datei |
|---|---|
| Server-exe bauen, Dateien für den Ordner | `tools/export/build_server.ps1`, `tools/export/server_folder/` |
| Reiner Server ohne Grafik | `autoload/launch_mode.gd`, `scripts/main/main.gd` (`SCREEN_ONLY`), `WorldStreamer.is_drawn` |
| Neustart, eCamp-Sicherung | `server/run_server.ps1` |
| Sauber beenden | `server/stop_server.ps1`, `scripts/multiplayer/server_watch.gd` |
| Zweite Kopie | `scripts/save/backup_mirror.gd` |
| Tests | `tests/network/server_forever.ps1` (echte Programme), `tests/unit/test_backup_mirror.gd` |
