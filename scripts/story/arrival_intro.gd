# Einleitung beim allerersten Start: drei Kamerafahrten mit je einem Satz, dann steht man am Bahnhof mit Blick aufs Dorf.
# Bilder und Texte: data/intro/ankunft.tres. Wie so eine Szene abläuft: Cutscene.
class_name ArrivalIntro
extends Cutscene

const DATA: IntroData = preload("res://data/intro/ankunft.tres")


func _init() -> void:
	name = "ArrivalIntro"
	data = DATA


## Ist das ein ganz neues Abenteuer? (erstes Ziel noch offen, Figur steht noch am Ankunftsort)
static func should_play(own_player: Player) -> bool:
	var state: PlayerState = Client.get_state()
	if state == null or own_player == null:
		return false
	var log: QuestLog = state.quest_log
	var arrival: Node3D = own_player.get_tree().get_first_node_in_group(GameWorld.ARRIVAL_GROUP) as Node3D
	return arrival != null and DATA.quest_id in log.get_active_ids() and log.get_step(DATA.quest_id) == 0 \
		and own_player.global_position.distance_to(arrival.global_position) <= DATA.start_radius
