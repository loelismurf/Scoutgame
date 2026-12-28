# Lichtkegel der Lampe, die eine Figur in der Hand trägt. Er hängt am sichtbaren Körper («Visual») und zeigt dorthin, wohin die
# Figur schaut – nicht an der Hand, sonst würde das Licht bei jedem Schritt zittern. Werte: ItemData.beam (LightBeamData).
class_name HandLamp
extends SpotLight3D

const NODE_NAME: StringName = &"HandLamp"
## Vor der Linse, wenn die Figur die Lampe vor sich hält (Meter, Füsse = 0, nach vorn = −Z).
const LENS: Vector3 = Vector3(0.24, 1.12, -0.62)
## Ab dieser Entfernung zur Kamera wird das Licht ausgeblendet, und so weich (Meter).
const FADE_FROM: float = 60.0
const FADE_LENGTH: float = 20.0


## Schaltet die Lampe dieser Figur ein (item mit beam) oder aus (null). is_own: Nur die eigene Lampe wirft Schatten.
static func switch(visual: Node3D, item: ItemData, is_own: bool) -> void:
	var lamp := visual.get_node_or_null(NodePath(NODE_NAME)) as HandLamp
	if item == null or item.beam == null:
		if lamp != null:
			lamp.visible = false
		return
	if lamp == null:
		lamp = HandLamp.new()
		lamp.name = NODE_NAME
		visual.add_child(lamp)
	lamp._shine(item.beam, is_own)


static func is_on(visual: Node3D) -> bool:
	var lamp := visual.get_node_or_null(NodePath(NODE_NAME)) as HandLamp
	return lamp != null and lamp.visible


func _shine(beam: LightBeamData, is_own: bool) -> void:
	position = LENS
	rotation_degrees = Vector3(-beam.tilt, 0.0, 0.0)
	light_color = beam.color
	light_energy = beam.energy
	spot_range = beam.reach
	spot_angle = beam.angle
	spot_angle_attenuation = beam.softness
	shadow_enabled = is_own and beam.has_shadows and Graphics.current_profile().shadows_enabled
	distance_fade_enabled = true
	distance_fade_begin = FADE_FROM
	distance_fade_length = FADE_LENGTH
	visible = true
