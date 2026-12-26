// Fell, Hufe, Augen und Ohren der Pferde. Alles ist gerechnet, es gibt kein Bild: Farben je Rasse stehen in data/horses/*.tres.
//
// Das Modell (tools/blender/horse/horse_body.py) liefert:
//   UV.x   seitlicher Ort im Stehen (Meter + 0.5), beim Auge die Lage quer    UV.y   Teil: 0 Fell, 0.25 Huf, 0.5 Auge, 0.75 Ohr innen
//   UV2    Ort im Stehen: x = vorn, y = Höhe (Meter)
//   COLOR  rot = dunkle Beine, grün = nackte dunkle Haut, blau = Licht in Falten
shader_type spatial;

uniform vec3 coat_color : source_color = vec3(0.42, 0.22, 0.125);
uniform vec3 mane_color : source_color = vec3(0.09, 0.063, 0.051);
// Weisse Flecken (Schecke), Apfelung (Schimmel), Blesse und weisse Beine (Höhe in Metern).
uniform float patches : hint_range(0.0, 1.0) = 0.0;
uniform float dapples : hint_range(0.0, 1.0) = 0.0;
uniform float blaze : hint_range(0.0, 1.0) = 0.0;
uniform float socks : hint_range(0.0, 0.7) = 0.0;
// Schmutz an Beinen und Bauch (0 = geputzt).
uniform float dirt : hint_range(0.0, 1.0) = 0.0;

const vec3 WHITE_HAIR = vec3(0.74, 0.70, 0.64);
const vec3 SKIN_DARK = vec3(0.035, 0.029, 0.028);
const vec3 SKIN_PINK = vec3(0.50, 0.27, 0.23);
const vec3 HORN_DARK = vec3(0.060, 0.050, 0.043);
const vec3 HORN_LIGHT = vec3(0.36, 0.27, 0.17);
const vec3 MUD = vec3(0.13, 0.085, 0.05);

// Zufall aus ganzen Zahlen: an Zellgrenzen immer genau gleich, sonst entstehen harte Kanten.
float hash(vec2 p) {
	uvec2 cell = uvec2(ivec2(p) + 5000);
	uint mixed = cell.x * 374761393u + cell.y * 668265263u;
	mixed = (mixed ^ (mixed >> 13u)) * 1274126177u;
	return float((mixed ^ (mixed >> 16u)) & 65535u) / 65535.0;
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 at = fract(p);
	at = at * at * (3.0 - 2.0 * at);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), at.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), at.x), at.y);
}

// Abstand zum nächsten von zufällig im Raum verstreuten Punkten: Apfelung, die auch über den Rücken rund bleibt.
float dapple(vec3 p) {
	vec3 cell = floor(p);
	float best = 2.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 near = cell + vec3(float(x), float(y), float(z));
				vec2 key = near.xy + vec2(near.z * 57.0, near.z * 131.0);
				best = min(best, distance(p, near + 0.15 + 0.7 * vec3(hash(key), hash(key + 71.0), hash(key + 143.0))));
			}
		}
	}
	return best;
}

// Feine Haare: Rauschen, das in Wuchsrichtung lang gezogen ist. Weit weg verschwindet es, damit nichts flimmert.
float fur(vec2 place, vec2 way) {
	vec2 across = vec2(-way.y, way.x);
	vec2 p = vec2(dot(place, way) * 30.0, (dot(place, across) + noise(place * 9.0) * 0.02) * 300.0);
	float seen = 1.0 - smoothstep(0.35, 1.1, fwidth(p.y));
	return ((noise(p) * 0.6 + noise(p * vec2(1.7, 2.1) + 31.0) * 0.4) - 0.5) * seen;
}

