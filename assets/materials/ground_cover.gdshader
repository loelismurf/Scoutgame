// Kleinkram am Boden (Gras, Klee, Blümchen, Kiesel, Zweige, Laub) rund um die Kamera.
//
// Das Skript GroundCover gibt pro Fleck nur die Stücke her, die dort wachsen. Hier, auf der Grafikkarte, bekommt jedes seine Höhe
// aus der Höhenkarte der Zone und verschwindet, wo ein neues Haus steht, Schnee liegt oder die Kamera zu weit weg ist.
//   INSTANCE_CUSTOM = vier Zufallszahlen pro Stück; UV: x = Höhe im Halm (0 Boden, 1 Spitze), y = Blüte
//   cover_map: Rot = Wiese, Grün = Wald, Blau = steinig, Alpha = ungemäht (Skript GroundCover)
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D height_map : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D cover_map : filter_linear, repeat_disable, hint_default_black;
uniform vec2 zone_origin;
uniform float zone_size = 256.0;
// Wie gern das Stück wo liegt (Wiese, Wald, steinig).
uniform vec3 likes = vec3(1.0, 0.0, 0.0);
uniform float patchiness = 0.0;
uniform float reach = 30.0;
// Wie früh es mit der Entfernung dünner wird (Grafikprofil: cover_thinning). Gleiche Formel wie GroundCover.share_at.
uniform float thinning = 0.0;
uniform float grows_tall = 0.0;
uniform float sway = 0.0;
uniform vec3 color_a : source_color = vec3(0.3, 0.45, 0.15);
uniform vec3 color_b : source_color = vec3(0.45, 0.55, 0.2);
uniform vec3 petals[4] : source_color;
// Ab dieser Höhe ist das Gras trocken (wie WorldData.high_ground_height).
uniform float dry_height = 35.0;
uniform vec3 dry_color : source_color = vec3(0.62, 0.58, 0.3);
uniform float snow_height = 110.0;
// Dieselben Flecken wie im Boden-Shader, damit Gras und Boden zusammenpassen.
uniform sampler2D macro_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float macro_size = 90.0;
uniform float macro_strength = 0.25;
// Figuren, vor denen sich das Gras biegt (Ort, Umkreis) und Gebäude, in denen nichts wächst (x, z, Umkreis).
uniform vec4 walkers[4];
uniform vec4 blockers[16];
uniform int blocker_count = 0;

// Feine Struktur auf Halmen, Kieseln und Laub direkt vor der Kamera (Reichweite aus dem Grafikprofil).
uniform sampler2D detail_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
global uniform float near_detail_reach;
global uniform float leaf_glow;
#include "res://assets/materials/natural_tones.gdshaderinc"
#include "res://assets/materials/world_pattern.gdshaderinc"

varying float across;
varying vec2 fine_uv;
varying vec3 tint;
varying vec3 soft_normal;

