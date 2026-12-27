// Rand der ausgeschnittenen Blätter, gemeinsam für foliage.gdshader und far_tree.gdshader (E-123).
//
// Fest ausgeschnitten (ab «Hoch»): Verdeckte Blätter kosten fast nichts. Der Rand ist zackig, bis FSR 2 oder TAA ihn glätten.
// Weich (SMOOTH_EDGES): Mit MSAA glättet «alpha_to_coverage» den Rand. Ohne MSAA zeichnet Godot die Blätter dann als durchsichtig,
// eines hinter dem anderen und jedes voll berechnet. Das ist langsam, sieht aber ohne FSR 2 und TAA und bei gemalten Pflanzen besser aus.
// Welche Art gilt, wählt Graphics._apply_leaf_edges().

/** Wie weich der Rand ist (ALPHA_ANTIALIASING_EDGE). Um so viel rückt die feste Kante nach innen. */
const float LEAF_EDGE = 0.3;

/** Deckkraft für die feste Kante. Kleine Bilder ferner Blätter sind blasser; ohne Ausgleich würden ferne Kronen dünn (wie Godot bei weichem Rand). */
float solid_leaf(float alpha, vec2 texel_dx, vec2 texel_dy) {
	float mip = 0.5 * log2(max(dot(texel_dx, texel_dx), dot(texel_dy, texel_dy)));
	return alpha * (1.0 + max(mip, 0.0) * 0.25) - LEAF_EDGE;
}
