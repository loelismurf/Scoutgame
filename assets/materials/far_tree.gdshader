// Ferne Bäume aus Scans (Profile Hoch, Ultra und Max): eine Fläche, die sich zur Kamera dreht und eine von acht Ansichten zeigt.
// Bilder und Relief: tools/blender/lib/impostor.py (add_round_far_stage). Das Relief gibt dem flachen Bild eine runde Sonnen- und
// Schattenseite. Im Schattenbild der Sonne dreht sich die Fläche zur Sonne, darum stimmt auch der Schatten am Boden.
shader_type spatial;
// SMOOTH_EDGES: weiche Blattränder, siehe leaf_edge.gdshaderinc.
#ifdef SMOOTH_EDGES
render_mode cull_disabled, diffuse_burley, specular_disabled, alpha_to_coverage;
#else
render_mode cull_disabled, diffuse_burley, specular_disabled;
#endif

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
/** Breite des Fernbilds in Metern (far_width im Modellskript). */
uniform float width = 8.0;
/** Licht, das durch die Blätter scheint (Gegenlicht). */
uniform vec3 backlight_color : source_color = vec3(0.06, 0.08, 0.02);
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.4;
/** Farbunterschied zwischen einzelnen Bäumen (0 = alle gleich). */
uniform float variation : hint_range(0.0, 0.5) = 0.14;
/** So dick ist die Krone im Verhältnis zur Breite; danach richtet sich, was im eigenen Schatten liegt. */
uniform float thickness : hint_range(0.0, 1.0) = 0.7;
global uniform float leaf_glow;
#include "res://assets/materials/natural_tones.gdshaderinc"
#include "res://assets/materials/world_pattern.gdshaderinc"
#include "res://assets/materials/leaf_edge.gdshaderinc"

/** Wie VIEW_COLUMNS und VIEW_ROWS in impostor.py. */
const vec2 CELLS = vec2(4.0, 2.0);
const float VIEWS = 8.0;

varying flat vec2 cell_a;
varying flat vec2 cell_b;
varying flat float toward_b;
varying flat float brightness;
varying flat vec3 right_view;
varying flat vec3 up_view;
varying flat vec3 front_view;
varying flat float reach;

vec2 cell_of(float view) {
	return vec2(mod(view, CELLS.x), floor(view / CELLS.x));
}

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	// Sonne und andere Kameras ohne Perspektive schauen überall in die gleiche Richtung.
	vec3 to_camera = PROJECTION_MATRIX[3][3] > 0.5 ? INV_VIEW_MATRIX[2].xyz : INV_VIEW_MATRIX[3].xyz - base;
	to_camera.y = 0.0;
	to_camera = length(to_camera) > 0.001 ? normalize(to_camera) : vec3(0.0, 0.0, 1.0);
	vec3 right = cross(vec3(0.0, 1.0, 0.0), to_camera);
	// Welche Ansicht? Winkel im Baum, denn jeder Baum steht anders gedreht da.
	vec3 inside = transpose(mat3(MODEL_MATRIX)) * to_camera;
	float turn = atan(-inside.z, inside.x) / TAU * VIEWS;
	float first = floor(turn);
	cell_a = cell_of(mod(first, VIEWS));
	cell_b = cell_of(mod(first + 1.0, VIEWS));
	toward_b = smoothstep(0.42, 0.58, turn - first);
	float up = VERTEX.y * length(MODEL_MATRIX[1].xyz);
	vec3 world = base + right * (UV.x - 0.5) * width * size + vec3(0.0, up, 0.0);
	reach = width * size * 0.5 * thickness;
	if (IN_SHADOW_PASS) {
		// Die Schattenfläche rückt etwas gegen die Sonne: Stamm und Inneres der Krone liegen im Schatten, nur die vorderen Zweige
		// leuchten. Am Boden bleibt der Schatten gleich. Die Grenze folgt der Krone (LIGHT_VERTEX hier und in foliage.gdshader).
		world += INV_VIEW_MATRIX[2].xyz * reach * 0.15;
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
	right_view = mat3(VIEW_MATRIX) * right;
	up_view = mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0);
	front_view = mat3(VIEW_MATRIX) * to_camera;
	float plant = place_hash(base.xz, 4.0);
	brightness = 1.0 + (plant - 0.5) * 2.0 * variation;
}

void fragment() {
	// Zwischen zwei Ansichten wechselt ein Punktraster: Es braucht nur ein Bild pro Bildpunkt.
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	vec2 cell = grain < toward_b ? cell_b : cell_a;
	vec2 at = (cell + clamp(UV, vec2(0.004), vec2(0.996))) / CELLS;
	vec2 dx = dFdx(UV) / CELLS;
	vec2 dy = dFdy(UV) / CELLS;
	vec4 color = textureGrad(albedo_texture, at, dx, dy);
	vec3 relief = textureGrad(normal_texture, at, dx, dy).xyz * 2.0 - 1.0;
	relief.z = sqrt(max(1.0 - dot(relief.xy, relief.xy), 0.01));
	ALBEDO = natural_leaves(color.rgb * tint * brightness);
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor;
	vec2 size = vec2(textureSize(albedo_texture, 0));
#ifdef SMOOTH_EDGES
	ALPHA = color.a;
	ALPHA_ANTIALIASING_EDGE = LEAF_EDGE;
	ALPHA_TEXTURE_COORDINATE = at * size;
#else
	ALPHA = IN_SHADOW_PASS ? color.a : solid_leaf(color.a, dx * size, dy * size);
#endif
	NORMAL = normalize(right_view * relief.x + up_view * relief.y + front_view * relief.z);
	// Die Krone ist rund: Vorn liegt sie näher bei der Kamera als die Fläche. Sonst zöge ihr eigener Schatten eine gerade Linie.
	LIGHT_VERTEX = VERTEX + (right_view * relief.x * 0.7 + front_view * relief.z) * reach;
	ROUGHNESS = 0.9;
	BACKLIGHT = backlight_color + ALBEDO * vec3(1.0, 1.15, 0.5) * leaf_glow * 0.25;
}
