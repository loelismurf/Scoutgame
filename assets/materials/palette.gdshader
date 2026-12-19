// Gemeinsames Material für alle Modelle im Palettenstil (Produktionsstandards, Abschnitt 4).
// Eine Textur, ein Material – die Farbe einer Fläche kommt aus einem Feld des Palettenbildes.
shader_type spatial;

// Das Palettenbild (16 × 16 Felder). «filter_nearest»: Farben nie zwischen zwei Feldern mischen.
uniform sampler2D palette_texture : source_color, filter_nearest, repeat_disable;
uniform float roughness : hint_range(0.0, 1.0) = 0.9;

// Feldnummer für dieses eine Objekt, gesetzt von PaletteMesh (Godot-Bauteile).
// −1 = die UVs des Modells verwenden (Blender-Modelle, deren Flächen schon in einem Feld liegen).
instance uniform int swatch = -1;

void fragment() {
	vec2 uv = UV;
	if (swatch >= 0) {
		uv = (vec2(float(swatch % 16), float(swatch / 16)) + 0.5) / 16.0;
	}
	ALBEDO = texture(palette_texture, uv).rgb;
	ROUGHNESS = roughness;
}
