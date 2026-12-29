// Tiere: Fell, Federn, nackte Haut und Augen. Die Farbe ist gerechnet (tools/blender/animals/coats.py), nicht gemalt.
//
// Das Modell (tools/blender/lib/animal.py) liefert:
//   albedo_texture  Farbe; Alpha 1 = Fell oder Federn, 0 = nackte Haut, Horn, Huf, Schnabel
//   COLOR           rot = Länge der Haare (0.5 = normal), grün = Auge, blau = Licht in Falten
//   UV2             Wuchsrichtung der Haare, quer und längs zur Textur
// Einzelne Haare aus der Nähe: animal_fur.gdshader.
shader_type spatial;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic;
uniform float relief : hint_range(0.0, 2.0) = 1.0;
uniform float hair_roughness : hint_range(0.0, 1.0) = 0.72;
uniform float skin_roughness : hint_range(0.0, 1.0) = 0.42;
group_uniforms Fell;
/** Länge der Haare. 0 = keine einzelnen Haare (Vögel). Liest animal_fur.gd. */
uniform float fur_length : hint_range(0.0, 0.1, 0.001) = 0.0;
/** So viele Haare liegen auf der Breite der Textur. */
uniform float strands_per_uv = 1200.0;
group_uniforms Wolle;
/** 0 = volle Wolle, 1 = frisch geschoren. Setzt animal_stand.gd, zusammen mit der Form «Shorn» des Modells. */
instance uniform float shorn : hint_range(0.0, 1.0) = 0.0;

varying float cut;

void vertex() {
	cut = shorn * smoothstep(0.25, 0.45, COLOR.r) * (1.0 - step(0.5, COLOR.g));
}

void fragment() {
	vec4 coat = texture(albedo_texture, UV);
	float eye = step(0.5, COLOR.g);
	float shade = COLOR.b;
	// Unter der Wolle ist das Schaf sauber, heller und fast glatt.
	coat.rgb = mix(coat.rgb, mix(vec3(dot(coat.rgb, vec3(0.333))), vec3(0.80, 0.68, 0.60), 0.7), cut * 0.75);
	ALBEDO = coat.rgb * mix(0.55, 1.0, shade);
	NORMAL_MAP = texture(normal_texture, UV).xyz;
	NORMAL_MAP_DEPTH = relief * (1.0 - eye) * (1.0 - 0.85 * cut);
	ROUGHNESS = mix(mix(skin_roughness, hair_roughness, coat.a), 0.03, eye);
	SPECULAR = mix(mix(0.45, 0.28, coat.a), 0.6, eye);
	CLEARCOAT = eye;
	CLEARCOAT_ROUGHNESS = 0.02;
	RIM = 0.16 * coat.a;        // Licht, das am Rand durch die Haare scheint
	RIM_TINT = 0.6;
	AO = mix(0.6, 1.0, shade);
}
