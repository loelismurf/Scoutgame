// Muster, die sich nach der Lage in der Welt richten (Bodenkacheln, Pfützen, Wellen, Wiegen im Wind).
// Geht jemand sehr weit, rückt die ganze Szene um ein Vielfaches von 4096 m zurück (WorldPosition.STEP). Damit dabei kein Muster
// springt, muss jedes in diese Strecke ganzzahlig hineinpassen. Diese Funktionen runden dafür die Grösse; der Unterschied ist
// kleiner als ein Prozent. Gerechnet wird mit der Hälfte (2048 m), dann stimmt es auch für Muster in halber Grösse.

const float PATTERN_METERS = 2048.0;

// Wiederholungen pro Meter für eine Kachel dieser Grösse (Meter). Texturkoordinate = Ort * per_meter(Grösse).
float per_meter(float size) {
	return max(round(PATTERN_METERS / size), 1.0) / PATTERN_METERS;
}

// Dasselbe für eine gedrehte Kachel. «turn» = Cosinus und Sinus des Winkels.
vec2 per_meter_turned(float size, vec2 turn) {
	return round(PATTERN_METERS / size * turn) / PATTERN_METERS;
}

// Dreht einen Punkt mit dem Ergebnis von per_meter_turned.
vec2 turn_point(vec2 point, vec2 turn) {
	return vec2(point.x * turn.x - point.y * turn.y, point.x * turn.y + point.y * turn.x);
}

// Kreisfrequenz einer Sinuswelle über den Ort, z. B. sin(ort.x * whole_wave(0.35)).
float whole_wave(float frequency) {
	return round(frequency * PATTERN_METERS / TAU) * TAU / PATTERN_METERS;
}

vec2 whole_waves(vec2 frequency) {
	return round(frequency * PATTERN_METERS / TAU) * TAU / PATTERN_METERS;
}

// Zufallszahl (0–1) für das Ding an diesem Ort. «fineness»: so viele verschiedene Plätze gibt es pro Meter.
float place_hash(vec2 place, float fineness) {
	vec2 cell = mod(round(place * fineness), PATTERN_METERS * fineness);
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}
