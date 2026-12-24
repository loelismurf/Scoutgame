// Flache Zeichen am Boden (GroundMarks): Spuren, die verblassen, und Ringe, die grösser werden.
// INSTANCE_CUSTOM: Bild in der Textur, Entstehungszeit, Lebensdauer in Sekunden (0 = bleibt), Deckkraft.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

global uniform vec4 daylight : source_color;
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform ivec2 frames = ivec2(1, 1);
// Uhr von GroundMarks in Sekunden.
uniform float now = 0.0;
// Grösse am Anfang (Anteil der vollen Grösse); 1 = wächst nicht.
uniform float start_size : hint_range(0.0, 1.0) = 1.0;
// Ab diesem Anteil des Lebens verblasst das Zeichen.
uniform float fade_from : hint_range(0.0, 1.0) = 0.6;
// So weit zur Kamera hin gezeichnet (Meter). Muss etwas mehr sein als bei den Wegen (WorldData.path_view_offset).
uniform float view_offset = 0.38;

varying float strength;

void vertex() {
	float life = INSTANCE_CUSTOM.z;
	float age = life > 0.0 ? clamp((now - INSTANCE_CUSTOM.y) / life, 0.0, 1.0) : 0.0;
	VERTEX *= mix(start_size, 1.0, sqrt(age)) * (life > 0.0 && age >= 1.0 ? 0.0 : 1.0);
	strength = INSTANCE_CUSTOM.w * (life > 0.0 ? 1.0 - smoothstep(fade_from, 1.0, age) : 1.0);
	int frame = int(INSTANCE_CUSTOM.x + 0.5);
	// Die Stelle im Bild bleibt gleich, nur die Tiefe ändert sich (gleich wie im Boden-Shader).
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float far = length(seen);
	seen -= seen / max(far, 0.001) * min(view_offset + 0.01 * far, far * 0.5);
	POSITION = PROJECTION_MATRIX * vec4(seen, 1.0);
	UV = (UV + vec2(float(frame % frames.x), float(frame / frames.x))) / vec2(frames);
}

void fragment() {
	vec4 painted = texture(picture, UV);
	ALBEDO = painted.rgb * daylight.rgb;
	ALPHA = painted.a * strength;
}
