// Nebelmeer über einem Tal (FogZone): eine Scheibe mit ziehenden Schwaden, am Rand und nah an der Kamera durchsichtig.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://assets/materials/world_pattern.gdshaderinc"

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 mist_color : source_color = vec3(0.86, 0.88, 0.9);
uniform float drift = 0.004;
global uniform vec4 daylight : source_color;
// 1 = dichter Nebel, kleiner = der Nebel lichtet sich.
instance uniform float amount : hint_range(0.0, 1.0) = 1.0;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 place = world_position.xz * per_meter(91.0);
	vec2 finer = world_position.xz * per_meter(39.5);
	float swirl = texture(noise, place + vec2(TIME * drift, 0.0)).r * 0.6 + texture(noise, finer - vec2(0.0, TIME * drift * 1.7)).r * 0.4;
	float edge = 1.0 - smoothstep(0.28, 0.5, length(UV - vec2(0.5)) + (swirl - 0.5) * 0.25);
	float near = smoothstep(6.0, 40.0, distance(CAMERA_POSITION_WORLD, world_position));
	// Weicher Übergang, wo der Nebel an den Hang stösst.
	float depth = texture(depth_texture, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV, depth) * 2.0 - 1.0;
	if (!OUTPUT_IS_SRGB) {
		ndc.z = depth;  // Forward+ und Mobile: Tiefe schon 0 bis 1
	}
	vec4 behind = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float soft = clamp((VERTEX.z - behind.z / behind.w) / 5.0, 0.0, 1.0);
	ALBEDO = mist_color * daylight.rgb * (0.9 + 0.2 * swirl);
	ALPHA = clamp(edge * near * soft * (0.3 + swirl) * amount, 0.0, 0.95);
}
