# Färbt die Krawatten (Halstücher) aller Figuren in den Farben ihrer Abteilung (Konzept 5.2:
# «erscheinen automatisch an allen Mitgliedern»). Ohne Abteilung: Standardfarbe «halstuch».
# Nur Darstellung – die Farben kommen vom Server (Client.get_department_public()["ties"]).
class_name NeckerchiefPainter
extends Node

const DEFAULT_SWATCH: StringName = &"halstuch"
## Halstuch im Blender-Modell der Figur (unter dem Node «Visual»).
const CLOTH_PATH: String = "Model/Rig/Skeleton3D/Neckerchief"
const NODE_PATH: NodePath = ^"Visual/Model/Rig/Skeleton3D/Neckerchief"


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
	var own_id: int = multiplayer.get_unique_id() if Client.is_remote() else Server.LOCAL_PLAYER_ID
	var own_player: Node = get_tree().get_first_node_in_group(Player.LOCAL_GROUP)
	if own_player != null:
		_paint(own_player, ties.get(own_id, []))
	var sync: PlayerSync = get_tree().get_first_node_in_group(PlayerSync.GROUP) as PlayerSync
	if sync == null:
		return
	for peer_id: int in sync.get_avatar_ids():
		_paint(sync.get_avatar(peer_id), ties.get(peer_id, []))


static func _paint(figure: Node, colors: Array) -> void:
	var cloth: PaletteMesh = figure.get_node_or_null(NODE_PATH) as PaletteMesh if figure != null else null
	if cloth == null:
		return
	var swatch: StringName = GameData.logo_parts.swatch_at(colors[0]) if not colors.is_empty() else DEFAULT_SWATCH
	if cloth.swatch != swatch:
		cloth.swatch = swatch