void vertex() {
	vec3 spot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 cells = vec2(textureSize(height_map, 0));
	vec2 uv = (spot.xz - zone_origin) / zone_size;
	// Weiter weg stehen weniger Stücke; die letzten schrumpfen weich weg. Was ganz fehlt, kostet hier nichts mehr.
	float far = distance(spot.xz, CAMERA_POSITION_WORLD.xz) / reach;
	float room = 1.0 - smoothstep(0.55, 1.0, far + (INSTANCE_CUSTOM.y - 0.5) * 0.35 + INSTANCE_CUSTOM.y * thinning * 0.5);
	vec4 cover = textureLod(cover_map, uv, 0.0);
	float amount = dot(cover.rgb, likes);
	if (room <= 0.0 || amount <= INSTANCE_CUSTOM.x * 0.95) {
		VERTEX = vec3(0.0);
	} else {
		spot.y = textureLod(height_map, (uv * (cells - 1.0) + 0.5) / cells, 0.0).r;
		float patches = textureLod(macro_noise, spot.xz * per_meter(23.0), 0.0).r;
		amount *= mix(1.0, smoothstep(0.45, 0.62, patches), patchiness);
		amount *= 1.0 - smoothstep(snow_height - 8.0, snow_height, spot.y);
		for (int i = 0; i < blocker_count; i++) {
			amount *= smoothstep(blockers[i].z - 0.3, blockers[i].z + 0.3, distance(spot.xz, blockers[i].xy));
		}
		float grown = smoothstep(0.0, 0.18, amount - INSTANCE_CUSTOM.x * 0.95) * room;

		mat3 turn = mat3(MODEL_MATRIX);
		vec3 local = turn * VERTEX * grown;
		across = UV2.x;
		fine_uv = VERTEX.xz * 4.0 + vec2(VERTEX.y * 0.9, VERTEX.y * 0.4) + INSTANCE_CUSTOM.xy;
		float meadow = cover.a * smoothstep(0.3, 0.7, patches);
		local.y *= 1.0 + grows_tall * meadow;
		float tip = UV.x;
		if (sway > 0.0) {
			float wave = sin(TIME * 1.3 + dot(spot.xz, whole_waves(vec2(0.35, 0.27)))) + 0.4 * sin(TIME * 3.7 + dot(spot.xz, whole_waves(vec2(1.9, 1.3))));
			local.xz += vec2(1.0, 0.6) * wave * sway * 0.35 * tip * tip * grown;
			for (int i = 0; i < 4; i++) {
				vec2 away = spot.xz - walkers[i].xz;
				float close = (1.0 - smoothstep(0.15, walkers[i].w, length(away))) * step(0.01, walkers[i].w);
				close *= 1.0 - smoothstep(0.5, 1.2, abs(spot.y - walkers[i].y));
				local.xz += normalize(away + 0.001) * close * 0.28 * tip;
				local.y *= 1.0 - close * 0.65;
			}
		}
		VERTEX = (inverse(MODEL_MATRIX) * vec4(spot + local, 1.0)).xyz;
		// Beleuchtet wie der Boden darunter, sonst flimmern die Halme.
		soft_normal = (VIEW_MATRIX * vec4(normalize(mix(vec3(0.0, 1.0, 0.0), normalize(turn * NORMAL), 0.25)), 0.0)).xyz;

		vec3 color = mix(color_a, color_b, INSTANCE_CUSTOM.z);
		color = mix(color, dry_color, likes.r * 0.8 * smoothstep(dry_height - 6.0, dry_height + 6.0, spot.y) * step(0.001, sway));
		float macro = textureLod(macro_noise, spot.xz * per_meter(macro_size), 0.0).r;
		color *= mix(1.0 - macro_strength, 1.0 + macro_strength, macro);
		color *= mix(0.62, 1.12, tip);  // am Boden dunkler
		tint = mix(natural_tones(color), petals[int(INSTANCE_CUSTOM.w * 3.99)], UV.y);
	}
}

void fragment() {
	vec3 color = tint;
	vec2 fine_dx = dFdx(fine_uv);
	vec2 fine_dy = dFdy(fine_uv);
	float away = length(VERTEX);
	if (away < near_detail_reach) {
		float near = 1.0 - smoothstep(near_detail_reach * 0.4, near_detail_reach, away);
		float fine = textureGrad(detail_texture, fine_uv, fine_dx, fine_dy).b - 0.5;
		// Halm: helle Rippe in der Mitte, dunklere Ränder. Bei Kieseln und Laub ist across = 0, dort wirkt nur die Struktur.
		float edge = min(abs(across), 1.0);  // am Rand rechnet MSAA über die Kante hinaus
		color *= 1.0 + near * (fine * 0.7 - 0.28 * edge * edge + 0.14 * (1.0 - smoothstep(0.0, 0.22, edge)) * step(0.001, edge));
	}
	ALBEDO = color;
	ROUGHNESS = 0.95;
	BACKLIGHT = color * (0.25 + 0.5 * leaf_glow);
	NORMAL = normalize(soft_normal);  // beide Seiten eines Halms gleich hell
}
