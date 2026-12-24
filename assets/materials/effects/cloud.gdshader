// Wolken am Himmel (CloudLayer). INSTANCE_CUSTOM: ab welcher Bewölkung die Wolke da ist, gespiegelt (0/1), Helligkeit.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 light_color : source_color = vec3(1.0);
uniform vec3 haze_color : source_color = vec3(0.86, 0.82, 0.74);
// Bewölkung von 0 (klar) bis 1 (zugezogen).
uniform float cover : hint_range(0.0, 1.0) = 0.3;
uniform float haze : hint_range(0.0, 1.0) = 0.3;

varying float strength;
varying float brightness;

void vertex() {
	strength = smoothstep(INSTANCE_CUSTOM.x - 0.12, INSTANCE_CUSTOM.x + 0.12, cover);
	brightness = INSTANCE_CUSTOM.z;
	UV.x = mix(UV.x, 1.0 - UV.x, INSTANCE_CUSTOM.y);
}

void fragment() {
	vec4 painted = texture(picture, UV);
	ALBEDO = mix(painted.rgb * light_color * brightness, haze_color, haze);
	ALPHA = painted.a * strength * 0.92;
}
