// Laub, Nadeln, Gras und Farn: ausgeschnittene Blätter (Alpha), von beiden Seiten sichtbar, mit Wind.
// Alle Pflanzen teilen sich den Atlas assets/textures/models/foliage_atlas.png.
//
// Vertex-Farbe aus Blender (tools/blender/lib/model_shapes.py):
//   Rot  = wie stark der Punkt im Wind schwingt (0 = fest am Stamm oder Boden, 1 = Blattspitze)
//   Grün = Helligkeit (innen in der Krone dunkler als aussen)
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.4;
// Licht, das durch die Blätter scheint (Gegenlicht).
uniform vec3 backlight_color : source_color = vec3(0.25, 0.32, 0.1);
uniform float wind_strength : hint_range(0.0, 1.0) = 0.12;  // Ausschlag in Metern
uniform float wind_speed : hint_range(0.0, 5.0) = 1.1;
// Farbunterschied zwischen einzelnen Pflanzen (0 = alle gleich).
uniform float variation : hint_range(0.0, 0.5) = 0.14;

varying float brightness;

void vertex() {
	vec3 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Zwei überlagerte Wellen: langsames Wiegen der ganzen Pflanze und schnelles Zittern der Blätter.
	float sway = sin(TIME * wind_speed + base.x * 0.35 + base.z * 0.27);
	float flutter = sin(TIME * wind_speed * 3.1 + world.x * 1.7 + world.z * 2.1 + world.y);
	vec3 offset = vec3(1.0, 0.0, 0.6) * (sway * 0.75 + flutter * 0.25) * wind_strength * COLOR.r;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * offset);
	float plant = fract(sin(dot(base.xz, vec2(12.9898, 78.233))) * 43758.5453);
	brightness = COLOR.g * (1.0 + (plant - 0.5) * 2.0 * variation);
}

void fragment() {
	vec4 color = texture(albedo_texture, UV);
	ALBEDO = color.rgb * tint * brightness;
	ALPHA = color.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_scissor;
	// Die Normalen zeigen aus der Krone heraus; Blattrückseiten sollen gleich hell sein wie Vorderseiten.
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.9;
	BACKLIGHT = backlight_color;
}
