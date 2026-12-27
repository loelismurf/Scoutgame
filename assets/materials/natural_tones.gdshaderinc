// Natürliche Farben (Grafikprofil: natural_colors). Die gemalten Texturen sind bunter und heller als echte Wiesen, Hölzer und Ziegel.
// 0 = wie gemalt (Mittel und tiefer), 1 = wie auf einem Foto. Benutzt von Boden, Gras, Holz, Stein und Wasser.
global uniform float natural_colors;

vec3 natural_tones(vec3 color) {
	float grey = dot(color, vec3(0.30, 0.59, 0.11));
	// Kräftige Farben verlieren mehr als matte, sonst würde alles grau.
	float high = max(color.r, max(color.g, color.b));
	float vivid = (high - min(color.r, min(color.g, color.b))) / max(high, 0.001);
	vec3 calm = mix(color, vec3(grey) * vec3(1.03, 1.0, 0.92), 0.20 + 0.32 * vivid) * 0.86;
	return mix(color, calm, natural_colors);
}

/** Für Laub und Farne: dämpft nur das grelle Grün, Blüten und Rinde bleiben. */
vec3 natural_leaves(vec3 color) {
	float green = smoothstep(0.02, 0.25, (color.g - max(color.r, color.b)) / max(color.g, 0.001));
	return mix(color, natural_tones(color) * vec3(1.05, 1.0, 1.0), green);
}
