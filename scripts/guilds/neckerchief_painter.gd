# Gibt allen Figuren die Krawatte ihrer Abteilung (Konzept 5.2: «erscheinen automatisch an allen Mitgliedern»).
# Leitende tragen ihr eigenes Muster, wenn die Abteilung eines hat. Ohne Abteilung: Standardfarbe «halstuch».
# Nur Darstellung – die Muster kommen vom Server (Client.get_department_public()["ties"]), gezeichnet von TiePattern.
class_name NeckerchiefPainter
extends Node


func _ready() -> void:
	Client.department_changed.connect(refresh)
	var timer := Timer.new()
	timer.wait_time = 2.0  # neu erschienene Mitspieler
	timer.timeout.connect(refresh)
	add_child(timer)
	timer.start()
	refresh.call_deferred()


func refresh() -> void:
	var ties: Dictionary = Client.get_department_public().get("ties", {})
	_paint(get_tree().get_first_node_in_group(Player.LOCAL_GROUP), own_pattern())
	var sync: PlayerSync = get_tree().get_first_node_in_group(PlayerSync.GROUP) as PlayerSync
	if sync == null:
		return
	for peer_id: int in sync.get_avatar_ids():
		_paint(sync.get_avatar(peer_id), ties.get(peer_id, {}))


## Muster der eigenen Figur ({} = ohne Abteilung).
static func own_pattern() -> Dictionary:
	var own_id: int = Client.multiplayer.get_unique_id() if Client.is_remote() else Server.LOCAL_PLAYER_ID
	return Client.get_department_public().get("ties", {}).get(own_id, {})


static func _paint(figure: Node, pattern: Dictionary) -> void:
	var visual: PlayerVisual = figure.get_node_or_null(^"Visual") as PlayerVisual if figure != null else null
	if visual != null and visual.tie_pattern != pattern:
		visual.tie_pattern = pattern
