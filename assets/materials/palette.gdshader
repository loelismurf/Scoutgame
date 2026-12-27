// Gemeinsames Material für alle Modelle im Palettenstil (Produktionsstandards, Abschnitt 4).
// Eine Textur, ein Material – die Farbe einer Fläche kommt aus einem Feld des Palettenbildes.
//
// Die ZEILE der Palette sagt, was für ein Stoff es ist: Metall glänzt, alles andere ist matt. In der Nähe kommt eine feine
// Struktur dazu (micro_detail.png), gerechnet nach der Lage im Modell, weil die UVs nur auf das Farbfeld zeigen.
shader_type spatial;

#include "res://assets/materials/natural_tones.gdshaderinc"

const int ROWS = 16;
const int ROW_STONE = 1;
const int ROW_ROOF = 5;
const int ROW_METAL = 9;
const int COLUMN_SHEET = 3;		// Feld «blech» in der Zeile der Dächer
const int COLUMN_RUST = 4;		// Feld «rost» in der Zeile der Metalle

// Das Palettenbild (16 × 16 Felder). «filter_nearest»: Farben nie zwischen zwei Feldern mischen.
uniform sampler2D palette_texture : source_color, filter_nearest, repeat_disable;
uniform float roughness : hint_range(0.0, 1.0) = 0.9;
uniform float metal_roughness : hint_range(0.0, 1.0) = 0.45;
uniform sampler2D detail_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
// Wiederholungen der feinen Struktur pro Meter.
uniform float detail_per_meter = 5.0;
uniform float detail_color : hint_range(0.0, 2.0) = 0.45;
uniform float detail_normal : hint_range(0.0, 2.0) = 0.5;
global uniform float near_detail_reach;

// Feldnummer für dieses eine Objekt, gesetzt von PaletteMesh (Godot-Bauteile).
// −1 = die UVs des Modells verwenden (Blender-Modelle, deren Flächen schon in einem Feld liegen).
instance uniform int swatch = -1;

varying vec3 model_position;
varying vec3 model_normal;

void vertex() {
	model_position = VERTEX;
	model_normal = NORMAL;
}

void fragment() {
	vec2 uv = UV;
	if (swatch >= 0) {
		uv = (vec2(float(swatch % ROWS), float(swatch / ROWS)) + 0.5) / float(ROWS);
	}
	ivec2 cell = ivec2(uv * float(ROWS));
	bool is_metal = (cell.y == ROW_METAL && cell.x != COLUMN_RUST) || (cell.y == ROW_ROOF && cell.x == COLUMN_SHEET);
	vec3 color = natural_tones(texture(palette_texture, uv).rgb);
	float rough = is_metal ? metal_roughness : roughness;

	float distance_to_eye = length(VERTEX);
	vec3 side = abs(model_normal);
	vec2 flat_place = side.y > max(side.x, side.z) ? model_position.xz : (side.x > side.z ? model_position.zy : model_position.xy);
	vec2 dx = dFdx(flat_place) * detail_per_meter;
	vec2 dy = dFdy(flat_place) * detail_per_meter;
	if (distance_to_eye < near_detail_reach) {
		float near = 1.0 - smoothstep(near_detail_reach * 0.5, near_detail_reach, distance_to_eye);
		vec3 fine = textureGrad(detail_texture, flat_place * detail_per_meter, dx, dy).rgb - 0.5;
		vec3 broad = textureLod(detail_texture, flat_place * 0.35, 3.0).rgb - 0.5;
		float amount = near * (is_metal ? 0.35 : 1.0);
		color *= 1.0 + (fine.b * detail_color + broad.b * 0.5) * amount;
		rough = clamp(rough - (fine.b * 0.2 + broad.b * 0.5) * near, 0.05, 1.0);
		// Ohne Tangenten: die Normale im Bildraum verschieben, in Richtung der beiden Achsen der Struktur.
		vec3 bump = fine.r * dFdx(VERTEX) / max(length(dFdx(VERTEX)), 0.00001) + fine.g * dFdy(VERTEX) / max(length(dFdy(VERTEX)), 0.00001);
		NORMAL = normalize(NORMAL + bump * detail_normal * amount);
	}
	ALBEDO = color;
	METALLIC = is_metal ? 0.85 : 0.0;
	ROUGHNESS = rough;
}
