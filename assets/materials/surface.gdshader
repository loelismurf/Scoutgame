// Holz, Rinde, Stein, Putz, Dächer und Stoff: Farbe, Normale und ORM wie bei einem ORMMaterial3D, dazu eine feine Struktur
// für die Nähe. Eine Textur zeigt pro Meter etwa 500 Bildpunkte; steht man davor, braucht ein 4K-Bild das Zehnfache.
// Diese feine Struktur (Fasern, Körner) kommt aus micro_detail.png, das viel öfter wiederholt wird.
//
// Sie wird nur bis «near_detail_reach» Meter gelesen (Grafikprofil, setzt Graphics). Weiter weg kostet sie nichts.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Rot = Umgebungsverdeckung, Grün = Rauheit, Blau = Metall.
uniform sampler2D orm_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_scale : hint_range(0.0, 3.0) = 1.0;

group_uniforms Feinstruktur;
// Rot/Grün = Normale, Blau = Helligkeit (0.5 = unverändert). Erzeugt mit tools/textures/build_micro_detail.py.
uniform sampler2D detail_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
// So oft liegt die Feinstruktur auf einer Kachel der Textur. Quer viel, längs wenig = Holzfasern.
uniform vec2 detail_repeat = vec2(8.0, 8.0);
uniform float detail_color : hint_range(0.0, 2.0) = 0.5;
uniform float detail_normal : hint_range(0.0, 2.0) = 0.5;
global uniform float near_detail_reach;

group_uniforms Alter;
// Verwitterte Hauswände (0 = neu): grosse blasse und dunkle Flecken, Regenspuren, Spritzschmutz und Moos am Fuss der Wand.
// Gerechnet nach der Lage am Haus, nicht nach der Kachel. So sieht man auch nicht mehr, dass sich die Textur wiederholt.
uniform float weathering : hint_range(0.0, 1.0) = 0.0;
// So hoch (Meter über dem Boden des Modells) reicht der Schmutz am Fuss.
uniform float dirt_height : hint_range(0.0, 3.0) = 0.9;

group_uniforms Naesse;
// Liegt im Freien und wird bei Regen nass (Pflaster). 0 = bleibt trocken, z. B. alles in Häusern.
uniform float gets_wet : hint_range(0.0, 1.0) = 0.0;
global uniform float wetness;
#include "res://assets/materials/puddles.gdshaderinc"
#include "res://assets/materials/natural_tones.gdshaderinc"
/** 1 = gemalte Textur, natural_colors dämpft sie. 0 = Foto-Oberfläche, sie ist schon natürlich (E-115). */
uniform float painted : hint_range(0.0, 1.0) = 1.0;

varying float view_distance;
varying vec3 world_position;
varying float faces_up;
varying vec3 model_position;
varying float model_up;

float spot(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

float soft_noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(spot(cell), spot(cell + vec2(1.0, 0.0)), part.x), mix(spot(cell + vec2(0.0, 1.0)), spot(cell + vec2(1.0, 1.0)), part.x), part.y);
}

// Farbe einer alten Wand an der Stelle «at» (Meter, y = Höhe).
vec3 weathered(vec3 color, vec3 at, float up) {
	vec2 wall = vec2(at.x + at.z, at.y);
	float broad = soft_noise(wall * 0.55) * 0.6 + soft_noise(wall * 1.7 + 7.0) * 0.4;
	float fine = soft_noise(wall * 9.0) * 0.6 + soft_noise(wall * 23.0) * 0.4;
	float streaks = smoothstep(0.5, 0.95, soft_noise(vec2(wall.x * 7.0, wall.y * 0.45)) * 0.75 + fine * 0.25) * smoothstep(0.3, 0.7, broad);
	float foot = 1.0 - smoothstep(0.0, dirt_height, at.y + (fine - 0.5) * 0.5 + (broad - 0.5) * 0.7);
	vec3 result = color * mix(0.78, 1.1, broad);
	result *= 1.0 - 0.22 * streaks;
	vec3 dirt = mix(vec3(0.42, 0.35, 0.26), vec3(0.34, 0.37, 0.22), smoothstep(0.4, 0.65, soft_noise(wall * 1.1 + 31.0)));
	result = mix(result, result * dirt * 1.5, foot * 0.75);
	return mix(color, result, weathering * (1.0 - smoothstep(0.6, 0.9, abs(up))));
}

void vertex() {
	view_distance = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	model_position = VERTEX;
	model_up = NORMAL.y;
	faces_up = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
	// Die Eckfarben sind sRGB gespeichert (tools/import/model_import.gd).
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92),
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	vec3 color = texture(albedo_texture, UV).rgb * COLOR.rgb;
	color = mix(color, natural_tones(color), painted);
	vec3 bump = texture(normal_texture, UV).xyz;
	vec3 orm = texture(orm_texture, UV).rgb;
	float roughness = orm.g;
	vec2 fine_dx = dFdx(UV) * detail_repeat;
	vec2 fine_dy = dFdy(UV) * detail_repeat;
	if (view_distance < near_detail_reach) {
		float near = 1.0 - smoothstep(near_detail_reach * 0.5, near_detail_reach, view_distance);
		vec3 fine = textureGrad(detail_texture, UV * detail_repeat, fine_dx, fine_dy).rgb - 0.5;
		color *= 1.0 + fine.b * detail_color * near;
		bump.xy += fine.rg * detail_normal * near;
		roughness = clamp(roughness - fine.b * 0.15 * near, 0.0, 1.0);
	}
	if (weathering > 0.0) {
		color = weathered(color, model_position, model_up);
	}
	float wet = gets_wet * wetness * min(wet_gloss, 1.0);
	if (wet > 0.0) {
		float puddle = puddle_share(world_position.xz, faces_up, wetness) * gets_wet;
		color *= 1.0 - wet * 0.3 - puddle * 0.3;
		roughness = mix(mix(roughness, 0.35, wet * 0.8), 0.05, puddle);
		bump.xy = mix(bump.xy, vec2(0.5), puddle);
	}
	ALBEDO = color;
	AO = orm.r;
	ROUGHNESS = roughness;
	// Nie ganz 1: In dunklen Räumen ohne Spiegelung bliebe Metall sonst schwarz.
	METALLIC = orm.b * 0.85;
	NORMAL_MAP = bump;
	NORMAL_MAP_DEPTH = normal_scale;
}
