# Bergpanorama am Horizont (E-051): ein bemalter Ring rund um die Kamera, weit hinter dem echten Gelände. Er wandert
# waagrecht mit der Kamera mit, darum kommt man den Bergen nie näher; steigt man auf einen Hügel, sinken sie wie echte Berge.
# Farbe und Dunst stellt der SkyController ein (update_look).
class_name MountainPanorama
extends MeshInstance3D

## Schritte pro Bild (mehr = runder).
const SEGMENTS_PER_IMAGE: int = 16

## So weit weg steht der Ring (kleiner als die Sichtweite der Kamera von 4000 m).
@export_range(1000.0, 3800.0, 10.0, "suffix:m") var radius: float = 3200.0
## Höhe des ganzen Bildes in Metern.
@export_range(100.0, 3000.0, 10.0, "suffix:m") var height: float = 980.0
## So tief liegt der untere Bildrand (der grüne Vordergrund steckt hinter dem Gelände).
@export_range(-2000.0, 0.0, 10.0, "suffix:m") var bottom: float = -430.0
## So oft steht das Bild im Kreis. Gerade Zahl: Jedes zweite ist gespiegelt, damit die Ränder zusammenpassen.
@export_range(2, 8, 2) var images: int = 4
## Dunst bei klarem Wetter, und wie stark der Nebel der Grafikstufe und des Wetters dazu kommt.
@export_range(0.0, 1.0, 0.01) var base_haze: float = 0.22
@export_range(0.0, 200.0, 1.0) var haze_per_fog: float = 70.0


func _ready() -> void:
	mesh = _build_ring()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		global_position = Vector3(camera.global_position.x, 0.0, camera.global_position.z)


## Farben nach Tageszeit und Wetter: Himmelsfarbe am Horizont, Helligkeit (0 = Nacht, 1 = Tag) und Nebeldichte.
func update_look(horizon: Color, daylight: float, fog_density: float) -> void:
	var material: ShaderMaterial = material_override as ShaderMaterial
	material.set_shader_parameter(&"haze_color", horizon)
	material.set_shader_parameter(&"light_color", Color(0.10, 0.13, 0.22).lerp(Color.WHITE, daylight))
	material.set_shader_parameter(&"haze", clampf(base_haze + fog_density * haze_per_fog, 0.0, 0.92))


func _build_ring() -> ArrayMesh:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var count: int = images * SEGMENTS_PER_IMAGE
	for i: int in count + 1:
		var along: float = float(i) / SEGMENTS_PER_IMAGE
		var u: float = pingpong(along, 1.0)
		var angle: float = float(i) / count * TAU
		var side: Vector3 = Vector3(sin(angle), 0.0, -cos(angle)) * radius
		surface.set_uv(Vector2(u, 0.0))
		surface.add_vertex(side + Vector3.UP * (bottom + height))
		surface.set_uv(Vector2(u, 1.0))
		surface.add_vertex(side + Vector3.UP * bottom)
	return surface.commit()
