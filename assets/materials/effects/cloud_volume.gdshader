// Räumliche Wolken (Profil Ultra): Für jeden Bildpunkt des Himmels läuft ein Strahl durch die Wolkenschicht und sammelt
// Dichte und Licht. Die Sonne leuchtet die Wolken an, ihre Unterseite bleibt dunkel, ihr Rand glüht im Gegenlicht.
// Hängt an der Kuppel CloudVolume; Farben, Sonne und Bewölkung stellt der SkyController ein.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler3D shape_noise : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_direction = vec3(0.0, 1.0, 0.0);  // zur Sonne hin
uniform vec3 sun_color = vec3(1.0);
uniform vec3 sky_color = vec3(0.5, 0.6, 0.8);      // Licht von oben im Schatten der Wolke
uniform vec3 haze_color = vec3(0.86, 0.82, 0.74);
uniform float cover : hint_range(0.0, 1.0) = 0.3;
uniform int steps : hint_range(4, 64) = 20;
uniform vec2 drift = vec2(0.0);                    // Meter, um die der Wind die Wolken verschoben hat

// Unter- und Oberkante der Schicht über der Kamera (Meter) und Grösse der Wolken.
uniform float base_height = 900.0;
uniform float top_height = 1900.0;
uniform float cloud_size = 5200.0;
uniform float thickness = 0.0075;

varying vec3 direction;

void vertex() {
	direction = VERTEX;
}

float density_at(vec3 place) {
	float level = (place.y - base_height) / (top_height - base_height);
	vec3 spot = vec3(place.x + drift.x, place.y * 1.4, place.z + drift.y) / cloud_size;
	float shape = textureLod(shape_noise, spot, 0.0).r;
	// Unten flach, oben rund auslaufend.
	float profile = smoothstep(0.0, 0.12, level) * (1.0 - smoothstep(0.35, 1.0, level));
	float body = shape - mix(0.70, 0.30, cover) - (1.0 - profile) * 0.32;
	if (body <= 0.0) {
		return 0.0;
	}
	// Feine Ballen an den Rändern.
	float curls = textureLod(shape_noise, spot * 5.3 + vec3(0.31, 0.17, 0.73), 0.0).r;
	return clamp(body * 4.5 - (1.0 - curls) * 0.55, 0.0, 1.0);
}

void fragment() {
	vec3 ray = normalize(direction);
	if (ray.y < 0.035) {
		discard;
	}
	float near = base_height / ray.y;
	float far = top_height / ray.y;
	float stride = (far - near) / float(steps);
	// Versetzter Anfang pro Bildpunkt und Bild statt sichtbarer Schichten; TAA oder FSR glätten das Rauschen.
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy + 5.588238 * mod(floor(TIME * 60.0), 64.0), vec2(0.06711056, 0.00583715))));
	float travelled = near + stride * grain;
	float towards = dot(ray, sun_direction);
	// Licht wird in Wolken vor allem nach vorne gestreut: heller Rand rund um die Sonne.
	float forward = 0.55 + 0.45 * towards * towards + 1.6 * pow(max(towards, 0.0), 12.0);
	float passes = 1.0;
	vec3 light = vec3(0.0);
	for (int i = 0; i < steps; i++) {
		vec3 place = ray * travelled;
		float density = density_at(place);
		if (density > 0.0) {
			float shade = density_at(place + sun_direction * 110.0) * 110.0 + density_at(place + sun_direction * 300.0) * 220.0;
			float sun = max(exp(-shade * thickness), 0.35 * exp(-shade * thickness * 0.25));
			float level = clamp((place.y - base_height) / (top_height - base_height), 0.0, 1.0);
			vec3 here = sun_color * sun * forward + sky_color * mix(0.35, 0.8, level);
			float kept = exp(-density * min(stride, 160.0) * thickness);
			light += here * passes * (1.0 - kept);
			passes *= kept;
			if (passes < 0.02) {
				break;
			}
		}
		travelled += stride;
	}
	float filled = 1.0 - passes;
	if (filled < 0.004) {
		discard;
	}
	float away = smoothstep(0.30, 0.04, ray.y);
	ALBEDO = mix(light / filled, haze_color, away * 0.75);
	ALPHA = filled * smoothstep(0.035, 0.11, ray.y);
}
