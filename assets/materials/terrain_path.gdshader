// Boden-Shader für Wege: wie das Gelände, dazu ausgefranste Ränder, runde Enden, Fahrspuren und Gras in der Mitte.
// Der Inhalt steht in terrain.gdshaderinc (Abschnitte mit TERRAIN_PATH).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#define TERRAIN_PATH
#include "res://assets/materials/terrain.gdshaderinc"
