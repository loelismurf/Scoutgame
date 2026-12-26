# Server-Seite des Fotografierens: zählt fotografierte Tierarten, gibt Erfahrung und meldet Aufgaben «photo:<Tier>».
#
# Tiere bewegt jedes Programm selbst (E-053), darum meldet das Programm, was im Bild ist. Der Server prüft, ob dort
# überhaupt solche Tiere leben und ob es ihre Tageszeit ist. Das Bild selbst bekommt er nie.
class_name PhotoService
extends RefCounted

const EVENT: String = "photo:"
const STAT_KINDS: String = "animals_photographed"
const MAX_ANIMALS: int = 6

var _server: Node


func _init(server: Node) -> void:
	_server = server


func request_photo(player_id: int, animals: Array) -> RequestResult:
	var node: Node3D = _server.get_player_node(player_id)
	var state: PlayerState = _server.get_state(player_id)
	if node == null or state == null or animals.size() > MAX_ANIMALS:
		return RequestResult.failure("Ungültige Anfrage.")
	var counted: int = 0
	for id: Variant in animals:
		if not id is String or not _lives_near(id, node):
			continue
		counted += 1
		if state.progression.get_stat(EVENT + id) == 0:
			_server.count_first(player_id, EVENT + id, STAT_KINDS)
			_server.grant_xp(player_id, GameData.photo.first_photo_xp, ["natur", "kreativitaet"] as Array[String])
			_server._notify(player_id, TranslationServer.translate("Neu im Naturkunde-Album: %s") % TranslationServer.translate(GameData.get_animal(id).display_name))
		_server._process_quest_event(player_id, QuestEvent.new(QuestEvent.MINIGAME_DONE, EVENT + id))
	return RequestResult.success() if counted > 0 else RequestResult.failure("Hier leben keine solchen Tiere.")


func _lives_near(id: String, node: Node3D) -> bool:
	var reach: float = GameData.photo.animal_distance + GameData.photo.reach
	for herd: AnimalHerd in node.get_tree().get_nodes_in_group(AnimalHerd.GROUP):
		if herd.data != null and herd.data.id == id and herd.is_their_time() \
				and herd.global_position.distance_to(node.global_position) <= herd.radius + herd.data.flight_distance + reach:
			return true
	for animal: Node in node.get_tree().get_nodes_in_group(PhotoSubjects.GROUP):
		if animal is AnimalStand and (animal as AnimalStand).data.id == id \
				and (animal as AnimalStand).global_position.distance_to(node.global_position) <= reach:
			return true
	return false
