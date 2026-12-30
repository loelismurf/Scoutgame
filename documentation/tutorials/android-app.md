# Android-App bauen und messen

Test-APK für das eigene Handy, nicht für den Play Store. Einstellungen des Exports: `export_presets.cfg` (oder in Godot unter *Projekt → Exportieren*).

**Nötig:** Godot 4.8 mit Export-Vorlagen, Java 17, Android-SDK und der Debug-Schlüssel. Die Pfade stehen in den Editor-Einstellungen unter *Export → Android*.
Auf dem Handy: Android, 64 Bit, mit Vulkan, und rund 3 GB freier Platz.

Godot 4.8 prüft, ob diese Pakete im Android-SDK liegen. Fehlt eines, bricht der Export mit «Das Android-SDK-Paket … konnte nicht gefunden werden» ab.
Man installiert sie in Android Studio unter *SDK Manager*; für die genaue Version «Show Package Details» anhaken.

| Paket | Wo im SDK Manager |
|---|---|
| `build-tools/36.1.0` | *SDK Tools → Android SDK Build-Tools* |
| `platforms/android-36` | *SDK Platforms → Android 16 (API 36)* |
| `cmdline-tools/latest` | *SDK Tools → Android SDK Command-line Tools (latest)* |

## 1. Bauen

Im Projektordner:

```powershell
New-Item -ItemType Directory -Force builds
```

```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-debug "Android" builds/scoutgame.apk
```

`builds/` kommt nicht ins Repository. Die APK ist rund 1 GB gross, fast alles davon sind Texturen. Beim ersten Mal nach dem Umstellen auf Handy-Texturen importiert Godot 686 Texturen neu; das dauert einmal rund 5 Minuten und braucht 850 MB mehr in `.godot`.

## 2. Aufs Handy

1. Auf dem Handy *Einstellungen → Telefoninfo* öffnen und siebenmal auf die **Build-Nummer** tippen. Danach gibt es die Entwickleroptionen.
2. Dort **USB-Debugging** einschalten, das Handy per Kabel anschliessen und die Frage auf dem Handy bestätigen.
3. Prüfen, ob es erkannt wird, und installieren:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" devices
```

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r builds/scoutgame.apk
```

Ohne Kabel: die APK auf das Handy kopieren und dort antippen. Android fragt, ob es Apps aus dieser Quelle installieren darf.

## 3. Bildrate messen

1. **Menü → Einstellungen → Grafik:** Bildrate anzeigen einschalten.
2. An drei Orten je eine Minute gehen, rennen und umsehen: am Bahnhof, mitten im Dorf und im Wald.
3. Für «Handy» und «Mittel» aufschreiben: tiefste und übliche Bildrate, Ladezeit, ob das Handy heiss wird, und das Modell.
4. Nach zehn Minuten nochmals hinschauen: Warme Handys werden langsamer.

| Übliche Bildrate | Bedeutung |
|---|---|
| ruhig 30 mit «Handy», Gerät höchstens lauwarm | Ziel erreicht, weiter mit Schritt T2 |
| 30, aber das Gerät wird heiss | `data/graphics/handy.tres` weiter vereinfachen |
| unter 30 | Zuerst die Grafik vereinfachen (E-033), sonst lohnen sich T2 bis T6 nicht |

Diese Debug-APK ist etwas langsamer als eine fertige App.

**Stürzt die App ab**, zeigt dieser Befehl die Meldungen von Godot:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" logcat -s godot
```

## Messungen

| Datum | Gerät | Profil | Ergebnis |
|---|---|---|---|
| 2026-12-30 | Samsung S23 | Mittel | Läuft. GPU 100 %, CPU 90 %, wird sehr warm, erhöhter Akkuverbrauch. Bildrate nicht notiert |

«Mittel» ist damit fürs Handy zu schwer. Das S23 war 2023 ein Spitzengerät, einfachere Handys schaffen noch weniger. Darum gibt es das sparsamere Profil [«Handy»](../architecture/grafikprofile.md#profil-handy-e-160) mit 30 Bildern pro Sekunde. Es ist noch auf keinem Handy gemessen.

**Nach einem Update:** Das Spiel merkt sich das alte Profil. Auf einem Handy, das schon auf «Mittel» stand, einmal *Menü → Einstellungen → Grafik → Handy* wählen.

## Bekannt

- Auf dem Handy läuft Godots «Mobile»-Renderer. Umgebungsverdeckung und räumlicher Nebel fehlen dort, ein Profil kann den Renderer nicht wechseln.
- Den C++-Rechenkern gibt es nur für Windows, darum lädt die Welt langsamer ([native](../../native/README.md)).
- Die **Zurück-Taste beendet das Spiel**, das ändert erst Schritt T2 der [Touch-Steuerung](../gameplay/touch-steuerung-plan.md).
