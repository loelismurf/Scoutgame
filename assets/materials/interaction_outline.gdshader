// Umriss um das Objekt, das man gerade benutzen kann: Die Rückseiten des Netzes werden entlang der Normalen um ein paar
// Bildpunkte vergrössert gezeichnet, darum schaut rundherum ein heller Rand hervor. Farbe und Breite: interaction_outline.tres.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

uniform vec3 outline_color : source_color = vec3(1.0, 0.86, 0.45);
/** Breite des Rands in Bildpunkten. */
uniform float width : hint_range(0.0, 10.0) = 2.5;
/** So viele Meter liegt der Rand hinter dem Netz. Nur bei Menschen: Haare und Kleider liegen dort in dünnen Schichten übereinander,
 * sonst schiene der Rand überall dazwischen durch. */
uniform float behind : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	vec4 place = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec2 away = (PROJECTION_MATRIX * vec4(normalize(MODELVIEW_NORMAL_MATRIX * NORMAL), 0.0)).xy;
	place.xy += away / max(length(away), 0.0001) * width * 2.0 / VIEWPORT_SIZE * place.w;
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 deeper = PROJECTION_MATRIX * vec4(seen * (1.0 + behind / max(length(seen), 0.01)), 1.0);
	place.z = deeper.z / deeper.w * place.w;
	POSITION = place;
}

void fragment() {
	ALBEDO = outline_color;
}
