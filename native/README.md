# Rechenkern in C++

Rechnet die Landschaft mehr als zehnmal so schnell wie GDScript: Höhen, Bodenschichten, Standorte von Bäumen und Steinen, Kleinkram am
Boden ([E-124](../documentation/architecture/entscheidungen.md)). Der Rest des Spiels bleibt GDScript.

**Es geht auch ohne.** Fehlt die Bibliothek (anderes System) oder passt sie nicht zu den Skripten, rechnet das Spiel dasselbe mit
GDScript. Die Welt sieht gleich aus, nur das Laden dauert länger. Es gibt sie für Windows und Linux (je 64 Bit, Intel und AMD). Auf anderen Systemen schreibt
Godot beim Start «GDExtension … not found» ins Protokoll; das ist harmlos.

Beim Exportieren legt Godot die Bibliothek neben die Exe. Beide gehören zusammen weitergegeben. In einem frischen Klon kennt Godot den Kern erst,
wenn man das Projekt einmal im Editor öffnet oder mit `--import` startet.

| Datei | Aufgabe |
|---|---|
| `src/land.h`, `src/land.cpp` | Die Rechnung. Kennt Godot nicht: Zahlen herein, Zahlen hinaus |
| `src/godot_bridge.cpp` | Meldet die Klasse `ScoutCore` bei Godot an und reicht die Listen durch |
| `src/gdextension_interface.h` | Schnittstelle von Godot 4.8, unverändert (MIT) |
| `scoutcore.gdextension` | Sagt Godot, welche Datei zu welchem System gehört |
| `bin/` | Die fertige Bibliothek. Sie liegt im Repository, damit niemand bauen muss, der nur spielen will |
| `build.ps1`, `linux.Dockerfile` | Bauen sie neu, für Windows und für Linux |
| `../scripts/world/terrain/native_core.gd` | Ruft den Kern auf und beschreibt ihm die Landschaft |

## Eine Formel ändern

Jede Formel steht zweimal: in GDScript (`terrain_sampler.gd`, `zone_builder.gd`, `ground_cover.gd`) und in `land.cpp`. Beide müssen auf
das letzte Bit dasselbe ergeben, sonst stehen Bäume bei Mitspielern an verschiedenen Orten.

1. Zuerst GDScript ändern und ausprobieren. Dafür in `native_core.gd` `enabled` auf `false` stellen.
2. Dieselbe Zeile in `land.cpp` ändern. Über jeder Funktion steht, wie sie in GDScript heisst.
3. Braucht der Kern einen neuen Wert: in `NativeCore.describe()` anhängen, im Konstruktor von `Land` an derselben Stelle lesen und `FORMAT`
   an beiden Orten um 1 erhöhen.
4. Godot und Spiel schliessen, dann `build.ps1` laufen lassen (wenige Sekunden).
5. `enabled` wieder auf `true`. `tests/unit/test_native_core.gd` vergleicht beide Fassungen.

Werte aus `data/` (Hügel, Wege, Abstände, Dichten …) darf man frei ändern. Der Kern bekommt sie bei jedem Aufruf.

Worauf es ankommt: GDScript rechnet mit `double`, aber `Vector2`, `Vector3`, `Rect2` und `PackedFloat32Array` speichern `float`. In
`land.cpp` steht darum genau der Typ, den GDScript an dieser Stelle hat. Zufall und Winkelfunktionen rechnet Godot selbst, das Rauschen nahe der
Mitte der Welt auch. Weiter draussen (`LandNoise.EXACT_FROM`) rechnet `exact_noise` mit 64 Bit. Das ist ein Nachbau aus FastNoiseLite
([Lizenz](LICENSE-FastNoiseLite.txt)) und steht ebenfalls zweimal da, hier und in `scripts/world/terrain/land_noise.gd`.

## Bauen

```powershell
.\native\build.ps1
```

Braucht die C++-Werkzeuge von Visual Studio (Arbeitslast «Desktopentwicklung mit C++»). Für Linux (Docker Desktop muss laufen):
```powershell
docker build -f native/linux.Dockerfile --output native/bin native
```
Immer beide bauen, sonst rechnet der Server auf dem NAS etwas anderes als das Spiel. Ein weiteres System braucht seinen eigenen Bau und eine Zeile in
`scoutcore.gdextension`. Vergleichen: [`--land-check`](../documentation/multiplayer/nas.md#prüfen-ob-server-und-spiel-dieselbe-welt-rechnen).

**Neue Godot-Version:** Die langen Zahlen in `godot_bridge.cpp` sind Prüfsummen von Godot-Funktionen. Hat Godot eine davon geändert, schaltet
sich der Kern ab, und der Test `test_library_is_there` meldet es. Neue Zahlen liefert `godot --dump-extension-api`, die neue Schnittstelle
`godot --dump-gdextension-interface`.
