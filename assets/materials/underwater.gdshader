// Blick unter Wasser: ein Viereck vor der ganzen Kamera (scripts/effects/underwater_view.gd). Für jeden Bildpunkt wird
// gerechnet, wie weit der Blick durchs Wasser geht. Bis dorthin wird Licht verschluckt, auf dem Grund tanzt das
// Lichtnetz. Schaut man nach oben, sieht man durch ein rundes Fenster hinaus; flacher spiegelt die Fläche.
// Taucht die Kamera nur halb ein, bleibt der Teil über der Wasserlinie unverändert.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://assets/materials/water_waves.gdshaderinc"

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;
global uniform vec4 daylight : source_color;

uniform float water_level = 0.0;
uniform vec3 absorption = vec3(0.130, 0.050, 0.044);
uniform vec3 water_color : source_color = vec3(0.10, 0.36, 0.40);
/** So viel dunkler wird es pro Meter Tiefe. */
uniform float darkening : hint_range(0.0, 0.5) = 0.05;
uniform float caustic_light : hint_range(0.0, 3.0) = 2.2;
uniform float light_shafts : hint_range(0.0, 2.0) = 0.9;

const vec2 SUN_LEAN = vec2(0.35, 0.22);  // So weit wandert das Licht pro Meter Tiefe zur Seite.

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

vec3 world_point(mat4 inverse_projection, mat4 inverse_view, vec2 uv, float depth) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	depth = depth * 2.0 - 1.0;
#endif
	vec4 point = inverse_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return (inverse_view * vec4(point.xyz / point.w, 1.0)).xyz;
}

vec3 scene_color(vec2 uv) {
	return texture(screen_texture, uv).rgb;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 lens = world_point(INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, SCREEN_UV, 1.0);
	float surface = water_level + swell(lens.xz).x;
	float line = surface - lens.y;
	if (line < 0.0) {
		discard;
	}
	vec2 wobble = vec2(sin(SCREEN_UV.y * 14.0 + TIME * 1.3), cos(SCREEN_UV.x * 11.0 + TIME * 1.1)) * 0.0022;
	vec2 uv = clamp(SCREEN_UV + wobble, vec2(0.001), vec2(0.999));
	vec3 target = world_point(INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, uv, texture(depth_texture, uv).r);
	vec3 look = target - eye;
	float reach = length(look);
	look /= reach;

	float to_surface = look.y > 0.001 ? (water_level - eye.y) / look.y : 1e6;
	vec3 seen;
	float depth_here = max(water_level - eye.y, 0.0);
	vec3 murk = water_color * daylight.rgb * exp(-darkening * depth_here);
	if (to_surface < reach) {
		vec2 hit = eye.xz + look.xz * to_surface;
		vec2 slope = swell(hit).yz;
		slope += ripples(hit * 0.5, slope) * 0.10;
		float up = look.y + dot(slope, look.xz) * 1.2;
		float window = smoothstep(0.52, 0.74, up);
		vec3 outside = scene_color(clamp(uv + slope * vec2(0.10, -0.10), vec2(0.001), vec2(0.999))) * 1.15;
		vec3 mirror = murk * (0.92 + 1.6 * abs(slope.x + slope.y));
		seen = mix(mirror, outside, window * 0.9);
		seen += daylight.rgb * 0.30 * smoothstep(0.45, 0.60, up) * (1.0 - smoothstep(0.60, 0.80, up));
		reach = to_surface;
	} else {
		float below = max(water_level - target.y, 0.0);
		float net = caustics(target.xz + SUN_LEAN * below, 1.0) * exp(-below * 0.13);
		seen = scene_color(uv) * exp(-absorption * below * 0.5) * (1.0 + net * caustic_light * daylight.g);
	}
	vec3 passes = exp(-absorption * reach);
	vec3 color = seen * passes + murk * (1.0 - passes);

	// Lichtbahnen: Das Lichtnetz der Oberfläche, an einigen Stellen entlang des Blicks nach unten verfolgt.
	float shafts = 0.0;
	for (int i = 1; i <= 6; i++) {
		float distance_here = float(i) * 1.7;
		if (distance_here > reach) {
			break;
		}
		vec3 spot = eye + look * distance_here;
		float below = max(water_level - spot.y, 0.0);
		shafts += caustics(spot.xz + SUN_LEAN * below, 1.7) * exp(-below * 0.16 - distance_here * 0.10);
	}
	color += daylight.rgb * vec3(0.30, 0.50, 0.46) * shafts * light_shafts * 0.16;
	// Heller Strich genau an der Wasserlinie.
	color = mix(color, murk * 1.8, 1.0 - smoothstep(0.0, 0.004, line));
	ALBEDO = color;
}
