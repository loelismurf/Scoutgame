// Wasser in Brunnen und Trögen, auch der Strahl aus dem Rohr: waagrechte Flächen kräuseln sich, an steilen läuft das
// Muster nach unten. Rechnet mit Welt-Koordinaten, das Modell braucht keine besonderen UVs.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D ripple_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 water_color : source_color = vec3(0.10, 0.30, 0.34);
uniform vec3 foam_color : source_color = vec3(0.80, 0.90, 0.92);
uniform float ripple_strength : hint_range(0.0, 1.0) = 0.22;

varying vec3 world_position;
varying float steep;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	steep = 1.0 - abs(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y);
}

void fragment() {
	vec2 a = texture(ripple_normal, world_position.xz / 1.1 + vec2(0.05, 0.03) * TIME).xy;
	vec2 b = texture(ripple_normal, world_position.zx / 0.6 - vec2(0.04, 0.07) * TIME).xy;
	vec2 slope = (a + b - 1.0) * ripple_strength;
	float run = texture(ripple_normal, vec2((world_position.x + world_position.z) * 3.0, world_position.y * 0.9 + TIME * 1.6)).x;
	float jet = smoothstep(0.5, 0.9, steep);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz * (1.0 - jet));
	ALBEDO = mix(water_color, foam_color, jet * smoothstep(0.42, 0.62, run) * 0.8 + jet * 0.25);
	ROUGHNESS = mix(0.06, 0.25, jet);
}
