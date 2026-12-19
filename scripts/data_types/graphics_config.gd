# Grafik-Anpassungen pro Renderer. Werte in data/balancing/graphics.tres (E-014: neutrale Standardwerte).
#
# Hintergrund: Der Compatibility-Renderer (OpenGL 3.3, für schwache PCs) kennt die Filmic-Tonwertkorrektur
# von Forward+ nicht. Ohne Ausgleich wirkt die Welt dort überbelichtet (Gras blass, Steine weiss).
class_name GraphicsConfig
extends Resource

@export_group("Compatibility-Renderer (schwache PCs)")
## Sonnenhelligkeit × Faktor.
@export_range(0.0, 2.0, 0.05) var compatibility_sun_factor: float = 0.0
## Umgebungslicht (vom Himmel) × Faktor.
@export_range(0.0, 2.0, 0.05) var compatibility_ambient_factor: float = 0.0
## Helligkeit des fertigen Bildes (1.0 = unverändert).
@export_range(0.0, 2.0, 0.05) var compatibility_brightness: float = 0.0
## Farbsättigung des fertigen Bildes (1.0 = unverändert, kleiner = gedämpfter wie in Forward+).
@export_range(0.0, 2.0, 0.05) var compatibility_saturation: float = 0.0
