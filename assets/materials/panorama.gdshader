// Bergpanorama am Horizont: ein bemaltes Band weit hinter der Welt. Farbe und Dunst kommen vom SkyController, damit die
// Berge zu Tageszeit und Wetter passen. Kein Licht, kein Nebel (der Dunst ist eingerechnet).
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D mountains : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 haze_color : source_color = vec3(0.86, 0.82, 0.74);
uniform vec3 light_color : source_color = vec3(1.0);
uniform float haze : hint_range(0.0, 1.0) = 0.4;
// Unterer Teil des Bildes, der ganz im Dunst verschwindet (dort schliesst das echte Gelände an).
uniform float ground_haze : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	vec4 painted = texture(mountains, UV);
	float low = smoothstep(1.0 - ground_haze, 1.0, UV.y);
	ALBEDO = mix(painted.rgb * light_color, haze_color, max(haze, low));
	ALPHA = painted.a;
}
