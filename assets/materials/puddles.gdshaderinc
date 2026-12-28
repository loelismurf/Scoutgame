// Pfützen auf nassem Boden, gemeinsam für Gelände (terrain.gdshaderinc) und Pflaster (surface.gdshader).
// Stärke: wet_gloss (Grafikprofil, setzt Graphics). 0 = keine Pfützen, nur dunkler Boden wie bisher.

global uniform float wet_gloss;

#include "res://assets/materials/world_pattern.gdshaderinc"

float puddle_hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

// Weiche Flecken von «size» Metern.
float puddle_noise(vec2 place, float size) {
	float around = PATTERN_METERS * per_meter(size);  // nach so vielen Flecken beginnt das Muster von vorn
	vec2 spot = place * per_meter(size);
	vec2 cell = mod(floor(spot), around);
	vec2 next = mod(cell + 1.0, around);
	vec2 part = smoothstep(0.0, 1.0, fract(spot));
	return mix(mix(puddle_hash(cell), puddle_hash(vec2(next.x, cell.y)), part.x),
			mix(puddle_hash(vec2(cell.x, next.y)), puddle_hash(next), part.x), part.y);
}

// Anteil Pfütze (0–1) an dieser Stelle der Welt. «up» = wie flach der Boden liegt (y der Normalen).
// Je nasser die Welt, desto grösser werden sie.
float puddle_share(vec2 place, float up, float wet) {
	if (wet * wet_gloss <= 0.01 || up < 0.94) {
		return 0.0;
	}
	float hollow = puddle_noise(place, 2.6) * 0.65 + puddle_noise(place, 0.9) * 0.25 + puddle_noise(place, 0.3) * 0.10;
	float level = mix(0.95, 0.55, wet);
	return smoothstep(level, level + 0.07, hollow) * smoothstep(0.94, 0.985, up) * wet_gloss;
}
