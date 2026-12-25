// Boden-Shader für das Gelände und alles, was in den Boden übergeht. Der Inhalt steht in terrain.gdshaderinc.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://assets/materials/terrain.gdshaderinc"
