// Brillengläser der Spielfigur: färbt, was dahinter liegt (wie echtes getöntes Glas). Farbe = lens_color (setzt PlayerVisual),
// Deckkraft = wie dunkel. Die Augen sieht man bei jeder Farbe: Mindestens «clearest» des Lichts kommt durch.
// Den Glanz macht player_lens_shine.gdshader als zweiter Durchgang.
shader_type spatial;
render_mode blend_mul, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 lens_color : source_color = vec4(0.85, 0.92, 0.95, 0.12);
uniform float clearest : hint_range(0.0, 1.0) = 0.22;
/** Verlauf: unten ist das Glas so viel heller als oben. */
uniform float gradient : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	float amount = lens_color.a * (1.0 - gradient * UV.y);
	ALBEDO = max(mix(vec3(1.0), lens_color.rgb, amount), vec3(clearest));
}
