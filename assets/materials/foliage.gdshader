// Laub, Nadeln, Gras und Farn: ausgeschnittene Blätter (Alpha), von beiden Seiten sichtbar, mit Wind.
// Alle Pflanzen teilen sich drei Atlanten: foliage_, plants_ und gathering_atlas.png (assets/textures/models/).
//
// Vertex-Farbe aus Blender (tools/blender/lib/model_shapes.py):
//   Rot  = wie stark der Punkt im Wind schwingt (0 = fest am Stamm oder Boden, 1 = Blattspitze)
//   Grün = Helligkeit (innen in der Krone dunkler als aussen)
//   Blau = 0: gekreuzte Karte (Busch, Blume); sie verschwindet, wenn man genau auf ihre Kante schaut
shader_type spatial;
// SMOOTH_EDGES: weiche Blattränder, siehe leaf_edge.gdshaderinc.
#ifdef SMOOTH_EDGES
render_mode cull_disabled, diffuse_burley, specular_disabled, alpha_to_coverage;
#else
render_mode cull_disabled, diffuse_burley, specular_disabled;
#endif

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// Nur für Zweige aus Scans (Profil Ultra): Normalen der einzelnen Blätter. 0 = aus.
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap, repeat_disable;
uniform float normal_amount : hint_range(0.0, 2.0) = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.4;
// Licht, das durch die Blätter scheint (Gegenlicht).
uniform vec3 backlight_color : source_color = vec3(0.25, 0.32, 0.1);
uniform float wind_strength : hint_range(0.0, 1.0) = 0.12;  // Ausschlag in Metern
uniform float wind_speed : hint_range(0.0, 5.0) = 1.1;
// Farbunterschied zwischen einzelnen Pflanzen (0 = alle gleich).
uniform float variation : hint_range(0.0, 0.5) = 0.14;
// Laub zwischen Kamera und Figur wird aufgelöst: näher als x Meter unsichtbar, ab y Metern ganz da.
uniform vec2 near_fade = vec2(1.5, 4.0);
// Gilt erst ab dieser Höhe über dem Boden (von–bis): Gras, Blumen und Setzlinge bleiben auch von nahem da.
uniform vec2 near_fade_height = vec2(1.2, 1.8);

// Feine Adern und Flecken auf den Blättern direkt vor der Kamera (micro_detail.png, Reichweite aus dem Grafikprofil).
uniform sampler2D detail_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float detail_repeat = 14.0;
uniform float detail_color : hint_range(0.0, 2.0) = 0.6;
global uniform float near_detail_reach;
// So stark scheint die Sonne durchs Blatt (Grafikprofil, 0 = nur backlight_color).
global uniform float leaf_glow;
#include "res://assets/materials/natural_tones.gdshaderinc"
#include "res://assets/materials/world_pattern.gdshaderinc"
#include "res://assets/materials/leaf_edge.gdshaderinc"

varying float brightness;
varying float height_above_ground;

/** Baumkronen ab dieser Entfernung (von–bis): Ihr Schatten kommt von einer einzigen Fläche mitten im Baum (far_tree.gdshader). */
const vec2 FLAT_SHADOW = vec2(18.0, 32.0);
/** So weit rückt ein Blatt fürs Licht aus der Krone heraus (Meter), damit die Schattengrenze rund wird statt gerade. */
const float CROWN_REACH = 1.6;

void vertex() {
	vec3 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	height_above_ground = world.y - base.y;
	// Zwei überlagerte Wellen: langsames Wiegen der ganzen Pflanze und schnelles Zittern der Blätter.
	float sway = sin(TIME * wind_speed + dot(base.xz, whole_waves(vec2(0.35, 0.27))));
	float flutter = sin(TIME * wind_speed * 3.1 + dot(world.xz, whole_waves(vec2(1.7, 2.1))) + world.y);
	vec3 offset = vec3(1.0, 0.0, 0.6) * (sway * 0.75 + flutter * 0.25) * wind_strength * COLOR.r;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * offset);
	float plant = place_hash(base.xz, 4.0);
	brightness = COLOR.g * (1.0 + (plant - 0.5) * 2.0 * variation);
}

void fragment() {
	vec4 color = texture(albedo_texture, UV);
	vec2 texel = UV * vec2(textureSize(albedo_texture, 0));
	vec2 texel_dx = dFdx(texel);
	vec2 texel_dy = dFdy(texel);
	if (!IN_SHADOW_PASS) {  // Schatten bleiben ganz
		float visible_part = max(smoothstep(near_fade.x, near_fade.y, length(VERTEX)),
				1.0 - smoothstep(near_fade_height.x, near_fade_height.y, height_above_ground));
		if (COLOR.b < 0.5) {
			vec3 card_normal = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
			visible_part *= smoothstep(0.06, 0.28, abs(dot(card_normal, normalize(VERTEX))));
		}
		// Punktraster statt Durchsichtigkeit: braucht keine Sortierung und kostet fast nichts.
		float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (grain >= visible_part) {
			discard;
		}
	}
	vec2 fine_uv = UV * detail_repeat;
	vec2 fine_dx = dFdx(fine_uv);
	vec2 fine_dy = dFdy(fine_uv);
	float away = length(VERTEX);
	if (away < near_detail_reach) {
		float fine = textureGrad(detail_texture, fine_uv, fine_dx, fine_dy).b - 0.5;
		color.rgb *= 1.0 + fine * detail_color * (1.0 - smoothstep(near_detail_reach * 0.5, near_detail_reach, away));
	}
	ALBEDO = natural_leaves(color.rgb * tint * brightness);
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor;
#ifdef SMOOTH_EDGES
	ALPHA = color.a;
	ALPHA_ANTIALIASING_EDGE = LEAF_EDGE;
	ALPHA_TEXTURE_COORDINATE = texel;
#else
	ALPHA = IN_SHADOW_PASS ? color.a : solid_leaf(color.a, texel_dx, texel_dy);
#endif
	// Die Normalen zeigen aus der Krone heraus; Blattrückseiten sollen gleich hell sein wie Vorderseiten.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	LIGHT_VERTEX = VERTEX + NORMAL * CROWN_REACH * smoothstep(FLAT_SHADOW.x, FLAT_SHADOW.y, away) * smoothstep(1.5, 4.0, height_above_ground);
	if (normal_amount > 0.0) {
		NORMAL_MAP = texture(normal_texture, UV).xyz;
		NORMAL_MAP_DEPTH = normal_amount;
	}
	ROUGHNESS = 0.9;
	BACKLIGHT = backlight_color + ALBEDO * vec3(1.0, 1.15, 0.5) * leaf_glow;
}