void fragment() {
	float part = UV.y;
	vec3 rest = vec3(UV.x - 0.5, UV2.y, UV2.x);  // seitlich, hoch, vorn
	float shade = COLOR.b;
	vec3 color;
	float rough = 0.62;
	float shine = 0.35;
	if (part > 0.4 && part < 0.6) {
		// Auge: dunkelbraune Iris, liegende Pupille, aussen fast schwarz.
		vec2 at = vec2(UV.x - 0.5, COLOR.r - 0.5) / 0.4;
		float iris = smoothstep(0.98, 0.62, length(at));
		float pupil = smoothstep(1.05, 0.80, length(at * vec2(1.9, 4.0)));
		color = mix(vec3(0.012, 0.009, 0.008), vec3(0.040, 0.016, 0.006) * (0.7 + 0.6 * noise(at * 9.0)), iris);
		color = mix(color, vec3(0.004, 0.004, 0.007), pupil);
		rough = 0.04;
		shine = 0.75;
		CLEARCOAT = 1.0;
		CLEARCOAT_ROUGHNESS = 0.02;
	} else {
		// Wuchsrichtung: am Rumpf nach hinten unten, an den Beinen nach unten, am Kopf entlang der Nase.
		float on_head = smoothstep(0.80, 0.95, rest.z) * smoothstep(1.3, 1.45, rest.y);
		float on_leg = 1.0 - smoothstep(0.55, 0.9, rest.y);
		vec2 plane = vec2(rest.z, rest.y + abs(rest.x) * 0.9);
		float hairs = mix(mix(fur(plane, vec2(-0.86, -0.51)), fur(plane, vec2(0.0, -1.0)), on_leg), fur(plane, vec2(0.6, -0.8)), on_head);
		float mottled = noise(plane * 3.1 + 9.0) * 0.6 + noise(plane * 8.0) * 0.4;

		vec3 coat = coat_color * (0.78 + 0.22 * mottled);
		coat *= mix(1.10, 0.86, smoothstep(1.25, 1.55, rest.y) * (1.0 - on_head));     // Rücken dunkler, Bauch und Flanken heller
		coat = mix(coat, coat * vec3(1.16, 1.10, 1.02), smoothstep(1.15, 0.85, rest.y) * smoothstep(0.55, 0.85, rest.y));
		float mane_light = dot(mane_color, vec3(0.33));
		float coat_light = dot(coat_color, vec3(0.33));
		vec3 point_color = mane_light < coat_light ? mix(mane_color, coat_color, 0.12) : mix(coat_color, mane_color, 0.35);
		float points = COLOR.r * (0.85 + 0.3 * (mottled - 0.5));
		coat = mix(coat, point_color, clamp(points, 0.0, 1.0) * 0.92);

		if (dapples > 0.0) {
			float ring = smoothstep(0.22, 0.62, dapple(rest * 16.0 + noise(plane * 6.0) * 0.6));
			float where = smoothstep(0.75, 1.0, rest.y) * (1.0 - on_head) * (0.45 + 0.55 * noise(plane * 2.0));
			coat *= 1.0 - dapples * where * ring * 0.55;
		}
		float spots = 0.0;
		if (patches > 0.0) {
			vec2 spot_place = vec2(rest.z, rest.y) + vec2(0.0, rest.x * 0.5);
			float edge = noise(spot_place * 2.3 + 3.7) * 0.80 + noise(spot_place * 9.0) * 0.14 + noise(spot_place * 60.0) * 0.06;
			spots = smoothstep(0.475, 0.50, edge + patches * 0.35 - 0.17 + (1.0 - smoothstep(0.5, 0.75, rest.y)) * 0.4);
		}
		// Blesse: ein weisser Streifen auf dem Nasenrücken, oben als Stern breiter, mit ausgefransten Rändern.
		float along = clamp((rest.z - 1.00) / 0.33, -0.2, 1.2);
		float ridge = rest.y - mix(1.925, 1.50, along);
		float wide = mix(0.034, 0.017, smoothstep(0.0, 0.35, along)) + 0.012 * smoothstep(0.75, 1.0, along);
		float fray = (noise(vec2(rest.x * 260.0, rest.y * 34.0)) - 0.5) * 0.010 + (noise(vec2(along * 7.0, 3.0)) - 0.5) * 0.012;
		float stripe = smoothstep(wide + 0.004, wide - 0.004, abs(rest.x + fray * 0.4) + fray) * smoothstep(-0.055, -0.035, ridge) * smoothstep(-0.06, 0.0, along);
		float sock = smoothstep(0.012, -0.012, rest.y - socks - (noise(vec2(rest.x * 60.0, rest.z * 60.0)) - 0.5) * 0.06) * step(0.01, socks);
		float white = clamp(max(max(spots, sock), stripe * blaze), 0.0, 1.0);
		color = mix(coat, WHITE_HAIR * (0.93 + 0.14 * mottled), white);
		color *= 1.0 + hairs * 0.55;

		float skin = COLOR.g;
		vec3 bare = mix(SKIN_DARK, SKIN_PINK, white * 0.8);
		bare = mix(bare, bare * 1.8, 0.35 * noise(plane * 40.0));
		color = mix(color, bare, skin * (0.35 + 0.65 * smoothstep(0.25, 0.7, skin)));
		rough = mix(0.60 - hairs * 0.25, 0.50, skin);
		if (part > 0.15 && part < 0.35) {
			// Huf: feine Rillen rundum, unten heller abgenutzt.
			float rings = noise(vec2(rest.y * 420.0, 2.0)) * 0.5 + noise(vec2(rest.z * 260.0 + rest.x * 190.0, rest.y * 14.0)) * 0.5;
			color = mix(HORN_DARK, HORN_LIGHT, clamp(max(spots, sock), 0.0, 1.0) * 0.85) * (0.85 + 0.3 * rings);
			color *= mix(1.25, 0.95, smoothstep(0.0, 0.025, rest.y));
			rough = 0.45;
			shine = 0.45;
		} else if (part > 0.6) {
			color = mix(coat * 0.75, SKIN_DARK * 2.0, 0.55) * (0.9 + hairs);
		}
		color *= mix(0.42, 1.08, smoothstep(0.05, 0.95, shade));
		float mud = dirt * (0.35 + 0.65 * noise(plane * 14.0)) * (1.0 - smoothstep(0.35, 1.25, rest.y)) + dirt * 0.35 * noise(plane * 7.0);
		color = mix(color, MUD * (0.8 + 0.4 * noise(plane * 50.0)), clamp(mud, 0.0, 0.85));
		rough = mix(rough, 0.95, dirt);
		RIM = 0.10 * (1.0 - dirt);
		RIM_TINT = 0.7;
	}
	ALBEDO = color;
	ROUGHNESS = rough;
	SPECULAR = shine;
	AO = mix(0.5, 1.0, shade);
}
