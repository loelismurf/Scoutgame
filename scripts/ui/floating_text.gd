# Schwebender Text in der Welt, z. B. «+2 Holz» über einem Sammelpunkt: steigt auf und verblasst.
# Reine Anzeige. Aufruf: FloatingText.spawn(self, global_position + Vector3.UP, "+2 Holz", farbe)
class_name FloatingText
extends Label3D

## Wie hoch der Text steigt und wie lange er sichtbar ist.
const RISE: float = 1.0
const DURATION: float = 1.4


static func spawn(context: Node, world_position: Vector3, text_to_show: String, color: Color) -> FloatingText:
	var label := FloatingText.new()
	label.text = text_to_show
	label.modulate = color
	label.outline_modulate = Color(0.1, 0.07, 0.04)
	label.font_size = 56
	label.outline_size = 14
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 9
	var tree: SceneTree = context.get_tree()
	# In Tests gibt es keine aktuelle Szene.
	(tree.current_scene if tree.current_scene != null else tree.root as Node).add_child(label)
	label.global_position = world_position
	return label


func _ready() -> void:
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y + RISE, DURATION) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, DURATION * 0.5).set_delay(DURATION * 0.5)
	tween.chain().tween_callback(queue_free)
