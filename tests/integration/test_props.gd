# Requisiten aus Auftrag 8: Die Klötzchen sind durch Modelle ersetzt, und die losen Dinge stehen in der Welt.
extends GutTest

const MODEL_SCENES: Array[String] = [
	"res://scenes/interactables/deed_board.tscn",
	"res://scenes/interactables/info_sign.tscn",
	"res://scenes/interactables/knot_table.tscn",
	"res://scenes/interactables/lantern.tscn",
	"res://scenes/interactables/rest_log.tscn",
	"res://scenes/interactables/task_branches.tscn",
	"res://scenes/interactables/task_ladder.tscn",
	"res://scenes/interactables/task_litter.tscn",
	"res://scenes/interactables/task_oven.tscn",
	"res://scenes/interactables/task_table.tscn",
	"res://scenes/interactables/task_treasure.tscn",
	"res://scenes/interactables/task_waymark.tscn",
	"res://scenes/camp/camp_board.tscn",
	"res://scenes/guilds/guild_board.tscn",
	"res://scenes/world/landmarks/futterkrippe.tscn",
	"res://scenes/world/landmarks/gipfelbuch.tscn",
	"res://scenes/world/landmarks/grenzstein.tscn",
	"res://scenes/world/landmarks/rastbank.tscn",
	"res://scenes/world/landmarks/storchennest.tscn",
	"res://scenes/story/sites/site_beacon.tscn",
]
const ZONE_PROPS: Dictionary[String, Array] = {
	"res://scenes/world/tannental/zone_2_2.tscn": ["Spielwiese/Kletterwand", "Boote/Ruderboot", "Saegerei/Saegewerk"],
	"res://scenes/world/tannental/zone_1_0.tscn": ["RequisitenAlp/Glocken"],
}


func test_scenes_show_a_model_instead_of_blocks() -> void:
	for path: String in MODEL_SCENES:
		var scene: Node = (load(path) as PackedScene).instantiate()
		add_child_autofree(scene)
		var model: Node = scene.get_node_or_null("Model")
		assert_not_null(model, path + " hat einen Knoten «Model»")
		if model != null:
			assert_gt(model.find_children("*", "MeshInstance3D").size(), 0, path + " ist sichtbar")


func test_loose_props_are_placed_in_their_zones() -> void:
	for path: String in ZONE_PROPS:
		var zone: Node = (load(path) as PackedScene).instantiate()
		for node_path: String in ZONE_PROPS[path]:
			assert_not_null(zone.get_node_or_null(node_path), "%s in %s" % [node_path, path])
		zone.free()


func test_long_sign_titles_fit_the_board() -> void:
	var sign_scene: PackedScene = load("res://scenes/interactables/info_sign.tscn")
	for title: String in ["Hof", "Aussichtspunkt Falkenhügel", "Willkommen im Tannental"]:
		var info_sign: Node = sign_scene.instantiate()
		info_sign.set("title", title)
		add_child_autofree(info_sign)
		await wait_process_frames(2)
		var label: Label3D = info_sign.get_node("TitleLabel")
		assert_eq(label.text, title)
		assert_lt(label.get_aabb().size.x, 1.42, "«%s» ist nicht breiter als die Leiste" % title)
