// See und Bäche: zwei Wellenmuster wandern gegeneinander, die Farbe wird mit der Tiefe dunkler, am Ufer liegt Schaum.
// Die Wellen liegen in Welt-Koordinaten (x/z), darum braucht das Netz keine UVs. Werte: assets/materials/water.tres.
shader_type spatial;
render_mode depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D wave_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
// Nässe der Welt (0–1, setzt der SkyController): Bei Regen ist das Wasser unruhiger.
global uniform float wetness;

group_uniforms Farbe;
uniform vec3 shallow_color : source_color = vec3(0.32, 0.52, 0.50);
uniform vec3 deep_color : source_color = vec3(0.06, 0.20, 0.26);
/** Wie schnell die Farbe mit der Tiefe dunkler wird (pro Meter). */
uniform float absorption : hint_range(0.0, 5.0) = 0.9;
uniform float shore_alpha : hint_range(0.0, 1.0) = 0.35;

group_uniforms Wellen;
/** Grösse der beiden Wellenmuster in Metern. */
uniform vec2 wave_size = vec2(7.0, 3.1);
uniform float wave_speed : hint_range(0.0, 1.0) = 0.035;
uniform float wave_strength : hint_range(0.0, 2.0) = 0.22;
/** So viel stärker sind die Wellen bei Regen. */
uniform float rain_waves : hint_range(1.0, 4.0) = 2.0;
/** Ab dieser Entfernung werden die Wellen flacher, sonst flimmern sie. */
uniform float calm_distance = 90.0;

group_uniforms Ufer;
/** Bis zu dieser Tiefe (Meter) liegt heller Schaum am Rand. */
uniform float foam_depth : hint_range(0.0, 1.0) = 0.10;
uniform vec3 foam_color : source_color = vec3(0.85, 0.90, 0.88);

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 first = texture(wave_normal, world_position.xz / wave_size.x + vec2(1.0, 0.4) * TIME * wave_speed).xy;
	vec2 second = texture(wave_normal, world_position.zx / wave_size.y + vec2(-0.6, 1.0) * TIME * wave_speed * 1.7).xy;
	vec2 slope = first + second - 1.0;
	float calm = 1.0 / (1.0 + length(VERTEX) / calm_distance);
	vec3 normal = normalize(world_normal + vec3(slope.x, 0.0, slope.y) * wave_strength * mix(1.0, rain_waves, wetness) * calm);
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);

	// Wie tief ist das Wasser hier? Abstand zum Grund entlang des Blicks, umgerechnet auf die Senkrechte.
	float depth = texture(depth_texture, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	depth = depth * 2.0 - 1.0;
#endif
	vec4 ground = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float along = max(length(ground.xyz / ground.w) - length(VERTEX), 0.0);
	float steep = abs(dot(VIEW, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)));
	float deep = along * max(steep, 0.08);

	float murky = 1.0 - exp(-deep * absorption);
	float foam = (1.0 - smoothstep(0.0, foam_depth, deep + slope.x * foam_depth * 0.8)) * 0.6;
	ALBEDO = mix(mix(shallow_color, deep_color, murky), foam_color, foam);
	float glancing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALPHA = clamp(mix(shore_alpha, 0.97, murky) + glancing * 0.4 + foam * 0.3, 0.0, 1.0)
			* smoothstep(0.0, 0.03, deep);
	ROUGHNESS = mix(0.05, 0.5, foam);
	SPECULAR = 0.5;
}
