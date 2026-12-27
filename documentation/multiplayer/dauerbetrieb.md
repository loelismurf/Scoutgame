# Server im Dauerbetrieb (E-103)

Für einen Rechner, auf dem der Server ohne Aufsicht läuft. Zum Spielen am Abend reicht
[`--host`](netzwerk.md#ohne-menü-starten-kommandozeile).

## Starten und beenden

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
| `-Godot` | `D:\Programme\Godot\…` | Pfad zum Programm |

Der Einladungscode steht im neusten Protokoll (`logs\server_….txt` im Speicherordner). Strg+C beendet auch, aber ohne letztes
Speichern: Position und Nachwachszeiten der letzten Minute gehen verloren, alles andere steht im Journal.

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
| Neustart, eCamp-Sicherung | `server/run_server.ps1` |
| Sauber beenden | `server/stop_server.ps1`, `scripts/multiplayer/server_watch.gd` |
| Zweite Kopie | `scripts/save/backup_mirror.gd` |
| Tests | `tests/network/server_forever.ps1` (echte Programme), `tests/unit/test_backup_mirror.gd` |
