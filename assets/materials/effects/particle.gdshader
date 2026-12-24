// Gemaltes Partikelbild (Rauch, Staub, Blätter, Funken …), das immer zur Kamera schaut. Farbe und Drehung kommen vom
// Partikelsystem. Bilder ohne eigenes Leuchten werden mit dem Tageslicht (SkyController) dunkler.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

global uniform vec4 daylight : source_color;
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
// So viele Bilder liegen nebeneinander in der Textur; jedes Partikel nimmt eines davon.
uniform int frames : hint_range(1, 8) = 1;
// 0 = leuchtet selbst (Funken), 1 = nur so hell wie der Tag.
uniform float daylight_share : hint_range(0.0, 1.0) = 1.0;
uniform float energy : hint_range(0.0, 8.0) = 1.0;
// Blätter kippen beim Fallen (Umdrehungen pro Leben, 0 = gar nicht).
uniform float tumble : hint_range(0.0, 10.0) = 0.0;

void vertex() {
	float turn = INSTANCE_CUSTOM.x;
	float tilt = tumble > 0.0 ? cos((INSTANCE_CUSTOM.y * tumble + INSTANCE_CUSTOM.z) * TAU) : 1.0;
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz) * tilt, length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	mat4 turned = mat4(vec4(cos(turn), -sin(turn), 0.0, 0.0), vec4(sin(turn), cos(turn), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	mat4 scaled = mat4(vec4(size.x, 0.0, 0.0, 0.0), vec4(0.0, size.y, 0.0, 0.0), vec4(0.0, 0.0, size.z, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * facing * turned * scaled;
	UV.x = (UV.x + floor(clamp(INSTANCE_CUSTOM.z, 0.0, 0.999) * float(frames))) / float(frames);
}

void fragment() {
	vec4 painted = texture(picture, UV);
	ALBEDO = painted.rgb * COLOR.rgb * mix(vec3(1.0), daylight.rgb, daylight_share) * energy;
	ALPHA = painted.a * COLOR.a;
}
