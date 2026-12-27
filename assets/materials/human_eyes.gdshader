// Augen aller Menschen. Die Deckkraft im Bild sagt, wo die Iris ist; dort gilt die gewählte Augenfarbe.
// Der Augapfel wird gegen das Oberlid hin dunkler, sonst leuchten die Augen im Schatten der Lider.
shader_type spatial;

uniform sampler2D eye_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
/** Augenfarbe; Deckkraft 0 = braun. */
uniform vec4 eye_color : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float iris_gain : hint_range(0.0, 20.0) = 7.0;

const vec3 BROWN = vec3(0.19, 0.085, 0.032);

varying vec3 up_view;

void vertex() {
	up_view = normalize(MODELVIEW_NORMAL_MATRIX * vec3(0.0, 1.0, 0.0));
}

void fragment() {
	vec4 stored = texture(eye_texture, UV);
	float light = dot(stored.rgb, vec3(0.3, 0.59, 0.11));
	vec3 iris = mix(BROWN, eye_color.rgb, eye_color.a);
	vec3 color = mix(stored.rgb, iris * min(light * iris_gain, 1.4), stored.a);
	float lid = smoothstep(0.05, 0.75, dot(NORMAL, up_view));
	ALBEDO = color * mix(0.82, 0.30, lid);
	ROUGHNESS = 0.06;
	SPECULAR = 0.55;
}
