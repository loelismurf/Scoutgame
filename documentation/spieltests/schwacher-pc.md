# Test auf einem schwachen PC (Block B, Woche 9)

Ziel (Konzept, Technik 9.2): Das Spiel läuft auch auf älteren Laptops flüssig – mit dem
**Compatibility-Renderer** (OpenGL 3.3) statt Forward+ (Vulkan).

## Starten

Im Projektordner (Pfad zur Godot-Datei anpassen):
```powershell
& "D:\Programme\Godot\Godot_v4.8-stable_win64.exe" --path . --rendering-method gl_compatibility
```
Auf PCs ohne Vulkan wechselt Godot ausserdem von selbst auf Direct3D 12 oder OpenGL.

## Was prüfen?

| Prüfpunkt | Ziel | Ergebnis |
|---|---|---|
| FPS oben rechts beim Pfadiheim | ≥ 30, besser 60 | |
| FPS im Wald (viele Bäume, Totholz) | ≥ 30 | |
| FPS beim Bauen (Vorschau sichtbar) | ≥ 30 | |
| Farben wie auf dem Entwickler-PC (Gras grün, Steine grau, Weg sandfarben) | ja | |
| Schatten sichtbar, nichts flackert | ja | |
| Schrift im HUD und in Fenstern lesbar | ja | |
| Zwei Programme gleichzeitig (Host + Gast) laufen | ja | |
| Startzeit bis zum Startmenü | < 15 s | |

Dazu notieren: Prozessor, Grafik (z. B. «Intel UHD 620»), Arbeitsspeicher, Windows-Version.

## Stand 2026-12-19 (Entwickler-PC, RTX 3060)

- Compatibility-Renderer startet ohne Fehler, 74–91 FPS in der Bildertour.
- **Gefunden und behoben:** Ohne Filmic-Tonwertkorrektur war die Welt überbelichtet (Gras blass,
  Steine weiss). `RendererCompensation` (am WorldEnvironment) gleicht das nur im Compatibility-Renderer aus.
  Werte in `data/balancing/graphics.tres`: Sonne × 0.55, Umgebungslicht × 0.45, Helligkeit 0.9,
  Sättigung 0.8. Kein messbarer FPS-Verlust.
- **Offen:** Test auf einem wirklich schwachen PC (Werte oben eintragen).
