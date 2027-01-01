# Server auf dem NAS mit Docker (E-170)

Ein Ordner, der alles enthält: den Spielserver für Linux, den Lagerplaner (eCamp) mit der Spiel-Brücke und die Datenbank. Das NAS lädt nichts
nach und braucht weder Godot noch dieses Projekt.

## Bauen (am PC)

Docker Desktop muss laufen.
```powershell
.\tools\export\build_docker.ps1
```
Das dauert ein bis zwei Minuten und ergibt `builds\nas` (rund 540 MB). Nach einer Änderung am Spiel genügt der Spielserver:
```powershell
.\tools\export\build_docker.ps1 -OnlyGame
```

Fehlt das Abbild `scoutgame-ecamp-api:devel` auf dem PC, braucht der erste Bau den [eCamp-Klon](../architecture/ecamp-integration.md#114-betrieb):
`-EcampSource "<Ordner des Klons>"`.

## Aufs NAS bringen

Ordner kopieren, `PUID` und `PGID` in der `.env` anpassen, `sudo sh starten.sh`. Schritt für Schritt steht es in der `LIESMICH.txt` im Ordner
([Vorlage](../../server/nas/ordner/LIESMICH.txt)), ebenso Einladungscode, Protokoll, Anhalten, vergessene Passwörter, neue Version und Zurückspielen.

- **Prozessor:** nur Intel und AMD (64 Bit). Für ein NAS mit ARM-Prozessor fehlt eine eigene Fassung (Godot-Vorlage, Rechenkern, eCamp).
- **Arbeitsspeicher** (gemessen): Spielserver mit 12 Personen 255 MB, eCamp 155 MB, Datenbank 55 MB, Brücke 55 MB.
- **Von aussen offen** ist nur UDP 24680. eCamp, Brücke und Datenbank liegen in eigenen Docker-Netzen ohne Weg ins Internet.

## Aufbau

```
          UDP 24680        Netz «bruecke»          Netz «ecamp»
Spielende ─────────► spiel ───────────► camp-bridge ─────► api, ecamp-db, ecamp-setup, ecamp-sicherung
                       │                 (mit Schlüssel)            │
                  spielstand/                                  sicherung/
```

- **Der Spielserver startet hier kein Docker.** Adresse und Schlüssel der Brücke bekommt er als Umgebungsvariablen (`SCOUTGAME_BRIDGE_URL`,
  `SCOUTGAME_BRIDGE_KEY`). Er wartet, bis eCamp da ist; gespielt werden kann schon vorher.
- **Anhalten:** `start.sh` macht aus dem Zeichen von Docker ein `stop.txt`. Der Server speichert und hört selbst auf (1 bis 3 Sekunden, erlaubt sind 90).
- **Absturz oder Stillstand** (5 Minuten kein Zeichen in `running.txt`): Docker startet den Server neu.
- **Sicherungen:** Tagesstände des Spiels in `spielstand/backups`, die eCamp-Datenbank täglich in `sicherung/`, sieben Tage lang.
- **Geheimnisse:** `build_docker.ps1` erzeugt die `.env` einmal mit zufälligen Werten und überschreibt sie nie. Mit neuen Werten käme eCamp nicht mehr
  an seine alten Daten.

eCamp-Datenbank zurückspielen (auf dem NAS, im Ordner):
```
sudo docker compose cp sicherung/ecamp_2026-12-31.dump ecamp-db:/tmp/r.dump
sudo docker compose exec ecamp-db pg_restore -U ecamp3 -d ecamp3 --clean --if-exists /tmp/r.dump
```

## Prüfen, ob Server und Spiel dieselbe Welt rechnen

Beide berechnen Bäume und Höhen jeder für sich. Nach einer Änderung am Rechenkern, an Godot oder an den Export-Vorlagen:

1. Auf dem NAS: `sudo docker compose run --rm spiel --land-check` schreibt `spielstand/landschaft.bin`.
2. Am PC mit dieser Datei:
```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . -- --land-check=landschaft.bin
```

## Geprüft (31. Dezember 2026)

Auf dem PC mit Docker Desktop, mit genau dem Ordner, der aufs NAS kommt: Einrichten von null in rund einer Minute, eCamp-Vertragstests 5/5, 12 Bots
([Lasttest](../spieltests/lasttest.md)), Anhalten und Weiterspielen, Absturz, Stillstand, Zurückspielen beider Sicherungen, gleiche Landschaft in neun Zonen.
**Noch nicht geprüft:** ein echtes NAS, sein Neustart, mitspielende Leute.

Liegt `spielstand` auf einem **Windows-Ordner** (Docker Desktop), rechnet der Server bis 20 ms pro Bild statt 5 bis 6, weil jedes Schreiben dort langsam ist. Auf einem
Linux-Laufwerk ist das nicht so.

## Technik

| Teil | Datei |
|---|---|
| Paket bauen | `tools/export/build_docker.ps1`, `tools/export/godot_export.ps1`, `export_presets.cfg` (Vorlage «Server Linux») |
| Abbilder | `server/nas/image/spiel.Dockerfile`, `ecamp.Dockerfile`, `start.sh` |
| Dateien fürs NAS | `server/nas/ordner/` |
| Rechenkern für Linux | `native/linux.Dockerfile` → `native/bin/scoutcore.linux.x86_64.so` |
| Verbindung zu eCamp | `scripts/guilds/camp/ecamp_link.gd`, Test `tests/integration/test_ecamp_outside.gd` |
| Landschaft vergleichen | `scripts/debug/land_check.gd` |
