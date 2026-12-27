// Bart: mehrere dünne Schichten über der Haut (lib/human.py, beard). Jede Schicht zeigt von jedem Haar einen Schnitt; nach aussen
// werden die Haare dünner und weniger. Eckenfarbe = Bartfarbe, ihre Deckkraft = Dichte dieser Schicht an dieser Stelle.
shader_type spatial;
render_mode diffuse_burley, cull_disabled;

/** Haare quer und längs über dem Hautbild (längs weniger = längere Haare). */
uniform vec2 hairs = vec2(2300.0, 620.0);

void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), COLOR.rgb * (1.0 / 12.92),
				lessThan(COLOR.rgb, vec3(0.04045)));
	}
}

float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 place = UV * hairs;
	place.x += sin(place.y * 0.9 + hash(vec2(floor(place.x * 0.25), 3.0)) * 6.0) * 0.35;      // leicht gewellt
	vec2 cell = floor(place);
	float tall = hash(cell);
	float round = 1.0 - abs(fract(place.x) - 0.5) * 1.3;
	// Weiter weg ist ein Haar kleiner als ein Bildpunkt: Dann zählt nur noch die Dichte.
	float blur = clamp(length(fwidth(place)) * 0.9 - 0.35, 0.0, 1.0);
	// Dort wechselt das Raster in jedem Bild, die Kantenglättung mittelt es zu einem weichen Schatten.
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy + 5.588238 * floor(mod(TIME * 60.0, 32.0)), vec2(0.06711056, 0.00583715))));
	ALPHA = step(1.0 - COLOR.a * mix(1.0, 0.75, blur), mix(tall * round, grain, blur));
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = COLOR.rgb * mix(0.75, 1.5, hash(cell + 17.0)) * mix(1.05, 0.85, COLOR.a);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.75;
	SPECULAR = 0.2;
	BACKLIGHT = COLOR.rgb * 0.15;
}
