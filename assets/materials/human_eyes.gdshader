// Augen aller Menschen. Die Deckkraft im Bild sagt, wo die Iris ist; dort gilt die gewählte Augenfarbe.
// Über der Iris wölbt sich die klare Hornhaut: Sie spiegelt mehr, und die Iris liegt sichtbar dahinter in der Tiefe.
// Der Augapfel wird gegen das Oberlid hin dunkler, sonst leuchten die Augen im Schatten der Lider.
shader_type spatial;

uniform sampler2D eye_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
/** Augenfarbe; Deckkraft 0 = braun. Dorfleute haben sie als Eckenfarbe (weiss = braun). */
uniform vec4 eye_color : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float iris_gain : hint_range(0.0, 20.0) = 15.0;
/** Wie tief die Iris hinter der Hornhaut liegt (Anteil des Iris-Radius). */
uniform float depth : hint_range(0.0, 1.0) = 0.35;
/** Wölbung der Hornhaut. */
uniform float bulge : hint_range(0.0, 1.0) = 0.32;

const vec3 BROWN = vec3(0.19, 0.085, 0.032);
/** Mitte der beiden Iris im Bild und ihr Radius. */
const vec2 IRIS_A = vec2(0.706, 0.298);
const vec2 IRIS_B = vec2(0.291, 0.706);
const float IRIS_RADIUS = 0.115;

varying vec3 up_view;

void vertex() {
	up_view = normalize(MODELVIEW_NORMAL_MATRIX * vec3(0.0, 1.0, 0.0));
}

void fragment() {
	vec2 middle = distance(UV, IRIS_A) < distance(UV, IRIS_B) ? IRIS_A : IRIS_B;
	vec2 place = (UV - middle) / IRIS_RADIUS;
	float far = length(place);
	float cornea = 1.0 - smoothstep(0.85, 1.15, far);
	float lid = smoothstep(0.05, 0.75, dot(NORMAL, up_view));
	// Blick von der Seite: Die Iris verschiebt sich hinter der Hornhaut.
	vec2 tilt = vec2(dot(VIEW, TANGENT), -dot(VIEW, BINORMAL));
	float inside = 1.0 - smoothstep(0.55, 1.0, far);
	vec4 stored = texture(eye_texture, UV - tilt * depth * inside * IRIS_RADIUS * 0.6);
	float light = dot(stored.rgb, vec3(0.3, 0.59, 0.11));
	vec3 iris = mix(BROWN, eye_color.rgb, eye_color.a);
	iris = min(COLOR.r, min(COLOR.g, COLOR.b)) < 0.95 ? COLOR.rgb : iris;
	// Fasern: innen heller, aussen der dunkle Rand
	vec3 fibres = iris * min(light * iris_gain, 1.9) * mix(1.25, 0.75, smoothstep(0.35, 0.9, far));
	vec3 color = mix(stored.rgb * vec3(0.92, 0.88, 0.86), fibres, stored.a);
	color *= mix(1.0, 0.35, smoothstep(0.74, 0.98, far) * (1.0 - smoothstep(0.98, 1.22, far)));
	// Zu den Augenwinkeln hin rötlicher und dunkler
	color *= mix(vec3(1.0), vec3(0.80, 0.62, 0.58), smoothstep(1.35, 2.3, far));
	ALBEDO = color * mix(0.86, 0.26, lid);
	NORMAL = normalize(NORMAL + (TANGENT * place.x - BINORMAL * place.y) * bulge * cornea);
	ROUGHNESS = mix(0.16, 0.03, cornea);
	SPECULAR = 0.5;
}
